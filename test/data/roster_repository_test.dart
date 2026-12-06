import 'package:finsoft_rating/application/ports/actor.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/application/ports/clock.dart';
import 'package:finsoft_rating/data/audit/audit_log_service.dart';
import 'package:finsoft_rating/data/db/app_database.dart';
import 'package:finsoft_rating/data/repositories/drift_roster_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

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

void main() {
  const actor = Actor(id: 'op-1', role: 'operator');

  ({AppDatabase db, AuditLogService audit, DriftRosterRepository repo})
  buildFixture() {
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
    return (db: db, audit: audit, repo: repo);
  }

  group('DriftRosterRepository employee lifecycle & audit', () {
    test(
      'create, list, update, deactivate, reactivate + valid audit chain',
      () async {
        final f = buildFixture();
        addTearDown(f.db.close);

        final created = await f.repo.createEmployee(
          fullName: '  Aysel   Məmmədova  ',
          externalId: ' FS-101 ',
          actor: actor,
        );
        expect(created, isA<Ok<Employee, AppFailure>>());
        final emp = (created as Ok<Employee, AppFailure>).value;
        expect(emp.fullName, 'Aysel Məmmədova');
        expect(emp.externalId, 'FS-101');
        expect(emp.isActive, isTrue);

        final updated = await f.repo.updateEmployee(
          employeeId: emp.id,
          fullName: 'Aysel Həsənova',
          externalId: null,
          actor: actor,
        );
        expect(updated, isA<Ok<Employee, AppFailure>>());
        final updatedEmp = (updated as Ok<Employee, AppFailure>).value;
        expect(updatedEmp.fullName, 'Aysel Həsənova');
        expect(updatedEmp.externalId, isNull);

        final deactivated = await f.repo.setEmployeeActive(
          employeeId: emp.id,
          isActive: false,
          actor: actor,
        );
        expect(
          (deactivated as Ok<Employee, AppFailure>).value.isActive,
          isFalse,
        );

        final activeOnly = await f.repo.listEmployees(includeInactive: false);
        expect((activeOnly as Ok<List<Employee>, AppFailure>).value, isEmpty);

        final all = await f.repo.listEmployees(includeInactive: true);
        expect((all as Ok<List<Employee>, AppFailure>).value.length, 1);

        final reactivated = await f.repo.setEmployeeActive(
          employeeId: emp.id,
          isActive: true,
          actor: actor,
        );
        expect(
          (reactivated as Ok<Employee, AppFailure>).value.isActive,
          isTrue,
        );

        final chain = await f.audit.verifyChain();
        expect(chain.isValid, isTrue);
        expect(chain.totalEntries, 4);

        final auditRows = await f.db.select(f.db.auditLog).get();
        expect(auditRows.map((r) => r.actionCode).toList(), [
          'employee_created',
          'employee_updated',
          'employee_deactivated',
          'employee_reactivated',
        ]);
        for (final row in auditRows) {
          expect(row.metadataJson, isNot(contains('Aysel')));
          expect(row.metadataJson, isNot(contains('Məmmədova')));
          expect(row.metadataJson, isNot(contains('Həsənova')));
        }
      },
    );
  });

  group('DriftRosterRepository validation & formula injection guard', () {
    test(
      'rejects formula prefixes without modifying DB or audit log',
      () async {
        final f = buildFixture();
        addTearDown(f.db.close);

        const hostileInputs = [
          '=SUM(A1)',
          '+cmd',
          '-10',
          '@evil',
          ' =SUM(A1)',
          '\u0000=CMD()',
        ];

        for (final input in hostileInputs) {
          final res = await f.repo.createEmployee(
            fullName: input,
            actor: actor,
          );
          expect(
            res,
            isA<Err<Employee, AppFailure>>(),
            reason: 'input: $input',
          );
          final err = (res as Err<Employee, AppFailure>).error as RosterFailure;
          expect(err.code, RosterFailureCode.formulaInjectionPrefix);
        }

        // Also check alias rejection
        final okEmp = await f.repo.createEmployee(
          fullName: 'Nigar Əliyeva',
          actor: actor,
        );
        final empId = (okEmp as Ok<Employee, AppFailure>).value.id;

        final badAlias = await f.repo.addAlias(
          employeeId: empId,
          aliasName: ' =1+1',
          actor: actor,
        );
        expect(badAlias, isA<Err<EmployeeAlias, AppFailure>>());
        expect(
          ((badAlias as Err<EmployeeAlias, AppFailure>).error as RosterFailure)
              .code,
          RosterFailureCode.formulaInjectionPrefix,
        );

        final chain = await f.audit.verifyChain();
        expect(chain.totalEntries, 1);
        expect(chain.isValid, isTrue);
      },
    );

    test('rejects empty and oversized names', () async {
      final f = buildFixture();
      addTearDown(f.db.close);

      final emptyRes = await f.repo.createEmployee(
        fullName: '   ',
        actor: actor,
      );
      expect(
        ((emptyRes as Err<Employee, AppFailure>).error as RosterFailure).code,
        RosterFailureCode.emptyName,
      );

      final longName = 'A' * (maxEmployeeNameLength + 1);
      final longRes = await f.repo.createEmployee(
        fullName: longName,
        actor: actor,
      );
      expect(
        ((longRes as Err<Employee, AppFailure>).error as RosterFailure).code,
        RosterFailureCode.nameTooLong,
      );
    });
  });

  group('DriftRosterRepository duplicate nameKey & aliases', () {
    test(
      'blocks duplicate active nameKey ("İlkin" vs "ILKIN") and allows reuse after deactivation',
      () async {
        final f = buildFixture();
        addTearDown(f.db.close);

        final first = await f.repo.createEmployee(
          fullName: 'İlkin',
          actor: actor,
        );
        final firstEmp = (first as Ok<Employee, AppFailure>).value;

        final dup = await f.repo.createEmployee(
          fullName: 'ILKIN',
          actor: actor,
        );
        expect(dup, isA<Err<Employee, AppFailure>>());
        expect(
          ((dup as Err<Employee, AppFailure>).error as RosterFailure).code,
          RosterFailureCode.duplicateActiveName,
        );

        // Deactivate first -> new employee with same nameKey succeeds.
        await f.repo.setEmployeeActive(
          employeeId: firstEmp.id,
          isActive: false,
          actor: actor,
        );
        final replacement = await f.repo.createEmployee(
          fullName: 'ILKIN',
          actor: actor,
        );
        expect(replacement, isA<Ok<Employee, AppFailure>>());

        // Reactivating the old one must fail while replacement is active.
        final reactivateOld = await f.repo.setEmployeeActive(
          employeeId: firstEmp.id,
          isActive: true,
          actor: actor,
        );
        expect(reactivateOld, isA<Err<Employee, AppFailure>>());
        expect(
          ((reactivateOld as Err<Employee, AppFailure>).error as RosterFailure)
              .code,
          RosterFailureCode.duplicateActiveName,
        );
      },
    );

    test(
      'alias CRUD, duplicate rejection, and loadRosterSnapshot round-trip into rating_core',
      () async {
        final f = buildFixture();
        addTearDown(f.db.close);

        final empRes = await f.repo.createEmployee(
          fullName: 'Aysel Məmmədova',
          actor: actor,
        );
        final emp = (empRes as Ok<Employee, AppFailure>).value;

        final aliasRes = await f.repo.addAlias(
          employeeId: emp.id,
          aliasName: 'Aysel M.',
          actor: actor,
        );
        expect(aliasRes, isA<Ok<EmployeeAlias, AppFailure>>());
        final alias = (aliasRes as Ok<EmployeeAlias, AppFailure>).value;

        // Duplicate aliasKey rejected.
        final dupAlias = await f.repo.addAlias(
          employeeId: emp.id,
          aliasName: 'aysel m.',
          actor: actor,
        );
        expect(dupAlias, isA<Err<EmployeeAlias, AppFailure>>());
        expect(
          ((dupAlias as Err<EmployeeAlias, AppFailure>).error as RosterFailure)
              .code,
          RosterFailureCode.duplicateAlias,
        );

        // Alias colliding with active employee nameKey rejected.
        final collideWithName = await f.repo.addAlias(
          employeeId: emp.id,
          aliasName: 'AYSEL MƏMMƏDOVA',
          actor: actor,
        );
        expect(collideWithName, isA<Err<EmployeeAlias, AppFailure>>());
        expect(
          ((collideWithName as Err<EmployeeAlias, AppFailure>).error
                  as RosterFailure)
              .code,
          RosterFailureCode.duplicateAlias,
        );

        // Round-trip into rating_core.buildRanking.
        final snapRes = await f.repo.loadRosterSnapshot();
        final snapshot = (snapRes as Ok<RosterSnapshot, AppFailure>).value;
        expect(snapshot.employees.length, 1);
        expect(snapshot.aliases.length, 1);

        final day = DayInput(
          rows: [
            RawSaleRow(
              rowIndex: 2,
              location: CellLocation(sheet: 'Sales', row: 2, column: 'A'),
              kind: RowKind.data,
              date: LocalDate(2026, 12, 6),
              employeeName: 'Aysel M.',
              amount: Money.fromMinorUnits(50000),
              status: 'Approved',
            ),
          ],
        );
        final ranking = buildRanking(day, snapshot, RatingSettings());
        expect(ranking.canExport, isTrue);
        expect(ranking.rankedRows.single.employeeId, emp.id);
        expect(ranking.rankedRows.single.total, Money.fromMinorUnits(50000));

        // Remove alias and verify list + audit chain.
        final removed = await f.repo.removeAlias(
          aliasId: alias.id,
          actor: actor,
        );
        expect(removed, isA<Ok<void, AppFailure>>());
        final aliasesAfter = await f.repo.listAliases(employeeId: emp.id);
        expect(
          (aliasesAfter as Ok<List<EmployeeAlias>, AppFailure>).value,
          isEmpty,
        );

        final chain = await f.audit.verifyChain();
        expect(chain.isValid, isTrue);
        expect(chain.totalEntries, 3);
      },
    );
  });
}
