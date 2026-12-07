import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:rating_core/rating_core.dart';

import '../../app/error_boundary.dart';
import '../../app/failure_l10n.dart';
import '../../app/providers.dart';
import '../../application/output_file_name.dart';
import '../../application/ports/app_failure.dart';
import '../../application/review/review_session.dart';
import '../../application/use_cases/import_day.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_toast.dart';
import 'rating_state.dart';

/// What the review screen must do after an approval key or button.
enum ReviewNext {
  /// Nothing more (the step was applied, or nothing changed).
  done,

  /// The current row is red: dialog A must ask first (A-023).
  askAllow,
}

/// The shortest time each loading step stays on screen (DESIGN.md: one
/// step every 750 ms). A step is never shown done before its work is.
final loadingStepPacingProvider = Provider<Duration>(
  (ref) => AppDurations.loadingStep,
);

/// Drives the Rating page: forwards every user action to [ImportDay] and
/// turns its outcome into a [RatingState]. No business rule lives here.
final class RatingController extends Notifier<RatingState> {
  @override
  RatingState build() => const RatingIdle();

  ImportDay get _importDay => ref.read(importDayProvider);

  /// Reading or checking: every other action waits, so a double drop or
  /// double click cannot start two imports or two checks.
  bool get _busy => state is RatingChecking || state is RatingLoading;

  /// Opens the `.xlsx` picker and imports the chosen file.
  Future<void> pickFile() async {
    if (_busy) return;
    final path = await ref.read(pickXlsxFileProvider)();
    if (path != null) await importFile(path);
  }

  /// Imports a dropped file. Exactly one file is accepted; several files,
  /// a folder or nothing keeps the page idle with a note.
  Future<void> filesDropped(List<String> paths) async {
    if (_busy) return;
    if (paths.length != 1) {
      await _discardCurrent();
      state = const RatingIdle(notice: RatingNotice.dropInvalid);
      return;
    }
    await importFile(paths.single);
  }

  /// Imports [path]; ignored while another file is being checked, so a
  /// double drop or double click cannot start two imports.
  Future<void> importFile(String path) async {
    if (_busy) return;
    // Enter `checking` before any await, so a second call is refused.
    final previous = _stagedContext();
    final fileName = p.basename(path);
    state = RatingChecking(fileName: fileName);
    if (previous != null) await _importDay.discard(previous);
    state = _toState(
      fileName,
      await _guard(() => _importDay.read(sourcePath: path)),
    );
    ref.invalidate(latestFinalRunProvider);
  }

  /// Continues the date question with [date].
  Future<void> selectDate(LocalDate date) async {
    final current = state;
    if (current is! RatingNeedsDate) return;
    state = RatingChecking(fileName: current.fileName);
    state = _toState(
      current.fileName,
      await _guard(() => _importDay.selectDate(current.pending, date)),
    );
  }

  /// "Düzgün fayl — davam et": checks the previewed file. Each real step
  /// stays on screen at least the pacing time, then the result shows.
  Future<void> confirmPreview() async {
    final current = state;
    if (current is! RatingPreview) return;
    final pacing = ref.read(loadingStepPacingProvider);
    var shownLongEnough = Future<void>.delayed(pacing);
    state = RatingLoading(
      fileName: current.fileName,
      preview: current.preview,
      step: 0,
    );
    final outcome = await _guard(
      () => _importDay.check(
        current.preview,
        onStep: (step) async {
          if (step.index == 0) return;
          await shownLongEnough;
          state = RatingLoading(
            fileName: current.fileName,
            preview: current.preview,
            step: step.index,
          );
          shownLongEnough = Future<void>.delayed(pacing);
        },
      ),
    );
    await shownLongEnough;
    state = _toState(current.fileName, outcome);
  }

  /// Renames the output file (without `.xlsx`); unsafe characters are
  /// dropped and an empty name keeps the old one (A-025).
  void renameOutput(String typed) {
    final current = state;
    if (current is! RatingChecked) return;
    state = current.copyWith(
      outputBaseName: sanitizeOutputBaseName(
        typed,
        current: current.outputBaseName,
      ),
    );
  }

  /// Opens or closes the review screen ("Sürətli yoxlama").
  void setReviewOpen(bool open) {
    final current = state;
    if (current is RatingChecked) state = current.copyWith(reviewOpen: open);
  }

  /// Saves [mapping] as a new profile version and imports the file again.
  /// Returns the refusal to show in the dialog, or `null` on success.
  Future<AppFailure?> saveMapping(ColumnMapping mapping) async {
    final current = state;
    if (current is! RatingLayoutUnrecognized) return null;
    final saved = await _importDay.saveColumnMapping(current.layout, mapping);
    switch (saved) {
      case Err(:final error):
        return error;
      case Ok():
        await importFile(current.layout.sourcePath);
        return null;
    }
  }

  /// Confirms the open issue [issueId] after the user's yes in a pop-up
  /// (A-028). Returns the refusal to show, or `null` on success.
  Future<AppFailure?> confirmIssue(String issueId) =>
      _decide((checked) => _importDay.confirmIssue(checked, issueId));

  /// Excludes the row of issue [issueId] after the user's yes (A-028).
  Future<AppFailure?> excludeRow(String issueId) =>
      _decide((checked) => _importDay.excludeRow(checked, issueId));

  /// Adds the unknown status [statusKey] to the approved or the excluded
  /// list (a new parser profile version) and checks the file again.
  Future<AppFailure?> addStatus(String statusKey, {required bool approved}) =>
      _decide(
        (checked) =>
            _importDay.addStatus(checked, statusKey, approved: approved),
      );

  /// "Düzəliş edilmiş versiya yarat (v2)" after the user's yes (A-028):
  /// the final run stays as it is and a v2 draft supersedes it.
  Future<AppFailure?> confirmCorrection() async {
    final failure = await _decide(_importDay.confirmCorrection);
    final current = state;
    if (failure == null &&
        current is RatingChecked &&
        current.checked.correctionConfirmed) {
      _toast((l10n) => l10n.correctionToast);
    }
    return failure;
  }

  bool _deciding = false;

  Future<AppFailure?> _decide(
    Future<ImportOutcome> Function(ImportChecked checked) body,
  ) async {
    final current = state;
    if (current is! RatingChecked || _deciding) return null;
    _deciding = true;
    try {
      final outcome = await _guard(() => body(current.checked));
      // A refused decision keeps the checked day on screen.
      if (outcome case ImportFailed(
        :final failure,
      ) when failure is ImportFailure) {
        return failure;
      }
      state = switch (outcome) {
        // A new check of the same file keeps the chosen name and screen.
        ImportChecked() => current.copyWith(checked: outcome),
        _ => _toState(current.fileName, outcome),
      };
      return null;
    } finally {
      _deciding = false;
    }
  }

  /// Enter / "Təsdiqlə": approves the current orange row, or asks for
  /// dialog A on a red row.
  Future<ReviewNext> reviewApproveCurrent() =>
      _review((s) => s.approveCurrent());

  /// Ctrl+Enter / "Qrupu təsdiqlə".
  Future<ReviewNext> reviewApproveGroup() => _review((s) => s.approveGroup());

  /// "Hamısını təsdiqlə": every orange row, never a red one.
  Future<void> reviewApproveAll() => _review((s) => s.approveAll());

  /// Dialog A's "Bəli, icazə verirəm": allows the current red row.
  Future<void> reviewAllowRed() async {
    final before = _session;
    await _review((s) => s.allowCurrentRed());
    if (!identical(before, _session)) {
      _toast((l10n) => l10n.reviewToastAllowed);
    }
  }

  /// "İcazəni ləğv et".
  Future<void> reviewRevokeAllowance() =>
      _review((s) => s.revokeCurrentAllowance());

  /// F2 edit of row [index]'s total. Returns whether it was applied.
  Future<bool> reviewEditTotal(int index, Money value) async {
    final before = _session;
    await _review((s) => s.editShown(index, value));
    final changed = !identical(before, _session);
    if (changed) _toast((l10n) => l10n.reviewToastEdited);
    return changed;
  }

  /// Ctrl+Z.
  Future<void> reviewUndo() => _review((s) => s.undo());

  /// ↑ / ↓ (no audit: moving decides nothing).
  void reviewMove(int delta) => _setSession(_session?.move(delta));

  /// A click on a final-file row.
  void reviewSelect(int index) => _setSession(_session?.select(index));

  /// "Bitir" (after dialog B when rows were allowed): marks the review
  /// finished and returns to the result. Finalizing and writing the file
  /// come with the export (S25).
  Future<void> reviewFinish() async {
    // Fail closed: a date with a final run needs the v2 confirmation first.
    final before = state;
    if (before is! RatingChecked || before.checked.needsCorrection) return;
    await _review((s) => s.finish());
    final current = state;
    if (current is RatingChecked && current.review?.finished == true) {
      state = current.copyWith(reviewOpen: false);
      _toast((l10n) => l10n.reviewToastFinished);
    }
  }

  ReviewSession? get _session => switch (state) {
    RatingChecked(:final review) => review,
    _ => null,
  };

  void _setSession(ReviewSession? next) {
    final current = state;
    if (next != null && current is RatingChecked) {
      state = current.copyWith(review: next);
    }
  }

  bool _reviewing = false;

  /// Applies a review step: its event is audit-logged first, and only a
  /// recorded step changes the screen (a failed write keeps the old state
  /// and shows the reason).
  Future<ReviewNext> _review(
    ReviewStep Function(ReviewSession s) action,
  ) async {
    final current = state;
    final session = _session;
    if (current is! RatingChecked || session == null || _reviewing) {
      return ReviewNext.done;
    }
    final step = action(session);
    if (step.needsAllowDialog) return ReviewNext.askAllow;
    final event = step.event;
    if (event != null) {
      _reviewing = true;
      try {
        final draft = current.checked.draft;
        final runDate = current.checked.ranking.runDate;
        final recorded = await ref
            .read(auditRecorderProvider)
            .record(
              actor: ref.read(actorProvider),
              actionCode: reviewAuditCode(event.code),
              entityType: draft == null ? 'run_date' : 'run',
              entityId: draft?.id ?? runDate?.toIsoString() ?? '',
              metadata: reviewAuditMetadata(event),
            );
        if (recorded case Err(:final error)) {
          _toast((l10n) => failureMessage(l10n, error));
          return ReviewNext.done;
        }
      } on Object catch (e) {
        ref.read(unexpectedErrorProvider.notifier).report(e);
        return ReviewNext.done;
      } finally {
        _reviewing = false;
      }
    }
    // The state may have moved on while the entry was written.
    final latest = state;
    if (latest is RatingChecked && identical(latest.review, session)) {
      state = latest.copyWith(review: step.session);
    }
    return ReviewNext.done;
  }

  void _toast(String Function(AppLocalizations l10n) text) => ref
      .read(toastProvider.notifier)
      .show(text(ref.read(appLocalizationsProvider)));

  /// Drops the current file and returns to idle ("Yanlış fayl", "Yeni
  /// fayl").
  Future<void> reset() async {
    if (_busy) return;
    await _discardCurrent();
    state = const RatingIdle();
  }

  Future<ImportOutcome> _guard(Future<ImportOutcome> Function() body) async {
    try {
      return await body();
    } on Object catch (e) {
      ref.read(unexpectedErrorProvider.notifier).report(e);
      return ImportFailed(UnexpectedImportFailure(e.runtimeType.toString()));
    }
  }

  RatingState _toState(String fileName, ImportOutcome outcome) =>
      switch (outcome) {
        ImportFailed(:final failure) => RatingFailed(
          fileName: fileName,
          failure: failure,
        ),
        ImportUnrecognizedLayout() => RatingLayoutUnrecognized(
          fileName: fileName,
          layout: outcome,
        ),
        ImportNeedsDateSelection() => RatingNeedsDate(
          fileName: fileName,
          pending: outcome,
        ),
        ImportPreview() => RatingPreview(fileName: fileName, preview: outcome),
        ImportChecked() => RatingChecked.of(
          fileName,
          outcome,
          outputBaseName: defaultOutputBaseName(
            ref.read(appLocalizationsProvider).exportFileNamePrefix,
            outcome.ranking.runDate,
          ),
        ),
      };

  /// Deletes the staged copy of the file being replaced. The saved draft
  /// stays (crash recovery and replacement are S25).
  ImportContext? _stagedContext() => switch (state) {
    RatingNeedsDate(:final pending) => pending.context,
    RatingPreview(:final preview) => preview.context,
    RatingChecked(:final checked) => checked.context,
    _ => null,
  };

  Future<void> _discardCurrent() async {
    final context = _stagedContext();
    if (context != null) await _importDay.discard(context);
  }
}

/// The Rating page controller.
final ratingControllerProvider =
    NotifierProvider<RatingController, RatingState>(RatingController.new);

/// Audit action code of a review event (codes only, never names).
String reviewAuditCode(ReviewEventCode code) => switch (code) {
  ReviewEventCode.approved => 'review_rows_approved',
  ReviewEventCode.redAllowed => 'review_red_row_allowed',
  ReviewEventCode.allowanceRevoked => 'review_red_allowance_revoked',
  ReviewEventCode.cellEdited => 'review_total_edited',
  ReviewEventCode.undone => 'review_undone',
  ReviewEventCode.finished => 'review_finished',
};

/// Audit metadata of a review event: employee IDs, the approval mode and
/// counts; the two amounts only for an allowed red row (A-023).
Map<String, Object?> reviewAuditMetadata(ReviewEvent event) => {
  'employee_ids': event.employeeIds,
  'mode': ?event.mode?.name,
  'count': ?event.count,
  'expected_minor': ?event.expectedMinor,
  'shown_minor': ?event.shownMinor,
};
