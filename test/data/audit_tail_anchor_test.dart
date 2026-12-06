import 'package:drift/drift.dart' hide isNotNull;
import 'package:finsoft_rating/data/audit/audit_log_service.dart';
import 'package:finsoft_rating/data/db/app_database.dart';
import 'package:finsoft_rating/data/db/db_failure.dart';
import 'package:flutter_test/flutter_test.dart';

/// S14B B4: the latest audit sequence and hash are anchored in `app_meta`
/// inside the append transaction, so truncating the tail is detected.
void main() {
  Future<(AppDatabase, AuditLogService)> seeded(int entries) async {
    final db = AppDatabase.inMemory();
    var n = 0;
    final audit = AuditLogService(
      db,
      nowUtc: () => DateTime.utc(2026, 12, 6, 10, 0, n),
      nextId: () => 'evt-${++n}',
    );
    for (var i = 0; i < entries; i++) {
      await audit.append(
        actorId: 'op-1',
        actorRole: 'operator',
        actionCode: 'action_$i',
        entityType: 'run',
        entityId: 'run-$i',
      );
    }
    return (db, audit);
  }

  test('empty log: anchor is genesis and chain is valid', () async {
    final (db, audit) = await seeded(0);
    addTearDown(db.close);
    final meta = await db.select(db.appMeta).getSingle();
    expect(meta.auditTailSeq, 0);
    expect(meta.auditTailHash, AuditLogService.genesisPrevHash);
    final result = await audit.verifyChain();
    expect(result.isValid, isTrue);
    expect(result.tailAnchorMatched, isTrue);
  });

  test('every append moves the anchor to the new tail', () async {
    final (db, audit) = await seeded(3);
    addTearDown(db.close);
    final last =
        await (db.select(db.auditLog)
              ..orderBy([(t) => OrderingTerm.desc(t.seq)])
              ..limit(1))
            .getSingle();
    final meta = await db.select(db.appMeta).getSingle();
    expect(meta.auditTailSeq, last.seq);
    expect(meta.auditTailHash, last.entryHash);
    expect((await audit.verifyChain()).isValid, isTrue);
  });

  for (final n in [1, 2, 5]) {
    test('truncating the last $n entries is detected', () async {
      final (db, audit) = await seeded(5);
      addTearDown(db.close);
      // An attacker with file access must drop the append-only trigger first.
      await db.customStatement('DROP TRIGGER trg_audit_log_no_delete;');
      await db.customStatement(
        'DELETE FROM audit_log WHERE seq > (SELECT MAX(seq) - $n FROM audit_log);',
      );

      final result = await audit.verifyChain();
      expect(result.totalEntries, 5 - n);
      expect(result.tailAnchorMatched, isFalse);
      expect(result.isValid, isFalse);
    });
  }

  test('append fails closed and rolls back when app_meta is missing', () async {
    final (db, audit) = await seeded(1);
    addTearDown(db.close);
    await db.customStatement('DELETE FROM app_meta;');

    await expectLater(
      audit.append(
        actorId: 'op-1',
        actorRole: 'operator',
        actionCode: 'test_action',
        entityType: 'test',
        entityId: 'e-x',
      ),
      throwsA(
        isA<DbFailure>().having(
          (f) => f.detailCode,
          'detailCode',
          'app_meta_missing',
        ),
      ),
    );
    expect(await db.select(db.auditLog).get(), hasLength(1));
  });
}
