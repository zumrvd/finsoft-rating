import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

/// Exhaustively maps a [MoneyParseResult] with no default branch so the
/// compiler proves all sealed subtypes are handled.
int? _extractMinorUnits(MoneyParseResult result) => switch (result) {
  MoneyParseSuccess(:final value) => value.minorUnits,
  MoneyParseFailure() => null,
};

MoneyParseFailureCode _expectFailure(MoneyParser parser, String input) {
  final result = parser.parseText(input);
  return switch (result) {
    MoneyParseSuccess(:final value) => fail(
      'Expected failure for "$input", got $value',
    ),
    MoneyParseFailure(:final code) => code,
  };
}

Money _expectSuccess(MoneyParser parser, String input) {
  final result = parser.parseText(input);
  return switch (result) {
    MoneyParseSuccess(:final value) => value,
    MoneyParseFailure(:final code) => fail(
      'Expected success for "$input", got $code',
    ),
  };
}

void main() {
  final dotParser = MoneyParser(MoneyFormat.dotDecimal);
  final commaParser = MoneyParser(MoneyFormat.commaDecimal);
  final plainParser = MoneyParser(MoneyFormat.plain);
  final manatParser = MoneyParser(
    MoneyFormat(
      decimalSeparator: '.',
      thousandsSeparators: const <String>{','},
      currencySymbols: const <String>{'₼'},
    ),
  );
  final aznParser = MoneyParser(
    MoneyFormat(
      decimalSeparator: '.',
      thousandsSeparators: const <String>{','},
      currencySymbols: const <String>{'A', 'AZN'},
    ),
  );

  group('MoneyParser.parseText valid inputs', () {
    test('dotDecimal valid cases', () {
      final cases = <String, int>{
        '0': 0,
        '0.0': 0,
        '0.00': 0,
        '-0.00': 0,
        '5': 500,
        '5.5': 550,
        '5.05': 505,
        '1250.50': 125050,
        '1,250.50': 125050,
        '1,250,000.00': 125000000,
        '  12.30  ': 1230,
        '\t12.30\t': 1230,
        '\u00A012.30\u00A0': 1230,
        '-12.30': -1230,
        '10000000000.00': 1000000000000,
        '-10000000000.00': -1000000000000,
      };

      for (final entry in cases.entries) {
        final parsed = _expectSuccess(dotParser, entry.key);
        expect(parsed.minorUnits, entry.value, reason: 'input="${entry.key}"');
        expect(_extractMinorUnits(dotParser.parseText(entry.key)), entry.value);
      }
    });

    test('dotDecimal with currency symbols', () {
      expect(_expectSuccess(manatParser, '₼120').minorUnits, 12000);
      expect(_expectSuccess(manatParser, '120 ₼').minorUnits, 12000);
      expect(_expectSuccess(manatParser, '-₼120.50').minorUnits, -12050);

      // Longest-first matching ensures 'AZN' is stripped before 'A'.
      expect(_expectSuccess(aznParser, 'AZN 120.5').minorUnits, 12050);
      expect(_expectSuccess(aznParser, '120.5AZN').minorUnits, 12050);
    });

    test('commaDecimal valid cases', () {
      final cases = <String, int>{
        '120,50': 12050,
        '1 250,50': 125050,
        '1\u00A0250,50': 125050,
        '1\u202F250,50': 125050,
      };

      for (final entry in cases.entries) {
        expect(
          _expectSuccess(commaParser, entry.key).minorUnits,
          entry.value,
          reason: 'input="${entry.key}"',
        );
      }
    });

    test('plain valid case', () {
      expect(_expectSuccess(plainParser, '1250.50').minorUnits, 125050);
    });
  });

  group('MoneyParser.parseText failures', () {
    test('emptyInput', () {
      for (final input in <String>['', '   ', '\t\u00A0']) {
        expect(
          _expectFailure(dotParser, input),
          MoneyParseFailureCode.emptyInput,
        );
        expect(_extractMinorUnits(dotParser.parseText(input)), isNull);
      }
    });

    test('invalidCharacter', () {
      final dotInvalid = <String>[
        'abc',
        '12a.50',
        '12.50x',
        '+5',
        '--5',
        '5-',
        '(5.00)',
        '\u22125',
        '１２',
        '١٢',
        '1e3',
        'NaN',
        'Infinity',
        '12\u200B.50',
        '5 000',
        '12 50',
        '- 5',
      ];
      for (final input in dotInvalid) {
        expect(
          _expectFailure(dotParser, input),
          MoneyParseFailureCode.invalidCharacter,
          reason: 'dotDecimal input="$input"',
        );
      }

      for (final input in <String>['₼120₼', r'$120', '120 AZN']) {
        expect(
          _expectFailure(manatParser, input),
          MoneyParseFailureCode.invalidCharacter,
          reason: 'manatParser input="$input"',
        );
      }

      expect(
        _expectFailure(aznParser, 'azn 5'),
        MoneyParseFailureCode.invalidCharacter,
      );
      expect(
        _expectFailure(plainParser, '1,250.50'),
        MoneyParseFailureCode.invalidCharacter,
      );
    });

    test('missingDigits', () {
      for (final input in <String>['-', '12.', '.50', '.', ',.50']) {
        expect(
          _expectFailure(dotParser, input),
          MoneyParseFailureCode.missingDigits,
          reason: 'input="$input"',
        );
      }
      expect(
        _expectFailure(manatParser, '₼'),
        MoneyParseFailureCode.missingDigits,
      );
    });

    test('multipleDecimalSeparators', () {
      for (final input in <String>['1.2.3', '1..2']) {
        expect(
          _expectFailure(dotParser, input),
          MoneyParseFailureCode.multipleDecimalSeparators,
          reason: 'input="$input"',
        );
      }
    });

    test('tooManyDecimalDigits', () {
      for (final input in <String>['1.234', '12.500', '0.001']) {
        expect(
          _expectFailure(dotParser, input),
          MoneyParseFailureCode.tooManyDecimalDigits,
          reason: 'input="$input"',
        );
      }
    });

    test('misplacedThousandsSeparator', () {
      for (final input in <String>[
        '1,2,3',
        '12,34',
        ',123',
        '1,,234',
        '1234,567',
        '1,234,56',
        '1,23',
        '1.2,3',
        '1.,5',
      ]) {
        expect(
          _expectFailure(dotParser, input),
          MoneyParseFailureCode.misplacedThousandsSeparator,
          reason: 'dotDecimal input="$input"',
        );
      }

      expect(
        _expectFailure(commaParser, '1 250\u00A0000'),
        MoneyParseFailureCode.misplacedThousandsSeparator,
      );
    });

    test('leadingZeros', () {
      for (final input in <String>['00.50', '007', '0,123', '00,123']) {
        expect(
          _expectFailure(dotParser, input),
          MoneyParseFailureCode.leadingZeros,
          reason: 'input="$input"',
        );
      }
    });

    test('outOfRange', () {
      final twoHundredNines = List<String>.filled(200, '9').join();
      for (final input in <String>[
        '10000000000.01',
        '99999999999999999999',
        twoHundredNines,
        '-10000000000.01',
      ]) {
        expect(
          _expectFailure(dotParser, input),
          MoneyParseFailureCode.outOfRange,
          reason: 'input length=${input.length}',
        );
      }
    });

    test('error precedence follows exact rule order', () {
      expect(
        _expectFailure(dotParser, '1,2.345'),
        MoneyParseFailureCode.tooManyDecimalDigits,
      );
      expect(
        _expectFailure(dotParser, '00,12a'),
        MoneyParseFailureCode.invalidCharacter,
      );
      expect(
        _expectFailure(dotParser, '0,12.3.4'),
        MoneyParseFailureCode.multipleDecimalSeparators,
      );
    });
  });
}
