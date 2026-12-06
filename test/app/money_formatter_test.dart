import 'package:finsoft_rating/app/money_formatter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rating_core/rating_core.dart';

// Expected strings are built from the formatter's own separator constants so
// the test locks the layout (D-036) without retyping invisible characters.
const _g = MoneyFormatter.groupSeparator;
const _s = MoneyFormatter.symbolSeparator;

String _m(int minor, [String symbol = '₼']) =>
    MoneyFormatter(currencySymbol: symbol).format(Money.fromMinorUnits(minor));

void main() {
  test('separators are locked: no-break space for groups and the symbol', () {
    expect(MoneyFormatter.groupSeparator, ' ');
    expect(MoneyFormatter.symbolSeparator, ' ');
    expect(MoneyFormatter.decimalSeparator, ',');
  });

  test('positive amounts use groups of three and a comma decimal', () {
    expect(_m(125050), '1${_g}250,50$_s₼');
    expect(_m(887050), '8${_g}870,50$_s₼');
    expect(_m(99999), '999,99$_s₼');
    expect(_m(100000), '1${_g}000,00$_s₼');
  });

  test('small amounts keep two decimals and a leading zero', () {
    expect(_m(0), '0,00$_s₼');
    expect(_m(1), '0,01$_s₼');
    expect(_m(10), '0,10$_s₼');
    expect(_m(100), '1,00$_s₼');
  });

  test('negative amounts put the minus before the digits', () {
    expect(_m(-125050), '-1${_g}250,50$_s₼');
    expect(_m(-1), '-0,01$_s₼');
    expect(_m(-100000000), '-1${_g}000${_g}000,00$_s₼');
  });

  test('the largest Money values format exactly, with no double rounding', () {
    // 2^53 + 1 minor units cannot be represented as a double.
    expect(_m(9007199254740993), '90${_g}071${_g}992${_g}547${_g}409,93$_s₼');
    expect(
      _m(Money.maxMinorUnits),
      '10${_g}000${_g}000${_g}000${_g}000${_g}000,00$_s₼',
    );
    expect(
      _m(-Money.maxMinorUnits),
      '-10${_g}000${_g}000${_g}000${_g}000${_g}000,00$_s₼',
    );
  });

  test('the currency symbol comes from settings', () {
    expect(_m(125050, 'AZN'), '1${_g}250,50${_s}AZN');
    expect(
      const MoneyFormatter().format(Money.zero),
      '0,00$_s₼',
      reason: 'default symbol is AppSettings.defaultCurrencySymbol (A-008)',
    );
  });

  test('formatMinor matches format for the same value', () {
    const f = MoneyFormatter();
    for (final v in [0, 5, -5, 123456789, -987654321]) {
      expect(f.formatMinor(v), f.format(Money.fromMinorUnits(v)));
    }
  });
}
