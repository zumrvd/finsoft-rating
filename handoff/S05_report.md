# S05 Report: Domain Types (`rating_core`)

## 1) Done
Implemented all immutable pure-Dart core domain types, structural validations, and unit tests in `packages/rating_core` in commit `b57c3ca` (`"S05: Domain types"`), with zero new dependencies, zero `double` values, zero `DateTime` usage, zero Flutter/IO/network imports, and zero user-facing text:

- **`Result<T, E>` (`result.dart`):** Sealed `Result<T, E>` with `Ok<T, E>(this.value)`, `Err<T, E>(this.error)`, `isOk`, `isErr`, `when`, and value equality/hashCode.
- **`LocalDate` (`local_date.dart`):** Calendar-only `YYYY-MM-DD` date (`year` `1..9999`, Gregorian leap-year validation via `isLeapYear` and `daysInMonth`, strict 10-character `tryParse`, `toIsoString()`, `compareTo`, `<`, `>`, `<=`, `>=`, equality/hashCode).
- **Roster types (`employee.dart`):** `Employee` (non-empty `id`, display-normalized & length-validated `fullName`, optional `externalId`, `isActive`, `nameKey`), `EmployeeAlias` (non-empty `id` and `employeeId`, display-normalized non-empty `aliasName`, `aliasKey`), and `RosterSnapshot` with unmodifiable `employees` and `aliases` lists.
- **Sale input types (`sale_row.dart`):** `RowKind`, 1-based `CellLocation`, `RawSaleRow`, `StructuralFlags` (unmodifiable hidden sheets/rows/columns), and `DayInput` (unmodifiable `rows`, `structuralFlags`, optional `selectedDate` and `sourceSha256`).
- **Validation issue types (`validation_issue.dart`):** `IssueSeverity`, `ValidationIssueCode` (all blocking, needs-confirmation, and info codes), `IssueResolution`, and `ValidationIssue` (non-empty `id`, 1-based optional `rowIndex`, unmodifiable `params`, `isResolved`).
- **Settings (`rating_settings.dart`):** `TieBreakerMode` and `RatingSettings` (normalized non-empty `approvedStatuses`, non-negative `perRowCeiling` defaulting to `100,000.00`, `flagZeroAmounts`, `allowZeroSaleActiveEmployees`, and key-validated unmodifiable `resolutions`).
- **Ranking & reconciliation outputs (`ranking_result.dart`):** `RankedEmployeeRow`, `RowAccounting.isBalanced`, `MoneyAccounting.isBalanced`, `ReconciliationReport.allPassed` (handling `fileTotalMatched` `true`/`false`/`null`), and `RankingResult` with unmodifiable collections and `canExport`.
- **Exports, Tests & Coverage:** Exported all domain files from `packages/rating_core/lib/rating_core.dart` and added unit tests in `local_date_test.dart` and `domain_types_test.dart` (73 total tests passing in `packages/rating_core`), achieving 100.0% line coverage (`250/250`) and 100.0% recorded `BRDA` branch coverage (`102/102`) across `lib/src/domain/`.
- **Docs:** Added `D-019` and `D-020` to `DECISIONS.md`, ticked `S05` in `PROGRESS.md`, and set `Current step: S06`.

### Plain-language explanations of new files
- `packages/rating_core/lib/src/domain/result.dart`: Defines a generic `Result<T, E>` wrapper with `Ok` and `Err` subtypes so fallible core operations return explicit success or failure outcomes without throwing unchecked exceptions. It includes `isOk`, `isErr`, and `when` helpers for exhaustive handling.
- `packages/rating_core/lib/src/domain/local_date.dart`: Represents a calendar-only `YYYY-MM-DD` date without time-of-day or timezone offsets, preventing local clock shifts from changing run dates. It enforces Gregorian leap-year rules, validates strict 10-character ISO strings, and supports sorting and comparison operators.
- `packages/rating_core/lib/src/domain/employee.dart`: Models `Employee`, `EmployeeAlias`, and `RosterSnapshot` for matching imported names against the office roster. It normalizes display names, rejects empty IDs or oversized names, computes deterministic `nameKey`/`aliasKey` values, and freezes roster lists as unmodifiable.
- `packages/rating_core/lib/src/domain/sale_row.dart`: Holds the raw parsed spreadsheet inputs (`RowKind`, `CellLocation`, `RawSaleRow`, `StructuralFlags`, and `DayInput`) passed into core validation and ranking. It enforces 1-based cell/row coordinates and wraps all structural and row collections as unmodifiable.
- `packages/rating_core/lib/src/domain/validation_issue.dart`: Defines severity levels, machine-readable `ValidationIssueCode` enum values, `ValidationIssue`, and operator `IssueResolution` decisions. Issues store typed string parameter maps only so user-facing Azerbaijani prose stays exclusively in the UI localization layer.
- `packages/rating_core/lib/src/domain/rating_settings.dart`: Stores configurable rules for a rating run, including approved status tokens, the per-row amount ceiling (`100,000.00` default), tie-breaker mode, zero-amount/zero-sale flags, and operator resolutions. It normalizes status tokens to lowercase, validates non-negative ceilings, and ensures resolution map keys match `issueId`.
- `packages/rating_core/lib/src/domain/ranking_result.dart`: Defines `RankedEmployeeRow`, `RowAccounting`, `MoneyAccounting`, `ReconciliationReport`, and `RankingResult` to represent the final output and export-readiness gate. Its `isBalanced`, `allPassed`, and `canExport` getters enforce exact row/money conservation and block export whenever unresolved or blocking issues exist.
- `packages/rating_core/test/domain/local_date_test.dart`: Verifies `LocalDate` construction, Gregorian leap-year rules (`2024`/`2000` vs `2025`/`1900`), strict `YYYY-MM-DD` parsing rejection of malformed strings, ISO formatting, equality, and ordering operators.
- `packages/rating_core/test/domain/domain_types_test.dart`: Verifies `Result` helpers and equality, employee/alias normalization and validation errors, unmodifiable collection guards across domain types, `RowAccounting`/`MoneyAccounting`/`ReconciliationReport` balance checks, and `RankingResult.canExport` gating rules.

## 2) Files created or changed
- Created:
  - `packages/rating_core/lib/src/domain/result.dart`
  - `packages/rating_core/lib/src/domain/local_date.dart`
  - `packages/rating_core/lib/src/domain/employee.dart`
  - `packages/rating_core/lib/src/domain/sale_row.dart`
  - `packages/rating_core/lib/src/domain/validation_issue.dart`
  - `packages/rating_core/lib/src/domain/rating_settings.dart`
  - `packages/rating_core/lib/src/domain/ranking_result.dart`
  - `packages/rating_core/test/domain/local_date_test.dart`
  - `packages/rating_core/test/domain/domain_types_test.dart`
- Modified:
  - `packages/rating_core/lib/rating_core.dart`
  - `DECISIONS.md`
  - `PROGRESS.md`

## 3) Commands run and their results
1. **Pre-flight checks:**
   - `git status`: `On branch main`, `nothing to commit, working tree clean`.
   - `git log --oneline -5`: latest commit `492be12 S04: Name key and Azerbaijani collation`.
   - `flutter analyze`: exit `0` (`No issues found! (ran in 2.3s)`).
   - `flutter test`: exit `0` (`00:01 +14: All tests passed!`).
   - `dart run tool/guard_no_network.dart`: exit `0` (`No-network guard passed (10 Dart file(s), 2 pubspec(s) scanned).`).
   - `dart run tool/guard_data_files.dart`: exit `0` (`Data-file guard passed (67 candidate path(s) checked, 20 ignore self-check(s) passed).`).
   - `Set-Location "packages/rating_core"; dart analyze --fatal-infos; dart test`: exit `0` (`No issues found!`, `00:00 +58: All tests passed!`).
2. **Coverage measurement (in `packages/rating_core` after final code/test edit):**
   - `dart test --coverage=coverage --branch-coverage`: exit `0` (`00:05 +73: All tests passed!`).
   - `dart run coverage:format_coverage --lcov --in=coverage --out=coverage/lcov.info --report-on=lib --packages=.dart_tool/package_config.json`: exit `0`.
   - LCOV summary (`lib/src/domain/`):
     - `lib/src/domain/employee.dart`: `LF:47`, `LH:47` (100.0% lines); `19/19` `BRDA` branches hit (100.0%).
     - `lib/src/domain/local_date.dart`: `LF:69`, `LH:69` (100.0% lines); `30/30` `BRDA` branches hit (100.0%).
     - `lib/src/domain/ranking_result.dart`: `LF:52`, `LH:52` (100.0% lines); `15/15` `BRDA` branches hit (100.0%).
     - `lib/src/domain/rating_settings.dart`: `LF:25`, `LH:25` (100.0% lines); `10/10` `BRDA` branches hit (100.0%).
     - `lib/src/domain/result.dart`: `LF:22`, `LH:22` (100.0% lines); `14/14` `BRDA` branches hit (100.0%).
     - `lib/src/domain/sale_row.dart`: `LF:24`, `LH:24` (100.0% lines); `9/9` `BRDA` branches hit (100.0%).
     - `lib/src/domain/validation_issue.dart`: `LF:11`, `LH:11` (100.0% lines); `5/5` `BRDA` branches hit (100.0%).
     - **Total (`lib/src/domain/`):** `250/250` lines (100.0%) and `102/102` recorded `BRDA` branches hit (100.0%).
3. **Pattern scans:**
   - `Get-ChildItem -Path "packages/rating_core/lib" -Filter "*.dart" -Recurse | Select-String -Pattern "package:flutter|dart:io|dart:ui|DateTime"`: exit `0`, no output (0 matches).
   - `Get-ChildItem -Path "packages/rating_core/lib/src/domain" -Filter "*.dart" -Recurse | Select-String -Pattern "double"`: exit `0`, no output (0 matches).
4. **Final verification after last edit (`DECISIONS.md` / `PROGRESS.md`):**
   - In `packages/rating_core`:
     - `dart pub get --enforce-lockfile`: exit `0` (`Got dependencies!`).
     - `dart analyze --fatal-infos`: exit `0` (`No issues found!`).
     - `dart format --output=none --set-exit-if-changed .`: exit `0` (`Formatted 26 files (0 changed) in 0.10 seconds.`).
     - `dart test`: exit `0` (`00:00 +73: All tests passed!`, 73 tests).
   - In repo root:
     - `flutter analyze`: exit `0` (`No issues found! (ran in 2.2s)`).
     - `flutter test`: exit `0` (`00:01 +14: All tests passed!`, 14 tests).
     - `dart run tool/guard_no_network.dart`: exit `0` (`No-network guard passed (17 Dart file(s), 2 pubspec(s) scanned).`).
     - `dart run tool/guard_data_files.dart`: exit `0` (`Data-file guard passed (76 candidate path(s) checked, 20 ignore self-check(s) passed).`).
5. **Post-commit git verification:**
   - `git commit -m "S05: Domain types"`: pre-commit hook passed (`Data-file guard passed (12 candidate path(s) checked, 20 ignore self-check(s) passed).`, `No-network guard passed (17 Dart file(s), 2 pubspec(s) scanned).`); committed `[main b57c3ca] S05: Domain types`.
   - `git diff --stat HEAD~1`: 12 files changed (`DECISIONS.md`, `PROGRESS.md`, `packages/rating_core/lib/rating_core.dart`, `packages/rating_core/lib/src/domain/*`, `packages/rating_core/test/domain/*`; nothing under `lib/`, `tool/`, or `documents/`).
   - `git status`: `On branch main`, `nothing to commit, working tree clean`.

## 4) Decisions made
- **D-019:** Calendar dates in core use strict `LocalDate` (`YYYY-MM-DD`, years `1..9999`, no `DateTime` or timezone/UTC conversion). Confirmed.
- **D-020:** Core validation issues carry `ValidationIssueCode`, `IssueSeverity`, `CellLocation`, `isResolved`, and typed string parameters only; all Azerbaijani wording lives in the UI ARB layer. Confirmed.

## 5) Open questions
None.

## 6) Next step
S06 Row validation and issue rules
