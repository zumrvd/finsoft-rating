STEP S08 of 36: Second computation path and reconciliation (rating_core)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S07 built the grouped-map `computeGroupedRanking`. This step adds the independent second computation path (sort-then-scan) and the full 5-part reconciliation engine inside `packages/rating_core`, wiring `ReconciliationReport` into `buildRanking` so `canExport` can NEVER be true unless every reconciliation check passes. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md, and the blueprint sections on non-negotiables, money safety and validation (the reconciliation rules), and testing (100% branch coverage target). Use section names, not numbers.

GOAL
Independent sort-then-scan ranking path (`computeSortScanRanking`), full `reconcileDay` engine checking all 5 in-memory invariants (row accounting, money accounting, file total cross-check, dual computation parity, ranking invariants), wired into `buildRanking`. Any mismatch emits `ValidationIssueCode.reconciliationMismatch` / `totalRowMismatch` (`blocking`) and forces `canExport == false`.

HARD RULES FOR THIS STEP
- Pure Dart in `packages/rating_core/lib`: no Flutter, no `dart:io`, no network, no `double`, no `DateTime`.
- The second computation path MUST be genuinely independent: copy and sort `approvedSales` by `employeeId` and scan sequentially (`sort-then-scan`), never using a sales-summing `Map` and never calling `computeGroupedRanking`.
- Fail closed: any reconciliation failure blocks export with no override.
- 100% line and branch coverage target on `lib/src/reconcile/`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S07 ticked and `"Current step: S08"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks (`flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart`, `dart analyze --fatal-infos`, `dart test`).

FILES TO CREATE OR CHANGE (all under packages/rating_core except docs)
- `packages/rating_core/lib/src/reconcile/sort_scan_ranking.dart`
- `packages/rating_core/lib/src/reconcile/reconciler.dart`
- `packages/rating_core/lib/src/ranking/ranking_builder.dart` (wire `reconcileDay` into `buildRanking`)
- `packages/rating_core/lib/rating_core.dart` (export reconciler types)
- `packages/rating_core/test/ranking/ranking_builder_test.dart` (update only the S07 placeholder `reconciliation == null` / `canExport == false` assertions on `buildRanking` to assert full reconciliation passes; keep `rankValidatedDay` unchanged if `buildRanking` attaches reconciliation directly)
- `packages/rating_core/test/reconcile/reconciler_test.dart`

SPECIFICATION

1) Independent second path (`sort_scan_ranking.dart`)
- `List<RankedEmployeeRow> computeSortScanRanking(ValidatedDay validated, RosterSnapshot roster, RatingSettings settings)`:
  1. Build a lookup list/map of roster employees ONLY to resolve metadata (`Employee`), NOT to accumulate money in a map.
  2. Make a fresh sorted copy of `validated.approvedSales` ordered by `employeeId` (then `rowIndex`).
  3. Scan sequentially, accumulating `Money` and `approvedRowCount` per contiguous `employeeId` run (using `Money.+`, throwing `ArgumentError` if an `employeeId` is missing from `roster.employees`), and collect `seenEmployeeIds`.
  4. If `settings.allowZeroSaleActiveEmployees` is `true`, append active roster employees not in `seenEmployeeIds` at `Money.zero` and `approvedRowCount: 0`; keep inactive employees only if present in the scan.
  5. Sort independently by `settings.tieBreakerMode` (`total` desc -> `AzerbaijaniCollation.compare` asc -> `employeeId` asc) and assign competition ranks (`1, 2, 2, 4`). Return an unmodifiable list.

2) Reconciler (`reconciler.dart`)
- `final class ReconciliationOutcome`: holds `ReconciliationReport report` and unmodifiable `List<ValidationIssue> issues`.
- `ReconciliationOutcome reconcileDay({required ValidatedDay validated, required RosterSnapshot roster, required RatingSettings settings, required List<RankedEmployeeRow> primaryRows, List<RankedEmployeeRow>? secondaryRowsOverride})`:
  (`secondaryRowsOverride` is an optional test hook so unit tests can inject a corrupted secondary result to prove fail-closed mismatch detection.)
  Checks all 5 invariants independently (collect every applicable blocking issue; never swallow or short-circuit past a failed check):
  1. **Row accounting:** `validated.rowAccounting.isBalanced` (`rowsRead == approvedCount + excludedStatusCount + excludedDateCount + blankCount + rejectedCount + userExcludedCount + totalRowCount`). If false, emit `ValidationIssueCode.reconciliationMismatch` (`blocking`, `'reconciliationMismatch:rowAccounting'`).
  2. **Money accounting:** Use `approvedInputSum = validated.approvedInputSum` (which already equals `Money.sum(validated.approvedSales) + validated.userExcludedAmount`), `rankingTotalSum = Money.sum(primaryRows.map((r) => r.total))`, and `userExcludedSum = validated.userExcludedAmount` to construct `MoneyAccounting`. Verify `moneyAccounting.isBalanced` (`approvedInputSum == rankingTotalSum + userExcludedSum`). If false, emit `ValidationIssueCode.reconciliationMismatch` (`blocking`, `'reconciliationMismatch:moneyAccounting'`).
  3. **File's own total cross-check:** If `validated.fileReportedTotal == null`, `fileTotalMatched = null`. Otherwise compare `validated.fileReportedTotal == validated.approvedInputSum` (before operator row exclusions). On mismatch (`fileTotalMatched = false`), emit `ValidationIssueCode.totalRowMismatch` (`blocking`, `'totalRowMismatch:reconcile'`).
  4. **Dual computation parity:** Compute `secondaryRows = secondaryRowsOverride ?? computeSortScanRanking(validated, roster, settings)`. Compare `primaryRows` vs `secondaryRows` length and every `(rank, employeeId, displayName, total, approvedRowCount, isActive)` field element-by-element. On mismatch (`dualPathMatched = false`), emit `ValidationIssueCode.reconciliationMismatch` (`blocking`, `'reconciliationMismatch:dualPath'`).
  5. **Ranking invariants (`invariantsPassed`):**
     - If `primaryRows.isNotEmpty`: `primaryRows[0].rank == 1`; for every `i >= 1`, `primaryRows[i].total <= primaryRows[i - 1].total`, and if `primaryRows[i].total == primaryRows[i - 1].total` then `primaryRows[i].rank == primaryRows[i - 1].rank`, else `primaryRows[i].rank == i + 1`.
     - No duplicate `employeeId`s in `primaryRows`.
     - Active roster completeness: when `settings.allowZeroSaleActiveEmployees` is `true`, every active roster employee appears exactly once in `primaryRows`; when `false`, every active employee in `primaryRows` has `approvedRowCount > 0` and every active employee with approved sales appears.
     - Every inactive employee in `primaryRows` has `approvedRowCount > 0`.
     On any failure (`invariantsPassed = false`), emit `ValidationIssueCode.reconciliationMismatch` (`blocking`, `'reconciliationMismatch:invariants'`).

3) Wire into `buildRanking` (`ranking_builder.dart`):
- Keep `rankValidatedDay` as the lower-level primary-only helper (so its existing S07 unit test stays valid), or update `buildRanking` directly:
  - When `validated.hasBlockingIssues` is `true`, return fail-closed `RankingResult` (`rankedRows: const []`, `reconciliation: null`).
  - Otherwise compute `primaryRows = computeGroupedRanking(validated, roster, settings)`, run `outcome = reconcileDay(validated: validated, roster: roster, settings: settings, primaryRows: primaryRows)`, merge `[...validated.issues, ...outcome.issues]`, and return `RankingResult(runDate: validated.effectiveDate, rankedRows: primaryRows, issues: mergedIssues, statusExclusionCounts: validated.statusExclusionCounts, reconciliation: outcome.report)`.
- Consequence: `RankingResult.canExport` is `true` ONLY when `runDate != null && reconciliation.allPassed` AND there are zero `blocking` issues AND zero unconfirmed `needsConfirmation` issues.
- Update the S07 `buildRanking` test in `ranking_builder_test.dart` (lines 77–78) where S07 explicitly expected `reconciliation == null` / `canExport == false` to now expect `result.reconciliation!.allPassed == true` and `result.canExport == true`.

TESTS (`reconciler_test.dart`)
Cover 100% of lines and branches in `lib/src/reconcile/`:
- Normal happy path via `buildRanking`: all 5 checks pass, `allPassed == true`, `canExport == true`.
- `computeSortScanRanking`: multi-row non-contiguous input, zero-sale active employees (`allowZeroSaleActiveEmployees` true and false), inactive employee with sales vs without, unknown `employeeId` guard, empty day.
- Row accounting imbalance fails closed (`reconciliationMismatch`).
- Money accounting imbalance fails closed (`reconciliationMismatch`).
- File total row match passes; file total row mismatch fails with `totalRowMismatch` (`blocking`, `canExport == false`).
- Dual-path mismatch (via `secondaryRowsOverride` differing in length or any of the 6 fields) fails with `reconciliationMismatch`.
- Each ranking invariant failure (first rank != 1, increasing total, unequal rank on equal total, wrong rank after tie, duplicate employeeId, missing active employee, inactive employee with 0 sales, active zero-sale employee present when `allowZeroSaleActiveEmployees` is false) fails with `reconciliationMismatch`.
- Empty day with active roster and `selectedDate` passes all checks (`canExport` gated only by `emptyDataFile` confirmation).

COVERAGE
Measure line and branch coverage on `lib/src/reconcile/` and overall `packages/rating_core/lib/`; report both (must achieve 100% line and 100% branch coverage on `lib/src/reconcile/`).

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-023`: Dual computation uses grouped-map vs independent sort-then-scan; reconciliation enforces row accounting, money accounting (`approvedInputSum == rankingTotalSum + userExcludedSum`), file total cross-check (`fileReportedTotal == validated.approvedInputSum`), dual parity, and ranking invariants as un-overridable blocking checks wired into `buildRanking`. Confirmed.
- `PROGRESS.md`: tick S08 only after all acceptance checks pass; set `"Current step: S09"`.
- Doc comments on all public symbols.

DO NOT
Add dependencies. Touch `lib/` (app), `tool/`, or `documents/`. Start S09.

ACCEPTANCE
- `packages/rating_core`: `dart analyze --fatal-infos`, `dart test`, `dart format --output=none --set-exit-if-changed .`, `dart pub get --enforce-lockfile` pass.
- Repo root: `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- Pure Dart checks: zero `package:flutter|dart:io|dart:ui|DateTime` in `packages/rating_core/lib`, zero `double` in `packages/rating_core/lib/src/reconcile/` and `lib/src/ranking/`.
- Coverage of `lib/src/reconcile/` (100% line/branch) and overall `packages/rating_core/lib/` reported.
- `git diff --stat HEAD~1` touches only `packages/rating_core`, `DECISIONS.md`, `PROGRESS.md`.
- `git status` clean after commit `"S08: Second computation path and reconciliation"` on `main`.

Now write your 5-line plan, do the step, and write the full report (matching AGENTS.md's report format) to `handoff/S08_report.md` (and also reply with a brief confirmation in chat).
