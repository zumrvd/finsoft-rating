# Step S06 Report — Row validation and issue rules (`rating_core`)

## 1) Done
- Implemented `ApprovedSale` and `ValidatedDay` in `packages/rating_core/lib/src/validation/validated_day.dart` with unmodifiable collections, exact integer `Money` summation (`approvedInputSum`), and `hasBlockingIssues` / `hasUnconfirmedIssues` helpers.
- Implemented pure `validateDay(DayInput input, RosterSnapshot roster, RatingSettings settings)` in `packages/rating_core/lib/src/validation/day_validator.dart` covering:
  - Roster sanity checks (duplicate active `nameKey` and ambiguous `EmployeeAlias` mappings).
  - Structural workbook confirmation gates (`hiddenStructure`, `activeFilterOrMergedCells`, `missingStatusColumn`).
  - Non-data row classification (`RowKind.blank`, `RowKind.totalOrSubtotal` with total cross-consistency/formula/amount validation, `RowKind.invalidStructure`, and `emptyDataFile`).
  - Date discovery, `selectedDate` precedence, `multipleDatesPresent` / `missingDateSelection` blocking rules, and `excludedByDate` tracking.
  - Status filtering (`missingStatusColumnToken` fallback when status column is absent, sorted `excludedByStatus` summaries, zero monetary summation of excluded statuses).
  - Row-level uncached formula / unparseable amount checks, employee resolution (`externalId` without name fallback, `nameKey` + confirmed aliases, active-before-inactive matching, ambiguity blocking, operator mapping/exclusion, `inactiveEmployeeWithSales`), amount confirmation flags (`negativeAmount`, `zeroAmount` gated by `flagZeroAmounts`, `overRowCeiling`), `repeatedSaleId` (blocking), `possibleDuplicateRow` (`needsConfirmation` with optional `excludeRow`), and `needsConfirmation` reason validation.
  - Exact single-bucket `RowAccounting` partition (`rowAccounting.isBalanced` always `true`).
- Exported `day_validator.dart` and `validated_day.dart` from `packages/rating_core/lib/rating_core.dart`.
- Added unit tests in `packages/rating_core/test/validation/day_validator_test.dart` covering all rules, deterministic issue IDs, unmodifiable collections, and `rowAccounting.isBalanced`.
- Recorded `D-021` in `DECISIONS.md`, ticked S06 and advanced `Current step: S07` in `PROGRESS.md`, and committed on `main` (`d515c92`).

## 2) Files created or changed
- **Created** `packages/rating_core/lib/src/validation/validated_day.dart`: Defines `ApprovedSale` (a single validated, employee-resolved sale row ready for later ranking) and `ValidatedDay` (the immutable validation output holding approved sales, issues, excluded status counts, row accounting, and user-excluded totals). Every collection is wrapped unmodifiably and monetary sums use integer `Money` minor units only.
- **Created** `packages/rating_core/lib/src/validation/day_validator.dart`: Implements the pure `validateDay` engine that inspects roster sanity, workbook structural flags, row kinds, dates, statuses, employee identities, amounts, and duplicate rules in deterministic order. It emits stable machine-readable issue IDs and assigns every input row to exactly one `RowAccounting` bucket without guessing or dropping data.
- **Created** `packages/rating_core/test/validation/day_validator_test.dart`: Exercises every validation rule, issue severity, deterministic ID, operator resolution path, and accounting invariant using synthetic Azerbaijani mock names and amounts. Every test verifies `rowAccounting.isBalanced == true`.
- **Changed** `packages/rating_core/lib/rating_core.dart`: Exported `src/validation/day_validator.dart` and `src/validation/validated_day.dart`.
- **Changed** `DECISIONS.md`: Added `D-021`.
- **Changed** `PROGRESS.md`: Marked `S06` complete and updated `Current step: S07`.

## 3) Commands run and their results
- `Set-Location packages/rating_core; dart test --coverage=coverage --branch-coverage` + `dart run coverage:format_coverage --lcov --in=coverage --out=coverage/lcov.info --report-on=lib --check-ignore`:
  - All 94 tests passed.
  - Coverage on `packages/rating_core/lib/src/validation/`:
    - `day_validator.dart`: 418/418 lines (100.0%), 111/111 branches (100.0%).
    - `validated_day.dart`: 19/19 lines (100.0%), 11/11 branches (100.0%).
    - Combined `lib/src/validation/`: 437/437 lines (100.0%), 122/122 branches (100.0%).
- `Set-Location packages/rating_core; dart format --output=none --set-exit-if-changed .; dart analyze --fatal-infos; dart test; dart pub get --enforce-lockfile` (after final edits):
  - Exit code `0`: 29 files formatted (0 changed), 0 analyzer issues, 94/94 tests passed, lockfile enforced cleanly.
- `flutter analyze; flutter test; dart run tool/guard_no_network.dart; dart run tool/guard_data_files.dart` (after final edits):
  - Exit code `0`: 0 analyzer issues, 14/14 root tests passed, no-network guard passed (19 Dart files, 2 pubspecs), data-file guard passed (79 candidate paths, 20 ignore self-checks).
- Pure Dart & no-`double` grep checks on `packages/rating_core/lib` and `packages/rating_core/lib/src/validation/`:
  - Exit code `0` with zero matches for `package:flutter`, `dart:io`, `dart:ui`, `DateTime`, or `double`.
- `git commit -m "S06: Row validation and issue rules"; git diff --stat HEAD~1; git status`:
  - Exit code `0`: Committed `d515c92` on `main` (6 files changed under `packages/rating_core`, `DECISIONS.md`, `PROGRESS.md`), working tree clean.

## 4) Decisions made
- **D-021** (Confirmed in `DECISIONS.md`): Locked deterministic issue ID formats (`code:global`, `excludedByStatus:<token>`, `ambiguousEmployeeMatch:roster:<key>`, `code:row:<rowIndex>`), `saleId` uniqueness as `blocking` vs `(employeeId, date, status, amount)` duplicate heuristic as `needsConfirmation` (with optional operator `excludeRow`), non-fallback when `externalId` is provided, and mandatory non-empty reason for all confirmations and row exclusions.

## 5) Open questions
- None.

## 6) Next step
S07 Ranking v1
