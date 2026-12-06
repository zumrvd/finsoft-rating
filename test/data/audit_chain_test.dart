import 'dart:io';

import 'package:finsoft_rating/data/audit/audit_log_service.dart';
import 'package:finsoft_rating/data/db/app_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

void main() {
  group('AuditLogService SHA-256 hash chain', () {
    test('empty audit_log verifies valid with 0 entries', () async {
      final db = AppDatabase.inMemory();
      addTearDown(db.close);

      final audit = AuditLogService(db);
      final result = await audit.verifyChain();

      expect(result.isValid, isTrue);
      expect(result.totalEntries, 0);
      expect(result.brokenAtSeq, isNull);
    });

    test(
      'multi-entry chain (5 entries) links from genesis and verifies valid',
      () async {
        final db = AppDatabase.inMemory();
        addTearDown(db.close);

        var counter = 0;
        final audit = AuditLogService(
          db,
          nowUtc: () => DateTime.utc(2026, 12, 5, 10, 0, counter),
          nextId: () => 'evt-${++counter}',
        );

        final rows = <AuditLogRow>[];
        for (var i = 1; i <= 5; i++) {
          rows.add(
            await audit.append(
              actorId: 'actor-1',
              actorRole: 'operator',
              actionCode: 'ACTION_$i',
              entityType: 'run',
              entityId: 'run-$i',
              metadata: {'count': i},
            ),
          );
        }

        expect(rows.first.prevHash, AuditLogService.genesisPrevHash);
        for (var i = 1; i < rows.length; i++) {
          expect(rows[i].prevHash, rows[i - 1].entryHash);
        }

        final result = await audit.verifyChain();
        expect(result.isValid, isTrue);
        expect(result.totalEntries, 5);
        expect(result.brokenAtSeq, isNull);
      },
    );

    test(
      'verifyChain detects tampered entry_hash and prev_hash at exact seq',
      () async {
        final tempDir = Directory.systemTemp.createTempSync(
          'finsoft_audit_tamper_',
        );
        addTearDown(() {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });

        final dbFile = File(p.join(tempDir.path, 'audit_tamper.db'));
        var counter = 0;

        // 1) Create DB and append 5 valid entries.
        final db = AppDatabase.openFile(dbFile);
        final audit = AuditLogService(
          db,
          nowUtc: () => DateTime.utc(2026, 12, 5, 11, 0, counter),
          nextId: () => 'evt-${++counter}',
        );
        for (var i = 1; i <= 5; i++) {
          await audit.append(
            actorId: 'actor-1',
            actorRole: 'operator',
            actionCode: 'ACTION_$i',
            entityType: 'run',
            entityId: 'run-$i',
          );
        }
        await db.close();

        // 2) Simulate offline/disk tampering on entry_hash at seq = 3.
        final raw = sqlite3.open(dbFile.path);
        try {
          raw.execute('DROP TRIGGER trg_audit_log_no_update;');
          raw.execute(
            "UPDATE audit_log SET metadata_json = '{\"tampered\":true}' WHERE seq = 3;",
          );
          raw.execute(
            'CREATE TRIGGER trg_audit_log_no_update '
            'BEFORE UPDATE ON audit_log '
            "BEGIN SELECT RAISE(ABORT, 'audit_log is append-only'); END;",
          );
        } finally {
          raw.close();
        }

        final reopened = AppDatabase.openFile(dbFile);
        try {
          final result = await AuditLogService(reopened).verifyChain();
          expect(result.isValid, isFalse);
          expect(result.totalEntries, 5);
          expect(result.brokenAtSeq, 3);
        } finally {
          await reopened.close();
        }

        // 3) Also verify broken prev_hash link detection at seq = 2.
        final raw2 = sqlite3.open(dbFile.path);
        try {
          raw2.execute('DROP TRIGGER trg_audit_log_no_update;');
          raw2.execute(
            "UPDATE audit_log SET prev_hash = '${'f' * 64}' WHERE seq = 2;",
          );
          raw2.execute(
            'CREATE TRIGGER trg_audit_log_no_update '
            'BEFORE UPDATE ON audit_log '
            "BEGIN SELECT RAISE(ABORT, 'audit_log is append-only'); END;",
          );
        } finally {
          raw2.close();
        }

        final reopened2 = AppDatabase.openFile(dbFile);
        try {
          final result = await AuditLogService(reopened2).verifyChain();
          expect(result.isValid, isFalse);
          expect(result.totalEntries, 5);
          expect(result.brokenAtSeq, 2);
        } finally {
          await reopened2.close();
        }
      },
    );
  });
}
