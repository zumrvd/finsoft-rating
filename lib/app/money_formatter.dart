import 'package:rating_core/rating_core.dart';

import '../application/ports/settings_repository.dart';

/// Formats money for the screen only (A-008, D-036): `1 250,50 ₼`, with a
/// no-break space between digit groups and before the symbol, a comma
/// decimal, and `-` before the digits when negative. Pure integer string
/// work on `minorUnits`: no `double`, so every value prints exactly.
final class MoneyFormatter {
  /// Creates a [MoneyFormatter] for [currencySymbol] (from settings).
  const MoneyFormatter({
    this.currencySymbol = AppSettings.defaultCurrencySymbol,
  });

  /// Between groups of three digits: U+00A0, so an amount never wraps.
  static const String groupSeparator = ' ';

  /// Between the amount and the symbol: U+00A0.
  static const String symbolSeparator = ' ';

  /// Between whole units and the two minor digits.
  static const String decimalSeparator = ',';

  /// Currency symbol shown after the amount.
  final String currencySymbol;

  /// Formats [money].
  String format(Money money) => formatMinor(money.minorUnits);

  /// Formats an exact amount of [minorUnits].
  String formatMinor(int minorUnits) {
    final negative = minorUnits < 0;
    // Digits from the decimal text, not from `-minorUnits`, so no value can
    // overflow on negation.
    var digits = minorUnits.toString();
    if (negative) digits = digits.substring(1);
    digits = digits.padLeft(3, '0');
    final whole = digits.substring(0, digits.length - 2);
    final minor = digits.substring(digits.length - 2);
    final grouped = StringBuffer();
    for (var i = 0; i < whole.length; i++) {
      if (i > 0 && (whole.length - i) % 3 == 0) grouped.write(groupSeparator);
      grouped.write(whole[i]);
    }
    return '${negative ? '-' : ''}$grouped$decimalSeparator$minor'
        '$symbolSeparator$currencySymbol';
  }
}
