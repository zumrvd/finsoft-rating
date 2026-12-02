/// Exception thrown when a [Money] value exceeds the allowed arithmetic range.
final class MoneyOverflowException implements Exception {
  /// Creates a [MoneyOverflowException] with a developer-facing [message].
  const MoneyOverflowException(this.message);

  /// Developer-facing description of the overflow condition.
  final String message;

  @override
  String toString() => 'MoneyOverflowException: $message';
}

/// Exact monetary amount stored as signed integer minor units (`0.01` per unit).
///
/// No currency is modeled here. Multiplication, division, percentage, and
/// rounding APIs are intentionally omitted so monetary sums remain exact and
/// never introduce floating-point approximations.
final class Money implements Comparable<Money> {
  const Money._(this.minorUnits);

  /// Number of decimal digits represented by one minor unit.
  static const int minorUnitDigits = 2;

  /// Arithmetic bound (`10^18` minor units) allowed for sums and differences.
  static const int maxMinorUnits = 1000000000000000000;

  /// Maximum single parsed amount (`10^12` minor units, i.e., `10000000000.00`).
  static const int maxParsedMinorUnits = 1000000000000;

  /// Zero monetary amount.
  static const Money zero = Money._(0);

  /// Creates a [Money] from exact integer [minorUnits].
  ///
  /// Throws [MoneyOverflowException] if [minorUnits] is outside
  /// `[-maxMinorUnits, maxMinorUnits]`.
  factory Money.fromMinorUnits(int minorUnits) {
    if (minorUnits > maxMinorUnits || minorUnits < -maxMinorUnits) {
      throw MoneyOverflowException(
        'Money minorUnits ($minorUnits) out of allowed range '
        '[-$maxMinorUnits, $maxMinorUnits].',
      );
    }
    return Money._(minorUnits);
  }

  /// Exact signed minor units (`1` unit = `0.01` of the base unit).
  final int minorUnits;

  /// Returns the exact sum of [values], or [zero] if [values] is empty.
  ///
  /// Throws [MoneyOverflowException] if any intermediate or final sum leaves
  /// `[-maxMinorUnits, maxMinorUnits]`.
  static Money sum(Iterable<Money> values) {
    var total = zero;
    for (final value in values) {
      total = total + value;
    }
    return total;
  }

  /// Adds [other] to this amount, throwing [MoneyOverflowException] on overflow.
  Money operator +(Money other) =>
      Money.fromMinorUnits(minorUnits + other.minorUnits);

  /// Subtracts [other] from this amount, throwing [MoneyOverflowException] on overflow.
  Money operator -(Money other) =>
      Money.fromMinorUnits(minorUnits - other.minorUnits);

  /// Returns the negated amount.
  Money operator -() => Money._(-minorUnits);

  /// Returns the non-negative magnitude of this amount.
  Money abs() => minorUnits < 0 ? Money._(-minorUnits) : this;

  /// Whether this amount equals zero.
  bool get isZero => minorUnits == 0;

  /// Whether this amount is strictly less than zero.
  bool get isNegative => minorUnits < 0;

  /// Whether this amount is strictly greater than zero.
  bool get isPositive => minorUnits > 0;

  @override
  int compareTo(Money other) => minorUnits.compareTo(other.minorUnits);

  /// Whether this amount is strictly less than [other].
  bool operator <(Money other) => minorUnits < other.minorUnits;

  /// Whether this amount is strictly greater than [other].
  bool operator >(Money other) => minorUnits > other.minorUnits;

  /// Whether this amount is less than or equal to [other].
  bool operator <=(Money other) => minorUnits <= other.minorUnits;

  /// Whether this amount is greater than or equal to [other].
  bool operator >=(Money other) => minorUnits >= other.minorUnits;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Money && minorUnits == other.minorUnits);

  @override
  int get hashCode => minorUnits.hashCode;

  /// Formats this amount in canonical machine format (`0.00`, `-1.00`, `1250.50`).
  ///
  /// This is NOT for display; locale formatting happens at the UI edge in a
  /// later step.
  String toCanonicalString() {
    final absUnits = minorUnits < 0 ? -minorUnits : minorUnits;
    final digits = absUnits.toString();
    final String unsignedText;
    if (digits.length == 1) {
      unsignedText = '0.0$digits';
    } else if (digits.length == 2) {
      unsignedText = '0.$digits';
    } else {
      final split = digits.length - 2;
      unsignedText = '${digits.substring(0, split)}.${digits.substring(split)}';
    }
    return minorUnits < 0 ? '-$unsignedText' : unsignedText;
  }

  @override
  String toString() => 'Money(${toCanonicalString()})';
}
