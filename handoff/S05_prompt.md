STEP S05 of 36: Domain types (rating_core)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S03 built `Money` and `MoneyParser`, and S04 built `nameKey` and `AzerbaijaniCollation`. This step defines all immutable core domain value objects, entities, settings, issues, and result models inside `packages/rating_core`. Validation, ranking, and reconciliation in S06–S08 will consume these types directly. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md, and the blueprint sections on ranking rules, money safety and validation, reading the FinSoft export, and errors, recovery and backups. Use section names, not numbers.

GOAL
Clean, immutable domain types (`Result<T, E>`, `LocalDate`, `Employee`, `EmployeeAlias`, `RosterSnapshot`, `RawSaleRow`, `StructuralFlags`, `DayInput`, `IssueSeverity`, `ValidationIssueCode`, `IssueResolution`, `ValidationIssue`, `RatingSettings`, `RankedEmployeeRow`, `RowAccounting`, `MoneyAccounting`, `ReconciliationReport`, and `RankingResult`) with structural validation and unit tests. No business algorithms yet (no validation engine, no ranking algorithm). No UI, no database, no user-facing text.

HARD RULES FOR THIS STEP
- Pure Dart in `packages/rating_core/lib`: no Flutter, no `dart:io`, no network, no `dart:core` `DateTime` anywhere in domain code (dates are calendar-only `YYYY-MM-DD`).
- No `double` anywhere in `packages/rating_core/lib/src/domain/` (`Money` only).
- No user-facing text anywhere. Issues carry `ValidationIssueCode` + typed `Map<String, String>` parameters only.
- Wrap all list, set, and map fields on immutable domain classes with `List.unmodifiable` / `Set.unmodifiable` / `Map.unmodifiable`.
- No new dependencies.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S04 ticked and `"Current step: S05"`. Tree must be clean and branch must be `main`. If not, stop and report.
2. Run all repo-root and `packages/rating_core` baseline checks (`flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart`, `dart analyze --fatal-infos`, `dart test`).

FILES TO CREATE OR CHANGE (all under packages/rating_core except docs)
- `packages/rating_core/lib/src/domain/result.dart`
- `packages/rating_core/lib/src/domain/local_date.dart`
- `packages/rating_core/lib/src/domain/employee.dart`
- `packages/rating_core/lib/src/domain/sale_row.dart`
- `packages/rating_core/lib/src/domain/validation_issue.dart`
- `packages/rating_core/lib/src/domain/rating_settings.dart`
- `packages/rating_core/lib/src/domain/ranking_result.dart`
- `packages/rating_core/lib/rating_core.dart` (export all domain types)
- `packages/rating_core/test/domain/local_date_test.dart`
- `packages/rating_core/test/domain/domain_types_test.dart`

SPECIFICATION

1) `Result<T, E>` (`result.dart`)
- Sealed class `Result<T, E>` with `Ok<T, E>(this.value)` and `Err<T, E>(this.error)`.
- Helpers: `bool get isOk`, `bool get isErr`, `R when<R>({required R Function(T) ok, required R Function(E) err})`.

2) `LocalDate` (`local_date.dart`)
- `final class LocalDate implements Comparable<LocalDate>`:
  - `final int year, month, day;`
  - Validating constructor `LocalDate(this.year, this.month, this.day)` throwing `ArgumentError` if `year < 1 || year > 9999`, `month < 1 || month > 12`, or `day < 1 || day > daysInMonth(year, month)` (Gregorian leap-year rule: divisible by 4, except 100 unless 400).
  - `static LocalDate? tryParse(String input)` accepting ONLY `YYYY-MM-DD` (exact 10 chars, ASCII digits at positions 0..3, 5..6, 8..9, hyphens at 4 and 7, valid calendar date).
  - `String toIsoString()` -> `'YYYY-MM-DD'` (zero-padded); `toString()` returns `toIsoString()`; value equality, `hashCode`, `compareTo`, `<`, `>`, `<=`, `>=`.

3) `Employee`, `EmployeeAlias`, & `RosterSnapshot` (`employee.dart`)
- `final class Employee`: `id` (non-empty String, validated via `ArgumentError`), `fullName` (normalized via `normalizeDisplayName`; non-empty and not `isDisplayNameTooLong`, validated via `ArgumentError`), `externalId` (`String?`), `isActive` (`bool`), computed `String get nameKey => buildNameKey(fullName)`.
- `final class EmployeeAlias`: `id` (non-empty), `employeeId` (non-empty), `aliasName` (non-empty after `normalizeDisplayName`), computed `String get aliasKey => buildNameKey(aliasName)`.
- `final class RosterSnapshot`: unmodifiable `List<Employee> employees` and `List<EmployeeAlias> aliases`.

4) `RawSaleRow`, `StructuralFlags`, & `DayInput` (`sale_row.dart`)
- `enum RowKind { data, blank, totalOrSubtotal, invalidStructure }`
- `final class CellLocation`: `sheet` (`String`), `row` (`int`, 1-based, `>= 1` validated), `column` (`String?`).
- `final class RawSaleRow`:
  - `rowIndex` (1-based, `>= 1`), `location` (`CellLocation`), `kind` (`RowKind`)
  - Optional parsed/raw fields: `date` (`LocalDate?`), `rawDateText` (`String?`), `employeeName` (`String?`), `employeeExternalId` (`String?`), `saleId` (`String?`), `status` (`String?`), `amount` (`Money?`), `rawAmountText` (`String?`), `parseFailureCode` (`MoneyParseFailureCode?`), `hasUncachedFormula` (`bool`, default `false`).
- `final class StructuralFlags`: `hiddenSheets` (`List<String>`), `hiddenRows` (`List<int>`), `hiddenColumns` (`List<String>`), `activeFilters` (`bool`), `mergedCellsInData` (`bool`), `missingStatusColumn` (`bool`).
- `final class DayInput`: `selectedDate` (`LocalDate?`), `rows` (`List<RawSaleRow>`), `structuralFlags` (`StructuralFlags`), `sourceSha256` (`String?`).

5) `ValidationIssue` & codes (`validation_issue.dart`)
- `enum IssueSeverity { blocking, needsConfirmation, info }`
- `enum ValidationIssueCode`:
  - Blocking: `unreadableFile`, `missingRequiredColumn`, `missingDateSelection`, `multipleDatesPresent`, `unparseableAmount`, `unparseableDate`, `uncachedFormula`, `invalidRowStructure`, `missingEmployeeName`, `employeeNameTooLong`, `unresolvedEmployee`, `ambiguousEmployeeMatch`, `repeatedSaleId`, `reconciliationMismatch`, `totalRowMismatch`
  - Needs confirmation: `negativeAmount`, `zeroAmount`, `overRowCeiling`, `possibleDuplicateRow`, `hiddenStructure`, `activeFilterOrMergedCells`, `emptyDataFile`, `missingStatusColumn`, `inactiveEmployeeWithSales`, `userExcludedRow`
  - Info: `excludedByStatus`, `excludedByDate`, `blankRowsIgnored`, `totalRowsExcluded`
- `final class IssueResolution`: `issueId` (non-empty), `confirmed` (`bool`), `reason` (`String`), `mappedEmployeeId` (`String?`), `saveAlias` (`bool`), `excludeRow` (`bool`).
- `final class ValidationIssue`: `id` (non-empty), `code` (`ValidationIssueCode`), `severity` (`IssueSeverity`), `location` (`CellLocation?`), `params` (`Map<String, String>` — unmodifiable; codes/IDs/counts/canonical amounts only, never formatted prose), `rowIndex` (`int?`), `isResolved` (`bool`, default `false`).

6) `RatingSettings` (`rating_settings.dart`)
- `enum TieBreakerMode { azerbaijaniAlphabetThenId }`
- `final class RatingSettings`:
  - `approvedStatuses` (`Set<String>`, normalized via `.trim().toLowerCase()`, non-empty tokens; default `{'approved'}` configurable)
  - `perRowCeiling` (`Money`, non-negative validated; default `Money.fromMinorUnits(10000000)` = `100,000.00`)
  - `flagZeroAmounts` (`bool`, default `true`)
  - `tieBreakerMode` (`TieBreakerMode`, default `TieBreakerMode.azerbaijaniAlphabetThenId`)
  - `allowZeroSaleActiveEmployees` (`bool`, default `true`)
  - `resolutions` (`Map<String, IssueResolution>` keyed by `issueId`, unmodifiable)

7) `RankingResult` & `ReconciliationReport` (`ranking_result.dart`)
- `final class RankedEmployeeRow`: `rank` (`int`), `employeeId` (`String`), `displayName` (`String`), `total` (`Money`), `approvedRowCount` (`int`), `isActive` (`bool`).
- `final class RowAccounting`: `rowsRead`, `approvedCount`, `excludedStatusCount`, `excludedDateCount`, `blankCount`, `rejectedCount`, `userExcludedCount`, `totalRowCount`; `bool get isBalanced` returns `true` iff all counts are `>= 0` and `rowsRead == approvedCount + excludedStatusCount + excludedDateCount + blankCount + rejectedCount + userExcludedCount + totalRowCount`.
- `final class MoneyAccounting`: `approvedInputSum` (`Money`), `rankingTotalSum` (`Money`), `userExcludedSum` (`Money`), `fileReportedTotal` (`Money?`); `bool get isBalanced` returns `true` iff `approvedInputSum == rankingTotalSum + userExcludedSum`.
- `final class ReconciliationReport`: `rowAccounting`, `moneyAccounting`, `dualPathMatched` (`bool`), `invariantsPassed` (`bool`), `fileTotalMatched` (`bool?`, `null` when no total row exists in the file); `bool get allPassed` returns `rowAccounting.isBalanced && moneyAccounting.isBalanced && dualPathMatched && invariantsPassed && (fileTotalMatched ?? true)`.
- `final class RankingResult`: `runDate` (`LocalDate?`), `rankedRows` (`List<RankedEmployeeRow>`), `issues` (`List<ValidationIssue>`), `statusExclusionCounts` (`Map<String, int>`), `reconciliation` (`ReconciliationReport?`); `bool get canExport` returns `runDate != null && reconciliation != null && reconciliation!.allPassed && !issues.any((i) => i.severity == IssueSeverity.blocking || (i.severity == IssueSeverity.needsConfirmation && !i.isResolved))`.

TESTS
- `local_date_test.dart`: valid dates, leap-year `2024-02-29` and `2000-02-29` valid vs `2025-02-29` and `1900-02-29` invalid, `2026-13-01` / `2026-00-10` / `0000-01-01` invalid, malformed `'2026/12/02'` / `'2026-12-2'` / `'2026-12-02T00:00:00'` invalid, `toIsoString()`, ordering (`compareTo`, `<`, `>`, `<=`, `>=`), equality and `hashCode`.
- `domain_types_test.dart`: `Result.when` + `isOk`/`isErr`, `Employee.nameKey` / `EmployeeAlias.aliasKey` + validation errors, unmodifiable collections on `RosterSnapshot` / `StructuralFlags` / `DayInput` / `RatingSettings` / `RankingResult`, `RowAccounting.isBalanced`, `MoneyAccounting.isBalanced`, `ReconciliationReport.allPassed` (including `fileTotalMatched` true/false/null), `RankingResult.canExport` (blocked by blocking issue, blocked by unconfirmed `needsConfirmation`, allowed when confirmed + all reconciled), and `ValidationIssue` parameter isolation.

COVERAGE
Measure coverage on `lib/src/domain/` with `dart test --coverage=coverage --branch-coverage`; report line and branch percentages (target >= 95% line coverage).

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-019`: Calendar dates in core use strict `LocalDate` (`YYYY-MM-DD`, years `1..9999`, no `DateTime` or timezone/UTC conversion). Confirmed.
  - `D-020`: Core validation issues carry `ValidationIssueCode`, `IssueSeverity`, `CellLocation`, `isResolved`, and typed string parameters only; all Azerbaijani wording lives in the UI ARB layer. Confirmed.
- `PROGRESS.md`: tick S05 only after all acceptance checks pass; set `"Current step: S06"`.
- Doc comments (English) on every public type and member.

DO NOT
Implement validation/ranking algorithms yet (those belong to S06–S08). Add dependencies. Touch `lib/` (app), `tool/`, or `documents/`. Start S06.

ACCEPTANCE (paste each command's result in the report)
- `packages/rating_core`: `dart analyze --fatal-infos`, `dart test`, `dart format --output=none --set-exit-if-changed .`, `dart pub get --enforce-lockfile` pass.
- Repo root: `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- Search for `package:flutter|dart:io|dart:ui|DateTime` in `packages/rating_core/lib` returns nothing, and search for `double` in `packages/rating_core/lib/src/domain/` returns nothing.
- Coverage of `lib/src/domain/` reported.
- `git diff --stat HEAD~1` shows changes only in `packages/rating_core`, `DECISIONS.md`, `PROGRESS.md`.
- `git status` clean after commit `"S05: Domain types"` on `main`.

Now write your 5-line plan, do the step, and write the full report (matching AGENTS.md's report format) to `handoff/S05_report.md` (and also reply with a brief confirmation in chat).
