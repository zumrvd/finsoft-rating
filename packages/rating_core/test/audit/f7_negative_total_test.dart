import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

/// S14A F7: an employee whose final total is below zero blocks export
/// (A-010), so zero-sale employees always share the last rank.
void main() {
  final runDate = LocalDate(2026, 12, 1);

  RawSaleRow row(int rowIndex, String name, int minor) => RawSaleRow(
    rowIndex: rowIndex,
    location: CellLocation(sheet: 'Satışlar', row: rowIndex),
    kind: RowKind.data,
    date: runDate,
    employeeName: name,
    status: 'approved',
    amount: Money.fromMinorUnits(minor),
  );

  final roster = RosterSnapshot(
    employees: <Employee>[
      Employee(id: 'e1', fullName: 'Elvin Məmmədov', isActive: true),
      Employee(id: 'e2', fullName: 'Leyla Abbasova', isActive: true),
    ],
  );

  final day = DayInput(
    selectedDate: runDate,
    rows: <RawSaleRow>[
      row(2, 'Elvin Məmmədov', 10000),
      row(3, 'Elvin Məmmədov', -30000),
      row(4, 'Leyla Abbasova', 5000),
    ],
  );

  RatingSettings settings({required bool exclude}) => RatingSettings(
    resolutions: <String, IssueResolution>{
      'negativeAmount:row:3': IssueResolution(
        issueId: 'negativeAmount:row:3',
        confirmed: true,
        reason: 'Qaytarma təsdiqləndi',
        excludeRow: exclude,
      ),
    },
  );

  test('a confirmed negative row larger than the positives blocks', () {
    final result = buildRanking(day, roster, settings(exclude: false));
    final issue = result.issues.singleWhere(
      (i) => i.code == ValidationIssueCode.negativeEmployeeTotal,
    );
    expect(issue.id, 'negativeEmployeeTotal:e1');
    expect(issue.severity, IssueSeverity.blocking);
    expect(issue.params, <String, String>{'employeeId': 'e1'});
    expect(result.canExport, isFalse);
    expect(result.rankedRows, isEmpty);
  });

  test('excluding the negative row with a reason clears the block', () {
    final result = buildRanking(day, roster, settings(exclude: true));
    expect(
      result.issues.any(
        (i) => i.code == ValidationIssueCode.negativeEmployeeTotal,
      ),
      isFalse,
    );
    expect(result.canExport, isTrue);
    expect(result.rankedRows.first.employeeId, 'e1');
    expect(result.rankedRows.first.total, Money.fromMinorUnits(10000));
  });

  test('a net total of exactly zero is allowed', () {
    final result = buildRanking(
      DayInput(
        selectedDate: runDate,
        rows: <RawSaleRow>[
          row(2, 'Elvin Məmmədov', 30000),
          row(3, 'Elvin Məmmədov', -30000),
        ],
      ),
      roster,
      settings(exclude: false),
    );
    expect(result.canExport, isTrue);
  });
}
