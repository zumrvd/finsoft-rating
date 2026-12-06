import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

/// S14A F3: a manual employee mapping needs a non-empty reason and leaves an
/// auditable, resolved trace in the result (D-021).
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

  test('a valid mapping stays in the result as a resolved, auditable issue', () {
    final result = buildRanking(day, roster, mapping('Qısa ad yoxlanıldı'));

    expect(result.canExport, isTrue);
    final trace = result.issues.singleWhere((i) => i.id == issueId);
    expect(trace.code, ValidationIssueCode.unresolvedEmployee);
    expect(trace.isResolved, isTrue);
    expect(trace.severity, isNot(IssueSeverity.blocking));
    expect(trace.rowIndex, 3);
    expect(trace.params['mappedEmployeeId'], 'e2');
    expect(trace.params['resolution'], 'mapped');
    // The reason itself stays with the caller's resolution, keyed by issue ID.
    expect(
      mapping('Qısa ad yoxlanıldı').resolutions[trace.id]!.reason,
      'Qısa ad yoxlanıldı',
    );

    final aysel = result.rankedRows.singleWhere((r) => r.employeeId == 'e2');
    expect(aysel.total, Money.fromMinorUnits(3000));
    expect(result.reconciliation!.rowAccounting.approvedCount, 2);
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
