import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

/// S14A F4: a row-level ambiguous match is resolvable like an unresolved
/// name, and roster-level ambiguity also covers name/alias collisions.
void main() {
  final runDate = LocalDate(2026, 12, 1);

  RawSaleRow row(int rowIndex, {String? name, String? externalId}) =>
      RawSaleRow(
        rowIndex: rowIndex,
        location: CellLocation(sheet: 'Satışlar', row: rowIndex),
        kind: RowKind.data,
        date: runDate,
        employeeName: name,
        employeeExternalId: externalId,
        status: 'approved',
        amount: Money.fromMinorUnits(4000),
      );

  // Two active employees share an external ID; no roster-level name issue.
  final dupExtRoster = RosterSnapshot(
    employees: <Employee>[
      Employee(
        id: 'e1',
        fullName: 'Elvin Məmmədov',
        externalId: 'DUP',
        isActive: true,
      ),
      Employee(
        id: 'e2',
        fullName: 'Kamran Vəliyev',
        externalId: 'DUP',
        isActive: true,
      ),
      Employee(id: 'e3', fullName: 'Leyla Abbasova', isActive: true),
    ],
  );
  final dupExtDay = DayInput(
    selectedDate: runDate,
    rows: <RawSaleRow>[row(2, externalId: 'DUP')],
  );
  const ambiguousId = 'ambiguousEmployeeMatch:row:2';

  RatingSettings resolve({
    String? mappedEmployeeId,
    String reason = 'Satış kodu yoxlanıldı',
    bool excludeRow = false,
  }) => RatingSettings(
    resolutions: <String, IssueResolution>{
      ambiguousId: IssueResolution(
        issueId: ambiguousId,
        confirmed: true,
        reason: reason,
        mappedEmployeeId: mappedEmployeeId,
        excludeRow: excludeRow,
      ),
    },
  );

  group('row-level ambiguousEmployeeMatch', () {
    test('stays BLOCKING without a resolution and lists candidate IDs', () {
      final result = buildRanking(dupExtDay, dupExtRoster, RatingSettings());
      final issue = result.issues.singleWhere((i) => i.id == ambiguousId);
      expect(issue.severity, IssueSeverity.blocking);
      expect(issue.params['candidateEmployeeIds'], 'e1,e2');
      expect(result.canExport, isFalse);
    });

    test(
      'mapping to a candidate with a reason clears it and leaves a trace',
      () {
        final result = buildRanking(
          dupExtDay,
          dupExtRoster,
          resolve(mappedEmployeeId: 'e2'),
        );
        expect(result.canExport, isTrue);
        final trace = result.issues.singleWhere((i) => i.id == ambiguousId);
        expect(trace.code, ValidationIssueCode.ambiguousEmployeeMatch);
        expect(trace.isResolved, isTrue);
        expect(trace.severity, isNot(IssueSeverity.blocking));
        expect(trace.params['mappedEmployeeId'], 'e2');
        expect(trace.params['candidateEmployeeIds'], 'e1,e2');
        expect(
          result.rankedRows.singleWhere((r) => r.employeeId == 'e2').total,
          Money.fromMinorUnits(4000),
        );
      },
    );

    test('mapping with an empty reason stays blocking', () {
      final result = buildRanking(
        dupExtDay,
        dupExtRoster,
        resolve(mappedEmployeeId: 'e2', reason: '  '),
      );
      expect(
        result.issues.singleWhere((i) => i.id == ambiguousId).severity,
        IssueSeverity.blocking,
      );
      expect(result.canExport, isFalse);
    });

    test('mapping to a non-candidate employee stays blocking', () {
      final result = buildRanking(
        dupExtDay,
        dupExtRoster,
        resolve(mappedEmployeeId: 'e3'),
      );
      expect(
        result.issues.singleWhere((i) => i.id == ambiguousId).isResolved,
        isFalse,
      );
      expect(result.canExport, isFalse);
    });

    test('excluding the row with a reason clears it as a user exclusion', () {
      final result = buildRanking(
        dupExtDay,
        dupExtRoster,
        resolve(excludeRow: true),
      );
      expect(result.canExport, isTrue);
      expect(result.issues.any((i) => i.id == ambiguousId), isFalse);
      final excluded = result.issues.singleWhere(
        (i) => i.id == 'userExcludedRow:row:2',
      );
      expect(excluded.params['sourceIssueId'], ambiguousId);
      final accounting = result.reconciliation!.rowAccounting;
      expect(accounting.userExcludedCount, 1);
      expect(accounting.isBalanced, isTrue);
      expect(
        result.reconciliation!.moneyAccounting.userExcludedSum,
        Money.fromMinorUnits(4000),
      );
    });

    test('inactive name collision is resolvable by mapping to a candidate', () {
      final roster = RosterSnapshot(
        employees: <Employee>[
          Employee(id: 'e1', fullName: 'Elvin Məmmədov', isActive: true),
          Employee(id: 'e5', fullName: 'Fərid Əliyev', isActive: false),
          Employee(id: 'e6', fullName: 'FƏRİD ƏLİYEV', isActive: false),
        ],
      );
      final day = DayInput(
        selectedDate: runDate,
        rows: <RawSaleRow>[row(2, name: 'Fərid Əliyev')],
      );
      final blocked = validateDay(day, roster, RatingSettings());
      expect(
        blocked.issues.singleWhere((i) => i.id == ambiguousId).params,
        containsPair('candidateEmployeeIds', 'e5,e6'),
      );

      final mapped = validateDay(day, roster, resolve(mappedEmployeeId: 'e6'));
      expect(mapped.hasBlockingIssues, isFalse);
      expect(mapped.approvedSales.single.employeeId, 'e6');
    });
  });

  group('roster-level ambiguity', () {
    test('detects a name key colliding with another employee alias key', () {
      final roster = RosterSnapshot(
        employees: <Employee>[
          Employee(id: 'e3', fullName: 'Nigar Həsənova', isActive: true),
          Employee(id: 'e4', fullName: 'Leyla Abbasova', isActive: true),
        ],
        aliases: <EmployeeAlias>[
          EmployeeAlias(
            id: 'a1',
            employeeId: 'e4',
            aliasName: 'NIGAR HƏSƏNOVA',
          ),
        ],
      );
      final validated = validateDay(
        DayInput(selectedDate: runDate),
        roster,
        RatingSettings(),
      );
      final issue = validated.issues.singleWhere(
        (i) => i.id == 'ambiguousEmployeeMatch:roster:nigar həsənova',
      );
      expect(issue.severity, IssueSeverity.blocking);
      expect(issue.params['candidateEmployeeIds'], 'e3,e4');
      expect(issue.params['matchCount'], '2');
    });

    test('detects an alias key shared by two employees', () {
      final roster = RosterSnapshot(
        employees: <Employee>[
          Employee(id: 'e3', fullName: 'Rəşad Əliyev', isActive: true),
          Employee(id: 'e4', fullName: 'Kamran Vəliyev', isActive: true),
        ],
        aliases: <EmployeeAlias>[
          EmployeeAlias(id: 'a1', employeeId: 'e3', aliasName: 'R. K.'),
          EmployeeAlias(id: 'a2', employeeId: 'e4', aliasName: 'r. k.'),
        ],
      );
      final validated = validateDay(
        DayInput(selectedDate: runDate),
        roster,
        RatingSettings(),
      );
      final issue = validated.issues.singleWhere(
        (i) => i.id == 'ambiguousEmployeeMatch:roster:r. k.',
      );
      expect(issue.params['candidateEmployeeIds'], 'e3,e4');
    });

    test('an alias equal to the employee own name is not ambiguous', () {
      final roster = RosterSnapshot(
        employees: <Employee>[
          Employee(id: 'e3', fullName: 'Rəşad Əliyev', isActive: true),
        ],
        aliases: <EmployeeAlias>[
          EmployeeAlias(id: 'a1', employeeId: 'e3', aliasName: 'RƏŞAD ƏLİYEV'),
        ],
      );
      final validated = validateDay(
        DayInput(selectedDate: runDate),
        roster,
        RatingSettings(),
      );
      expect(
        validated.issues.any(
          (i) => i.code == ValidationIssueCode.ambiguousEmployeeMatch,
        ),
        isFalse,
      );
    });
  });
}
