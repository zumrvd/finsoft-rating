import 'dart:io';

import 'package:finsoft_rating/application/ports/actor.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/application/ports/backup_service.dart';
import 'package:finsoft_rating/application/ports/clock.dart';
import 'package:finsoft_rating/data/audit/audit_log_service.dart';
import 'package:finsoft_rating/data/backup/sqlite_backup_service.dart';
import 'package:finsoft_rating/data/db/app_database.dart';
import 'package:finsoft_rating/data/db/db_failure.dart';
import 'package:finsoft_rating/data/db/db_integrity_checker.dart';
import 'package:finsoft_rating/data/repositories/drift_profile_repository.dart';
import 'package:finsoft_rating/data/repositories/drift_roster_repository.dart';
import 'package:finsoft_rating/data/repositories/drift_run_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rating_core/rating_core.dart';
import 'package:sqlite3/sqlite3.dart';

final class _FakeClock implements Clock {
  _FakeClock(this._now);

  DateTime _now;

  @override
  DateTime nowUtc() {
    final current = _now;
    _now = _now.add(const Duration(milliseconds: 1));
    return current;
  }
}

// All names, hashes and amounts are mock data.
const _actor = Actor(id: 'op-1', role: 'operator');
const _nameA = 'Test İşçi Bir';
const _nameB = 'Test İşçi İki';
final _date = LocalDate(2026, 12, 4);

T _ok<T>(Result<T, AppFailure> r) => switch (r) {
  Ok(:final value) => value,
  Err(:final error) => throw StateError('expected Ok, got $error'),
};

Matcher _fails(BackupFailureCode code) => isA<Err<Object?, AppFailure>>()
    .having((e) => (e.error as BackupFailure).code, 'code', code);

/// Every temp folder is deleted after the test, so no `.db` file survives.
Directory _tempDir() {
  final dir = Directory.systemTemp.createTempSync('finsoft_s16_');
  addTearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });
  return dir;
}

final class _Live {
  _Live(this.path, this.clock) {
    reopen();
  }

  final String path;
  final _FakeClock clock;
  late AppDatabase db;
  late AuditLogService audit;
  late SqliteBackupService backups;
  bool closed = false;
  var _seq = 0;

  String nextId() => 'id-${++_seq}';

  void reopen() {
    db = AppDatabase.openFile(File(path), nowUtc: clock.nowUtc);
    audit = AuditLogService(db, nowUtc: clock.nowUtc, nextId: nextId);
    backups = SqliteBackupService(db, audit, clock);
    closed = false;
  }

  Future<void> close() async {
    if (!closed) {
      closed = true;
      await db.close();
    }
  }
}

Future<_Live> _seededLive(Directory dir) async {
  final live = _Live(
    p.join(dir.path, 'live.db'),
    _FakeClock(DateTime.utc(2026, 12, 6, 9)),
  );
  addTearDown(live.close);
  final roster = DriftRosterRepository(
    live.db,
    live.audit,
    live.clock,
    nextId: live.nextId,
  );
  final profiles = DriftProfileRepository(
    live.db,
    live.audit,
    live.clock,
    nextId: live.nextId,
  );
  final runs = DriftRunRepository(
    live.db,
    live.audit,
    live.clock,
    nextId: live.nextId,
  );
  final a = _ok(await roster.createEmployee(fullName: _nameA, actor: _actor));
  final b = _ok(await roster.createEmployee(fullName: _nameB, actor: _actor));
  final profile = _ok(await profiles.ensureDefaultProfileExists(_actor));
  final draft = _ok(
    await runs.createOrReplaceDraftRun(
      runDate: _date,
      versionNo: 1,
      sourceSha256: 'a' * 64,
      parserProfileId: profile.id,
      issues: const [],
      actor: _actor,
    ),
  );
  final total = Money.fromMinorUnits(150000);
  _ok(
    await runs.finalizeRun(
      draftRunId: draft.id,
      ranking: RankingResult(
        runDate: _date,
        rankedRows: [
          RankedEmployeeRow(
            rank: 1,
            employeeId: a.id,
            displayName: _nameA,
            total: Money.fromMinorUnits(100000),
            approvedRowCount: 1,
            isActive: true,
          ),
          RankedEmployeeRow(
            rank: 2,
            employeeId: b.id,
            displayName: _nameB,
            total: Money.fromMinorUnits(50000),
            approvedRowCount: 1,
            isActive: true,
          ),
        ],
        reconciliation: ReconciliationReport(
          rowAccounting: const RowAccounting(
            rowsRead: 2,
            approvedCount: 2,
            excludedStatusCount: 0,
            excludedDateCount: 0,
            blankCount: 0,
            rejectedCount: 0,
            userExcludedCount: 0,
            totalRowCount: 0,
          ),
          moneyAccounting: MoneyAccounting(
            approvedInputSum: total,
            rankingTotalSum: total,
            userExcludedSum: Money.fromMinorUnits(0),
          ),
          dualPathMatched: true,
          invariantsPassed: true,
        ),
      ),
      sourceSha256: 'a' * 64,
      versionNo: 1,
      outputSha256: 'c' * 64,
      outputPath: r'C:\Mock\out.xlsx',
      archiveSourcePath: r'C:\Mock\a\src.xlsx',
      archiveOutputPath: r'C:\Mock\a\out.xlsx',
      actor: _actor,
    ),
  );
  return live;
}

/// Overwrites the start of every page after the first two with garbage, so
/// the header still opens but the b-tree is broken.
void _corrupt(String path) {
  final raf = File(path).openSync(mode: FileMode.append);
  try {
    final length = raf.lengthSync();
    const pageSize = 4096;
    for (var offset = 2 * pageSize; offset < length; offset += pageSize) {
      raf
        ..setPositionSync(offset)
        ..writeFromSync(List<int>.filled(64, 0xFF));
    }
  } finally {
    raf.closeSync();
  }
}

List<String> _dbFilesIn(Directory dir) => dir
    .listSync(recursive: true)
    .whereType<File>()
    .map((f) => p.basename(f.path))
    .toList();

/// Real file operations with optional injected failures (S16A seams).
final class _FaultyOps extends BackupFileOps {
  _FaultyOps({
    this.copyHook,
    this.renameHook,
    this.failList = false,
    this.failDeleteDir = false,
  });

  /// Called before each copy; may throw to simulate a failure.
  final void Function(String from, String to)? copyHook;

  /// Called after each successful rename.
  final void Function(String from, String to)? renameHook;
  final bool failList;
  final bool failDeleteDir;
  final renames = <(String, String)>[];

  @override
  Future<void> copy(String from, String to) {
    copyHook?.call(from, to);
    return super.copy(from, to);
  }

  @override
  Future<void> rename(String from, String to) async {
    await super.rename(from, to);
    renames.add((from, to));
    renameHook?.call(from, to);
  }

  @override
  List<String> listFileNames(String dir) {
    if (failList) throw const FileSystemException('injected list failure');
    return super.listFileNames(dir);
  }

  @override
  void deleteDirectory(String path) {
    if (failDeleteDir) {
      super.deleteDirectory(path); // keep /tmp clean, then fail anyway
      throw const FileSystemException('injected delete failure');
    }
    super.deleteDirectory(path);
  }
}

Future<void> _addThirdEmployee(_Live live) async {
  final roster = DriftRosterRepository(
    live.db,
    live.audit,
    live.clock,
    nextId: live.nextId,
  );
  _ok(await roster.createEmployee(fullName: 'Test İşçi Üç', actor: _actor));
}

void main() {
  group('createBackup', () {
    test('writes a verified, audited snapshot named by UTC time', () async {
      final dir = _tempDir();
      final live = await _seededLive(dir);
      final backupDir = p.join(dir.path, 'backups');

      final result = _ok(
        await live.backups.createBackup(
          backupDir: backupDir,
          reasonCode: 'run_finalized',
          actor: _actor,
        ),
      );

      final name = p.basename(result.backupPath);
      expect(name, matches(RegExp(r'^finsoft_rating_\d{8}_\d{6}_\d{3}\.db$')));
      expect(name, startsWith('finsoft_rating_20261206_09'));
      expect(File(result.backupPath).lengthSync(), result.sizeBytes);
      expect(result.sha256, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(_dbFilesIn(Directory(backupDir)), [name]); // no .tmp left
      expect(
        await live.backups.verifyBackupFile(result.backupPath),
        isA<Ok<Object?, Object?>>(),
      );

      final entry = (await live.db.select(live.db.auditLog).get()).last;
      expect(entry.actionCode, 'backup_created');
      expect(entry.metadataJson, contains(name));
      expect(entry.metadataJson, contains(result.sha256));
      expect(entry.metadataJson, isNot(contains(dir.path)));
      expect(entry.metadataJson, isNot(contains(_nameA)));
      expect((await live.audit.verifyChain()).isValid, isTrue);
    });

    test('copies to the secondary folder and verifies the copy', () async {
      final dir = _tempDir();
      final live = await _seededLive(dir);

      final result = _ok(
        await live.backups.createBackup(
          backupDir: p.join(dir.path, 'b1'),
          secondaryBackupDir: p.join(dir.path, 'b2'),
          reasonCode: 'manual',
          actor: _actor,
        ),
      );

      expect(result.secondaryPath, isNotNull);
      expect(
        File(result.secondaryPath!).readAsBytesSync(),
        File(result.backupPath).readAsBytesSync(),
      );
      expect(_dbFilesIn(Directory(p.join(dir.path, 'b2'))), hasLength(1));
    });

    test(
      'a failing secondary copy keeps the primary and is reported',
      () async {
        final dir = _tempDir();
        final live = await _seededLive(dir);
        final notADir = File(p.join(dir.path, 'plain_file'))
          ..writeAsStringSync('x');

        final result = await live.backups.createBackup(
          backupDir: p.join(dir.path, 'b1'),
          secondaryBackupDir: notADir.path,
          reasonCode: 'manual',
          actor: _actor,
        );

        expect(result, _fails(BackupFailureCode.secondaryCopyFailed));
        expect(_dbFilesIn(Directory(p.join(dir.path, 'b1'))), hasLength(1));
        final codes = (await live.db.select(live.db.auditLog).get()).map(
          (e) => e.actionCode,
        );
        expect(codes, containsAll(['backup_created', 'backup_failed']));
      },
    );

    test(
      'a failed backup returns a failure, logs it, and keeps the run',
      () async {
        final dir = _tempDir();
        final live = await _seededLive(dir);
        final blocker = File(p.join(dir.path, 'blocker'))
          ..writeAsStringSync('x');

        final result = await live.backups.createBackup(
          backupDir: p.join(blocker.path, 'sub'),
          reasonCode: 'run_finalized',
          actor: _actor,
        );

        expect(result, _fails(BackupFailureCode.backupFailed));
        final entries = await live.db.select(live.db.auditLog).get();
        expect(entries.last.actionCode, 'backup_failed');
        expect(entries.last.metadataJson, isNot(contains(dir.path)));
        final runs = await live.db.select(live.db.runs).get();
        expect(runs.single.status, 'final');
        expect((await live.audit.verifyChain()).isValid, isTrue);
      },
    );

    test('rejects a malformed reason code and an empty folder', () async {
      final dir = _tempDir();
      final live = await _seededLive(dir);

      expect(
        await live.backups.createBackup(
          backupDir: p.join(dir.path, 'b'),
          reasonCode: 'Not A Code',
          actor: _actor,
        ),
        _fails(BackupFailureCode.invalidInput),
      );
      expect(
        await live.backups.createBackup(
          backupDir: '  ',
          reasonCode: 'manual',
          actor: _actor,
        ),
        _fails(BackupFailureCode.invalidInput),
      );
    });
  });

  group('retention', () {
    String name(DateTime t) =>
        'finsoft_rating_'
        '${t.year.toString().padLeft(4, '0')}'
        '${t.month.toString().padLeft(2, '0')}'
        '${t.day.toString().padLeft(2, '0')}_'
        '${t.hour.toString().padLeft(2, '0')}'
        '${t.minute.toString().padLeft(2, '0')}'
        '${t.second.toString().padLeft(2, '0')}_000.db';

    test('keeps 30 newest days, first backup of each month, and newest', () {
      // One backup a day at 01:00 from 2026-09-28 to 2026-12-06 (70 days),
      // plus two earlier ones on 2026-12-05.
      final names = <String>[
        for (var i = 0; i < 70; i++)
          name(DateTime.utc(2026, 9, 28, 1).add(Duration(days: i))),
        name(DateTime.utc(2026, 12, 5, 0, 10)),
        name(DateTime.utc(2026, 12, 5, 0, 20)),
      ];

      final pruned = SqliteBackupService.selectForPruning(names).toSet();
      final kept = names.toSet().difference(pruned);

      final expectedDaily = {
        for (var i = 0; i < 30; i++)
          name(DateTime.utc(2026, 11, 7, 1).add(Duration(days: i))),
      };
      final expectedMonthly = {
        name(DateTime.utc(2026, 9, 28, 1)),
        name(DateTime.utc(2026, 10, 1, 1)),
        name(DateTime.utc(2026, 11, 1, 1)),
        name(DateTime.utc(2026, 12, 1, 1)),
      };
      expect(kept, expectedDaily.union(expectedMonthly));
      expect(pruned, contains(name(DateTime.utc(2026, 12, 5, 0, 10))));
      expect(pruned, contains(name(DateTime.utc(2026, 10, 2, 1))));
    });

    test('never prunes the newest backup and ignores foreign files', () {
      final names = [
        name(DateTime.utc(2026, 12, 6, 1)),
        name(DateTime.utc(2026, 12, 6, 2)),
        'notes.txt',
        'finsoft_rating_bad.db',
      ];
      final pruned = SqliteBackupService.selectForPruning(names, keepDaily: 0);
      expect(pruned, isNot(contains(name(DateTime.utc(2026, 12, 6, 2)))));
      expect(pruned, isNot(contains('notes.txt')));
      expect(pruned, isNot(contains('finsoft_rating_bad.db')));
    });

    test('createBackup prunes the folder with that policy', () async {
      final dir = _tempDir();
      final live = await _seededLive(dir);
      final backupDir = Directory(p.join(dir.path, 'backups'))..createSync();
      for (var i = 0; i < 40; i++) {
        File(
          p.join(
            backupDir.path,
            name(DateTime.utc(2026, 10, 27, 1).add(Duration(days: i))),
          ),
        ).writeAsStringSync('mock');
      }

      final result = _ok(
        await live.backups.createBackup(
          backupDir: backupDir.path,
          reasonCode: 'manual',
          actor: _actor,
        ),
      );

      // Mock files Oct 27 .. Dec 5 plus today's real backup = 41 days.
      // Kept: 30 newest days (Nov 7 .. Dec 6) + monthly firsts Oct 27 and
      // Nov 1 (Dec 1 is already a daily).
      final remaining = _dbFilesIn(backupDir).toSet();
      expect(remaining, hasLength(32));
      expect(remaining, contains(p.basename(result.backupPath)));
      expect(remaining, contains(name(DateTime.utc(2026, 10, 27, 1))));
      expect(remaining, contains(name(DateTime.utc(2026, 11, 1, 1))));
      expect(result.prunedFileNames, hasLength(41 - 32));
    });

    test(
      'S16A G5: a clock jumped back >30 days never prunes the new backup',
      () async {
        final dir = _tempDir();
        final live = await _seededLive(dir);
        final backupDir = Directory(p.join(dir.path, 'backups'))..createSync();
        for (final t in [
          DateTime.utc(2026, 10, 1, 1),
          for (var i = 0; i < 31; i++)
            DateTime.utc(2026, 11, 1, 1).add(Duration(days: i)),
        ]) {
          File(p.join(backupDir.path, name(t))).writeAsStringSync('mock');
        }
        final service = SqliteBackupService(
          live.db,
          live.audit,
          _FakeClock(DateTime.utc(2026, 10, 15, 12)),
        );

        final result = _ok(
          await service.createBackup(
            backupDir: backupDir.path,
            reasonCode: 'manual',
            actor: _actor,
          ),
        );

        expect(File(result.backupPath).existsSync(), isTrue);
        expect(
          result.prunedFileNames,
          isNot(contains(p.basename(result.backupPath))),
        );
      },
    );

    test(
      'S16A G5: stale .tmp backups older than 1 hour are removed first',
      () async {
        final dir = _tempDir();
        final live = await _seededLive(dir); // clock: 2026-12-06 09:00 UTC
        final backupDir = Directory(p.join(dir.path, 'backups'))..createSync();
        final stale = File(
          p.join(backupDir.path, 'finsoft_rating_20261206_070000_000.db.tmp'),
        )..writeAsStringSync('partial');
        stale.setLastModifiedSync(DateTime.utc(2026, 12, 6, 7));
        final fresh = File(
          p.join(backupDir.path, 'finsoft_rating_20261206_083000_000.db.tmp'),
        )..writeAsStringSync('partial');
        fresh.setLastModifiedSync(DateTime.utc(2026, 12, 6, 8, 30));
        final foreign = File(p.join(backupDir.path, 'notes.tmp'))
          ..writeAsStringSync('x');
        foreign.setLastModifiedSync(DateTime.utc(2026, 12, 1));

        _ok(
          await live.backups.createBackup(
            backupDir: backupDir.path,
            reasonCode: 'manual',
            actor: _actor,
          ),
        );

        expect(stale.existsSync(), isFalse);
        expect(fresh.existsSync(), isTrue);
        expect(foreign.existsSync(), isTrue);
      },
    );

    test(
      'S16A G5: a listing failure is audited and does not fail the backup',
      () async {
        final dir = _tempDir();
        final live = await _seededLive(dir);
        final service = SqliteBackupService(
          live.db,
          live.audit,
          live.clock,
          fileOps: _FaultyOps(failList: true),
        );

        final result = await service.createBackup(
          backupDir: p.join(dir.path, 'backups'),
          reasonCode: 'manual',
          actor: _actor,
        );

        expect(result, isA<Ok<Object?, Object?>>());
        final codes = (await live.db.select(live.db.auditLog).get())
            .map((e) => e.actionCode)
            .toList();
        expect(codes, containsAll(['backup_created', 'backup_prune_failed']));
        expect((await live.audit.verifyChain()).isValid, isTrue);
      },
    );
  });

  group('restoreBackup', () {
    test('restores every row, the audit chain and triggers', () async {
      final dir = _tempDir();
      final live = await _seededLive(dir);
      final backup = _ok(
        await live.backups.createBackup(
          backupDir: p.join(dir.path, 'backups'),
          reasonCode: 'manual',
          actor: _actor,
        ),
      );
      final employeesBefore = await live.db.select(live.db.employees).get();
      final auditBefore = await live.db.select(live.db.auditLog).get();

      // Change the live database after the backup.
      final roster = DriftRosterRepository(
        live.db,
        live.audit,
        live.clock,
        nextId: live.nextId,
      );
      _ok(await roster.createEmployee(fullName: 'Test İşçi Üç', actor: _actor));

      final result = await live.backups.restoreBackup(
        backupPath: backup.backupPath,
        liveDbPath: live.path,
        closeLiveDb: live.close,
        actor: _actor,
      );
      expect(result, isA<Ok<Object?, Object?>>());
      expect(live.closed, isTrue);

      live.reopen();
      final employees = await live.db.select(live.db.employees).get();
      expect(
        employees.map((e) => e.fullName),
        employeesBefore.map((e) => e.fullName),
      );
      final runs = await live.db.select(live.db.runs).get();
      expect(runs.single.status, 'final');
      expect(await live.db.select(live.db.runRows).get(), hasLength(2));
      final audit = await live.db.select(live.db.auditLog).get();
      // Backup snapshot entries + one backup_restored entry.
      expect(
        audit.take(auditBefore.length - 1).map((e) => e.entryHash),
        auditBefore.take(auditBefore.length - 1).map((e) => e.entryHash),
      );
      expect(audit.last.actionCode, 'backup_restored');
      expect((await live.audit.verifyChain()).isValid, isTrue);
      expect(
        await DbIntegrityChecker.verifyTriggersPresent(live.db),
        isA<Ok<Object?, Object?>>(),
      );
      // A pre-restore safety copy with the changed data is kept.
      final safety = _dbFilesIn(dir).where((n) => n.contains('pre_restore'));
      expect(safety, hasLength(1));
    });

    test(
      'a backup with a broken audit chain is refused, live unchanged',
      () async {
        final dir = _tempDir();
        final live = await _seededLive(dir);
        final backup = _ok(
          await live.backups.createBackup(
            backupDir: p.join(dir.path, 'backups'),
            reasonCode: 'manual',
            actor: _actor,
          ),
        );
        // Tamper: edit one audit entry, then put the trigger back exactly.
        final raw = sqlite3.open(backup.backupPath);
        try {
          final ddl =
              raw
                      .select(
                        "SELECT sql FROM sqlite_master "
                        "WHERE name = 'trg_audit_log_no_update'",
                      )
                      .single['sql']
                  as String;
          raw
            ..execute('DROP TRIGGER trg_audit_log_no_update;')
            ..execute(
              "UPDATE audit_log SET metadata_json = '{}' WHERE seq = 2;",
            )
            ..execute(ddl);
          expect(raw.select('PRAGMA integrity_check').single.values, ['ok']);
        } finally {
          raw.close();
        }
        var closeCalled = false;

        final result = await live.backups.restoreBackup(
          backupPath: backup.backupPath,
          liveDbPath: live.path,
          closeLiveDb: () async => closeCalled = true,
          actor: _actor,
        );

        expect(result, _fails(BackupFailureCode.backupInvalid));
        expect(closeCalled, isFalse);
        expect(await live.db.select(live.db.employees).get(), hasLength(2));
        expect((await live.audit.verifyChain()).isValid, isTrue);
      },
    );

    test(
      'a corrupted backup is refused without touching the live file',
      () async {
        final dir = _tempDir();
        final live = await _seededLive(dir);
        final backup = _ok(
          await live.backups.createBackup(
            backupDir: p.join(dir.path, 'backups'),
            reasonCode: 'manual',
            actor: _actor,
          ),
        );
        _corrupt(backup.backupPath);
        var closeCalled = false;

        final result = await live.backups.restoreBackup(
          backupPath: backup.backupPath,
          liveDbPath: live.path,
          closeLiveDb: () async => closeCalled = true,
          actor: _actor,
        );

        expect(result, _fails(BackupFailureCode.backupInvalid));
        expect(closeCalled, isFalse);
        expect(await live.db.select(live.db.runs).get(), hasLength(1));
      },
    );

    test('a failure while replacing rolls back to the live data', () async {
      final dir = _tempDir();
      final live = await _seededLive(dir);
      final backup = _ok(
        await live.backups.createBackup(
          backupDir: p.join(dir.path, 'backups'),
          reasonCode: 'manual',
          actor: _actor,
        ),
      );
      final roster = DriftRosterRepository(
        live.db,
        live.audit,
        live.clock,
        nextId: live.nextId,
      );
      _ok(await roster.createEmployee(fullName: 'Test İşçi Üç', actor: _actor));
      // Block the staging file so the copy step fails after the close.
      Directory('${live.path}.restore.tmp').createSync();

      final result = await live.backups.restoreBackup(
        backupPath: backup.backupPath,
        liveDbPath: live.path,
        closeLiveDb: live.close,
        actor: _actor,
      );

      expect(result, _fails(BackupFailureCode.restoreFailed));
      live.reopen();
      expect(await live.db.select(live.db.employees).get(), hasLength(3));
      expect((await live.audit.verifyChain()).isValid, isTrue);
    });

    test(
      'S16A G4: damage found after the rename rolls back via temp + rename',
      () async {
        final dir = _tempDir();
        final live = await _seededLive(dir);
        final backup = _ok(
          await live.backups.createBackup(
            backupDir: p.join(dir.path, 'backups'),
            reasonCode: 'manual',
            actor: _actor,
          ),
        );
        await _addThirdEmployee(live);
        var damaged = false;
        final ops = _FaultyOps(
          renameHook: (from, to) {
            if (to == live.path && !damaged) {
              damaged = true;
              _corrupt(to); // the replaced file fails reopen verification
            }
          },
        );
        final service = SqliteBackupService(
          live.db,
          live.audit,
          live.clock,
          fileOps: ops,
        );

        final result = await service.restoreBackup(
          backupPath: backup.backupPath,
          liveDbPath: live.path,
          closeLiveDb: live.close,
          actor: _actor,
        );

        expect(result, _fails(BackupFailureCode.restoreFailed));
        // Restore rename + rollback rename; rollback never copies onto live.
        expect(ops.renames.where((r) => r.$2 == live.path), hasLength(2));
        expect(ops.renames.last.$1, isNot(contains('pre_restore')));
        live.reopen();
        expect(await live.db.select(live.db.employees).get(), hasLength(3));
        expect((await live.audit.verifyChain()).isValid, isTrue);
        expect(
          _dbFilesIn(dir).where((n) => n.contains('pre_restore')),
          hasLength(1),
        );
      },
    );

    test('S16A G4: a failing rollback returns a typed failure and keeps the '
        'safety copy', () async {
      final dir = _tempDir();
      final live = await _seededLive(dir);
      final backup = _ok(
        await live.backups.createBackup(
          backupDir: p.join(dir.path, 'backups'),
          reasonCode: 'manual',
          actor: _actor,
        ),
      );
      await _addThirdEmployee(live);
      final ops = _FaultyOps(
        renameHook: (from, to) {
          if (to == live.path) _corrupt(to);
        },
        copyHook: (from, to) {
          if (from.contains('pre_restore')) {
            throw const FileSystemException('injected rollback failure');
          }
        },
      );
      final service = SqliteBackupService(
        live.db,
        live.audit,
        live.clock,
        fileOps: ops,
      );

      final result = await service.restoreBackup(
        backupPath: backup.backupPath,
        liveDbPath: live.path,
        closeLiveDb: live.close,
        actor: _actor,
      );

      expect(result, _fails(BackupFailureCode.restoreFailedSafetyCopyKept));
      final safety = _dbFilesIn(
        dir,
      ).singleWhere((n) => n.contains('pre_restore') && n.endsWith('.db'));
      expect((result as Err<void, AppFailure>).error.detailCode, safety);
      final kept = AppDatabase.openFile(File(p.join(dir.path, safety)));
      addTearDown(kept.close);
      expect(await kept.select(kept.employees).get(), hasLength(3));
    });

    test(
      'S16A G4: a failing closeLiveDb is a typed failure, live untouched',
      () async {
        final dir = _tempDir();
        final live = await _seededLive(dir);
        final backup = _ok(
          await live.backups.createBackup(
            backupDir: p.join(dir.path, 'backups'),
            reasonCode: 'manual',
            actor: _actor,
          ),
        );

        final result = await live.backups.restoreBackup(
          backupPath: backup.backupPath,
          liveDbPath: live.path,
          closeLiveDb: () async => throw StateError('injected close failure'),
          actor: _actor,
        );

        expect(result, _fails(BackupFailureCode.restoreFailed));
        expect(
          _dbFilesIn(dir).where((n) => n.contains('pre_restore')),
          isEmpty,
        );
        expect(await live.db.select(live.db.employees).get(), hasLength(2));
      },
    );

    test('a missing backup file is refused', () async {
      final dir = _tempDir();
      final live = await _seededLive(dir);
      expect(
        await live.backups.restoreBackup(
          backupPath: p.join(dir.path, 'nope.db'),
          liveDbPath: live.path,
          closeLiveDb: live.close,
          actor: _actor,
        ),
        _fails(BackupFailureCode.backupInvalid),
      );
      expect(live.closed, isFalse);
    });
  });

  group('verifyBackupFile cleanup (S16A G6)', () {
    test('a scratch-folder delete error never replaces the result', () async {
      final dir = _tempDir();
      final live = await _seededLive(dir);
      final backup = _ok(
        await live.backups.createBackup(
          backupDir: p.join(dir.path, 'backups'),
          reasonCode: 'manual',
          actor: _actor,
        ),
      );
      final service = SqliteBackupService(
        live.db,
        live.audit,
        live.clock,
        fileOps: _FaultyOps(failDeleteDir: true),
      );

      expect(
        await service.verifyBackupFile(backup.backupPath),
        isA<Ok<Object?, Object?>>(),
      );
    });
  });

  group('listBackups', () {
    test('lists newest first with size and verification flag', () async {
      final dir = _tempDir();
      final live = await _seededLive(dir);
      final backupDir = p.join(dir.path, 'backups');
      final first = _ok(
        await live.backups.createBackup(
          backupDir: backupDir,
          reasonCode: 'manual',
          actor: _actor,
        ),
      );
      final second = _ok(
        await live.backups.createBackup(
          backupDir: backupDir,
          reasonCode: 'manual',
          actor: _actor,
        ),
      );
      File(
        p.join(backupDir, 'finsoft_rating_20261101_010000_000.db'),
      ).writeAsStringSync('not a database');

      final list = _ok(await live.backups.listBackups(backupDir));

      expect(list.map((b) => b.fileName), [
        p.basename(second.backupPath),
        p.basename(first.backupPath),
        'finsoft_rating_20261101_010000_000.db',
      ]);
      expect(list.first.isVerified, isTrue);
      expect(list.first.sizeBytes, second.sizeBytes);
      expect(list.last.isVerified, isFalse);
      expect(list.last.createdAt, DateTime.utc(2026, 11, 1, 1));
    });
  });

  group('DbIntegrityChecker', () {
    test('a healthy database passes', () async {
      final dir = _tempDir();
      final live = await _seededLive(dir);
      expect(
        await DbIntegrityChecker.checkDatabase(live.db),
        isA<Ok<Object?, Object?>>(),
      );
      await live.close();
      expect(
        DbIntegrityChecker.checkFile(live.path),
        isA<Ok<Object?, Object?>>(),
      );
    });

    test('a corrupted file fails closed with corruptDatabase', () async {
      final dir = _tempDir();
      final live = await _seededLive(dir);
      await live.close();
      _corrupt(live.path);

      final result = DbIntegrityChecker.checkFile(live.path);
      expect(
        result,
        isA<Err<void, DbFailure>>().having(
          (e) => e.error.code,
          'code',
          DbFailureCode.corruptDatabase,
        ),
      );
    });

    test('startup refuses to open a corrupted database', () async {
      final dir = _tempDir();
      final live = await _seededLive(dir);
      await live.close();
      _corrupt(live.path);

      final reopened = AppDatabase.openFile(File(live.path));
      addTearDown(reopened.close);
      await expectLater(
        reopened.customSelect('SELECT 1').get(),
        throwsA(
          isA<DbFailure>().having(
            (f) => f.code,
            'code',
            DbFailureCode.corruptDatabase,
          ),
        ),
      );
    });

    test('a missing trigger fails verifyTriggersPresent', () async {
      final dir = _tempDir();
      final live = await _seededLive(dir);
      await live.db.customStatement('DROP TRIGGER trg_runs_final_no_delete;');
      expect(
        await DbIntegrityChecker.verifyTriggersPresent(live.db),
        isA<Err<void, DbFailure>>(),
      );
    });
  });
}
