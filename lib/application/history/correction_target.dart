import 'package:rating_core/rating_core.dart';

import '../ports/run_repository.dart';
import '../use_cases/import_day.dart';

/// The final run a corrected version is being made for, chosen on
/// Tarixçə with "Düzəliş edilmiş versiya yarat" (S30). Bugün then accepts
/// only a file of the same date, and only while this run is still the
/// date's latest final run. The run itself is never changed.
final class CorrectionTarget {
  /// Creates a [CorrectionTarget] for [run].
  CorrectionTarget.of(StoredRun run)
    : runId = run.id,
      runDate = run.runDate,
      versionNo = run.versionNo;

  /// The run the new version will supersede.
  final String runId;

  /// Its date.
  final LocalDate runDate;

  /// Its version (the new one is `versionNo + 1`).
  final int versionNo;

  /// The version the correction will get.
  int get nextVersion => versionNo + 1;

  /// Why [outcome] does not fit this target, or `null` when it does (or
  /// when it is a failure or a layout question that has no date yet).
  /// Fail closed: another date, or a newer final run, refuses the file.
  ImportFailureCode? refusal(ImportOutcome outcome) => switch (outcome) {
    ImportNeedsDateSelection(:final dates) => refuseDates(dates),
    ImportPreview() => refuseDate(outcome.fileDate),
    ImportChecked(:final latestFinal) => refuseLatestFinal(latestFinal),
    ImportFailed() || ImportUnrecognizedLayout() => null,
  };

  /// A date question: the target date must be one of [dates].
  ImportFailureCode? refuseDates(List<LocalDate> dates) =>
      dates.contains(runDate) ? null : ImportFailureCode.correctionDateMismatch;

  /// A preview: the file's date must be the target date.
  ImportFailureCode? refuseDate(LocalDate? fileDate) =>
      fileDate == runDate ? null : ImportFailureCode.correctionDateMismatch;

  /// A check: the date's latest final run must still be the target.
  ImportFailureCode? refuseLatestFinal(StoredRun? latestFinal) =>
      latestFinal == null || latestFinal.runDate != runDate
      ? ImportFailureCode.correctionDateMismatch
      : latestFinal.id != runId
      ? ImportFailureCode.correctionTargetChanged
      : null;
}
