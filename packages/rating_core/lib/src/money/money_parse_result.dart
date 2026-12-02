import 'money.dart';

/// Machine-readable reason why a monetary input could not be parsed.
enum MoneyParseFailureCode {
  /// Input was empty or contained only whitespace.
  emptyInput,

  /// Body contained a disallowed character (e.g. letter, `+`, Unicode minus).
  invalidCharacter,

  /// Input lacked required integer digits or had a trailing decimal separator.
  missingDigits,

  /// Body contained more than one decimal separator.
  multipleDecimalSeparators,

  /// Decimal part contained more than two digits.
  tooManyDecimalDigits,

  /// Thousands separators were mixed or did not follow 1-3 / 3-digit grouping.
  misplacedThousandsSeparator,

  /// Integer part had unnecessary leading zeros (e.g. `007` or `0,123`).
  leadingZeros,

  /// Parsed amount exceeded [Money.maxParsedMinorUnits].
  outOfRange,

  /// Floating-point input was `NaN` or infinite.
  notFinite,
}

/// Outcome of parsing a monetary value with [MoneyParser].
sealed class MoneyParseResult {
  /// Base constructor for [MoneyParseResult] variants.
  const MoneyParseResult();
}

/// Successful parse containing the exact [Money] [value].
final class MoneyParseSuccess extends MoneyParseResult {
  /// Creates a [MoneyParseSuccess] with the parsed [value].
  const MoneyParseSuccess(this.value);

  /// Exact parsed monetary amount.
  final Money value;
}

/// Failed parse containing only a [MoneyParseFailureCode] (no raw input text).
final class MoneyParseFailure extends MoneyParseResult {
  /// Creates a [MoneyParseFailure] with the given failure [code].
  const MoneyParseFailure(this.code);

  /// Reason the input was rejected.
  final MoneyParseFailureCode code;
}
