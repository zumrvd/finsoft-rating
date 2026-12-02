import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

void main() {
  group('LocalDate', () {
    test('constructs valid calendar dates and formats ISO strings', () {
      final date = LocalDate(2026, 12, 2);
      expect(date.year, 2026);
      expect(date.month, 12);
      expect(date.day, 2);
      expect(date.toIsoString(), '2026-12-02');
      expect(date.toString(), '2026-12-02');

      expect(LocalDate(1, 1, 1).toIsoString(), '0001-01-01');
      expect(LocalDate(9999, 12, 31).toIsoString(), '9999-12-31');
    });

    test('handles Gregorian leap-year rules accurately', () {
      expect(LocalDate.isLeapYear(2024), isTrue);
      expect(LocalDate.isLeapYear(2000), isTrue);
      expect(LocalDate.isLeapYear(2025), isFalse);
      expect(LocalDate.isLeapYear(1900), isFalse);

      expect(LocalDate(2024, 2, 29).toIsoString(), '2024-02-29');
      expect(LocalDate(2000, 2, 29).toIsoString(), '2000-02-29');
      expect(() => LocalDate(2025, 2, 29), throwsArgumentError);
      expect(() => LocalDate(1900, 2, 29), throwsArgumentError);

      expect(LocalDate.daysInMonth(2026, 1), 31);
      expect(LocalDate.daysInMonth(2026, 4), 30);
      expect(LocalDate.daysInMonth(2024, 2), 29);
      expect(LocalDate.daysInMonth(2025, 2), 28);
      expect(() => LocalDate.daysInMonth(2026, 0), throwsArgumentError);
      expect(() => LocalDate.daysInMonth(2026, 13), throwsArgumentError);
    });

    test('rejects out-of-range year, month, and day in constructor', () {
      expect(() => LocalDate(0, 1, 1), throwsArgumentError);
      expect(() => LocalDate(10000, 1, 1), throwsArgumentError);
      expect(() => LocalDate(2026, 0, 10), throwsArgumentError);
      expect(() => LocalDate(2026, 13, 1), throwsArgumentError);
      expect(() => LocalDate(2026, 4, 0), throwsArgumentError);
      expect(() => LocalDate(2026, 4, 31), throwsArgumentError);
    });

    test('tryParse accepts strict YYYY-MM-DD and rejects malformed inputs', () {
      expect(LocalDate.tryParse('2026-12-02'), LocalDate(2026, 12, 2));
      expect(LocalDate.tryParse('2024-02-29'), LocalDate(2024, 2, 29));
      expect(LocalDate.tryParse('2000-02-29'), LocalDate(2000, 2, 29));

      const invalidInputs = <String>[
        '',
        '2025-02-29',
        '1900-02-29',
        '2026-13-01',
        '2026-00-10',
        '2026-01-00',
        '0000-01-01',
        '2026/12/02',
        '2026-12-2',
        '2026-12-02T00:00:00',
        ' 2026-12-02',
        '2026-12-02 ',
        '2026-1a-02',
        '2026_12_02',
        '2026-12.02',
      ];
      for (final raw in invalidInputs) {
        expect(LocalDate.tryParse(raw), isNull, reason: 'input: "$raw"');
      }
    });

    test('supports value equality, hashCode, and comparison operators', () {
      final a = LocalDate(2026, 1, 15);
      final aCopy = LocalDate(2026, 1, 15);
      final b = LocalDate(2026, 1, 16);
      final c = LocalDate(2026, 2, 1);
      final d = LocalDate(2027, 1, 1);

      expect(a, equals(aCopy));
      expect(a.hashCode, equals(aCopy.hashCode));
      expect(a == b, isFalse);

      expect(a.compareTo(aCopy), 0);
      expect(a.compareTo(b), lessThan(0));
      expect(b.compareTo(a), greaterThan(0));
      expect(a.compareTo(c), lessThan(0));
      expect(a.compareTo(d), lessThan(0));

      expect(a < b, isTrue);
      expect(a < c, isTrue);
      expect(a < d, isTrue);
      expect(d > c, isTrue);
      expect(a <= aCopy, isTrue);
      expect(a <= b, isTrue);
      expect(a >= aCopy, isTrue);
      expect(b >= a, isTrue);
    });
  });
}
