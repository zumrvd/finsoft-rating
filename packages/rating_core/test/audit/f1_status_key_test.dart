import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

/// S14A F1: status tokens use the same folding as `buildNameKey` (A-007).
void main() {
  final runDate = LocalDate(2026, 12, 1);

  RawSaleRow row(int rowIndex, String status) => RawSaleRow(
    rowIndex: rowIndex,
    location: CellLocation(sheet: 'Satışlar', row: rowIndex),
    kind: RowKind.data,
    date: runDate,
    employeeName: 'Elvin Məmmədov',
    status: status,
    amount: Money.fromMinorUnits(1000),
  );

  final roster = RosterSnapshot(
    employees: <Employee>[
      Employee(id: 'e1', fullName: 'Elvin Məmmədov', isActive: true),
    ],
  );

  group('buildStatusKey', () {
    test('folds Azerbaijani uppercase and I/İ/ı/i like buildNameKey', () {
      const configured = 'təsdiqlənib';
      for (final raw in <String>[
        'TƏSDİQLƏNİB',
        'Təsdiqlənib',
        ' təsdiqlənib ',
        'TƏSDIQLƏNIB',
        '​təsdiqlənib ',
        'TƏSDİQLƏNİB'.replaceAll('İ', 'İ'),
      ]) {
        expect(buildStatusKey(raw), buildStatusKey(configured), reason: raw);
        expect(buildStatusKey(raw), buildNameKey(raw), reason: raw);
      }
    });

    test('collapses inner whitespace and never folds other diacritics', () {
      expect(buildStatusKey('  LƏĞV   EDİLİB '), 'ləğv edilib');
      expect(
        buildStatusKey('Tesdiqlenib'),
        isNot(buildStatusKey('təsdiqlənib')),
      );
      expect(buildStatusKey('   '), '');
    });
  });

  group('RatingSettings + validateDay use buildStatusKey', () {
    test('configured tokens are normalized via buildStatusKey', () {
      final settings = RatingSettings(
        approvedStatuses: const <String>{'TƏSDİQLƏNİB', ' ləğv   edilib '},
      );
      expect(settings.approvedStatuses, <String>{'təsdiqlənib', 'ləğv edilib'});
    });

    test('uppercase Azerbaijani statuses match a configured token', () {
      final result = validateDay(
        DayInput(
          selectedDate: runDate,
          rows: <RawSaleRow>[
            row(2, 'TƏSDİQLƏNİB'),
            row(3, 'Təsdiqlənib'),
            row(4, ' təsdiqlənib '),
            row(5, 'TƏSDIQLƏNIB'),
            row(6, '\u200BTƏSDİQLƏNİB\u00A0'),
          ],
        ),
        roster,
        RatingSettings(approvedStatuses: const <String>{'təsdiqlənib'}),
      );
      expect(result.rowAccounting.approvedCount, 5);
      expect(result.rowAccounting.isBalanced, isTrue);
      expect(result.approvedSales.map((s) => s.status).toSet(), <String>{
        'təsdiqlənib',
      });
    });

    test('a different spelling (Tesdiqlenib) does NOT match', () {
      final result = validateDay(
        DayInput(
          selectedDate: runDate,
          rows: <RawSaleRow>[row(2, 'Tesdiqlenib')],
        ),
        roster,
        RatingSettings(approvedStatuses: const <String>{'təsdiqlənib'}),
      );
      expect(result.rowAccounting.approvedCount, 0);
      expect(result.approvedSales, isEmpty);
    });
  });
}
