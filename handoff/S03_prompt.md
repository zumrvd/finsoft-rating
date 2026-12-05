STEP S03 of 36: Money type and strict parser (rating_core)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S01 created the skeleton and rules. S02 added the guards and CI. This step builds the money foundation inside the pure Dart package packages/rating_core: an exact money type and a strict text/number parser. Everything that sums money in later steps depends on this being exactly right. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md, and the blueprint sections on non-negotiables, money safety and validation, and testing (the money rules, the known-answer cases about decimals and number formats, and the coverage targets). Use section names, not numbers.

GOAL
`Money` (integer minor units, exact arithmetic) and `MoneyParser` (strict, profile-driven, returns a result with a failure code, never throws on bad input), fully unit-tested. No UI, no files, no database, no user-facing text.

HARD RULES FOR THIS STEP
- Pure Dart. In packages/rating_core/lib: no Flutter, no dart:io, no network. Only `dart:core` (and `dart:math` is NOT needed in lib).
- Money is never a floating-point value. The word `double` (even in comments) may appear in packages/rating_core/lib/src/money/ ONLY inside `MoneyParser.parseNumber` (input conversion). It must never appear in money.dart. No rounding methods (round, floor, ceil, truncate, toDouble) and no division anywhere in that folder.
- No user-facing text anywhere in lib. The parser returns failure codes only.
- No new runtime dependencies. The only dependency this step may add is the dev dependency `coverage` in packages/rating_core, pinned to an exact version (no ^), and only if you need it to measure coverage.
- Bad input never throws. Only programmer errors throw (invalid MoneyFormat configuration, Money values outside the allowed range).

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. PROGRESS.md must show S02 ticked and "Current step: S03". The tree must be clean and the branch must be `main`. If not, stop and report.
2. In the repo root run `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart`. In packages/rating_core run `dart analyze --fatal-infos` and `dart test`. All must pass before you start. If anything fails, stop and report.

FILES TO CREATE (all under packages/rating_core)
lib/src/money/money.dart
lib/src/money/money_format.dart
lib/src/money/money_parse_result.dart
lib/src/money/money_parser.dart
test/money/money_test.dart
test/money/money_format_test.dart
test/money/money_parser_text_test.dart
test/money/money_parser_number_test.dart
test/money/money_roundtrip_test.dart
Update lib/rating_core.dart to export the public types (keep `ratingCoreVersion`).

SPECIFICATION

1) Money (lib/src/money/money.dart)
final class Money implements Comparable<Money>
- `final int minorUnits;` (1 unit = 0.01 of the currency; no currency is modeled)
- `static const int minorUnitDigits = 2;`
- `static const int maxMinorUnits = 1000000000000000000;` (10^18, the arithmetic bound)
- `static const int maxParsedMinorUnits = 1000000000000;` (10^12, the largest single amount the parser accepts: 10,000,000,000.00)
- `static const Money zero`
- `factory Money.fromMinorUnits(int minorUnits)`: throws `MoneyOverflowException` if `minorUnits > maxMinorUnits || minorUnits < -maxMinorUnits`. (Never call `.abs()` on an unchecked `int`, because `(-9223372036854775808).abs()` overflows in 64-bit Dart.)
- `Money operator +(Money other)`, `Money operator -(Money other)`, `Money operator -()`: after computing, check bounds and throw `MoneyOverflowException` if outside `[-maxMinorUnits, maxMinorUnits]`. (Dart ints wrap silently on overflow; with both operands inside `[-10^18, 10^18]`, intermediate sum/difference cannot wrap.) For unary `-`, delegating to `Money.fromMinorUnits(-minorUnits)` or returning `Money._(-minorUnits)` avoids unreachable dead branches since `minorUnits` is already bounded.
- `static Money sum(Iterable<Money> values)`: exact sum with the same overflow check on every step; empty gives zero.
- `Money abs()`, `bool get isZero`, `bool get isNegative`, `bool get isPositive`
- `compareTo`, the operators `<`, `>`, `<=`, `>=`, `==`, `hashCode` (value-based).
- `String toCanonicalString()`: machine format only: optional leading `-`, whole units, a dot, exactly two digits, no grouping, no currency. Examples: 0 gives "0.00"; 5 gives "0.05"; -5 gives "-0.05"; 125050 gives "1250.50"; -100 gives "-1.00". Doc comment must say: this is NOT for display, locale formatting happens at the UI edge in a later step.
- `toString()` returns `Money(1250.50)` style using toCanonicalString, for debugging only.
- No multiplication, division, percentage or rounding API. Add a doc comment saying so on purpose.
final class MoneyOverflowException implements Exception: a message field in English (developer-facing, not user-facing).

2) MoneyFormat (lib/src/money/money_format.dart)
final class MoneyFormat
- Constructor: `MoneyFormat({String decimalSeparator = '.', Set<String> thousandsSeparators = const {}, Set<String> currencySymbols = const {}})`.
- Validation in the constructor (throw `ArgumentError`): decimalSeparator is exactly one character (`runes.length == 1`), not an ASCII digit, not '-', not whitespace; every thousands separator is exactly one character (`runes.length == 1`), not an ASCII digit, not '-', and not equal to the decimal separator; every currency symbol is non-empty and contains no ASCII digits, no '-' and no whitespace. Add a doc comment: callers that build this from user-editable profile data (S19, S31) must validate before constructing.
- Presets as `static final`: `dotDecimal` (decimal '.', thousands {','}); `commaDecimal` (decimal ',', thousands {' ', '\u00A0', '\u202F'}); `plain` (decimal '.', no thousands, no symbols).
- Value equality is not required.

3) Result types (lib/src/money/money_parse_result.dart)
enum MoneyParseFailureCode { emptyInput, invalidCharacter, missingDigits, multipleDecimalSeparators, tooManyDecimalDigits, misplacedThousandsSeparator, leadingZeros, outOfRange, notFinite }
sealed class MoneyParseResult
final class MoneyParseSuccess extends MoneyParseResult { final Money value; }
final class MoneyParseFailure extends MoneyParseResult { final MoneyParseFailureCode code; }
Use no raw input text inside results (nothing that could leak into logs).

4) MoneyParser (lib/src/money/money_parser.dart)
final class MoneyParser { const MoneyParser(this.format); final MoneyFormat format; MoneyParseResult parseText(String input); MoneyParseResult parseNumber(num value); }

parseText algorithm, in exactly this order:
a. t = input.trim(). If t is empty: failure emptyInput.
b. If t starts with '-': negative = true, drop that one character. A second '-' is not special: it stays in the body and fails the character check. No whitespace between '-' and the rest is tolerated by the sign step (any whitespace left in the body is judged in step e).
c. Currency symbol: try the configured symbols, longest first, case-sensitive. If t starts with a symbol: remove it and then trimLeft. Otherwise, if t ends with a symbol: remove it and then trimRight. At most one symbol is removed.
d. The remaining text is the body. If the body is empty: failure missingDigits.
e. Check each character of the body: it must be an ASCII digit (code units 48 to 57 only; fullwidth or Arabic-Indic digits are NOT digits here), or the decimal separator, or one of the thousands separators. Anything else: failure invalidCharacter. (This also rejects '+', parentheses, the Unicode minus U+2212, exponent notation like 1e3, NaN, Infinity, zero-width characters, and whitespace that is not a configured thousands separator.)
f. Count decimal separators in the body. More than one: failure multipleDecimalSeparators.
g. Split the body at the decimal separator into integer part and decimal part. If the integer part contains no digit, or a decimal separator is present but the decimal part is empty: failure missingDigits.
h. Decimal part longer than 2 digits: failure tooManyDecimalDigits. This applies even if the extra digits are zeros ("12.500" fails). Example: "1.234" under dotDecimal is NOT read as 1234; it fails here.
i. Thousands grouping in the integer part. If it has no separators, it is digits only. Otherwise all separators in the integer part must be the same character (mixing, for example a normal space and a non-breaking space, fails), there must be no empty group, the first group has 1 to 3 digits, and every following group has exactly 3 digits. Violation: failure misplacedThousandsSeparator.
j. Remove the separators from the integer part. If the digits are longer than one character and start with '0': failure leadingZeros ("0" alone is fine; "0,123" fails because the digits are "0123").
k. Range: if the integer digits are more than 11, or the computed minor units exceed maxParsedMinorUnits: failure outOfRange. Do the length check BEFORE parsing to an int, so absurdly long input can never overflow.
l. minor = whole * 100 + decimal digits right-padded to 2 ("5" becomes 50). Apply the sign. "-0.00" becomes exactly zero, not an error. Return success.
Error precedence is the order of the steps above (invalidCharacter, then multipleDecimalSeparators, then missingDigits, then tooManyDecimalDigits, then misplacedThousandsSeparator, then leadingZeros, then outOfRange). A test must prove it with an input that breaks several rules at once.

parseNumber algorithm:
- `int`: if the value is above 10,000,000,000 or below -10,000,000,000: failure outOfRange (compare BEFORE multiplying so nothing can overflow); else minor = value * 100.
- `double`: if NaN or infinite: failure notFinite. Otherwise take `value.toString()` (Dart's shortest text that round-trips). If that text contains 'e' or 'E': failure outOfRange if the absolute value is at least 1, else failure tooManyDecimalDigits. Otherwise run the text through the same body rules as parseText using the `plain` format with no sign handling difference (a leading '-' is allowed). Consequence, on purpose: a value with floating-point noise such as 0.30000000000000004 fails with tooManyDecimalDigits instead of being rounded. -0.0 gives zero.

TESTS (write them with package:test; table-driven where it helps; test descriptions in English; use \u escapes in source for NBSP, NNBSP, U+2212 and similar so they are visible)

money_test.dart: construction at 0, 1, -1, max and -max; construction at max+1, -(max+1), 9223372036854775807, and -9223372036854775808 throws MoneyOverflowException; +, -, unary minus; max + 1 throws; -max - 1 throws; a sum of 1,000,000 amounts of 10^12 equals exactly 10^18 and one more amount throws; a sum of 50,000 rows of 10^12 works and equals 5 x 10^16; sum of empty is zero; compareTo and all comparison operators; equality and hashCode for equal and unequal values; abs (positive, negative, zero), isZero, isNegative, isPositive; toCanonicalString examples listed above plus 100000000000 gives "1000000000.00"; toString shape and MoneyOverflowException.toString.

money_format_test.dart: each validation rule throws ArgumentError (multi-character decimal separator, digit as separator, '-' as separator, whitespace decimal separator, multi-char thousands separator, digit/dash thousands separator, thousands equal to decimal, empty symbol, symbol with a digit, symbol with '-' or whitespace); presets construct without error.

money_parser_text_test.dart: include AT LEAST these cases (format in brackets; expected minor units or failure code):
Valid:
- [dotDecimal] "0"->0, "0.0"->0, "0.00"->0, "-0.00"->0, "5"->500, "5.5"->550, "5.05"->505, "1250.50"->125050, "1,250.50"->125050, "1,250,000.00"->125000000, "  12.30  "->1230 (also with a tab and with NBSP around), "-12.30"->-1230, "10000000000.00"->1000000000000.
- [dotDecimal with symbols {'₼'}] "₼120"->12000, "120 ₼"->12000, "-₼120.50"->-12050.
- [dotDecimal with symbols {'AZN'}] "AZN 120.5"->12050, "120.5AZN"->12050.
- [commaDecimal] "120,50"->12050, "1 250,50"->125050, "1\u00A0250,50"->125050, "1\u202F250,50"->125050.
- [plain] "1250.50"->125050.
Failures:
- emptyInput: "", "   ".
- invalidCharacter: "abc", "12a.50", "12.50x", "+5", "--5", "5-", "(5.00)", "\u22125" (Unicode minus), fullwidth digits "１２", Arabic-Indic digits "١٢", "1e3", "NaN", "Infinity", "12\u200B.50" (zero-width space), "5 000" and "12 50" under dotDecimal, "₼120₼" with symbols {'₼'}, "$120" with symbols {'₼'}, "120 AZN" with symbols {'₼'}, "azn 5" with symbols {'AZN'} (case-sensitive), "- 5" under dotDecimal, "1,250.50" under plain.
- missingDigits: "-", "₼" (symbols {'₼'}), "12.", ".50", ".".
- multipleDecimalSeparators: "1.2.3", "1..2".
- tooManyDecimalDigits: "1.234" (dotDecimal), "12.500", "0.001".
- misplacedThousandsSeparator: "1,2,3", "12,34", ",123", "1,,234", "1234,567", "1,234,56", "1 250\u00A0000" under commaDecimal (mixed separators), "1,23" (dotDecimal).
- leadingZeros: "00.50", "007", "0,123" (dotDecimal), "00,123".
- outOfRange: "10000000000.01", "99999999999999999999", a string of 200 nines (must not crash), "-10000000000.01".
- precedence: "1,2.345" gives tooManyDecimalDigits (not misplaced); "00,12a" gives invalidCharacter; "0,12.3.4" gives multipleDecimalSeparators.
Also: parse results are exhaustively switchable (write one helper using a `switch` expression over the sealed MoneyParseResult with no default branch, so the compiler proves exhaustiveness).

money_parser_number_test.dart: int 5->500, -3->-300, 0->0, 10000000000->1000000000000, 10000000001->outOfRange, 9223372036854775807->outOfRange, -9223372036854775808->outOfRange; double 1250.5->125050, 0.1->10, 5.0->500, -0.0->0, 10000000000.0->ok, 12345678901.0->outOfRange; the expression 0.1 + 0.2 ->tooManyDecimalDigits; 1e-7->tooManyDecimalDigits; 1e22->outOfRange; double.nan, double.infinity, double.negativeInfinity->notFinite. Also prove a classic trap: 1234.56 as a double gives exactly 123456 and 0.07 gives exactly 7 (these must be exact).

money_roundtrip_test.dart (deterministic, use `Random(42)` from dart:math, TEST CODE ONLY): for 10,000 random minor-unit values in [-10^12, 10^12]: (a) parsing `toCanonicalString()` with the plain format returns the same Money; (b) a test helper that formats the value with ',' grouping and parses it with dotDecimal returns the same Money; (c) a helper that formats with ',' decimal and ' ' grouping and parses it with commaDecimal returns the same Money. Include the boundary values 0, 1, -1, 99, 100, 101, 999, 1000, 99999, 100000 and the maximum.

COVERAGE
Every line in lib/src/money/ must be covered. If `dart test --coverage` works with the pinned SDK, add `coverage` as a pinned dev dependency, run `dart test --coverage=coverage` and `dart run coverage:format_coverage --lcov --in=coverage --out=coverage/lcov.info --report-on=lib`, and report the line coverage of lib/src/money/ (must be 100%). If branch coverage is available (`--branch-coverage`), report it too and list any uncovered branch with the reason. Make sure the generated coverage folder is ignored by git (add `coverage/` to .gitignore if needed, and verify `flutter pub get --enforce-lockfile` + `dart pub get --enforce-lockfile` still succeed). If you cannot measure coverage, say so plainly instead of claiming it.

DOCUMENTATION
- DECISIONS.md, add:
  D-013 Money is an int of minor units (2 digits). Parse limit per single amount: 10^12 minor units (10,000,000,000.00). Arithmetic bound: 10^18, exceeding it throws MoneyOverflowException (enough for 10^6 maximal rows). Confirmed.
  D-014 Parser strictness, assumed pending real FinSoft data: no '+', no parentheses for negatives, no Unicode minus, no mixed thousands separators, no leading zeros, no fewer than one or more than two decimal digits ("12." and "12.500" fail), currency symbols only if configured and case-sensitive, "-0.00" equals zero. Failures are codes only. Assumed.
  D-015 Numeric (double) cells are converted through Dart's shortest round-trip text and must have at most 2 decimals. Floating-point noise (for example 0.30000000000000004) is rejected as tooManyDecimalDigits instead of rounded. Revisit when real FinSoft files exist (S19, S31). Assumed.
  D-016 Dev dependency `coverage` (exact version, state it) added to rating_core only to measure test coverage. (Add this entry only if you added the dependency.) Confirmed.
- PROGRESS.md: tick S03 only after all acceptance checks pass; set "Current step: S04".
- Doc comments (English) on every public member of Money, MoneyFormat, MoneyParser and the result types.

DO NOT
Add any runtime dependency. Touch anything outside packages/rating_core, DECISIONS.md, PROGRESS.md and .gitignore. Put any `double` in money.dart. Add formatting for display, a currency model, multiplication, division or rounding. Add user-facing text. Weaken or skip a test. Edit anything under documents/. Start S04.

ACCEPTANCE (paste each command's result in the report)
- In packages/rating_core: `dart analyze --fatal-infos` reports zero issues; `dart test` passes (state how many tests ran); `dart format --output=none --set-exit-if-changed .` exits 0; `dart pub get --enforce-lockfile` succeeds.
- In the repo root: `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` all pass.
- Coverage of lib/src/money/ reported as specified above.
- Search for `"double"` in `packages/rating_core/lib/src/money/money.dart` returns nothing; in `money_parser.dart`, every occurrence of `"double"` is inside `parseNumber` (list the exact lines).
- Search for `\.round\(|\.floor\(|\.ceil\(|\.truncate\(|\.toDouble\(` in `packages/rating_core/lib` returns nothing.
- Search for `package:flutter|dart:io|dart:ui` in `packages/rating_core/lib` returns nothing.
- Show the test output lines for: the 10^6 and 10^6+1 sum test, the precedence test, and the 0.1 + 0.2 test.
- `git diff --stat HEAD~1` (after committing) shows changes only in the allowed places; nothing under documents/, lib/ (app) or tool/.
- `git status` is clean after one commit "S03: Money type and strict parser", on branch `main`.

Now write your 5-line plan, do the step, and write the full report (matching AGENTS.md's report format) to `handoff/S03_report.md` (and also reply with a brief confirmation in chat).
