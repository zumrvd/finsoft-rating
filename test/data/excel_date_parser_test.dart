import 'package:finsoft_rating/application/ports/parser_profile.dart';
import 'package:finsoft_rating/data/excel/excel_date_parser.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

void main() {
  const iso = ExcelDateParser(patterns: [DatePattern.isoYearMonthDay]);

  group('ExcelDateParser.parseText', () {
    test('accepts strict ISO only by default', () {
      expect(iso.parseText('2026-12-02'), LocalDate(2026, 12, 2));
      expect(iso.parseText(' 2026-12-02 '), LocalDate(2026, 12, 2));
      for (final bad in [
        '2026-2-02',
        '02.12.2026',
        '2026/12/02',
        '2026-02-30',
        '2026-12-02 18:00',
        '',
        '٢٠٢٦-١٢-٠٢',
      ]) {
        expect(iso.parseText(bad), isNull, reason: bad);
      }
    });

    test('dd.MM.yyyy and dd/MM/yyyy parse only when configured', () {
      const dot = ExcelDateParser(patterns: [DatePattern.dayMonthYearDot]);
      const slash = ExcelDateParser(patterns: [DatePattern.dayMonthYearSlash]);
      expect(dot.parseText('02.12.2026'), LocalDate(2026, 12, 2));
      expect(dot.parseText('2.12.2026'), isNull);
      expect(dot.parseText('31.11.2026'), isNull);
      expect(dot.parseText('02/12/2026'), isNull);
      expect(slash.parseText('02/12/2026'), LocalDate(2026, 12, 2));
      expect(slash.parseText('13/13/2026'), isNull);
      expect(iso.parseText('02/12/2026'), isNull);
    });

    test('tries patterns in configured order', () {
      const both = ExcelDateParser(
        patterns: [DatePattern.dayMonthYearDot, DatePattern.isoYearMonthDay],
      );
      expect(both.parseText('2026-12-02'), LocalDate(2026, 12, 2));
      expect(both.parseText('01.12.2026'), LocalDate(2026, 12, 1));
    });

    test('a time of day is refused unless allowTimeOfDay drops it', () {
      const withTime = ExcelDateParser(
        patterns: [DatePattern.isoYearMonthDay, DatePattern.dayMonthYearDot],
        allowTimeOfDay: true,
      );
      expect(withTime.parseText('2026-12-02 18:00'), LocalDate(2026, 12, 2));
      expect(withTime.parseText('2026-12-02T18:00:59'), LocalDate(2026, 12, 2));
      expect(withTime.parseText('02.12.2026 07:05'), LocalDate(2026, 12, 2));
      expect(withTime.parseText('2026-12-02 24:00'), isNull);
      expect(withTime.parseText('2026-12-02 18:60'), isNull);
      expect(withTime.parseText('2026-12-02 18'), isNull);
      expect(iso.parseText('2026-12-02 00:00'), isNull);
    });
  });

  group('ExcelDateParser.parseSerial', () {
    test('converts 1900-system serials with integer day arithmetic', () {
      expect(iso.parseSerial('46358'), LocalDate(2026, 12, 2));
      expect(iso.parseSerial('46357'), LocalDate(2026, 12, 1));
      expect(iso.parseSerial('1'), LocalDate(1900, 1, 1));
      expect(iso.parseSerial('59'), LocalDate(1900, 2, 28));
      expect(iso.parseSerial('61'), LocalDate(1900, 3, 1));
      expect(iso.parseSerial('36526'), LocalDate(2000, 1, 1));
      expect(iso.parseSerial('2958465'), LocalDate(9999, 12, 31));
    });

    test('refuses the fictitious 1900-02-29, zero, negatives and junk', () {
      for (final bad in [
        '60',
        '0',
        '-1',
        '2958466',
        '4.6358E4',
        '46358.',
        '',
        'abc',
        '46 358',
      ]) {
        expect(iso.parseSerial(bad), isNull, reason: bad);
      }
    });

    test('a time fraction is refused unless allowTimeOfDay drops it', () {
      expect(iso.parseSerial('46358.75'), isNull);
      expect(iso.parseSerial('46358.0'), LocalDate(2026, 12, 2));
      const withTime = ExcelDateParser(
        patterns: [DatePattern.isoYearMonthDay],
        allowTimeOfDay: true,
      );
      expect(withTime.parseSerial('46358.75'), LocalDate(2026, 12, 2));
      expect(withTime.parseSerial('46358.999988426'), LocalDate(2026, 12, 2));
    });

    test('the 1904 date system counts from 1904-01-01', () {
      const d1904 = ExcelDateParser(
        patterns: [DatePattern.isoYearMonthDay],
        date1904: true,
      );
      expect(d1904.parseSerial('0'), LocalDate(1904, 1, 1));
      expect(d1904.parseSerial('44896'), LocalDate(2026, 12, 2));
    });

    test('serials are refused when the profile turns them off', () {
      const noSerial = ExcelDateParser(
        patterns: [DatePattern.isoYearMonthDay],
        excelSerialDates: false,
      );
      expect(noSerial.parseSerial('46358'), isNull);
    });
  });
}
