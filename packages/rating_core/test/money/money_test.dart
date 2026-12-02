import 'package:rating_core/rating_core.dart';
import 'package:test/test.dart';

void main() {
  group('Money construction and bounds', () {
    test('accepts zero, unit, and boundary minor units', () {
      expect(Money.zero.minorUnits, 0);
      expect(Money.fromMinorUnits(0), Money.zero);
      expect(Money.fromMinorUnits(1).minorUnits, 1);
      expect(Money.fromMinorUnits(-1).minorUnits, -1);
      expect(
        Money.fromMinorUnits(Money.maxMinorUnits).minorUnits,
        Money.maxMinorUnits,
      );
      expect(
        Money.fromMinorUnits(-Money.maxMinorUnits).minorUnits,
        -Money.maxMinorUnits,
      );
    });

    test(
      'throws MoneyOverflowException outside [-maxMinorUnits, maxMinorUnits]',
      () {
        const int64Max = 9223372036854775807;
        const int64Min = -9223372036854775808;

        for (final invalid in <int>[
          Money.maxMinorUnits + 1,
          -Money.maxMinorUnits - 1,
          int64Max,
          int64Min,
        ]) {
          expect(
            () => Money.fromMinorUnits(invalid),
            throwsA(isA<MoneyOverflowException>()),
            reason: 'minorUnits=$invalid should throw MoneyOverflowException',
          );
        }
      },
    );

    test('MoneyOverflowException.toString includes prefix and message', () {
      const err = MoneyOverflowException('limit exceeded');
      expect(err.message, 'limit exceeded');
      expect(err.toString(), 'MoneyOverflowException: limit exceeded');
    });
  });

  group('Money arithmetic', () {
    test('addition, subtraction, and unary negation', () {
      final a = Money.fromMinorUnits(125050);
      final b = Money.fromMinorUnits(24950);

      expect(a + b, Money.fromMinorUnits(150000));
      expect(a - b, Money.fromMinorUnits(100100));
      expect(-a, Money.fromMinorUnits(-125050));
      expect(-(-a), a);
      expect(-Money.zero, Money.zero);

      final maxMoney = Money.fromMinorUnits(Money.maxMinorUnits);
      expect(-maxMoney, Money.fromMinorUnits(-Money.maxMinorUnits));
    });

    test('throws MoneyOverflowException when + or - overflows', () {
      final maxMoney = Money.fromMinorUnits(Money.maxMinorUnits);
      final minMoney = Money.fromMinorUnits(-Money.maxMinorUnits);
      final one = Money.fromMinorUnits(1);

      expect(() => maxMoney + one, throwsA(isA<MoneyOverflowException>()));
      expect(() => minMoney - one, throwsA(isA<MoneyOverflowException>()));
      expect(() => maxMoney - (-one), throwsA(isA<MoneyOverflowException>()));
      expect(() => minMoney + (-one), throwsA(isA<MoneyOverflowException>()));
    });

    test(
      'sum of 1,000,000 maximal parsed amounts equals 10^18 and +1 throws',
      () {
        final maxRow = Money.fromMinorUnits(Money.maxParsedMinorUnits);
        final oneMillionRows = Iterable<Money>.generate(1000000, (_) => maxRow);

        final exactMax = Money.sum(oneMillionRows);
        expect(exactMax.minorUnits, Money.maxMinorUnits);

        final oneMoreRow = Iterable<Money>.generate(1000001, (_) => maxRow);
        expect(
          () => Money.sum(oneMoreRow),
          throwsA(isA<MoneyOverflowException>()),
        );
      },
    );

    test('sum of 50,000 maximal parsed rows equals 5 * 10^16', () {
      final maxRow = Money.fromMinorUnits(Money.maxParsedMinorUnits);
      final fiftyThousandRows = Iterable<Money>.generate(50000, (_) => maxRow);

      final total = Money.sum(fiftyThousandRows);
      expect(total.minorUnits, 50000000000000000);
    });

    test('sum of empty iterable is zero', () {
      expect(Money.sum(const <Money>[]), Money.zero);
    });
  });

  group('Money predicates, comparison, and equality', () {
    test('abs, isZero, isNegative, isPositive', () {
      final pos = Money.fromMinorUnits(500);
      final neg = Money.fromMinorUnits(-500);

      expect(pos.abs(), pos);
      expect(neg.abs(), pos);
      expect(Money.zero.abs(), Money.zero);

      expect(Money.zero.isZero, isTrue);
      expect(Money.zero.isNegative, isFalse);
      expect(Money.zero.isPositive, isFalse);

      expect(pos.isZero, isFalse);
      expect(pos.isNegative, isFalse);
      expect(pos.isPositive, isTrue);

      expect(neg.isZero, isFalse);
      expect(neg.isNegative, isTrue);
      expect(neg.isPositive, isFalse);
    });

    test('compareTo, relational operators, equality, and hashCode', () {
      final a1 = Money.fromMinorUnits(100);
      final a2 = Money.fromMinorUnits(100);
      final b = Money.fromMinorUnits(200);
      final neg = Money.fromMinorUnits(-50);

      expect(a1 == a1, isTrue);
      expect(a1 == a2, isTrue);
      expect(a1.hashCode, a2.hashCode);
      expect(a1 == b, isFalse);
      expect(a1 == Object(), isFalse);

      expect(neg.compareTo(a1), lessThan(0));
      expect(a1.compareTo(a2), 0);
      expect(b.compareTo(a1), greaterThan(0));

      expect(neg < a1, isTrue);
      expect(a1 < a2, isFalse);
      expect(b > a1, isTrue);
      expect(a1 > a2, isFalse);
      expect(a1 <= a2, isTrue);
      expect(neg <= a1, isTrue);
      expect(b <= a1, isFalse);
      expect(a1 >= a2, isTrue);
      expect(b >= a1, isTrue);
      expect(neg >= a1, isFalse);
    });
  });

  group('Money formatting', () {
    test('toCanonicalString matches exact machine representations', () {
      final cases = <int, String>{
        0: '0.00',
        5: '0.05',
        -5: '-0.05',
        50: '0.50',
        -50: '-0.50',
        100: '1.00',
        -100: '-1.00',
        125050: '1250.50',
        100000000000: '1000000000.00',
        Money.maxMinorUnits: '10000000000000000.00',
      };

      for (final entry in cases.entries) {
        expect(
          Money.fromMinorUnits(entry.key).toCanonicalString(),
          entry.value,
          reason: 'minorUnits=${entry.key}',
        );
      }
    });

    test('toString wraps canonical string for debugging', () {
      expect(Money.fromMinorUnits(125050).toString(), 'Money(1250.50)');
      expect(Money.fromMinorUnits(-5).toString(), 'Money(-0.05)');
      expect(Money.zero.toString(), 'Money(0.00)');
    });
  });
}
