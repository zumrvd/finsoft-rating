import 'package:glados/glados.dart';
import 'package:rating_core/rating_core.dart';

void main() {
  final parsedBound = BigInt.from(Money.maxParsedMinorUnits);
  final safeArithmeticBound = BigInt.from(Money.maxMinorUnits ~/ 2);

  Generator<Money> moneyInParsedRange() => any
      .bigIntInRange(-parsedBound, parsedBound + BigInt.one)
      .map((units) => Money.fromMinorUnits(units.toInt()));

  Generator<Money> moneyInSafeArithmeticRange() => any
      .bigIntInRange(-safeArithmeticBound, safeArithmeticBound + BigInt.one)
      .map((units) => Money.fromMinorUnits(units.toInt()));

  group('Money property-based tests', () {
    Glados2(
      moneyInSafeArithmeticRange(),
      moneyInSafeArithmeticRange(),
      ExploreConfig(initialSize: 10, numRuns: 300, random: Random(1001)),
    ).test('addition is commutative and subtraction inverts addition', (a, b) {
      expect(a + b, equals(b + a));
      expect((a + b) - b, equals(a));
    });

    Glados(
      moneyInParsedRange(),
      ExploreConfig(initialSize: 10, numRuns: 300, random: Random(1002)),
    ).test('additive inverse sums to Money.zero', (a) {
      expect(a + (-a), equals(Money.zero));
      expect((-a) + a, equals(Money.zero));
    });

    Glados(
      moneyInParsedRange(),
      ExploreConfig(initialSize: 10, numRuns: 400, random: Random(1003)),
    ).test(
      'MoneyParser(MoneyFormat.plain).parseText round-trips toCanonicalString',
      (m) {
        final parser = MoneyParser(MoneyFormat.plain);
        final parsed = parser.parseText(m.toCanonicalString());
        expect(parsed, isA<MoneyParseSuccess>());
        expect((parsed as MoneyParseSuccess).value, equals(m));
      },
    );

    Glados2(
      moneyInParsedRange(),
      moneyInParsedRange(),
      ExploreConfig(initialSize: 10, numRuns: 300, random: Random(1004)),
    ).test('compareTo is antisymmetric and consistent with ==', (a, b) {
      expect(a.compareTo(a), equals(0));
      expect(a.compareTo(b).sign, equals(-b.compareTo(a).sign));
      expect(a.compareTo(b) == 0, equals(a == b));
      expect(a < b, equals(a.compareTo(b) < 0));
      expect(a <= b, equals(a.compareTo(b) <= 0));
      expect(a > b, equals(a.compareTo(b) > 0));
      expect(a >= b, equals(a.compareTo(b) >= 0));
    });

    Glados3(
      moneyInParsedRange(),
      moneyInParsedRange(),
      moneyInParsedRange(),
      ExploreConfig(initialSize: 10, numRuns: 300, random: Random(1005)),
    ).test('compareTo is transitive', (a, b, c) {
      final sorted = <Money>[a, b, c]..sort((x, y) => x.compareTo(y));
      expect(sorted[0].compareTo(sorted[1]) <= 0, isTrue);
      expect(sorted[1].compareTo(sorted[2]) <= 0, isTrue);
      expect(sorted[0].compareTo(sorted[2]) <= 0, isTrue);

      if (a.compareTo(b) <= 0 && b.compareTo(c) <= 0) {
        expect(a.compareTo(c) <= 0, isTrue);
      }
      if (a.compareTo(b) == 0 && b.compareTo(c) == 0) {
        expect(a.compareTo(c), equals(0));
      }
    });
  });
}
