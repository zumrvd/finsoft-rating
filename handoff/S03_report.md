# S03 Report: Money Type and Strict Parser

## 1) Done
Implemented the exact minor-unit `Money` type and strict `MoneyParser` inside `packages/rating_core` in commit `ce172f8` (`"S03: Money type and strict parser"`), with zero floating-point arithmetic, zero division or rounding APIs, zero Flutter/IO/network imports, and zero user-facing text:

- **`Money` & `MoneyOverflowException` (`packages/rating_core/lib/src/money/money.dart`):** Implemented `final class Money implements Comparable<Money>` storing signed integer `minorUnits` (2 decimal digits, `maxMinorUnits = 10^18`, `maxParsedMinorUnits = 10^12`). Added bounds-checked `Money.fromMinorUnits`, `+`, `-`, unary `-`, `Money.sum`, `abs()`, `isZero`/`isNegative`/`isPositive`, `compareTo`, `<`/`>`/`<=`/`>=`/`==`/`hashCode`, division-free `toCanonicalString()`, and `toString()`. Multiplication, division, percentage, and rounding methods are intentionally omitted.
- **`MoneyFormat` (`packages/rating_core/lib/src/money/money_format.dart`):** Implemented `final class MoneyFormat` with constructor validation (`ArgumentError` for invalid decimal separators, thousands separators, or currency symbols) and presets `dotDecimal`, `commaDecimal`, and `plain`.
- **`MoneyParseResult` (`packages/rating_core/lib/src/money/money_parse_result.dart`):** Implemented `MoneyParseFailureCode` (9 failure codes), sealed `MoneyParseResult`, `MoneyParseSuccess`, and `MoneyParseFailure`, holding no raw input text.
- **`MoneyParser` (`packages/rating_core/lib/src/money/money_parser.dart`):** Implemented strict `parseText` following the exact step-by-step precedence (`emptyInput` -> `missingDigits` -> `invalidCharacter` -> `multipleDecimalSeparators` -> `missingDigits` -> `tooManyDecimalDigits` -> `misplacedThousandsSeparator` -> `leadingZeros` -> `outOfRange`) and `parseNumber` handling `int` bounds before multiplying and `double` via shortest round-trip text (`toString()`).
- **Exports & Tests:** Exported all new public types from `packages/rating_core/lib/rating_core.dart` (preserving `ratingCoreVersion`). Added 35 new unit and round-trip tests across 5 test files under `packages/rating_core/test/money/` (36 total tests in `packages/rating_core`).
- **Coverage & Docs:** Pinned `coverage: 1.16.2` as a dev dependency in `packages/rating_core/pubspec.yaml`, verified 100% line coverage (162/162) and 100% recorded branch hit rate (102/102 `BRDA` entries) on `lib/src/money/`, added `D-013` through `D-016` to `DECISIONS.md`, and ticked `S03` in `PROGRESS.md` (setting `Current step: S04`).

### Plain-language explanations of new files
- `packages/rating_core/lib/src/money/money.dart`: Represents money as an exact whole number of cents (`minorUnits`) so sums can never suffer from floating-point rounding drift. It enforces safe arithmetic limits (`10^18`) and converts amounts to canonical machine text without using division or decimals.
- `packages/rating_core/lib/src/money/money_format.dart`: Defines the allowed decimal separator, thousands grouping separators, and currency symbols for parsing a spreadsheet column, rejecting malformed format configurations immediately on construction. It also provides the built-in `dotDecimal`, `commaDecimal`, and `plain` presets.
- `packages/rating_core/lib/src/money/money_parse_result.dart`: Defines the sealed success/failure return type for parsing so callers handle both outcomes explicitly and the compiler checks every branch. Failures carry only a `MoneyParseFailureCode` without echoing raw input text.
- `packages/rating_core/lib/src/money/money_parser.dart`: Strictly parses text cells and Excel numeric cells into `Money` without ever throwing on bad data, rejecting ambiguous characters, mixed grouping separators, leading zeros, or noisy floating-point decimals. All failure checks run in a fixed precedence order before converting digits to integers.
- `packages/rating_core/test/money/money_test.dart`: Verifies `Money` bounds, overflow exceptions (including 64-bit `int` extremes), arithmetic, 1,000,000-row and 50,000-row sums, comparisons, equality, and canonical formatting.
- `packages/rating_core/test/money/money_format_test.dart`: Verifies that the three `MoneyFormat` presets construct cleanly and that every invalid separator or currency symbol configuration throws an `ArgumentError`.
- `packages/rating_core/test/money/money_parser_text_test.dart`: Tests valid text parsing across `dotDecimal`, `commaDecimal`, `plain`, and currency-symbol formats alongside all failure codes, precedence cases, and an exhaustive `switch` helper.
- `packages/rating_core/test/money/money_parser_number_test.dart`: Tests `parseNumber` for exact `int` values, out-of-range `int` boundaries, exact `double` decimals (`1234.56`, `0.07`), non-finite values, extreme exponents, and floating-point noise (`0.1 + 0.2`).
- `packages/rating_core/test/money/money_roundtrip_test.dart`: Runs a deterministic `Random(42)` round-trip check across boundary amounts and 10,000 random values in `[-10^12, 10^12]` through `plain`, `dotDecimal`, and `commaDecimal` formats.

## 2) Files created or changed
- Created:
  - `packages/rating_core/lib/src/money/money.dart`
  - `packages/rating_core/lib/src/money/money_format.dart`
  - `packages/rating_core/lib/src/money/money_parse_result.dart`
  - `packages/rating_core/lib/src/money/money_parser.dart`
  - `packages/rating_core/test/money/money_test.dart`
  - `packages/rating_core/test/money/money_format_test.dart`
  - `packages/rating_core/test/money/money_parser_text_test.dart`
  - `packages/rating_core/test/money/money_parser_number_test.dart`
  - `packages/rating_core/test/money/money_roundtrip_test.dart`
- Modified:
  - `packages/rating_core/lib/rating_core.dart`
  - `packages/rating_core/pubspec.yaml`
  - `packages/rating_core/pubspec.lock`
  - `DECISIONS.md`
  - `PROGRESS.md`

## 3) Commands run and their results
1. **Pre-flight checks:**
   - `git status` & `git log --oneline -5`: branch `main`, clean working tree, latest commit `c5b740e S02: CI workflow and guards`.
   - `flutter analyze`: exit `0` (`No issues found! (ran in 2.5s)`).
   - `flutter test`: exit `0` (`00:01 +14: All tests passed!`).
   - `dart run tool/guard_no_network.dart`: exit `0` (`No-network guard passed (3 Dart file(s), 2 pubspec(s) scanned).`).
   - `dart run tool/guard_data_files.dart`: exit `0` (`Data-file guard passed (52 candidate path(s) checked, 20 ignore self-check(s) passed).`).
   - In `packages/rating_core`: `dart analyze --fatal-infos` exit `0` (`No issues found!`), `dart test` exit `0` (`00:00 +1: All tests passed!`).
2. **Coverage measurement (in `packages/rating_core`):**
   - `dart test --coverage=coverage --branch-coverage`: exit `0` (`00:03 +36: All tests passed!`).
   - `dart run coverage:format_coverage --lcov --in=coverage --out=coverage/lcov.info --report-on=lib --packages=.dart_tool/package_config.json`: exit `0`.
   - LCOV summary (`packages/rating_core/coverage/lcov.info`):
     - `lib/src/money/money.dart`: `LF:42`, `LH:42` (100.0% lines); `26/26` `BRDA` branches hit (0 uncovered).
     - `lib/src/money/money_format.dart`: `LF:43`, `LH:43` (100.0% lines); `25/25` `BRDA` branches hit (0 uncovered).
     - `lib/src/money/money_parse_result.dart`: `LF:3`, `LH:3` (100.0% lines); `3/3` `BRDA` branches hit (0 uncovered).
     - `lib/src/money/money_parser.dart`: `LF:74`, `LH:74` (100.0% lines); `48/48` `BRDA` branches hit (0 uncovered).
     - **Total (`lib/src/money/`):** `162/162` lines (100.0%) and `102/102` recorded `BRDA` entries hit (100.0%).
   - `packages/rating_core/coverage/` is ignored by `.gitignore` (`coverage/`).
3. **Static code constraint searches:**
   - `Select-String -Path "packages/rating_core/lib/src/money/money.dart" -Pattern "double"`: no matches.
   - `Select-String -Path "packages/rating_core/lib/src/money/money_parser.dart" -Pattern "double"`:
     - `packages\rating_core\lib\src\money\money_parser.dart:141:      case final double doubleValue:`
     - `packages\rating_core\lib\src\money\money_parser.dart:142:        if (doubleValue.isNaN || doubleValue.isInfinite) {`
     - `packages\rating_core\lib\src\money\money_parser.dart:145:        final text = doubleValue.toString();`
     - `packages\rating_core\lib\src\money\money_parser.dart:147:          if (doubleValue.abs() >= 1) {`
     All 4 occurrences are strictly inside `MoneyParser.parseNumber`.
   - `Get-ChildItem -Path "packages/rating_core/lib" -Filter "*.dart" -Recurse | Select-String -Pattern "\.round\(|\.floor\(|\.ceil\(|\.truncate\(|\.toDouble\("`: no matches.
   - `Get-ChildItem -Path "packages/rating_core/lib" -Filter "*.dart" -Recurse | Select-String -Pattern "package:flutter|dart:io|dart:ui"`: no matches.
4. **Final verification after last edit (`DECISIONS.md` / `PROGRESS.md`):**
   - In `packages/rating_core`:
     - `dart pub get --enforce-lockfile`: exit `0` (`Got dependencies!`).
     - `dart analyze --fatal-infos`: exit `0` (`No issues found!`).
     - `dart format --output=none --set-exit-if-changed .`: exit `0` (`Formatted 11 files (0 changed) in 0.04 seconds.`).
     - `dart test -r expanded`: exit `0` (`00:00 +36: All tests passed!`, 36 tests).
     - `dart test -j 1 -r expanded`: exit `0` (`00:01 +36: All tests passed!`), including:
       - `00:00 +8: test\money\money_parser_number_test.dart: MoneyParser.parseNumber doubles rejects floating-point noise, extreme exponents, and non-finite` (covers `0.1 + 0.2`)
       - `00:00 +21: test\money\money_parser_text_test.dart: MoneyParser.parseText failures error precedence follows exact rule order` (covers precedence)
       - `00:01 +28: test\money\money_test.dart: Money arithmetic sum of 1,000,000 maximal parsed amounts equals 10^18 and +1 throws` (covers `10^6` and `10^6 + 1` sum)
   - In repo root:
     - `flutter pub get --enforce-lockfile`: exit `0` (`Got dependencies!`).
     - `flutter analyze`: exit `0` (`No issues found! (ran in 2.2s)`).
     - `flutter test`: exit `0` (`00:01 +14: All tests passed!`, 14 tests).
     - `dart run tool/guard_no_network.dart`: exit `0` (`No-network guard passed (7 Dart file(s), 2 pubspec(s) scanned).`).
     - `dart run tool/guard_data_files.dart`: exit `0` (`Data-file guard passed (61 candidate path(s) checked, 20 ignore self-check(s) passed).`).
5. **Post-commit git verification:**
   - `git commit -m "S03: Money type and strict parser"`: pre-commit hook ran and passed (`Data-file guard passed (14 candidate path(s) checked, 20 ignore self-check(s) passed).`, `No-network guard passed (7 Dart file(s), 2 pubspec(s) scanned).`); committed `[main ce172f8] S03: Money type and strict parser`.
   - `git diff --stat HEAD~1`: 14 files changed (`DECISIONS.md`, `PROGRESS.md`, `packages/rating_core/...` only; nothing under `documents/`, `lib/`, or `tool/`).
   - `git status`: `On branch main`, `nothing to commit, working tree clean` (local `main` is ahead of `origin/main` by 1 commit, not pushed).

## 4) Decisions made
- **D-013:** `Money` is an `int` of minor units (2 decimal digits), parse limit `10^12` (`10,000,000,000.00`), arithmetic bound `10^18` throwing `MoneyOverflowException`. Confirmed.
- **D-014:** Strict parser rules pending real FinSoft data (no `+`, no parentheses, no Unicode minus, no mixed thousands separators, no leading zeros, 1–2 decimal digits required when decimal separator present, case-sensitive configured currency symbols, `"-0.00"` -> zero, code-only failures). Assumed.
- **D-015:** Numeric (`double`) cells convert via Dart's shortest round-trip text (`toString()`) and reject `>2` decimals (`0.1 + 0.2` -> `tooManyDecimalDigits`) rather than rounding; revisit at S19/S31 with real FinSoft files. Assumed.
- **D-016:** Pinned dev dependency `coverage: 1.16.2` in `packages/rating_core` only to measure test coverage. Confirmed.

## 5) Open questions
None.

## 6) Next step
S04 Name key and Azerbaijani collation
