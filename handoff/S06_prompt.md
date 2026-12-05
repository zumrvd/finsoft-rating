STEP S06 of 36: Row validation and issue rules (rating_core)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S05 defined the domain types, `ValidationIssueCode`, and `DayInput`. This step builds the deterministic row-classification, date/status filtering, employee resolution, and validation issue engine inside `packages/rating_core`. It produces exact approved rows, exclusion counts, and issues without guessing. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md, and the blueprint sections on ranking rules, money safety and validation (severities and duplicate/date/amount rules), and reading the FinSoft export. Use section names, not numbers.

GOAL
Pure `validateDay(DayInput input, RosterSnapshot roster, RatingSettings settings)` returning a structured `ValidatedDay` (classified/approved rows, excluded sums/counts, status histogram, and deterministic `ValidationIssue` list). No ranking/sorting yet (S07). No UI, no files, no database, no user-facing text.

HARD RULES FOR THIS STEP
- Pure Dart in `packages/rating_core/lib`: no Flutter, no `dart:io`, no network, no `double`, no `DateTime`.
- Fail closed and no silent guessing: unresolved names, ambiguous `nameKey` (>1 active/alias match), duplicate active roster keys, multiple dates without `selectedDate`, unparseable amounts/dates, and uncached formulas emit exact `blocking` issues.
- Repeated `saleId` (when non-empty) is `blocking`. Duplicate-looking rows (same employee + date + status + amount) emit `possibleDuplicateRow` (`needsConfirmation`) and are NEVER auto-removed unless explicitly excluded by an operator resolution (`excludeRow: true` with `confirmed: true` and non-empty `reason`).
- Every read row in `input.rows` must have **exactly one fate** in `RowAccounting`, so `rowAccounting.isBalanced` is ALWAYS `true` (even on blocked/empty runs).
- Issue IDs must be deterministic (derived from issue code + scope/rowIndex/key) so UI `IssueResolution` mappings stay stable across re-runs of the same input.
- All collections on `ValidatedDay` must be unmodifiable.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S05 ticked and `"Current step: S06"`. Tree must be clean and branch must be `main`.
2. Run all repo-root and `packages/rating_core` baseline checks (`flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart`, `dart analyze --fatal-infos`, `dart test`).

FILES TO CREATE OR CHANGE (all under packages/rating_core except docs)
- `packages/rating_core/lib/src/validation/validated_day.dart`
- `packages/rating_core/lib/src/validation/day_validator.dart`
- `packages/rating_core/lib/rating_core.dart` (export validator & `ValidatedDay`)
- `packages/rating_core/test/validation/day_validator_test.dart`

SPECIFICATION

1) `ValidatedDay` (`validated_day.dart`)
- `final class ApprovedSale`: `rowIndex` (`int`, >= 1), `location` (`CellLocation`), `employeeId` (`String`), `date` (`LocalDate`), `saleId` (`String?`), `status` (`String`), `amount` (`Money`).
- `final class ValidatedDay`:
  - `effectiveDate` (`LocalDate?`)
  - `approvedSales` (`List<ApprovedSale>`, unmodifiable)
  - `fileReportedTotal` (`Money?`)
  - `issues` (`List<ValidationIssue>`, unmodifiable)
  - `statusExclusionCounts` (`Map<String, int>`, unmodifiable)
  - `rowAccounting` (`RowAccounting`)
  - `userExcludedAmount` (`Money`)
  - `Money get approvedInputSum` (`Money.sum(approvedSales.map((s) => s.amount)) + userExcludedAmount`)
  - `bool get hasBlockingIssues`
  - `bool get hasUnconfirmedIssues`

2) Deterministic Issue ID Scheme
Use predictable IDs so resolutions match across re-runs:
- Global/file-level issues: `'${code.name}:global'` (e.g. `'hiddenStructure:global'`, `'activeFilterOrMergedCells:global'`, `'emptyDataFile:global'`, `'missingStatusColumn:global'`, `'multipleDatesPresent:global'`, `'missingDateSelection:global'`, `'blankRowsIgnored:global'`, `'totalRowsExcluded:global'`, `'excludedByDate:global'`).
- Status-exclusion summary per status token: `'excludedByStatus:$normalizedStatus'`.
- Roster-level ambiguity: `'ambiguousEmployeeMatch:roster:$key'`.
- Inactive employee summary/flag: `'inactiveEmployeeWithSales:row:$rowIndex'` (or per employee; keep row-scoped `'...:row:$rowIndex'` so each offending row has exact `CellLocation`).
- Row-scoped issues: `'${code.name}:row:$rowIndex'` (e.g. `'unresolvedEmployee:row:8'`, `'possibleDuplicateRow:row:12'`, `'negativeAmount:row:5'`, `'zeroAmount:row:6'`, `'overRowCeiling:row:7'`, `'repeatedSaleId:row:9'`, `'unparseableAmount:row:4'`, `'unparseableDate:row:3'`, `'uncachedFormula:row:2'`, `'invalidRowStructure:row:10'`, `'missingEmployeeName:row:11'`, `'employeeNameTooLong:row:12'`, `'userExcludedRow:row:8'`).

3) `validateDay(DayInput input, RosterSnapshot roster, RatingSettings settings)` (`day_validator.dart`)
Execute deterministically in this order (`rowsRead = input.rows.length`, every row assigned to exactly ONE bucket):

a. **Roster sanity:**
   - Detect duplicate `nameKey` among active employees (`ambiguousEmployeeMatch`, `blocking`, `'ambiguousEmployeeMatch:roster:$nameKey'`).
   - Detect `EmployeeAlias` entries whose `aliasKey` maps to >1 distinct employee (`ambiguousEmployeeMatch`, `blocking`, `'ambiguousEmployeeMatch:roster:$aliasKey'`).

b. **Structural flags:**
   - If `hiddenSheets`, `hiddenRows`, or `hiddenColumns` is non-empty -> `hiddenStructure` (`needsConfirmation`, params include counts/names).
   - If `activeFilters` or `mergedCellsInData` is true -> `activeFilterOrMergedCells` (`needsConfirmation`).
   - If `missingStatusColumn` is true -> `missingStatusColumn` (`needsConfirmation`).

c. **Classify non-data rows (`RowKind.blank`, `RowKind.totalOrSubtotal`, `RowKind.invalidStructure`):**
   - `RowKind.blank` -> `blankCount++`. Emit `blankRowsIgnored` (`info`) if `blankCount > 0`.
   - `RowKind.totalOrSubtotal` -> `totalRowCount++`. Never count as sales. If `hasUncachedFormula` -> emit `uncachedFormula` (`blocking`). Else if `amount == null` -> emit `unparseableAmount` (`blocking`). Else if `fileReportedTotal == null`, set `fileReportedTotal = amount`; else if `amount != fileReportedTotal`, emit `totalRowMismatch` (`blocking`). Emit `totalRowsExcluded` (`info`) if `totalRowCount > 0`.
   - `RowKind.invalidStructure` -> `rejectedCount++`, emit blocking issue (`uncachedFormula` if `hasUncachedFormula`, else `unparseableAmount` if `parseFailureCode != null`, else `invalidRowStructure`).
   - Check remaining `RowKind.data` rows: if there are zero `RowKind.data` rows -> emit `emptyDataFile` (`needsConfirmation`).

d. **Date discovery & filtering (on `RowKind.data` rows):**
   - Partition `RowKind.data` rows:
     - If `row.hasUncachedFormula && row.date == null && row.rawDateText != null` -> check date first: if `row.date == null`, emit `unparseableDate` (`blocking`, `rejectedCount++`), and do not process this row further.
     - Collect distinct valid `LocalDate`s across valid-date data rows.
   - Determine `effectiveDate`:
     - If `input.selectedDate != null` -> `effectiveDate = input.selectedDate`.
     - Else if distinct dates has length 1 -> `effectiveDate = distinctDates.single`.
     - Else if distinct dates has length > 1 -> `effectiveDate = null`, emit `multipleDatesPresent` (`blocking`, params include sorted ISO dates), and classify all remaining valid-date data rows under `rejectedCount` (cannot proceed without date selection).
     - Else (0 valid-date data rows, e.g. empty file) -> `effectiveDate = null`; if `input.selectedDate == null` and data rows were 0, emit `missingDateSelection` (`blocking`) so an empty run cannot export without a run date.
   - If `effectiveDate != null`:
     - Rows with `row.date != effectiveDate` -> `excludedDateCount++` (skip further checks on these rows). If `excludedDateCount > 0`, emit `excludedByDate` (`info`, params include count and `effectiveDate`).

e. **Status filtering (on rows matching `effectiveDate`):**
   - If `input.structuralFlags.missingStatusColumn` is true -> treat all date-matching rows as status-approved (using synthetic canonical status `'__missing_status__'`; export remains gated by `missingStatusColumn` confirmation in `needsConfirmation`).
   - Otherwise normalize `statusLabel = (row.status ?? '').trim().toLowerCase()`. If `!settings.approvedStatuses.contains(statusLabel)`:
     - `excludedStatusCount++`
     - `statusExclusionCounts[statusLabel] = (statusExclusionCounts[statusLabel] ?? 0) + 1`
     - Skip further checks on this row.
   - After scanning, emit one `excludedByStatus` (`info`) per excluded status token (in sorted key order) with count.

f. **Row-level formula, amount, and employee validation (on date+status-approved rows):**
   For each eligible row (tracking `Map<String, int>` for `saleId` occurrences and duplicate keys):
   1. If `row.hasUncachedFormula` -> emit `uncachedFormula` (`blocking`), `rejectedCount++`, continue.
   2. If `row.amount == null` -> emit `unparseableAmount` (`blocking`, params include `parseFailureCode?.name`), `rejectedCount++`, continue.
   3. **Employee resolution:**
      - If `row.employeeExternalId != null && row.employeeExternalId!.trim().isNotEmpty`:
        - Match against `roster.employees` by trimmed `externalId`. If >1 match -> `ambiguousEmployeeMatch` (`blocking`), `rejectedCount++`, continue. If 0 matches -> unresolved (do NOT silently fall back to name matching when an external ID was provided).
      - Else (no external ID):
        - Check `row.employeeName`: normalize via `normalizeDisplayName(row.employeeName ?? '')`.
        - If empty -> emit `missingEmployeeName` (`blocking`), `rejectedCount++`, continue.
        - If `isDisplayNameTooLong(normalized)` -> emit `employeeNameTooLong` (`blocking`), `rejectedCount++`, continue.
        - Compute `key = buildNameKey(normalized)`.
        - Match active employees by `nameKey == key`, plus confirmed `roster.aliases` (`aliasKey == key`) pointing to active employees. If >1 distinct employee matches -> `ambiguousEmployeeMatch` (`blocking`), `rejectedCount++`, continue.
        - If 0 active matches, check inactive employees (by `nameKey == key` or alias). If >1 distinct inactive employee matches -> `ambiguousEmployeeMatch` (`blocking`), `rejectedCount++`, continue.
      - If still unresolved:
        - Check `settings.resolutions['unresolvedEmployee:row:${row.rowIndex}']`:
          - If `excludeRow == true && confirmed && reason.trim().isNotEmpty` -> `userExcludedCount++`, `userExcludedAmount += row.amount!`, emit `userExcludedRow` (`needsConfirmation`, `isResolved: true`), continue.
          - Else if `confirmed && mappedEmployeeId != null` and `mappedEmployeeId` exists in `roster.employees` -> resolve to that employee (note: do not treat unconfirmed mapping as resolved).
          - Else -> emit `unresolvedEmployee` (`blocking`, params include normalized name/key, `row`, and canonical `amount`), `rejectedCount++`, continue.
      - If resolved employee has `isActive == false` -> emit `inactiveEmployeeWithSales` (`needsConfirmation`, `rowIndex: row.rowIndex`).
   4. **Amount confirmation flags (on resolved rows):**
      - If `row.amount!.isNegative` -> emit `negativeAmount` (`needsConfirmation`, `rowIndex: row.rowIndex`).
      - Else if `row.amount!.isZero && settings.flagZeroAmounts` -> emit `zeroAmount` (`needsConfirmation`, `rowIndex: row.rowIndex`).
      - If `row.amount! > settings.perRowCeiling` -> emit `overRowCeiling` (`needsConfirmation`, `rowIndex: row.rowIndex`).
   5. **Duplicate checks (on resolved rows):**
      - Repeated non-empty trimmed `row.saleId`: if seen earlier, emit `repeatedSaleId` (`blocking`, `rowIndex: row.rowIndex`), `rejectedCount++`, continue (and note: if we reject the repeated `saleId` row, it is NOT added to `approvedSales`!).
      - Same `(employeeId, effectiveDate, normalizedStatus, row.amount!)`: on 2nd+ occurrence, check `settings.resolutions['possibleDuplicateRow:row:${row.rowIndex}']`:
        - Emit `possibleDuplicateRow` (`needsConfirmation`, `rowIndex: row.rowIndex`, params include `firstRow` and `amount`).
        - If resolution has `excludeRow == true && confirmed && reason.trim().isNotEmpty` -> `userExcludedCount++`, `userExcludedAmount += row.amount!`, emit `userExcludedRow` (`needsConfirmation`, `isResolved: true`), continue (excluded from `approvedSales`!).
   6. Otherwise row is accepted into `approvedSales` (`approvedCount++`)!
   *(Also support `excludeRow == true && confirmed && reason.trim().isNotEmpty` on `negativeAmount`, `zeroAmount`, `overRowCeiling` if a user explicitly excludes a flagged row, or handle cleanly in step 4/5 before adding to `approvedSales`!)*

g. **Resolution state check:**
   - For every `needsConfirmation` issue emitted (other than already-resolved `userExcludedRow`), check `settings.resolutions[issue.id]`: mark `isResolved: true` iff `resolution != null && resolution.confirmed && resolution.reason.trim().isNotEmpty`.

TESTS (`day_validator_test.dart`)
Cover every rule, severity, and accounting invariant (`expect(result.rowAccounting.isBalanced, isTrue)` in every test!):
- Clean single-date approved rows pass with zero blocking/unconfirmed issues.
- Status exclusions (counted per status, sorted, never summed) and date exclusions (`excludedByDate`).
- Multiple dates without `selectedDate` -> `multipleDatesPresent` (blocking, balanced `RowAccounting`); with `selectedDate` -> filters cleanly.
- Missing/invalid amount, uncached formula, invalid date, `RowKind.invalidStructure`, `missingEmployeeName`, `employeeNameTooLong` -> blocking with `CellLocation`.
- Unresolved name, externalId mismatch (does not silently fall back to name), ambiguous `nameKey`, user exclusion with reason (`userExcludedAmount` tracked), mapped resolution.
- Inactive employee with approved sale (both by externalId and by `nameKey`) -> `inactiveEmployeeWithSales` (`needsConfirmation`).
- Negative, zero (`flagZeroAmounts` true vs false), over-ceiling -> `needsConfirmation`, satisfied only when `confirmed: true` AND non-empty `reason`.
- Repeated `saleId` (blocking) vs duplicate-looking row (`possibleDuplicateRow`, `needsConfirmation`, both counted unless user sets `excludeRow: true` with confirmation+reason).
- Hidden structure, active filters, merged cells, missing status column gates, empty file (with and without `selectedDate`), conflicting vs consistent total rows, blank rows ignored.
- Deterministic issue IDs across repeated calls and unmodifiable `ValidatedDay` collections.

COVERAGE
Measure line and branch coverage on `lib/src/validation/` with `dart test --coverage=coverage --branch-coverage`; report percentages (target 100% line coverage on `lib/src/validation/`).

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-021`: Deterministic issue IDs, `saleId` uniqueness (blocking) vs `(employeeId, date, status, amount)` duplicate heuristic (`needsConfirmation` supporting operator `excludeRow`), non-fallback when `externalId` is provided, and mandatory non-empty reason for all confirmations. Confirmed.
- `PROGRESS.md`: tick S06 only after all acceptance checks pass; set `"Current step: S07"`.
- Doc comments on all public symbols.

DO NOT
Implement ranking/sorting (`buildRanking`) or dual-path reconciliation yet (S07/S08). Add dependencies. Touch `lib/` (app), `tool/`, or `documents/`. Start S07.

ACCEPTANCE
- `packages/rating_core`: `dart analyze --fatal-infos`, `dart test`, `dart format --output=none --set-exit-if-changed .`, `dart pub get --enforce-lockfile` pass.
- Repo root: `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- Pure Dart checks: zero `package:flutter|dart:io|dart:ui|DateTime` in `packages/rating_core/lib`, zero `double` in `packages/rating_core/lib/src/validation/`.
- Coverage on `lib/src/validation/` reported.
- `git diff --stat HEAD~1` touches only `packages/rating_core`, `DECISIONS.md`, `PROGRESS.md`.
- `git status` clean after commit `"S06: Row validation and issue rules"` on `main`.

Now write your 5-line plan, do the step, and write the full report (matching AGENTS.md's report format) to `handoff/S06_report.md` (and also reply with a brief confirmation in chat).
