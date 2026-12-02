import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

Money _expectNumberSuccess(MoneyParser parser, num value) {
  final result = parser.parseNumber(value);
  return switch (result) {
    MoneyParseSuccess(:final value) => value,
    MoneyParseFailure(:final code) => fail(
      'Expected success for $value, got $code',
    ),
  };
}

MoneyParseFailureCode _expectNumberFailure(MoneyParser parser, num value) {
  final result = parser.parseNumber(value);
  return switch (result) {
    MoneyParseSuccess(:final value) => fail(
      'Expected failure for $value, got $value',
    ),
    MoneyParseFailure(:final code) => code,
  };
}

void main() {
  final parser = MoneyParser(MoneyFormat.plain);

  group('MoneyParser.parseNumber integers', () {
    test('parses in-range integers exactly', () {
      expect(_expectNumberSuccess(parser, 5).minorUnits, 500);
      expect(_expectNumberSuccess(parser, -3).minorUnits, -300);
      expect(_expectNumberSuccess(parser, 0).minorUnits, 0);
      expect(
        _expectNumberSuccess(parser, 10000000000).minorUnits,
        1000000000000,
      );
      expect(
        _expectNumberSuccess(parser, -10000000000).minorUnits,
        -1000000000000,
      );
    });

    test('rejects out-of-range integers before multiplying', () {
      const int64Max = 9223372036854775807;
      const int64Min = -9223372036854775808;

      for (final bad in <int>[10000000001, -10000000001, int64Max, int64Min]) {
        expect(
          _expectNumberFailure(parser, bad),
          MoneyParseFailureCode.outOfRange,
          reason: 'int=$bad',
        );
      }
    });
  });

  group('MoneyParser.parseNumber doubles', () {
    test('parses exact decimal doubles without binary rounding error', () {
      expect(_expectNumberSuccess(parser, 1250.5).minorUnits, 125050);
      expect(_expectNumberSuccess(parser, 0.1).minorUnits, 10);
      expect(_expectNumberSuccess(parser, 5.0).minorUnits, 500);
      expect(_expectNumberSuccess(parser, -0.0).minorUnits, 0);
      expect(
        _expectNumberSuccess(parser, 10000000000.0).minorUnits,
        1000000000000,
      );

      // Classic binary floating-point traps must be exact.
      expect(_expectNumberSuccess(parser, 1234.56).minorUnits, 123456);
      expect(_expectNumberSuccess(parser, 0.07).minorUnits, 7);
    });

    test('rejects floating-point noise, extreme exponents, and non-finite', () {
      expect(
        _expectNumberFailure(parser, 0.1 + 0.2),
        MoneyParseFailureCode.tooManyDecimalDigits,
      );
      expect(
        _expectNumberFailure(parser, 1e-7),
        MoneyParseFailureCode.tooManyDecimalDigits,
      );
      expect(
        _expectNumberFailure(parser, 1e22),
        MoneyParseFailureCode.outOfRange,
      );
      expect(
        _expectNumberFailure(parser, -1e22),
        MoneyParseFailureCode.outOfRange,
      );
      expect(
        _expectNumberFailure(parser, 12345678901.0),
        MoneyParseFailureCode.outOfRange,
      );
      expect(
        _expectNumberFailure(parser, double.nan),
        MoneyParseFailureCode.notFinite,
      );
      expect(
        _expectNumberFailure(parser, double.infinity),
        MoneyParseFailureCode.notFinite,
      );
      expect(
        _expectNumberFailure(parser, double.negativeInfinity),
        MoneyParseFailureCode.notFinite,
      );
    });
  });
}
