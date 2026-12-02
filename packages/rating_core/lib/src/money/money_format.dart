/// Number format profile used by [MoneyParser] when parsing text amounts.
///
/// Callers that build this from user-editable profile data (S19, S31) must
/// validate configuration values before constructing a [MoneyFormat].
final class MoneyFormat {
  /// Creates a validated [MoneyFormat] profile.
  ///
  /// Throws [ArgumentError] if [decimalSeparator], [thousandsSeparators], or
  /// [currencySymbols] violate structural constraints.
  MoneyFormat({
    this.decimalSeparator = '.',
    Set<String> thousandsSeparators = const <String>{},
    Set<String> currencySymbols = const <String>{},
  }) : thousandsSeparators = Set<String>.unmodifiable(thousandsSeparators),
       currencySymbols = Set<String>.unmodifiable(currencySymbols) {
    _validateDecimalSeparator(decimalSeparator);
    _validateThousandsSeparators(this.thousandsSeparators, decimalSeparator);
    _validateCurrencySymbols(this.currencySymbols);
  }

  /// Decimal separator (dot) with comma thousands grouping and no currency symbols.
  static final MoneyFormat dotDecimal = MoneyFormat(
    decimalSeparator: '.',
    thousandsSeparators: const <String>{','},
  );

  /// Decimal separator (comma) with space, NBSP, and NNBSP thousands grouping.
  static final MoneyFormat commaDecimal = MoneyFormat(
    decimalSeparator: ',',
    thousandsSeparators: const <String>{' ', '\u00A0', '\u202F'},
  );

  /// Canonical dot-decimal format with no thousands separators or currency symbols.
  static final MoneyFormat plain = MoneyFormat();

  /// Single-character decimal separator.
  final String decimalSeparator;

  /// Allowed single-character thousands grouping separators.
  final Set<String> thousandsSeparators;

  /// Allowed currency symbols (case-sensitive).
  final Set<String> currencySymbols;

  static final RegExp _whitespacePattern = RegExp(r'\s');

  static bool _containsAsciiDigit(String value) {
    for (var i = 0; i < value.length; i++) {
      final code = value.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        return true;
      }
    }
    return false;
  }

  static void _validateDecimalSeparator(String value) {
    if (value.runes.length != 1) {
      throw ArgumentError.value(
        value,
        'decimalSeparator',
        'Must be exactly one character.',
      );
    }
    if (_containsAsciiDigit(value)) {
      throw ArgumentError.value(
        value,
        'decimalSeparator',
        'Must not be an ASCII digit.',
      );
    }
    if (value == '-') {
      throw ArgumentError.value(value, 'decimalSeparator', 'Must not be "-".');
    }
    if (_whitespacePattern.hasMatch(value)) {
      throw ArgumentError.value(
        value,
        'decimalSeparator',
        'Must not be whitespace.',
      );
    }
  }

  static void _validateThousandsSeparators(
    Set<String> separators,
    String decimalSeparator,
  ) {
    for (final separator in separators) {
      if (separator.runes.length != 1) {
        throw ArgumentError.value(
          separator,
          'thousandsSeparators',
          'Each separator must be exactly one character.',
        );
      }
      if (_containsAsciiDigit(separator)) {
        throw ArgumentError.value(
          separator,
          'thousandsSeparators',
          'Must not be an ASCII digit.',
        );
      }
      if (separator == '-') {
        throw ArgumentError.value(
          separator,
          'thousandsSeparators',
          'Must not be "-".',
        );
      }
      if (separator == decimalSeparator) {
        throw ArgumentError.value(
          separator,
          'thousandsSeparators',
          'Must not equal decimalSeparator.',
        );
      }
    }
  }

  static void _validateCurrencySymbols(Set<String> symbols) {
    for (final symbol in symbols) {
      if (symbol.isEmpty) {
        throw ArgumentError.value(
          symbol,
          'currencySymbols',
          'Currency symbols must not be empty.',
        );
      }
      if (_containsAsciiDigit(symbol)) {
        throw ArgumentError.value(
          symbol,
          'currencySymbols',
          'Currency symbols must not contain ASCII digits.',
        );
      }
      if (symbol.contains('-')) {
        throw ArgumentError.value(
          symbol,
          'currencySymbols',
          'Currency symbols must not contain "-".',
        );
      }
      if (_whitespacePattern.hasMatch(symbol)) {
        throw ArgumentError.value(
          symbol,
          'currencySymbols',
          'Currency symbols must not contain whitespace.',
        );
      }
    }
  }
}
