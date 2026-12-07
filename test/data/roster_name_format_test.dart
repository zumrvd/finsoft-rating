import 'package:finsoft_rating/application/ports/actor.dart';
import 'package:finsoft_rating/application/ports/app_failure.dart';
import 'package:finsoft_rating/application/ports/clock.dart';
import 'package:finsoft_rating/data/audit/audit_log_service.dart';
import 'package:finsoft_rating/data/db/app_database.dart';
import 'package:finsoft_rating/data/repositories/drift_roster_repository.dart';
import 'package:finsoft_rating/data/seed/mock_roster_seed.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

final class _Clock implements Clock {
  @override
  DateTime nowUtc() => DateTime.utc(2026, 12, 7, 9);
}

/// S22B: roster names are `ad. soyad` in lower-case English letters (A-020),
/// and there is no alias table (A-018).
void main() {
  const actor = Actor(id: 'op-1', role: 'operator');
  late AppDatabase db;
  late AuditLogService audit;
  late DriftRosterRepository repo;

  setUp(() {
    var seq = 0;
    db = AppDatabase.inMemory(nowUtc: _Clock().nowUtc);
    audit = AuditLogService(
      db,
      nowUtc: _Clock().nowUtc,
      nextId: () => 'e${++seq}',
    );
    repo = DriftRosterRepository(
      db,
      audit,
      _Clock(),
      nextId: () => 'id${++seq}',
    );
  });
  tearDown(() => db.close());

  RosterFailureCode? codeOf(Result<Employee, AppFailure> r) => switch (r) {
    Err(:final RosterFailure error) => error.code,
    _ => null,
  };

  for (final name in <String>[
    'Nigar Əliyeva',
    'nigar aliyeva',
    'Nigar. Aliyeva',
    'nigar. əliyeva',
    'nigar.aliyeva',
    'nigar. aliyeva-huseynova',
  ]) {
    test('createEmployee refuses "$name" with invalidNameFormat and writes '
        'nothing', () async {
      final res = await repo.createEmployee(fullName: name, actor: actor);
      expect(codeOf(res), RosterFailureCode.invalidNameFormat);
      expect(await db.select(db.employees).get(), isEmpty);
      expect((await audit.verifyChain()).totalEntries, 0);
    });
  }

  test('outer and double spaces are cleaned first, then the name is '
      'accepted exactly as written', () async {
    final res = await repo.createEmployee(
      fullName: '  nigar.   aliyeva ',
      actor: actor,
    );
    expect((res as Ok<Employee, AppFailure>).value.fullName, 'nigar. aliyeva');
  });

  test('a formula prefix keeps its own, more specific code', () async {
    final res = await repo.createEmployee(
      fullName: '=nigar. aliyeva',
      actor: actor,
    );
    expect(codeOf(res), RosterFailureCode.formulaInjectionPrefix);
  });

  test('updateEmployee refuses a name in the wrong format', () async {
    final created = await repo.createEmployee(
      fullName: 'nigar. aliyeva',
      actor: actor,
    );
    final id = (created as Ok<Employee, AppFailure>).value.id;
    final res = await repo.updateEmployee(
      employeeId: id,
      fullName: 'Nigar Əliyeva',
      actor: actor,
    );
    expect(codeOf(res), RosterFailureCode.invalidNameFormat);
    final row = await db.select(db.employees).getSingle();
    expect(row.fullName, 'nigar. aliyeva');
  });

  test('the database has no employee_aliases table', () async {
    final rows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE name = 'employee_aliases';",
        )
        .get();
    expect(rows, isEmpty);
  });

  test('the debug mock roster is the 12 design-guide names, all valid', () {
    expect(mockRosterNames, const <String>[
      'aysel. mammadova',
      'chinare. babayeva',
      'elchin. huseynov',
      'gunel. gasimova',
      'ilkin. rzayev',
      'leyla. isgenderova',
      'nigar. aliyeva',
      'orkhan. hasanov',
      'ramin. ahmadov',
      'shafa. nabiyeva',
      'tural. guliyev',
      'ulvi. jafarov',
    ]);
    expect(mockRosterNames.every(isValidRosterName), isTrue);
  });
}
