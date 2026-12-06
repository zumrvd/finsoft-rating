import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

/// S14A F5: a selected date with no rows, or with no approved rows, never
/// exports silently.
void main() {
  final runDate = LocalDate(2026, 12, 1);
  final otherDate = LocalDate(2026, 11, 30);

  RawSaleRow row(int rowIndex, LocalDate date, {String status = 'approved'}) =>
      RawSaleRow(
        rowIndex: rowIndex,
        location: CellLocation(sheet: 'Satışlar', row: rowIndex),
        kind: RowKind.data,
        date: date,
        employeeName: 'Elvin Məmmədov',
        status: status,
        amount: Money.fromMinorUnits(2500),
      );

  final roster = RosterSnapshot(
    employees: <Employee>[
      Employee(id: 'e1', fullName: 'Elvin Məmmədov', isActive: true),
    ],
  );

  test('zero rows on the selected date is BLOCKING noRowsForSelectedDate', () {
    final day = DayInput(
      selectedDate: runDate,
      rows: <RawSaleRow>[row(2, otherDate), row(3, otherDate)],
    );
    final validated = validateDay(day, roster, RatingSettings());
    final issue = validated.issues.singleWhere(
      (i) => i.code == ValidationIssueCode.noRowsForSelectedDate,
    );
    expect(issue.id, 'noRowsForSelectedDate:global');
    expect(issue.severity, IssueSeverity.blocking);
    expect(issue.params, <String, String>{
      'selectedDate': '2026-12-01',
      'otherDateCount': '2',
    });
    expect(validated.rowAccounting.isBalanced, isTrue);
    expect(validated.rowAccounting.excludedDateCount, 2);

    final result = buildRanking(day, roster, RatingSettings());
    expect(result.canExport, isFalse);
    expect(result.rankedRows, isEmpty);
  });

  test(
    'rows on the date but none approved needs a confirmation with reason',
    () {
      final day = DayInput(
        selectedDate: runDate,
        rows: <RawSaleRow>[
          row(2, runDate, status: 'cancelled'),
          row(3, otherDate),
        ],
      );
      RatingSettings settings(String reason) => RatingSettings(
        excludedStatuses: const <String>{'cancelled'},
        resolutions: <String, IssueResolution>{
          if (reason != '-')
            'noApprovedRows:global': IssueResolution(
              issueId: 'noApprovedRows:global',
              confirmed: true,
              reason: reason,
            ),
        },
      );

      final unconfirmed = buildRanking(day, roster, settings('-'));
      final issue = unconfirmed.issues.singleWhere(
        (i) => i.code == ValidationIssueCode.noApprovedRows,
      );
      expect(issue.id, 'noApprovedRows:global');
      expect(issue.severity, IssueSeverity.needsConfirmation);
      expect(issue.isResolved, isFalse);
      expect(issue.params, <String, String>{
        'selectedDate': '2026-12-01',
        'dateRowCount': '1',
      });
      expect(unconfirmed.canExport, isFalse);
      expect(
        unconfirmed.issues.any(
          (i) => i.code == ValidationIssueCode.noRowsForSelectedDate,
        ),
        isFalse,
      );

      expect(buildRanking(day, roster, settings('  ')).canExport, isFalse);

      final confirmed = buildRanking(
        day,
        roster,
        settings('Bu gün satış olmayıb'),
      );
      expect(confirmed.canExport, isTrue);
      expect(confirmed.rankedRows.single.total, Money.zero);
    },
  );

  test('normal all-rows-on-date path raises neither issue', () {
    final result = buildRanking(
      DayInput(selectedDate: runDate, rows: <RawSaleRow>[row(2, runDate)]),
      roster,
      RatingSettings(),
    );
    expect(result.canExport, isTrue);
    expect(
      result.issues.where(
        (i) =>
            i.code == ValidationIssueCode.noRowsForSelectedDate ||
            i.code == ValidationIssueCode.noApprovedRows,
      ),
      isEmpty,
    );
  });
}
