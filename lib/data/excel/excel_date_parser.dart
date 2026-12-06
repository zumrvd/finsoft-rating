import 'package:rating_core/rating_core.dart';

import '../../application/ports/parser_profile.dart';

/// Strict date reading for sales cells. Returns `null` for anything it cannot
/// read exactly; the caller keeps the raw text so core reports
/// `unparseableDate` with its location. Never guesses `dd/MM` vs `MM/dd`, and
/// never uses `DateTime` or `double`: serials are counted in whole days.
final class ExcelDateParser {
  /// Creates an [ExcelDateParser] from profile settings.
  const ExcelDateParser({
    required this.patterns,
    this.excelSerialDates = true,
    this.allowTimeOfDay = false,
    this.date1904 = false,
  });

  /// Text patterns, tried in order.
  final List<DatePattern> patterns;

  /// Whether numeric cells are read as Excel serial dates.
  final bool excelSerialDates;

  /// Whether a time of day is dropped (`true`) or refused (`false`).
  final bool allowTimeOfDay;

  /// Whether the workbook uses the 1904 date system (`workbookPr date1904`).
  final bool date1904;

  static final RegExp _time = RegExp(r'^[ T](\d{2}):(\d{2})(?::(\d{2}))?$');
  static final RegExp _serial = RegExp(r'^(\d{1,7})(?:\.(\d+))?$');

  /// Largest serial that is still a valid date (9999-12-31, 1900 system).
  static const int _maxSerial1900 = 2958465;

  /// Reads a text cell with the configured [patterns].
  LocalDate? parseText(String text) {
    final trimmed = text.trim();
    if (trimmed.length < 10) return null;
    final datePart = trimmed.substring(0, 10);
    final rest = trimmed.substring(10);
    if (rest.isNotEmpty && !(allowTimeOfDay && _isTime(rest))) return null;
    for (final pattern in patterns) {
      final date = _parsePattern(datePart, pattern);
      if (date != null) return date;
    }
    return null;
  }

  /// Reads the cached `<v>` text of a numeric cell as a serial date.
  LocalDate? parseSerial(String value) {
    if (!excelSerialDates) return null;
    final match = _serial.firstMatch(value);
    if (match == null) return null;
    final fraction = match.group(2);
    final hasTime = fraction != null && fraction.contains(RegExp('[1-9]'));
    if (hasTime && !allowTimeOfDay) return null;
    final serial = int.parse(match.group(1)!);
    final int epochDay;
    if (date1904) {
      epochDay = _daysFromCivil(1904, 1, 1) + serial;
    } else {
      // Excel's 1900 system counts the nonexistent 1900-02-29 as day 60.
      if (serial < 1 || serial == 60 || serial > _maxSerial1900) return null;
      final base = _daysFromCivil(1899, 12, 30);
      epochDay = serial < 60 ? base + serial + 1 : base + serial;
    }
    return _civilFromDays(epochDay);
  }

  static bool _isTime(String rest) {
    final m = _time.firstMatch(rest);
    if (m == null) return false;
    final h = int.parse(m.group(1)!);
    final min = int.parse(m.group(2)!);
    final s = m.group(3) == null ? 0 : int.parse(m.group(3)!);
    return h < 24 && min < 60 && s < 60;
  }

  static LocalDate? _parsePattern(String text, DatePattern pattern) {
    switch (pattern) {
      case DatePattern.isoYearMonthDay:
        return LocalDate.tryParse(text);
      case DatePattern.dayMonthYearDot:
        return _dayMonthYear(text, 0x2E);
      case DatePattern.dayMonthYearSlash:
        return _dayMonthYear(text, 0x2F);
    }
  }

  /// `dd?MM?yyyy` with the separator code unit [sep]; exact digit counts.
  static LocalDate? _dayMonthYear(String text, int sep) {
    if (text.codeUnitAt(2) != sep || text.codeUnitAt(5) != sep) return null;
    final day = _digits(text, 0, 2);
    final month = _digits(text, 3, 5);
    final year = _digits(text, 6, 10);
    if (day == null || month == null || year == null) return null;
    return LocalDate.tryParse(
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}',
    );
  }

  static int? _digits(String s, int start, int end) {
    var v = 0;
    for (var i = start; i < end; i++) {
      final c = s.codeUnitAt(i);
      if (c < 0x30 || c > 0x39) return null;
      v = v * 10 + (c - 0x30);
    }
    return v;
  }

  // Integer civil-calendar conversions (H. Hinnant's algorithms), counting
  // days from 1970-01-01 in the proleptic Gregorian calendar.
  static int _daysFromCivil(int y, int m, int d) {
    final yy = m <= 2 ? y - 1 : y;
    final era = (yy >= 0 ? yy : yy - 399) ~/ 400;
    final yoe = yy - era * 400;
    final doy = (153 * (m + (m > 2 ? -3 : 9)) + 2) ~/ 5 + d - 1;
    final doe = yoe * 365 + yoe ~/ 4 - yoe ~/ 100 + doy;
    return era * 146097 + doe - 719468;
  }

  static LocalDate? _civilFromDays(int days) {
    final z = days + 719468;
    final era = (z >= 0 ? z : z - 146096) ~/ 146097;
    final doe = z - era * 146097;
    final yoe = (doe - doe ~/ 1460 + doe ~/ 36524 - doe ~/ 146096) ~/ 365;
    final doy = doe - (365 * yoe + yoe ~/ 4 - yoe ~/ 100);
    final mp = (5 * doy + 2) ~/ 153;
    final d = doy - (153 * mp + 2) ~/ 5 + 1;
    final m = mp < 10 ? mp + 3 : mp - 9;
    final y = yoe + era * 400 + (m <= 2 ? 1 : 0);
    if (y < 1 || y > 9999) return null;
    return LocalDate(y, m, d);
  }
}
