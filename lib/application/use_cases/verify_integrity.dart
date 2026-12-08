import 'package:rating_core/rating_core.dart';

import '../ports/actor.dart';
import '../ports/app_failure.dart';
import '../ports/audit_recorder.dart';
import '../ports/file_store.dart';
import '../ports/integrity_probe.dart';
import '../ports/run_repository.dart';

/// State of one archived copy (source or result) of a final run.
enum ArchiveState {
  /// The file's SHA-256 equals the stored one.
  ok,

  /// The file is gone. The archive is never deleted (A-006): a failure.
  missing,

  /// The file's SHA-256 differs from the stored one: a failure.
  changed,

  /// The file exists but could not be read: a failure.
  unreadable,

  /// The run has no archive path stored: a failure.
  notRecorded,
}

/// State of the exported copy in the export folder. That copy is the
/// manager's working file and may be edited or moved, so this is
/// information only, never an integrity failure.
enum ExportCopyState {
  /// Unchanged since approval.
  same,

  /// Edited since approval ("dəyişdirilib").
  changed,

  /// Not at its path any more ("tapılmadı").
  missing,

  /// Could not be read.
  unreadable,
}

/// The archive check of one final run.
final class RunArchiveCheck {
  /// Creates a [RunArchiveCheck].
  const RunArchiveCheck({
    required this.run,
    required this.source,
    required this.output,
    required this.exportCopy,
  });

  /// The final run.
  final StoredRun run;

  /// Archived source file.
  final ArchiveState source;

  /// Archived result file.
  final ArchiveState output;

  /// Exported working copy (information only).
  final ExportCopyState exportCopy;

  /// Both archived copies match.
  bool get passed => source == ArchiveState.ok && output == ArchiveState.ok;
}

/// Everything "Bütövlüyü yoxla" found.
final class IntegrityReport {
  /// Creates an [IntegrityReport].
  const IntegrityReport({
    required this.databaseProblem,
    required this.triggersProblem,
    required this.auditChain,
    required this.runs,
    this.runsFailure,
    this.auditRecordFailure,
  });

  /// `null` when SQLite's integrity check is `ok`.
  final String? databaseProblem;

  /// `null` when every immutability trigger is in place.
  final String? triggersProblem;

  /// The audit hash chain.
  final AuditChainStatus auditChain;

  /// One entry per final run, newest date first.
  final List<RunArchiveCheck> runs;

  /// Set when the runs could not be listed (nothing was checked: a failure).
  final AppFailure? runsFailure;

  /// Set when the `integrity_verified` entry could not be written.
  final AuditFailure? auditRecordFailure;

  /// Runs whose archive failed.
  List<RunArchiveCheck> get failedRuns => [
    for (final r in runs)
      if (!r.passed) r,
  ];

  /// Runs whose exported copy is not as approved (information).
  List<RunArchiveCheck> get exportNotes => [
    for (final r in runs)
      if (r.exportCopy != ExportCopyState.same) r,
  ];

  /// Every check passed (exported copies do not count).
  bool get passed =>
      databaseProblem == null &&
      triggersProblem == null &&
      auditChain.isValid &&
      runsFailure == null &&
      failedRuns.isEmpty;
}

/// "Bütövlüyü yoxla" (S30): recomputes every safeguard independently and
/// never changes data. It runs SQLite's integrity check and the trigger
/// check, recomputes the whole audit hash chain, and hashes the archived
/// source and result of every final run against the stored SHA-256. The
/// outcome is audit-logged as `integrity_verified` with counts only.
final class VerifyIntegrity {
  /// Creates a [VerifyIntegrity].
  const VerifyIntegrity({
    required this.probe,
    required this.runs,
    required this.fileStore,
    required this.audit,
    required this.actor,
  });

  /// Database-side checks.
  final IntegrityProbe probe;

  /// Stored runs.
  final RunRepository runs;

  /// Hashes files.
  final FileStore fileStore;

  /// Writes the `integrity_verified` entry.
  final AuditRecorder audit;

  /// Who asked.
  final Actor actor;

  /// Runs every check and returns the report.
  Future<IntegrityReport> run() async {
    final database = await probe.checkDatabase();
    final triggers = await probe.checkTriggers();
    final chain = await probe.checkAuditChain();

    AppFailure? runsFailure;
    final checks = <RunArchiveCheck>[];
    switch (await runs.listRuns()) {
      case Ok(:final value):
        for (final run in value) {
          if (run.status != RunStatus.finalized) continue;
          checks.add(
            RunArchiveCheck(
              run: run,
              source: await _archive(run.archiveSourcePath, run.sourceSha256),
              output: await _archive(run.archiveOutputPath, run.outputSha256),
              exportCopy: await _exportCopy(run),
            ),
          );
        }
      case Err(:final error):
        runsFailure = error;
    }

    final report = IntegrityReport(
      databaseProblem: database,
      triggersProblem: triggers,
      auditChain: chain,
      runs: List.unmodifiable(checks),
      runsFailure: runsFailure,
    );
    final recorded = await audit.record(
      actor: actor,
      actionCode: 'integrity_verified',
      entityType: 'app',
      entityId: 'integrity',
      metadata: {
        'passed': report.passed,
        'database_ok': database == null,
        'triggers_ok': triggers == null,
        'audit_chain_ok': chain.isValid,
        'audit_entries': chain.totalEntries,
        'audit_broken_at_seq': ?chain.brokenAtSeq,
        'runs_checked': checks.length,
        'runs_failed': report.failedRuns.length,
        'export_copies_not_same': report.exportNotes.length,
        'runs_list_failed': runsFailure != null,
      },
    );
    return switch (recorded) {
      Ok() => report,
      Err(:final error) => IntegrityReport(
        databaseProblem: database,
        triggersProblem: triggers,
        auditChain: chain,
        runs: report.runs,
        runsFailure: runsFailure,
        auditRecordFailure: error,
      ),
    };
  }

  Future<ArchiveState> _archive(String? path, String? expected) async {
    if (path == null || path.isEmpty || expected == null) {
      return ArchiveState.notRecorded;
    }
    return switch (await fileStore.sha256OfFile(path)) {
      Ok(:final value) =>
        value == expected ? ArchiveState.ok : ArchiveState.changed,
      Err(error: FileStoreFailure(code: FileStoreFailureCode.sourceMissing)) =>
        ArchiveState.missing,
      Err() => ArchiveState.unreadable,
    };
  }

  Future<ExportCopyState> _exportCopy(StoredRun run) async {
    final path = run.outputPath;
    if (path == null || path.isEmpty) return ExportCopyState.missing;
    return switch (await fileStore.sha256OfFile(path)) {
      Ok(:final value) =>
        value == run.outputSha256
            ? ExportCopyState.same
            : ExportCopyState.changed,
      Err(error: FileStoreFailure(code: FileStoreFailureCode.sourceMissing)) =>
        ExportCopyState.missing,
      Err() => ExportCopyState.unreadable,
    };
  }
}
