import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:rating_core/rating_core.dart';

import '../../app/error_boundary.dart';
import '../../app/failure_l10n.dart';
import '../../app/issue_l10n.dart';
import '../../app/providers.dart';
import '../../application/output_file_name.dart';
import '../../application/ports/app_failure.dart';
import '../../application/history/correction_target.dart';
import '../../application/ports/run_repository.dart';
import '../../application/review/review_session.dart';
import '../../application/ports/result_exporter.dart';
import '../../application/use_cases/confirm_and_export.dart';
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

/// The items of the "Paylaş" menu (DESIGN §9).
enum ShareItem {
  /// "Qovluqda göstər".
  reveal,

  /// "Faylı kopyala".
  copyFile,

  /// "E-poçt qaralaması".
  email,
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

  ConfirmAndExport get _export => ref.read(confirmAndExportProvider);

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
    await _syncDraftFile();
  }

  /// Renames the output file (without `.xlsx`); unsafe characters are
  /// dropped and an empty name keeps the old one (A-025).
  /// Once the draft file exists the file itself is renamed (never over
  /// another file); an approved file keeps its name.
  Future<void> renameOutput(String typed) async {
    final current = state;
    if (current is! RatingChecked || current.output.done != null) return;
    final name = sanitizeOutputBaseName(typed, current: current.outputBaseName);
    final file = current.output.file;
    if (file == null || current.output.approving) {
      state = current.copyWith(outputBaseName: name);
      return;
    }
    if (name == file.baseName) return;
    final renamed = await _export.renameDraft(current.checked, file, name);
    final latest = state;
    if (latest is! RatingChecked ||
        !identical(latest.checked, current.checked)) {
      return;
    }
    switch (renamed) {
      case Ok(:final value):
        state = latest.copyWith(
          outputBaseName: value.baseName,
          output: _withFile(latest.output, value),
        );
      case Err(:final error):
        _toast((l10n) => failureMessage(l10n, error));
    }
  }

  /// "Yenidən yaz": writes the draft file again after a failure.
  Future<void> retryDraftFile() => _syncDraftFile();

  /// Opens or closes the review screen ("Sürətli yoxlama"). Opening it
  /// first reads back any change the user saved in Excel (A-024).
  Future<void> setReviewOpen(bool open) async {
    final current = state;
    if (current is! RatingChecked) return;
    state = current.copyWith(reviewOpen: open);
    if (open && !_rereading) {
      _rereading = true;
      try {
        await _rereadDraft();
      } finally {
        _rereading = false;
      }
    }
  }

  /// "Excel-də aç (yalnız oxu)" ([edit] false) or "Excel-də redaktə et"
  /// ([edit] true, only before approval, A-024). The edited file is read
  /// back when the review opens or "Bitir" is pressed.
  Future<void> openInExcel({required bool edit}) async {
    final current = state;
    if (current is! RatingChecked) return;
    final output = current.output;
    final file = output.file;
    if (file == null) return;
    if (edit && (output.done != null || output.approving)) return;
    final share = ref.read(shareActionsProvider);
    final result = edit
        ? await share.openForEdit(file.path)
        : await share.openReadOnly(file.path);
    _shareToast(
      result,
      (l10n) => edit ? l10n.toastOpenEdit : l10n.toastOpenReadOnly,
    );
  }

  /// A "Paylaş" menu item, only for an approved file. Nothing is sent: the
  /// folder opens, the file goes to the clipboard, or a mail draft opens
  /// with the file on the clipboard to paste in (A-005, A-025).
  Future<void> share(ShareItem item) async {
    final current = state;
    if (current is! RatingChecked) return;
    final done = current.output.done;
    if (done == null) return;
    final path = done.file.path;
    final share = ref.read(shareActionsProvider);
    switch (item) {
      case ShareItem.reveal:
        _shareToast(await share.revealInFolder(path), (l) => l.toastRevealed);
      case ShareItem.copyFile:
        _shareToast(
          await share.copyFileToClipboard(path),
          (l) => l.toastFileCopied,
        );
      case ShareItem.email:
        final copied = await share.copyFileToClipboard(path);
        if (copied case Err()) {
          _shareToast(copied, (l) => l.toastEmailDraft);
          return;
        }
        final l10n = ref.read(appLocalizationsProvider);
        final date = done.run.runDate.toIsoString();
        _shareToast(
          await share.openEmailDraft(
            subject: l10n.emailSubject(date),
            body: l10n.emailBody(date, done.file.fileName),
          ),
          (l) => l.toastEmailDraft,
        );
    }
  }

  void _shareToast(
    Result<void, AppFailure> result,
    String Function(AppLocalizations l10n) ok,
  ) => switch (result) {
    Ok() => _toast(ok),
    Err(:final error) => _toast((l10n) => failureMessage(l10n, error)),
  };

  bool _rereading = false;

  /// Reads back the draft file if the user changed it in Excel (A-024).
  /// The changed amounts go into the review as red rows (audit-logged
  /// first) and the file is kept as recorded with its new hash. Returns
  /// whether the file is unchanged, so "Bitir" can go on. A file that
  /// cannot be read back, or an audit entry that cannot be written, stops
  /// with the reason (fail closed).
  Future<bool> _rereadDraft() async {
    final current = state;
    if (current is! RatingChecked) return false;
    final file = current.output.file;
    if (file == null || current.output.done != null) return true;
    Result<DraftReread?, AppFailure> result;
    try {
      result = await _export.rereadDraft(
        current.checked,
        file,
        notes: _notes(current.checked),
      );
    } on Object catch (e) {
      ref.read(unexpectedErrorProvider.notifier).report(e);
      result = Err(UnexpectedImportFailure(e.runtimeType.toString()));
    }
    final latest = state;
    if (latest is! RatingChecked ||
        !identical(latest.checked, current.checked)) {
      return false;
    }
    switch (result) {
      case Ok(value: null):
        return true;
      case Err(:final error):
        state = latest.copyWith(
          output: _withOutput(latest.output, approvalFailure: error),
        );
        _toast((l10n) => failureMessage(l10n, error));
        return false;
      case Ok(value: final reread?):
        final before = latest.review;
        await _review((s) => s.applyFileTotals(reread.shown));
        final now = state;
        if (now is! RatingChecked || !identical(now.checked, current.checked)) {
          return false;
        }
        final applied =
            before == null ||
            !identical(now.review, before) ||
            before.applyFileTotals(reread.shown).event == null;
        // Without the audit entry the review keeps the old amounts, so the
        // file is not taken as read: the next look reads it again.
        if (!applied) return false;
        state = now.copyWith(
          output: _withOutput(now.output, file: reread.file),
        );
        final changed = reread.file.amountOverrides.length;
        _toast((l10n) => l10n.toastFileReread(changed));
        return false;
    }
  }

  static OutputState _withOutput(
    OutputState o, {
    DraftFile? file,
    AppFailure? approvalFailure,
  }) => OutputState(
    file: file ?? o.file,
    archived: file == null ? o.archived : null,
    approving: o.approving,
    approvalFailure: approvalFailure,
  );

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
      // The new check has a new ranking: its draft file replaces the old.
      await _syncDraftFile(stale: current.output.file);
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

  /// "Bitir" → "Təsdiqlə" (after the control summary): approves the draft
  /// file (S25): the use case re-checks the day and the file, archives,
  /// finalizes the run and backs up. Locked while it runs, so a double
  /// press cannot export twice. A failure keeps the run a draft and the
  /// review open; pressing again retries with the archive copies made.
  /// What Tarixçə shows for this run (DESIGN §11).
  static RunReviewSummary _reviewSummary(
    ReviewSession session,
    ImportChecked checked,
  ) => RunReviewSummary(
    warnCount: session.warnRowCount,
    fixedRedCount: session.fixedRedCount,
    allowedRedCount: session.allowedRed.where(session.isRed).length,
    decisionCount: checked.resolutions.length,
    shownTotalMinor: session.shownTotal.minorUnits,
  );

  Future<void> reviewFinish() async {
    final before = state;
    if (before is! RatingChecked || before.checked.needsCorrection) return;
    final session = before.review;
    final output = before.output;
    final file = output.file;
    if (session == null ||
        !session.canFinish ||
        session.finished ||
        file == null ||
        output.approving ||
        output.done != null) {
      return;
    }
    // Locked before any await.
    state = before.copyWith(
      output: OutputState(
        file: file,
        archived: output.archived,
        approving: true,
      ),
    );
    // A change saved in Excel is shown in the review first (A-024).
    final unchanged = await _rereadDraft();
    if (!unchanged) {
      final latest = state;
      if (latest is RatingChecked) {
        final o = latest.output;
        state = latest.copyWith(
          output: OutputState(
            file: o.file,
            archived: o.archived,
            approvalFailure: o.approvalFailure,
          ),
        );
      }
      return;
    }
    final locked = state;
    if (locked is! RatingChecked ||
        !identical(locked.checked, before.checked)) {
      return;
    }
    ApprovalOutcome outcome;
    try {
      outcome = await _export.approve(
        before.checked,
        file,
        amountOverrides: _overrides(session),
        notes: _notes(before.checked),
        archived: output.archived,
        review: _reviewSummary(session, before.checked),
      );
    } on Object catch (e) {
      ref.read(unexpectedErrorProvider.notifier).report(e);
      outcome = ApprovalFailed(
        failure: UnexpectedImportFailure(e.runtimeType.toString()),
        file: file,
        archived: output.archived,
      );
    }
    final latest = state;
    if (latest is! RatingChecked ||
        !identical(latest.checked, before.checked)) {
      return;
    }
    switch (outcome) {
      case ApprovalFailed(:final failure, file: final at, :final archived):
        state = latest.copyWith(
          output: OutputState(
            file: at,
            archived: archived,
            approvalFailure: failure,
          ),
        );
        _toast((l10n) => failureMessage(l10n, failure));
      case ApprovalDone():
        state = latest.copyWith(
          output: OutputState(file: outcome.file, done: outcome),
        );
        // The run is final: the review is finished even if its own audit
        // entry cannot be written (`run_finalized` records the approval).
        await _review((s) => s.finish());
        final now = state;
        if (now is RatingChecked) {
          final s = now.review;
          state = now.copyWith(
            reviewOpen: false,
            review: s != null && !s.finished ? s.finish().session : null,
          );
        }
        _toast((l10n) => l10n.toastFileApproved);
        ref.read(correctionTargetProvider.notifier).clear();
        ref.invalidate(latestFinalRunProvider);
    }
  }

  /// Writes the draft file of a ready day as soon as the result shows
  /// (A-024, owner answer in S25). [stale], a file of an older check of
  /// the same import, is replaced (deleted only while untouched). Nothing
  /// is written for a day that is not ready or waits for the v2 answer.
  Future<void> _syncDraftFile({DraftFile? stale}) async {
    final current = state;
    if (current is! RatingChecked) {
      if (stale != null) await _export.discardDraft(stale);
      return;
    }
    final output = current.output;
    if (output.file != null || output.writing || output.done != null) return;
    final checked = current.checked;
    final ready =
        checked.stage == ImportStage.ready &&
        !checked.needsCorrection &&
        checked.draft != null;
    if (!ready) {
      if (stale != null) await _export.discardDraft(stale);
      return;
    }
    state = current.copyWith(output: const OutputState(writing: true));
    Result<DraftFile, AppFailure> written;
    try {
      written = await _export.writeDraft(
        checked,
        baseName: current.outputBaseName,
        notes: _notes(checked),
        replacing: stale,
      );
    } on Object catch (e) {
      ref.read(unexpectedErrorProvider.notifier).report(e);
      written = Err(UnexpectedImportFailure(e.runtimeType.toString()));
    }
    final latest = state;
    if (latest is! RatingChecked || !identical(latest.checked, checked)) {
      // The day moved on meanwhile: this file belongs to nothing.
      if (written case Ok(:final value)) await _export.discardDraft(value);
      return;
    }
    state = switch (written) {
      Ok(:final value) => latest.copyWith(
        outputBaseName: value.baseName,
        output: OutputState(file: value),
      ),
      Err(:final error) => latest.copyWith(
        output: OutputState(writeFailure: error),
      ),
    };
  }

  static OutputState _withFile(OutputState o, DraftFile file) => OutputState(
    file: file,
    archived: o.archived,
    approvalFailure: o.approvalFailure,
  );

  /// The amounts the final file shows instead of the computed totals: the
  /// allowed red rows (A-023).
  static Map<String, Money> _overrides(ReviewSession s) => {
    for (final i in s.allowedRed) s.model.right[i].employeeId: s.shown(i),
  };

  /// The control sheet notes: every decision of the day, in Azerbaijani.
  List<ExportNote> _notes(ImportChecked checked) {
    final l10n = ref.read(appLocalizationsProvider);
    final byId = {for (final i in checked.ranking.issues) i.id: i};
    return [
      for (final r in checked.resolutions)
        if (byId[r.issueId] case final issue?)
          ExportNote(
            title: [
              issueTitle(l10n, issue.code),
              ?issueLocation(l10n, issue),
            ].join(' · '),
            reason: r.excludeRow
                ? l10n.exportNoteExcluded
                : l10n.exportNoteConfirmed,
          ),
    ];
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

  RatingState _toState(String fileName, ImportOutcome outcome) {
    // A corrected version started on Tarixçə takes only a file of that
    // date while that run is still the latest final one (fail closed).
    final refusal = ref.read(correctionTargetProvider)?.refusal(outcome);
    if (refusal != null) {
      final context = switch (outcome) {
        ImportNeedsDateSelection(:final context) => context,
        ImportPreview(:final context) => context,
        ImportChecked(:final context) => context,
        _ => null,
      };
      if (context != null) unawaited(_importDay.discard(context));
      return RatingFailed(
        fileName: fileName,
        failure: ImportFailure(code: refusal),
      );
    }
    return switch (outcome) {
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
        outputBaseName: _export.defaultBaseName(outcome),
      ),
    };
  }

  /// Whether Bugün holds a file that is not approved yet (closing it
  /// loses that work, so Tarixçə asks first).
  bool get hasOpenFile => switch (state) {
    RatingIdle() || RatingFailed() => false,
    RatingChecked(:final output) => output.done == null,
    _ => true,
  };

  /// "Düzəliş edilmiş versiya yarat" on Tarixçə (S30): closes the current
  /// file (an unapproved draft file still as written is deleted, as with
  /// "Yeni fayl"), enters correction mode for [run] and shows Bugün.
  /// Refused (returns `false`) while a file is read, checked or approved.
  Future<bool> startCorrection(StoredRun run) async {
    final current = state;
    if (_busy || (current is RatingChecked && current.output.approving)) {
      return false;
    }
    await _discardCurrent();
    state = const RatingIdle();
    ref.read(correctionTargetProvider.notifier).set(CorrectionTarget.of(run));
    ref.read(selectedPageProvider.notifier).select(AppPage.rating);
    return true;
  }

  /// "Düzəliş rejimindən çıx": leaves correction mode. A file already
  /// checked for it stays as it is.
  void cancelCorrection() =>
      ref.read(correctionTargetProvider.notifier).clear();

  /// Deletes the staged copy of the file being replaced. The saved draft
  /// stays (crash recovery and replacement are S25).
  ImportContext? _stagedContext() => switch (state) {
    RatingNeedsDate(:final pending) => pending.context,
    RatingPreview(:final preview) => preview.context,
    RatingChecked(:final checked) => checked.context,
    _ => null,
  };

  /// Drops the staged copy and an unapproved draft file that is still
  /// exactly as written (an approved or edited file is never deleted).
  Future<void> _discardCurrent() async {
    final current = state;
    if (current is RatingChecked && current.output.done == null) {
      if (current.output.file case final file?) {
        await _export.discardDraft(file);
      }
    }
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
  ReviewEventCode.fileReread => 'review_file_reread',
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
