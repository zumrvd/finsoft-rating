import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

/// S14A F8: the file total row is compared against a configurable scope
/// (A-009); the default keeps the current behaviour.
void main() {
  final runDate = LocalDate(2026, 12, 1);
  final otherDate = LocalDate(2026, 11, 30);

  RawSaleRow row(
    int rowIndex,
    int? minor, {
    String status = 'approved',
    LocalDate? date,
  }) => RawSaleRow(
    rowIndex: rowIndex,
    location: CellLocation(sheet: 'Satışlar', row: rowIndex),
    kind: RowKind.data,
    date: date ?? runDate,
    employeeName: 'Elvin Məmmədov',
    status: status,
    amount: minor == null ? null : Money.fromMinorUnits(minor),
    parseFailureCode: minor == null ? MoneyParseFailureCode.emptyInput : null,
  );

  RawSaleRow totalRow(int rowIndex, int minor) => RawSaleRow(
    rowIndex: rowIndex,
    location: CellLocation(sheet: 'Satışlar', row: rowIndex),
    kind: RowKind.totalOrSubtotal,
    amount: Money.fromMinorUnits(minor),
  );

  final roster = RosterSnapshot(
    employees: <Employee>[
      Employee(id: 'e1', fullName: 'Elvin Məmmədov', isActive: true),
    ],
  );

  // approved 10000 + cancelled 2000 + other date 3000 = 15000 all detail.
  List<RawSaleRow> rows(int fileTotal) => <RawSaleRow>[
    row(2, 10000),
    row(3, 2000, status: 'cancelled'),
    row(4, 3000, date: otherDate),
    RawSaleRow(
      rowIndex: 5,
      location: CellLocation(sheet: 'Satışlar', row: 5),
      kind: RowKind.blank,
    ),
    totalRow(6, fileTotal),
  ];

  RankingResult run(int fileTotal, FileTotalScope? scope) => buildRanking(
    DayInput(selectedDate: runDate, rows: rows(fileTotal)),
    roster,
    scope == null
        ? RatingSettings(excludedStatuses: const <String>{'cancelled'})
        : RatingSettings(
            excludedStatuses: const <String>{'cancelled'},
            fileTotalScope: scope,
          ),
  );

  test('default scope is approvedPlusUserExcluded', () {
    expect(
      RatingSettings().fileTotalScope,
      FileTotalScope.approvedPlusUserExcluded,
    );
    expect(run(10000, null).canExport, isTrue);
    final mismatch = run(15000, null);
    expect(mismatch.canExport, isFalse);
    expect(mismatch.reconciliation!.fileTotalMatched, isFalse);
  });

  test('allDetailRows compares against every data row amount', () {
    final match = run(15000, FileTotalScope.allDetailRows);
    expect(match.canExport, isTrue);
    expect(match.reconciliation!.fileTotalMatched, isTrue);

    final mismatch = run(10000, FileTotalScope.allDetailRows);
    expect(mismatch.canExport, isFalse);
    expect(mismatch.reconciliation!.fileTotalMatched, isFalse);
    final issue = mismatch.issues.singleWhere(
      (i) => i.id == 'totalRowMismatch:reconcile',
    );
    expect(issue.severity, IssueSeverity.blocking);
    expect(issue.params['scope'], 'allDetailRows');
    expect(issue.params['expectedTotal'], '150.00');
    expect(issue.params['fileReportedTotal'], '100.00');
  });

  test('allDetailRows fails closed when a data row has no amount', () {
    final result = buildRanking(
      DayInput(
        selectedDate: runDate,
        rows: <RawSaleRow>[
          row(2, 10000),
          row(3, null, status: 'cancelled'),
          totalRow(4, 10000),
        ],
      ),
      roster,
      RatingSettings(
        excludedStatuses: const <String>{'cancelled'},
        fileTotalScope: FileTotalScope.allDetailRows,
      ),
    );
    expect(result.reconciliation!.fileTotalMatched, isFalse);
    expect(result.canExport, isFalse);
  });

  test('no total row: scope is irrelevant', () {
    final result = buildRanking(
      DayInput(selectedDate: runDate, rows: <RawSaleRow>[row(2, 10000)]),
      roster,
      RatingSettings(fileTotalScope: FileTotalScope.allDetailRows),
    );
    expect(result.reconciliation!.fileTotalMatched, isNull);
    expect(result.canExport, isTrue);
  });
}
