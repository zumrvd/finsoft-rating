import 'dart:math';

import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

String _formatGrouped(
  Money value, {
  required String decimalSeparator,
  required String thousandsSeparator,
}) {
  final absUnits = value.minorUnits.abs();
  final digits = absUnits.toString().padLeft(3, '0');
  final split = digits.length - 2;
  final intDigits = digits.substring(0, split);
  final decDigits = digits.substring(split);

  final buffer = StringBuffer();
  for (var i = 0; i < intDigits.length; i++) {
    if (i > 0 && (intDigits.length - i) % 3 == 0) {
      buffer.write(thousandsSeparator);
    }
    buffer.write(intDigits[i]);
  }
  final prefix = value.isNegative ? '-' : '';
  return '$prefix${buffer.toString()}$decimalSeparator$decDigits';
}

int _nextUniformInRange(Random rng) {
  const span = 2000000000000;
  while (true) {
    final high = rng.nextInt(2000001);
    final low = rng.nextInt(1000000);
    final combined = high * 1000000 + low;
    if (combined <= span) {
      return combined - Money.maxParsedMinorUnits;
    }
  }
}

void main() {
  final plainParser = MoneyParser(MoneyFormat.plain);
  final dotParser = MoneyParser(MoneyFormat.dotDecimal);
  final commaParser = MoneyParser(MoneyFormat.commaDecimal);

  test('deterministic round-trip across boundary and 10,000 random values', () {
    final samples = <int>[
      0,
      1,
      -1,
      99,
      100,
      101,
      999,
      1000,
      99999,
      100000,
      Money.maxParsedMinorUnits,
      -Money.maxParsedMinorUnits,
    ];

    final rng = Random(42);
    for (var i = 0; i < 10000; i++) {
      samples.add(_nextUniformInRange(rng));
    }

    for (final minor in samples) {
      final money = Money.fromMinorUnits(minor);

      final canonical = money.toCanonicalString();
      final plainResult = plainParser.parseText(canonical);
      expect(
        plainResult,
        isA<MoneyParseSuccess>().having((r) => r.value, 'value', money),
        reason: 'plain round-trip failed for $minor ($canonical)',
      );

      final dotGrouped = _formatGrouped(
        money,
        decimalSeparator: '.',
        thousandsSeparator: ',',
      );
      final dotResult = dotParser.parseText(dotGrouped);
      expect(
        dotResult,
        isA<MoneyParseSuccess>().having((r) => r.value, 'value', money),
        reason: 'dotDecimal round-trip failed for $minor ($dotGrouped)',
      );

      final commaGrouped = _formatGrouped(
        money,
        decimalSeparator: ',',
        thousandsSeparator: ' ',
      );
      final commaResult = commaParser.parseText(commaGrouped);
      expect(
        commaResult,
        isA<MoneyParseSuccess>().having((r) => r.value, 'value', money),
        reason: 'commaDecimal round-trip failed for $minor ($commaGrouped)',
      );
    }
  });
}
