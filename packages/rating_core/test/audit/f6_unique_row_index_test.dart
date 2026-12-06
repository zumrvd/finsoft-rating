import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

/// S14A F6: duplicate row indices are rejected so issue IDs stay unique.
void main() {
  final runDate = LocalDate(2026, 12, 1);

  RawSaleRow row(int rowIndex, {Money? amount, String sheet = 'Satışlar'}) =>
      RawSaleRow(
        rowIndex: rowIndex,
        location: CellLocation(sheet: sheet, row: rowIndex),
        kind: RowKind.data,
        date: runDate,
        employeeName: 'Naməlum Şəxs',
        status: 'approved',
        amount: amount,
      );

  final roster = RosterSnapshot(
    employees: <Employee>[
      Employee(id: 'e1', fullName: 'Elvin Məmmədov', isActive: true),
    ],
  );

  test('two rows sharing a rowIndex block with invalidRowStructure', () {
    final day = DayInput(
      selectedDate: runDate,
      rows: <RawSaleRow>[
        row(2, amount: Money.fromMinorUnits(100)),
        row(3),
        row(3),
        row(4, amount: Money.fromMinorUnits(200)),
      ],
    );
    final validated = validateDay(day, roster, RatingSettings());

    final dup = validated.issues
        .where((i) => i.code == ValidationIssueCode.invalidRowStructure)
        .toList();
    expect(dup, hasLength(1));
    expect(dup.single.id, 'invalidRowStructure:duplicateRowIndex:3');
    expect(dup.single.severity, IssueSeverity.blocking);
    expect(dup.single.params, <String, String>{
      'reason': 'duplicateRowIndex',
      'sheet': 'Satışlar',
      'rowIndex': '3',
    });
    expect(dup.single.rowIndex, 3);

    final ids = validated.issues.map((i) => i.id).toList();
    expect(ids.toSet(), hasLength(ids.length), reason: 'issue IDs unique');
    expect(validated.rowAccounting.isBalanced, isTrue);
    expect(validated.approvedSales, isEmpty);

    final result = buildRanking(day, roster, RatingSettings());
    expect(result.canExport, isFalse);
    final resultIds = result.issues.map((i) => i.id).toList();
    expect(resultIds.toSet(), hasLength(resultIds.length));
  });

  test('a rowIndex repeated on another sheet is also rejected', () {
    final validated = validateDay(
      DayInput(
        selectedDate: runDate,
        rows: <RawSaleRow>[
          row(2, amount: Money.fromMinorUnits(100)),
          row(2, amount: Money.fromMinorUnits(100), sheet: 'Digər'),
        ],
      ),
      roster,
      RatingSettings(),
    );
    final dup = validated.issues.singleWhere(
      (i) => i.id == 'invalidRowStructure:duplicateRowIndex:2',
    );
    expect(dup.params['sheet'], 'Digər');
    expect(validated.hasBlockingIssues, isTrue);
  });
}
