import 'dart:convert';
import 'dart:io';

import 'package:finsoft_rating/application/ports/run_repository.dart';
import 'package:finsoft_rating/application/use_cases/verify_integrity.dart';
import 'package:finsoft_rating/data/audit/audit_log_service.dart';
import 'package:finsoft_rating/data/audit/drift_audit_recorder.dart';
import 'package:finsoft_rating/data/db/drift_integrity_probe.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

import 'package:finsoft_rating/application/ports/actor.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/application/ports/audit_recorder.dart';
import 'package:finsoft_rating/application/ports/integrity_probe.dart';

import '../helpers/export_env.dart';

final class _Probe implements IntegrityProbe {
  _Probe({this.db, this.triggers, this.chain});

  final String? db;
  final String? triggers;
  final AuditChainStatus? chain;

  @override
  Future<String?> checkDatabase() async => db;

  @override
  Future<String?> checkTriggers() async => triggers;

  @override
  Future<AuditChainStatus> checkAuditChain() async =>
      chain ?? const AuditChainStatus(isValid: true, totalEntries: 3);
}

final class _NoRuns implements RunRepository {
  @override
  Future<Result<List<StoredRun>, AppFailure>> listRuns() async => const Err(
    RunFailure(code: RunFailureCode.databaseError, detailCode: 'test'),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Recorder implements AuditRecorder {
  _Recorder({this.fail = false});

  final bool fail;
  final List<Map<String, Object?>> entries = [];

  @override
  Future<Result<void, AuditFailure>> record({
    required Actor actor,
    required String actionCode,
    required String entityType,
    required String entityId,
    Map<String, Object?> metadata = const {},
  }) async {
    if (fail) {
      return const Err(AuditFailure(code: AuditFailureCode.writeFailed));
    }
    entries.add({'action': actionCode, ...metadata});
    return const Ok(null);
  }
}

/// A real approval of the mock day, then the use case on the real ports.
Future<(ExportEnv, StoredRun, VerifyIntegrity)> _approved() async {
  final env = await exportEnv();
  addTearDown(() async {
    await env.db.close();
    env.root.deleteSync(recursive: true);
  });
  final flow = env.flow();
  final file = await writeDefaultDraft(env, flow);
  await flow.approve(env.checked, file);
  final run = await env.run();
  expect(run.status, RunStatus.finalized);
  final audit = AuditLogService(env.db, nowUtc: FixedClock().nowUtc);
  return (
    env,
    run,
    VerifyIntegrity(
      probe: DriftIntegrityProbe(env.db, audit),
      runs: env.runs,
      fileStore: env.files,
      audit: DriftAuditRecorder(audit),
      actor: exportActor,
    ),
  );
}

void main() {
  test('a sound database, audit chain and archive pass every check and '
      'the result is audit-logged with counts only', () async {
    final (env, run, verify) = await _approved();
    final report = await verify.run();

    expect(report.passed, isTrue);
    expect(report.databaseProblem, isNull);
    expect(report.triggersProblem, isNull);
    expect(report.auditChain.isValid, isTrue);
    expect(report.auditChain.totalEntries, greaterThan(0));
    expect(report.runs.single.run.id, run.id);
    expect(report.runs.single.source, ArchiveState.ok);
    expect(report.runs.single.output, ArchiveState.ok);
    expect(report.runs.single.exportCopy, ExportCopyState.same);
    expect(report.auditRecordFailure, isNull);

    final entry = (await env.db.select(env.db.auditLog).get()).last;
    expect(entry.actionCode, 'integrity_verified');
    final meta = jsonDecode(entry.metadataJson) as Map<String, Object?>;
    expect(meta['passed'], isTrue);
    expect(meta['runs_checked'], 1);
    expect(meta['runs_failed'], 0);
    expect(entry.metadataJson, isNot(contains('xlsx')), reason: 'no paths');
    // The new entry keeps the chain valid.
    expect((await verify.run()).auditChain.isValid, isTrue);
  });

  test('one byte changed in the archived result fails closed and names '
      'the run', () async {
    final (_, run, verify) = await _approved();
    final archived = File(run.archiveOutputPath!);
    final bytes = archived.readAsBytesSync();
    bytes[bytes.length ~/ 2] ^= 0x01;
    archived.writeAsBytesSync(bytes);

    final report = await verify.run();
    expect(report.passed, isFalse);
    final failed = report.failedRuns.single;
    expect(failed.run.runDate, LocalDate(2026, 12, 2));
    expect(failed.run.versionNo, 1);
    expect(failed.output, ArchiveState.changed);
    expect(failed.source, ArchiveState.ok);
  });

  test('a missing archived source is a failure', () async {
    final (_, run, verify) = await _approved();
    File(run.archiveSourcePath!).deleteSync();

    final report = await verify.run();
    expect(report.passed, isFalse);
    expect(report.failedRuns.single.source, ArchiveState.missing);
  });

  test('the exported working copy edited or moved is information only, '
      'never a failure', () async {
    final (_, run, verify) = await _approved();
    final copy = File(run.outputPath!);
    copy.writeAsBytesSync([1], mode: FileMode.append);
    var report = await verify.run();
    expect(report.passed, isTrue);
    expect(report.exportNotes.single.exportCopy, ExportCopyState.changed);

    copy.deleteSync();
    report = await verify.run();
    expect(report.passed, isTrue);
    expect(report.exportNotes.single.exportCopy, ExportCopyState.missing);
  });

  test('a tampered audit entry is caught at its exact seq', () async {
    final (env, _, verify) = await _approved();
    final rows = await env.db.select(env.db.auditLog).get();
    final target = rows[1].seq;
    // The append-only triggers block a normal UPDATE; tests drop them to
    // simulate an edit made outside the app.
    final triggers = await env.db
        .customSelect(
          "SELECT name, sql FROM sqlite_master WHERE type = 'trigger' "
          "AND tbl_name = 'audit_log';",
        )
        .get();
    for (final t in triggers) {
      await env.db.customStatement('DROP TRIGGER ${t.data['name']};');
    }
    await env.db.customStatement(
      "UPDATE audit_log SET metadata_json = '{}' WHERE seq = $target;",
    );

    final report = await verify.run();
    expect(report.passed, isFalse);
    expect(report.auditChain.isValid, isFalse);
    expect(report.auditChain.brokenAtSeq, target);
    expect(report.triggersProblem, isNotNull, reason: 'triggers were dropped');
  });

  test('a database or trigger problem fails; a runs list that cannot be '
      'read fails; an audit write failure is reported', () async {
    final env = await exportEnv();
    addTearDown(() async {
      await env.db.close();
      env.root.deleteSync(recursive: true);
    });
    VerifyIntegrity make(
      IntegrityProbe probe,
      AuditRecorder audit, {
      RunRepository? runs,
    }) => VerifyIntegrity(
      probe: probe,
      runs: runs ?? env.runs,
      fileStore: env.files,
      audit: audit,
      actor: exportActor,
    );

    final rec = _Recorder();
    expect((await make(_Probe(), rec).run()).passed, isTrue);
    final db = await make(_Probe(db: 'integrity_check_failed_2'), rec).run();
    expect(db.passed, isFalse);
    expect(db.databaseProblem, 'integrity_check_failed_2');
    expect(rec.entries.last['database_ok'], isFalse);
    expect(
      (await make(_Probe(triggers: 'missing'), rec).run()).passed,
      isFalse,
    );

    final broken = await make(
      _Probe(
        chain: const AuditChainStatus(
          isValid: false,
          totalEntries: 9,
          brokenAtSeq: 4,
        ),
      ),
      rec,
    ).run();
    expect(broken.passed, isFalse, reason: 'a broken chain alone fails');
    expect(rec.entries.last['audit_broken_at_seq'], 4);

    final noRuns = await make(_Probe(), rec, runs: _NoRuns()).run();
    expect(noRuns.runsFailure, isNotNull);
    expect(noRuns.passed, isFalse);

    final unlogged = await make(_Probe(), _Recorder(fail: true)).run();
    expect(unlogged.auditRecordFailure, isNotNull);
  });
}
