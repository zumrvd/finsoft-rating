import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:rating_core/rating_core.dart';

import '../../app/error_boundary.dart';
import '../../app/providers.dart';
import '../../application/output_file_name.dart';
import '../../application/ports/app_failure.dart';
import '../../application/use_cases/import_day.dart';
import '../../theme/tokens.dart';
import 'rating_state.dart';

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

  /// Confirms the missing status column with [reason]. Returns the refusal
  /// (for example a blank reason), or `null` on success.
  Future<AppFailure?> confirmMissingStatus(String reason) async {
    final current = state;
    if (current is! RatingChecked) return null;
    final outcome = await _guard(
      () => _importDay.confirmMissingStatusColumn(current.checked, reason),
    );
    // A refused confirmation keeps the checked day on screen.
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
  }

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
