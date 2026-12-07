import 'package:rating_core/rating_core.dart';

import '../ports/actor.dart';
import '../ports/app_failure.dart';
import '../ports/file_store.dart';
import '../ports/run_repository.dart';

/// What startup recovery did, for the one-time notice.
final class RecoveryReport {
  /// Creates a [RecoveryReport].
  const RecoveryReport({
    this.quarantinedDates = const <LocalDate>[],
    this.removedFiles = const <String>[],
    this.keptFiles = const <String>[],
    this.removedTemps = 0,
    this.failure,
  });

  /// Dates of the unapproved drafts that were closed.
  final List<LocalDate> quarantinedDates;

  /// Untouched draft files deleted (file names only).
  final List<String> removedFiles;

  /// Draft files left in place because they changed (file names only).
  final List<String> keptFiles;

  /// Leftover export temp files deleted.
  final int removedTemps;

  /// Set when recovery could not finish (the rest is retried next start).
  final AppFailure? failure;

  /// Whether the user should be told anything.
  bool get hasNotice =>
      quarantinedDates.isNotEmpty || keptFiles.isNotEmpty || failure != null;
}

/// Cleans up after an interrupted session (blueprint startup recovery,
/// re-scoped by A-024 and D-044): deletes leftover export temp files and
/// closes every draft run that was never approved. A draft is never
/// finished automatically. Its draft file is deleted only while it is
/// exactly as the app wrote it (same SHA-256); any other file is left in
/// place and listed.
final class StartupRecoveryService {
  /// Creates a [StartupRecoveryService].
  const StartupRecoveryService({
    required this.runs,
    required this.fileStore,
    required this.exportDir,
    required this.actor,
  });

  /// Draft runs.
  final RunRepository runs;

  /// File hashing and deletes.
  final FileStore fileStore;

  /// Folder of result files (and the exporter's temp files).
  final String exportDir;

  /// The system actor.
  final Actor actor;

  /// Runs the recovery. Never throws; a failure is reported in the result.
  Future<RecoveryReport> recover() async {
    final temps = await fileStore.removeLeftoverExportTemps(exportDir);
    final List<StoredRun> drafts;
    switch (await runs.findDraftRuns()) {
      case Ok(:final value):
        drafts = value;
      case Err(:final error):
        return RecoveryReport(removedTemps: temps, failure: error);
    }
    final dates = <LocalDate>[];
    final removed = <String>[];
    final kept = <String>[];
    for (final draft in drafts) {
      switch (await runs.markRunQuarantined(
        draft.id,
        'interrupted_before_approval',
        actor,
      )) {
        case Ok():
          dates.add(draft.runDate);
        case Err(:final error):
          return RecoveryReport(
            quarantinedDates: dates,
            removedFiles: removed,
            keptFiles: kept,
            removedTemps: temps,
            failure: error,
          );
      }
      final path = draft.outputPath;
      final sha = draft.outputSha256;
      if (path == null || sha == null) continue;
      final name = path.split(RegExp(r'[\\/]')).last;
      switch (await fileStore.sha256OfFile(path)) {
        case Ok(:final value) when value == sha:
          await fileStore.deleteTempFile(path);
          removed.add(name);
        case Ok():
          kept.add(name);
        case Err():
          break; // Already gone.
      }
    }
    return RecoveryReport(
      quarantinedDates: dates,
      removedFiles: removed,
      keptFiles: kept,
      removedTemps: temps,
    );
  }
}
