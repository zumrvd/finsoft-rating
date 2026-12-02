/// Calendar-only proleptic Gregorian date (`YYYY-MM-DD`) without time or
/// timezone information.
final class LocalDate implements Comparable<LocalDate> {
  /// Creates a validated [LocalDate] for [year] (`1..9999`), [month]
  /// (`1..12`), and [day] (`1..daysInMonth(year, month)`).
  ///
  /// Throws [ArgumentError] if any component is out of range for the Gregorian
  /// calendar.
  LocalDate(this.year, this.month, this.day) {
    if (year < 1 || year > 9999) {
      throw ArgumentError.value(year, 'year', 'Year must be in 1..9999.');
    }
    if (month < 1 || month > 12) {
      throw ArgumentError.value(month, 'month', 'Month must be in 1..12.');
    }
    final maxDay = daysInMonth(year, month);
    if (day < 1 || day > maxDay) {
      throw ArgumentError.value(
        day,
        'day',
        'Day must be in 1..$maxDay for $year-${month.toString().padLeft(2, '0')}.',
      );
    }
  }

  /// Four-digit calendar year (`1..9999`).
  final int year;

  /// Calendar month (`1..12`).
  final int month;

  /// Day of month (`1..daysInMonth(year, month)`).
  final int day;

  /// Returns `true` if [year] is a leap year under Gregorian rules
  /// (divisible by 4, except centuries not divisible by 400).
  static bool isLeapYear(int year) =>
      (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);

  /// Returns the number of days in [month] (`1..12`) of [year].
  ///
  /// Throws [ArgumentError] if [month] is outside `1..12`.
  static int daysInMonth(int year, int month) {
    switch (month) {
      case 1:
      case 3:
      case 5:
      case 7:
      case 8:
      case 10:
      case 12:
        return 31;
      case 4:
      case 6:
      case 9:
      case 11:
        return 30;
      case 2:
        return isLeapYear(year) ? 29 : 28;
      default:
        throw ArgumentError.value(month, 'month', 'Month must be in 1..12.');
    }
  }

  /// Parses strict `YYYY-MM-DD` text (exact 10 ASCII characters with `-`
  /// separators and a valid calendar date).
  ///
  /// Returns `null` for any other format, out-of-range year, or invalid date.
  static LocalDate? tryParse(String input) {
    if (input.length != 10) {
      return null;
    }
    if (input.codeUnitAt(4) != 0x2D || input.codeUnitAt(7) != 0x2D) {
      return null;
    }

    final parsedYear = _parseAsciiDigits(input, 0, 4);
    final parsedMonth = _parseAsciiDigits(input, 5, 7);
    final parsedDay = _parseAsciiDigits(input, 8, 10);
    if (parsedYear == null || parsedMonth == null || parsedDay == null) {
      return null;
    }

    if (parsedYear < 1 ||
        parsedYear > 9999 ||
        parsedMonth < 1 ||
        parsedMonth > 12) {
      return null;
    }
    final maxDay = daysInMonth(parsedYear, parsedMonth);
    if (parsedDay < 1 || parsedDay > maxDay) {
      return null;
    }

    return LocalDate(parsedYear, parsedMonth, parsedDay);
  }

  static int? _parseAsciiDigits(String input, int start, int end) {
    var value = 0;
    for (var i = start; i < end; i++) {
      final code = input.codeUnitAt(i);
      if (code < 0x30 || code > 0x39) {
        return null;
      }
      value = (value * 10) + (code - 0x30);
    }
    return value;
  }

  /// Formats this date in canonical ISO calendar form (`YYYY-MM-DD`).
  String toIsoString() {
    final y = year.toString().padLeft(4, '0');
    final m = month.toString().padLeft(2, '0');
    final d = day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  int compareTo(LocalDate other) {
    final yearComparison = year.compareTo(other.year);
    if (yearComparison != 0) {
      return yearComparison;
    }
    final monthComparison = month.compareTo(other.month);
    if (monthComparison != 0) {
      return monthComparison;
    }
    return day.compareTo(other.day);
  }

  /// Whether this date is strictly earlier than [other].
  bool operator <(LocalDate other) => compareTo(other) < 0;

  /// Whether this date is strictly later than [other].
  bool operator >(LocalDate other) => compareTo(other) > 0;

  /// Whether this date is earlier than or equal to [other].
  bool operator <=(LocalDate other) => compareTo(other) <= 0;

  /// Whether this date is later than or equal to [other].
  bool operator >=(LocalDate other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalDate &&
          year == other.year &&
          month == other.month &&
          day == other.day);

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => toIsoString();
}
