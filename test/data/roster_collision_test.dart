import 'package:finsoft_rating/application/ports/actor.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/application/ports/clock.dart';
import 'package:finsoft_rating/data/audit/audit_log_service.dart';
import 'package:finsoft_rating/data/db/app_database.dart';
import 'package:finsoft_rating/data/repositories/drift_roster_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';
import 'package:sqlite3/sqlite3.dart';

final class _FakeClock implements Clock {
  _FakeClock(this._now);

  DateTime _now;

  @override
  DateTime nowUtc() {
    final current = _now;
    _now = _now.add(const Duration(seconds: 1));
    return current;
  }
}

// S14B B5: no roster write may create an external-ID collision that would
// later block matching or reactivation (aliases removed, A-018). All names
// are mock data.
void main() {
  const actor = Actor(id: 'op-1', role: 'operator');

  ({AppDatabase db, DriftRosterRepository repo}) buildFixture() {
    final clock = _FakeClock(DateTime.utc(2026, 12, 6, 9, 0));
    var idSeq = 0;
    final db = AppDatabase.inMemory(nowUtc: clock.nowUtc);
    final audit = AuditLogService(
      db,
      nowUtc: clock.nowUtc,
      nextId: () => 'evt-${++idSeq}',
    );
    final repo = DriftRosterRepository(
      db,
      audit,
      clock,
      nextId: () => 'id-${++idSeq}',
    );
    return (db: db, repo: repo);
  }

  Future<Employee> create(
    DriftRosterRepository repo,
    String name, {
    String? externalId,
  }) async {
    final r = await repo.createEmployee(
      fullName: name,
      externalId: externalId,
      actor: actor,
    );
    return (r as Ok<Employee, AppFailure>).value;
  }

  Matcher failsWith(RosterFailureCode code) => isA<Err<Object?, AppFailure>>()
      .having((e) => (e.error as RosterFailure).code, 'code', code);

  group('externalId hygiene', () {
    test('is trimmed and blank becomes null', () async {
      final f = buildFixture();
      addTearDown(f.db.close);
      final a = await create(f.repo, 'test. bir', externalId: '  M-001 ');
      final b = await create(f.repo, 'test. iki', externalId: '   ');

      expect(a.externalId, 'M-001');
      expect(b.externalId, isNull);
    });

    for (final prefix in ['=', '+', '-', '@']) {
      test('createEmployee rejects formula prefix "$prefix"', () async {
        final f = buildFixture();
        addTearDown(f.db.close);

        final result = await f.repo.createEmployee(
          fullName: 'test. bir',
          externalId: ' ${prefix}M1',
          actor: actor,
        );

        expect(result, failsWith(RosterFailureCode.formulaInjectionPrefix));
        expect(await f.db.select(f.db.employees).get(), isEmpty);
      });
    }

    test('updateEmployee rejects formula prefix', () async {
      final f = buildFixture();
      addTearDown(f.db.close);
      final a = await create(f.repo, 'test. bir');

      final result = await f.repo.updateEmployee(
        employeeId: a.id,
        fullName: 'test. bir',
        externalId: '=HYPERLINK("x")',
        actor: actor,
      );

      expect(result, failsWith(RosterFailureCode.formulaInjectionPrefix));
    });

    test('createEmployee rejects duplicate active externalId', () async {
      final f = buildFixture();
      addTearDown(f.db.close);
      await create(f.repo, 'test. bir', externalId: 'M-001');

      final result = await f.repo.createEmployee(
        fullName: 'test. iki',
        externalId: ' M-001 ',
        actor: actor,
      );

      expect(result, failsWith(RosterFailureCode.duplicateExternalId));
    });

    test('updateEmployee rejects duplicate active externalId', () async {
      final f = buildFixture();
      addTearDown(f.db.close);
      await create(f.repo, 'test. bir', externalId: 'M-001');
      final b = await create(f.repo, 'test. iki', externalId: 'M-002');

      final result = await f.repo.updateEmployee(
        employeeId: b.id,
        fullName: 'test. iki',
        externalId: 'M-001',
        actor: actor,
      );

      expect(result, failsWith(RosterFailureCode.duplicateExternalId));
    });

    // S16A G7: core matches external IDs across inactive employees too, so
    // an inactive holder keeps its ID (was: active-only uniqueness).
    test('an inactive holder still blocks its externalId (S16A G7)', () async {
      final f = buildFixture();
      addTearDown(f.db.close);
      final a = await create(f.repo, 'test. bir', externalId: 'M-001');
      await f.repo.setEmployeeActive(
        employeeId: a.id,
        isActive: false,
        actor: actor,
      );

      final created = await f.repo.createEmployee(
        fullName: 'test. iki',
        externalId: 'M-001',
        actor: actor,
      );
      expect(created, failsWith(RosterFailureCode.duplicateExternalId));

      final b = await create(f.repo, 'test. iki', externalId: 'M-002');
      await f.repo.setEmployeeActive(
        employeeId: b.id,
        isActive: false,
        actor: actor,
      );
      final updated = await f.repo.updateEmployee(
        employeeId: b.id,
        fullName: 'test. iki',
        externalId: 'M-001',
        actor: actor,
      );
      expect(updated, failsWith(RosterFailureCode.duplicateExternalId));
    });

    test('unique index blocks a raw inactive + active externalId pair '
        '(S16A G7)', () async {
      final f = buildFixture();
      addTearDown(f.db.close);
      await f.db.customStatement(
        "INSERT INTO employees (id, full_name, name_key, external_id, "
        "is_active, created_at, updated_at) VALUES ('raw-0', 'test. "
        "bir', 'test. bir', 'M-001', 0, '2026-12-06T09:00:00.000Z', "
        "'2026-12-06T09:00:00.000Z');",
      );

      await expectLater(
        f.db.customStatement(
          "INSERT INTO employees (id, full_name, name_key, external_id, "
          "is_active, created_at, updated_at) VALUES ('raw-1', 'test. "
          "iki', 'test. iki', 'M-001', 1, '2026-12-06T09:00:00.000Z', "
          "'2026-12-06T09:00:00.000Z');",
        ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('unique index blocks a raw duplicate active externalId', () async {
      final f = buildFixture();
      addTearDown(f.db.close);
      await create(f.repo, 'test. bir', externalId: 'M-001');

      await expectLater(
        f.db.customStatement(
          "INSERT INTO employees (id, full_name, name_key, external_id, "
          "is_active, created_at, updated_at) VALUES ('raw-1', 'test. "
          "iki', 'test. iki', 'M-001', 1, '2026-12-06T09:00:00.000Z', "
          "'2026-12-06T09:00:00.000Z');",
        ),
        throwsA(isA<SqliteException>()),
      );
    });
  });
}
