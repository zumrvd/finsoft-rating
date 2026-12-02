import 'money.dart';
import 'money_format.dart';
import 'money_parse_result.dart';

/// Strict, profile-driven parser for monetary text and numeric cell values.
///
/// Never throws on invalid input; always returns a [MoneyParseResult] with
/// either an exact [Money] or a [MoneyParseFailureCode].
final class MoneyParser {
  /// Creates a [MoneyParser] configured with [format].
  const MoneyParser(this.format);

  /// Format configuration governing separators and currency symbols.
  final MoneyFormat format;

  static const int _maxParsedWholeUnits = 10000000000;
  static const int _maxParsedIntegerDigits = 11;

  /// Parses [input] strictly according to [format].
  MoneyParseResult parseText(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return const MoneyParseFailure(MoneyParseFailureCode.emptyInput);
    }

    var rest = trimmed;
    var negative = false;
    if (rest.startsWith('-')) {
      negative = true;
      rest = rest.substring(1);
    }

    rest = _stripCurrencySymbol(rest);
    if (rest.isEmpty) {
      return const MoneyParseFailure(MoneyParseFailureCode.missingDigits);
    }

    final decimalRune = format.decimalSeparator.runes.first;
    final thousandsRunes = <int>{
      for (final sep in format.thousandsSeparators) sep.runes.first,
    };

    var decimalCount = 0;
    for (final rune in rest.runes) {
      final isAsciiDigit = rune >= 48 && rune <= 57;
      if (isAsciiDigit) {
        continue;
      }
      if (rune == decimalRune) {
        decimalCount++;
        continue;
      }
      if (thousandsRunes.contains(rune)) {
        continue;
      }
      return const MoneyParseFailure(MoneyParseFailureCode.invalidCharacter);
    }

    if (decimalCount > 1) {
      return const MoneyParseFailure(
        MoneyParseFailureCode.multipleDecimalSeparators,
      );
    }

    final String intPart;
    final String decPart;
    final bool hasDecimal;
    if (decimalCount == 0) {
      intPart = rest;
      decPart = '';
      hasDecimal = false;
    } else {
      final sepIndex = rest.indexOf(format.decimalSeparator);
      intPart = rest.substring(0, sepIndex);
      decPart = rest.substring(sepIndex + format.decimalSeparator.length);
      hasDecimal = true;
    }

    if (_countAsciiDigits(intPart) == 0 || (hasDecimal && decPart.isEmpty)) {
      return const MoneyParseFailure(MoneyParseFailureCode.missingDigits);
    }

    final decDigitCount = _countAsciiDigits(decPart);
    if (decDigitCount > Money.minorUnitDigits) {
      return const MoneyParseFailure(
        MoneyParseFailureCode.tooManyDecimalDigits,
      );
    }

    if (hasDecimal && decDigitCount != decPart.length) {
      return const MoneyParseFailure(
        MoneyParseFailureCode.misplacedThousandsSeparator,
      );
    }

    final intDigits = _extractValidatedIntegerDigits(intPart, thousandsRunes);
    if (intDigits == null) {
      return const MoneyParseFailure(
        MoneyParseFailureCode.misplacedThousandsSeparator,
      );
    }

    if (intDigits.length > 1 && intDigits.startsWith('0')) {
      return const MoneyParseFailure(MoneyParseFailureCode.leadingZeros);
    }

    if (intDigits.length > _maxParsedIntegerDigits) {
      return const MoneyParseFailure(MoneyParseFailureCode.outOfRange);
    }

    final whole = int.parse(intDigits);
    final int fractional;
    if (!hasDecimal) {
      fractional = 0;
    } else if (decPart.length == 1) {
      fractional = int.parse(decPart) * 10;
    } else {
      fractional = int.parse(decPart);
    }

    final unsignedMinor = whole * 100 + fractional;
    if (unsignedMinor > Money.maxParsedMinorUnits) {
      return const MoneyParseFailure(MoneyParseFailureCode.outOfRange);
    }

    final signedMinor = (negative && unsignedMinor != 0)
        ? -unsignedMinor
        : unsignedMinor;
    return MoneyParseSuccess(Money.fromMinorUnits(signedMinor));
  }

  /// Parses a numeric [value] without applying lossy rounding.
  MoneyParseResult parseNumber(num value) {
    switch (value) {
      case final int intValue:
        if (intValue > _maxParsedWholeUnits ||
            intValue < -_maxParsedWholeUnits) {
          return const MoneyParseFailure(MoneyParseFailureCode.outOfRange);
        }
        return MoneyParseSuccess(Money.fromMinorUnits(intValue * 100));
      case final double doubleValue:
        if (doubleValue.isNaN || doubleValue.isInfinite) {
          return const MoneyParseFailure(MoneyParseFailureCode.notFinite);
        }
        final text = doubleValue.toString();
        if (text.toLowerCase().contains('e')) {
          if (doubleValue.abs() >= 1) {
            return const MoneyParseFailure(MoneyParseFailureCode.outOfRange);
          }
          return const MoneyParseFailure(
            MoneyParseFailureCode.tooManyDecimalDigits,
          );
        }
        return MoneyParser(MoneyFormat.plain).parseText(text);
    }
  }

  String _stripCurrencySymbol(String input) {
    if (format.currencySymbols.isEmpty) {
      return input;
    }
    final orderedSymbols = format.currencySymbols.toList()
      ..sort((a, b) => b.length.compareTo(a.length));

    for (final symbol in orderedSymbols) {
      if (input.startsWith(symbol)) {
        return input.substring(symbol.length).trimLeft();
      }
    }
    for (final symbol in orderedSymbols) {
      if (input.endsWith(symbol)) {
        return input.substring(0, input.length - symbol.length).trimRight();
      }
    }
    return input;
  }

  static int _countAsciiDigits(String value) {
    var count = 0;
    for (var i = 0; i < value.length; i++) {
      final code = value.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        count++;
      }
    }
    return count;
  }

  String? _extractValidatedIntegerDigits(
    String intPart,
    Set<int> thousandsRunes,
  ) {
    if (thousandsRunes.isEmpty) {
      return intPart;
    }

    String? usedSeparator;
    for (final rune in intPart.runes) {
      if (thousandsRunes.contains(rune)) {
        final sep = String.fromCharCode(rune);
        if (usedSeparator != null && usedSeparator != sep) {
          return null;
        }
        usedSeparator = sep;
      }
    }

    if (usedSeparator == null) {
      return intPart;
    }

    final groups = intPart.split(usedSeparator);
    final first = groups.first;
    if (first.isEmpty || first.length > 3) {
      return null;
    }
    for (var i = 1; i < groups.length; i++) {
      if (groups[i].length != 3) {
        return null;
      }
    }
    return groups.join();
  }
}
