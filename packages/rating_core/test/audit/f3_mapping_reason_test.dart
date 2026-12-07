import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

/// S14A F3 (D-021) as changed by A-018: an unmatched name can never be
/// mapped to an employee, with or without a reason.
void main() {
  final runDate = LocalDate(2026, 12, 1);
  const issueId = 'unresolvedEmployee:row:3';

  final roster = RosterSnapshot(
    employees: <Employee>[
      Employee(id: 'e1', fullName: 'Elvin Məmmədov', isActive: true),
      Employee(id: 'e2', fullName: 'Aysel Məmmədova', isActive: true),
    ],
  );

  final day = DayInput(
    selectedDate: runDate,
    rows: <RawSaleRow>[
      RawSaleRow(
        rowIndex: 2,
        location: CellLocation(sheet: 'Satışlar', row: 2),
        kind: RowKind.data,
        date: runDate,
        employeeName: 'Elvin Məmmədov',
        status: 'approved',
        amount: Money.fromMinorUnits(5000),
      ),
      RawSaleRow(
        rowIndex: 3,
        location: CellLocation(sheet: 'Satışlar', row: 3),
        kind: RowKind.data,
        date: runDate,
        employeeName: 'Aysel M.',
        status: 'approved',
        amount: Money.fromMinorUnits(3000),
      ),
    ],
  );

  RatingSettings mapping(String reason) => RatingSettings(
    resolutions: <String, IssueResolution>{
      issueId: IssueResolution(
        issueId: issueId,
        confirmed: true,
        mappedEmployeeId: 'e2',
        reason: reason,
      ),
    },
  );

  for (final reason in <String>['', '   ', '\t\n']) {
    test('mapping with empty/whitespace reason "${reason.codeUnits}" keeps '
        'the row unresolved and blocking', () {
      final result = buildRanking(day, roster, mapping(reason));
      final issue = result.issues.singleWhere((i) => i.id == issueId);
      expect(issue.code, ValidationIssueCode.unresolvedEmployee);
      expect(issue.severity, IssueSeverity.blocking);
      expect(issue.isResolved, isFalse);
      expect(result.canExport, isFalse);

      final validated = validateDay(day, roster, mapping(reason));
      expect(validated.rowAccounting.rejectedCount, 1);
      expect(validated.rowAccounting.approvedCount, 1);
      expect(validated.rowAccounting.isBalanced, isTrue);
    });
  }

  test('A-018: even a reasoned mapping to a real employee is ignored; the '
      'unmatched name stays blocking and nothing is ranked from it', () {
    final result = buildRanking(day, roster, mapping('Qısa ad yoxlanıldı'));

    expect(result.canExport, isFalse);
    final issue = result.issues.singleWhere((i) => i.id == issueId);
    expect(issue.code, ValidationIssueCode.unresolvedEmployee);
    expect(issue.isResolved, isFalse);
    expect(issue.severity, IssueSeverity.blocking);
    expect(issue.params.containsKey('mappedEmployeeId'), isFalse);
    expect(result.rankedRows, isEmpty);

    final validated = validateDay(day, roster, mapping('Qısa ad yoxlanıldı'));
    expect(validated.rowAccounting.approvedCount, 1);
    expect(validated.rowAccounting.rejectedCount, 1);
  });

  test('a valid mapping to an unknown employee ID stays blocking', () {
    final result = buildRanking(
      day,
      roster,
      RatingSettings(
        resolutions: <String, IssueResolution>{
          issueId: IssueResolution(
            issueId: issueId,
            confirmed: true,
            mappedEmployeeId: 'missing',
            reason: 'Səbəb',
          ),
        },
      ),
    );
    final issue = result.issues.singleWhere((i) => i.id == issueId);
    expect(issue.severity, IssueSeverity.blocking);
    expect(issue.isResolved, isFalse);
    expect(result.canExport, isFalse);
  });
}
