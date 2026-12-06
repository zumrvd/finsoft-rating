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

// S14B B5: no roster write may create a name/alias/external-ID collision that
// would later block matching or reactivation. All names are mock data.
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

  Future<int> auditCount(AppDatabase db) async =>
      (await db.select(db.auditLog).get()).length;

  group('name key vs alias key of another employee', () {
    test('createEmployee rejects a name equal to an existing alias', () async {
      final f = buildFixture();
      addTearDown(f.db.close);
      final owner = await create(f.repo, 'Test İşçi Bir');
      await f.repo.addAlias(
        employeeId: owner.id,
        aliasName: 'Ləqəb Nümunə',
        actor: actor,
      );
      final before = await auditCount(f.db);

      final result = await f.repo.createEmployee(
        fullName: '  ləqəb   nümunə ',
        actor: actor,
      );

      expect(result, failsWith(RosterFailureCode.nameCollidesWithAlias));
      expect(await auditCount(f.db), before);
    });

    test('createEmployee rejects alias of an inactive employee too', () async {
      final f = buildFixture();
      addTearDown(f.db.close);
      final owner = await create(f.repo, 'Test İşçi Bir');
      await f.repo.addAlias(
        employeeId: owner.id,
        aliasName: 'Ləqəb Nümunə',
        actor: actor,
      );
      await f.repo.setEmployeeActive(
        employeeId: owner.id,
        isActive: false,
        actor: actor,
      );

      final result = await f.repo.createEmployee(
        fullName: 'Ləqəb Nümunə',
        actor: actor,
      );

      expect(result, failsWith(RosterFailureCode.nameCollidesWithAlias));
    });

    test(
      'updateEmployee rejects renaming onto another employee alias',
      () async {
        final f = buildFixture();
        addTearDown(f.db.close);
        final owner = await create(f.repo, 'Test İşçi Bir');
        final other = await create(f.repo, 'Test İşçi İki');
        await f.repo.addAlias(
          employeeId: owner.id,
          aliasName: 'Ləqəb Nümunə',
          actor: actor,
        );

        final result = await f.repo.updateEmployee(
          employeeId: other.id,
          fullName: 'LƏQƏB NÜMUNƏ',
          actor: actor,
        );

        expect(result, failsWith(RosterFailureCode.nameCollidesWithAlias));
      },
    );

    test('updateEmployee rejects it even for an inactive employee', () async {
      final f = buildFixture();
      addTearDown(f.db.close);
      final owner = await create(f.repo, 'Test İşçi Bir');
      final other = await create(f.repo, 'Test İşçi İki');
      await f.repo.setEmployeeActive(
        employeeId: other.id,
        isActive: false,
        actor: actor,
      );
      await f.repo.addAlias(
        employeeId: owner.id,
        aliasName: 'Ləqəb Nümunə',
        actor: actor,
      );

      final result = await f.repo.updateEmployee(
        employeeId: other.id,
        fullName: 'Ləqəb Nümunə',
        actor: actor,
      );

      expect(result, failsWith(RosterFailureCode.nameCollidesWithAlias));
    });

    test('updateEmployee may keep a name equal to its own alias', () async {
      final f = buildFixture();
      addTearDown(f.db.close);
      final owner = await create(f.repo, 'Test İşçi Bir');
      await f.repo.addAlias(
        employeeId: owner.id,
        aliasName: 'Ləqəb Nümunə',
        actor: actor,
      );

      final result = await f.repo.updateEmployee(
        employeeId: owner.id,
        fullName: 'Ləqəb Nümunə',
        actor: actor,
      );

      expect(result, isA<Ok<Employee, AppFailure>>());
    });

    test(
      'setEmployeeActive(true) rejects a name that became an alias',
      () async {
        final f = buildFixture();
        addTearDown(f.db.close);
        final sleeper = await create(f.repo, 'Ləqəb Nümunə');
        await f.repo.setEmployeeActive(
          employeeId: sleeper.id,
          isActive: false,
          actor: actor,
        );
        final owner = await create(f.repo, 'Test İşçi Bir');
        // Allowed: the colliding name belongs to an inactive employee only.
        final alias = await f.repo.addAlias(
          employeeId: owner.id,
          aliasName: 'Ləqəb Nümunə',
          actor: actor,
        );
        expect(alias, isA<Ok<EmployeeAlias, AppFailure>>());

        final result = await f.repo.setEmployeeActive(
          employeeId: sleeper.id,
          isActive: true,
          actor: actor,
        );

        expect(result, failsWith(RosterFailureCode.nameCollidesWithAlias));
        final row = await (f.db.select(
          f.db.employees,
        )..where((t) => t.id.equals(sleeper.id))).getSingle();
        expect(row.isActive, 0);
      },
    );
  });

  group('addAlias completeness', () {
    test(
      'rejects alias equal to an active employee name (any employee)',
      () async {
        final f = buildFixture();
        addTearDown(f.db.close);
        final a = await create(f.repo, 'Test İşçi Bir');
        await create(f.repo, 'Test İşçi İki');

        final result = await f.repo.addAlias(
          employeeId: a.id,
          aliasName: 'test işçi iki',
          actor: actor,
        );

        expect(result, failsWith(RosterFailureCode.duplicateAlias));
      },
    );

    test('rejects alias equal to the owner own active name', () async {
      final f = buildFixture();
      addTearDown(f.db.close);
      final a = await create(f.repo, 'Test İşçi Bir');

      final result = await f.repo.addAlias(
        employeeId: a.id,
        aliasName: 'TEST IŞÇI BIR',
        actor: actor,
      );

      expect(result, failsWith(RosterFailureCode.duplicateAlias));
    });

    test('rejects alias equal to an existing alias of any employee', () async {
      final f = buildFixture();
      addTearDown(f.db.close);
      final a = await create(f.repo, 'Test İşçi Bir');
      final b = await create(f.repo, 'Test İşçi İki');
      await f.repo.addAlias(
        employeeId: a.id,
        aliasName: 'Ləqəb Nümunə',
        actor: actor,
      );

      final result = await f.repo.addAlias(
        employeeId: b.id,
        aliasName: 'ləqəb nümunə',
        actor: actor,
      );

      expect(result, failsWith(RosterFailureCode.duplicateAlias));
    });
  });

  group('externalId hygiene', () {
    test('is trimmed and blank becomes null', () async {
      final f = buildFixture();
      addTearDown(f.db.close);
      final a = await create(f.repo, 'Test İşçi Bir', externalId: '  M-001 ');
      final b = await create(f.repo, 'Test İşçi İki', externalId: '   ');

      expect(a.externalId, 'M-001');
      expect(b.externalId, isNull);
    });

    for (final prefix in ['=', '+', '-', '@']) {
      test('createEmployee rejects formula prefix "$prefix"', () async {
        final f = buildFixture();
        addTearDown(f.db.close);

        final result = await f.repo.createEmployee(
          fullName: 'Test İşçi Bir',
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
      final a = await create(f.repo, 'Test İşçi Bir');

      final result = await f.repo.updateEmployee(
        employeeId: a.id,
        fullName: 'Test İşçi Bir',
        externalId: '=HYPERLINK("x")',
        actor: actor,
      );

      expect(result, failsWith(RosterFailureCode.formulaInjectionPrefix));
    });

    test('createEmployee rejects duplicate active externalId', () async {
      final f = buildFixture();
      addTearDown(f.db.close);
      await create(f.repo, 'Test İşçi Bir', externalId: 'M-001');

      final result = await f.repo.createEmployee(
        fullName: 'Test İşçi İki',
        externalId: ' M-001 ',
        actor: actor,
      );

      expect(result, failsWith(RosterFailureCode.duplicateExternalId));
    });

    test('updateEmployee rejects duplicate active externalId', () async {
      final f = buildFixture();
      addTearDown(f.db.close);
      await create(f.repo, 'Test İşçi Bir', externalId: 'M-001');
      final b = await create(f.repo, 'Test İşçi İki', externalId: 'M-002');

      final result = await f.repo.updateEmployee(
        employeeId: b.id,
        fullName: 'Test İşçi İki',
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
      final a = await create(f.repo, 'Test İşçi Bir', externalId: 'M-001');
      await f.repo.setEmployeeActive(
        employeeId: a.id,
        isActive: false,
        actor: actor,
      );

      final created = await f.repo.createEmployee(
        fullName: 'Test İşçi İki',
        externalId: 'M-001',
        actor: actor,
      );
      expect(created, failsWith(RosterFailureCode.duplicateExternalId));

      final b = await create(f.repo, 'Test İşçi İki', externalId: 'M-002');
      await f.repo.setEmployeeActive(
        employeeId: b.id,
        isActive: false,
        actor: actor,
      );
      final updated = await f.repo.updateEmployee(
        employeeId: b.id,
        fullName: 'Test İşçi İki',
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
        "is_active, created_at, updated_at) VALUES ('raw-0', 'Test İşçi "
        "Bir', 'test işçi bir', 'M-001', 0, '2026-12-06T09:00:00.000Z', "
        "'2026-12-06T09:00:00.000Z');",
      );

      await expectLater(
        f.db.customStatement(
          "INSERT INTO employees (id, full_name, name_key, external_id, "
          "is_active, created_at, updated_at) VALUES ('raw-1', 'Test İşçi "
          "İki', 'test işçi iki', 'M-001', 1, '2026-12-06T09:00:00.000Z', "
          "'2026-12-06T09:00:00.000Z');",
        ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('unique index blocks a raw duplicate active externalId', () async {
      final f = buildFixture();
      addTearDown(f.db.close);
      await create(f.repo, 'Test İşçi Bir', externalId: 'M-001');

      await expectLater(
        f.db.customStatement(
          "INSERT INTO employees (id, full_name, name_key, external_id, "
          "is_active, created_at, updated_at) VALUES ('raw-1', 'Test İşçi "
          "İki', 'test işçi iki', 'M-001', 1, '2026-12-06T09:00:00.000Z', "
          "'2026-12-06T09:00:00.000Z');",
        ),
        throwsA(isA<SqliteException>()),
      );
    });
  });
}
