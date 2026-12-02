import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

void main() {
  group('MoneyFormat presets', () {
    test('presets construct without error and expose expected config', () {
      expect(MoneyFormat.dotDecimal.decimalSeparator, '.');
      expect(MoneyFormat.dotDecimal.thousandsSeparators, <String>{','});
      expect(MoneyFormat.dotDecimal.currencySymbols, isEmpty);

      expect(MoneyFormat.commaDecimal.decimalSeparator, ',');
      expect(MoneyFormat.commaDecimal.thousandsSeparators, <String>{
        ' ',
        '\u00A0',
        '\u202F',
      });
      expect(MoneyFormat.commaDecimal.currencySymbols, isEmpty);

      expect(MoneyFormat.plain.decimalSeparator, '.');
      expect(MoneyFormat.plain.thousandsSeparators, isEmpty);
      expect(MoneyFormat.plain.currencySymbols, isEmpty);
    });
  });

  group('MoneyFormat validation', () {
    test('rejects invalid decimalSeparator', () {
      for (final bad in <String>[
        '',
        '..',
        '0',
        '9',
        '-',
        ' ',
        '\t',
        '\u00A0',
      ]) {
        expect(
          () => MoneyFormat(decimalSeparator: bad),
          throwsArgumentError,
          reason: 'decimalSeparator="$bad" should throw ArgumentError',
        );
      }
    });

    test('rejects invalid thousandsSeparators', () {
      for (final bad in <String>['', ',,', '0', '5', '-', '.']) {
        expect(
          () => MoneyFormat(
            decimalSeparator: '.',
            thousandsSeparators: <String>{bad},
          ),
          throwsArgumentError,
          reason: 'thousandsSeparator="$bad" should throw ArgumentError',
        );
      }
    });

    test('rejects invalid currencySymbols', () {
      for (final bad in <String>[
        '',
        'A1',
        '1AZN',
        'AZ-N',
        '-',
        ' AZN',
        'AZN ',
        'A ZN',
        '\u00A0AZN',
      ]) {
        expect(
          () => MoneyFormat(currencySymbols: <String>{bad}),
          throwsArgumentError,
          reason: 'currencySymbol="$bad" should throw ArgumentError',
        );
      }
    });

    test('accepts valid custom currency symbols and separators', () {
      final custom = MoneyFormat(
        decimalSeparator: ',',
        thousandsSeparators: const <String>{'.'},
        currencySymbols: const <String>{'₼', 'AZN'},
      );
      expect(custom.decimalSeparator, ',');
      expect(custom.thousandsSeparators, <String>{'.'});
      expect(custom.currencySymbols, <String>{'₼', 'AZN'});
    });
  });
}
