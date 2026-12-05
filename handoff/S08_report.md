# Step S08 Report — Second computation path and reconciliation (`rating_core`)

## 1) Done
- Implemented the independent sort-then-scan ranking path (`computeSortScanRanking`) in `packages/rating_core/lib/src/reconcile/sort_scan_ranking.dart`:
  - Uses a roster map solely to look up `Employee` metadata, copies and sorts `validated.approvedSales` by `employeeId` then `rowIndex`, and scans sequentially across contiguous `employeeId` runs to accumulate `Money` totals and `approvedRowCount` without any sales-summing map.
  - Appends zero-sale active employees when `settings.allowZeroSaleActiveEmployees` is `true`, keeps inactive employees only when present in the scan, sorts independently by `settings.tieBreakerMode`, and assigns competition ranks (`1, 2, 2, 4`), returning an unmodifiable list.
- Implemented the 5-part reconciliation engine (`ReconciliationOutcome` and `reconcileDay`) in `packages/rating_core/lib/src/reconcile/reconciler.dart`:
  - Checks all 5 invariants independently without short-circuiting and collects every blocking issue: row accounting (`reconciliationMismatch:rowAccounting`), money accounting (`reconciliationMismatch:moneyAccounting`), workbook total cross-check (`totalRowMismatch:reconcile`), dual computation parity via `computeSortScanRanking` or `secondaryRowsOverride` (`reconciliationMismatch:dualPath`), and ranking/completeness invariants (`reconciliationMismatch:invariants`).
- Wired `reconcileDay` into `buildRanking` in `packages/rating_core/lib/src/ranking/ranking_builder.dart` (leaving `rankValidatedDay` intact as the lower-level primary-only helper), and exported `reconciler.dart` and `sort_scan_ranking.dart` from `packages/rating_core/lib/rating_core.dart`.
- Added unit tests in `packages/rating_core/test/reconcile/reconciler_test.dart` and updated `buildRanking` assertions in `packages/rating_core/test/ranking/ranking_builder_test.dart`.
- Achieved `100.00%` line coverage (`140/140` lines) and `100.00%` branch coverage (`54/54` branches) on `lib/src/reconcile/`, and `100.00%` line coverage (`1142/1142` lines) and `100.00%` branch coverage (`435/435` branches) across all of `packages/rating_core/lib/`.
- Recorded `D-023` in `DECISIONS.md`, ticked `S08` and updated `Current step: S09` in `PROGRESS.md`, and committed `"S08: Second computation path and reconciliation"` on `main` (`53d6005`).

## 2) Files created or changed
- **Created** `packages/rating_core/lib/src/reconcile/sort_scan_ranking.dart`: Implements `computeSortScanRanking`, an independent second computation path that copies and sorts approved sales by `employeeId` and `rowIndex` and sums exact integer `Money` amounts sequentially over contiguous runs without a summing map. It then applies the active zero-sale setting, Azerbaijani alphabetical tie-breaking, and `1, 2, 2, 4` competition ranking so its output can be compared against the primary grouped-map ranking.
- **Created** `packages/rating_core/lib/src/reconcile/reconciler.dart`: Defines `ReconciliationOutcome` and `reconcileDay`, which independently evaluates row accounting, integer money conservation, workbook total cross-check, dual-path parity, and ranking invariants without short-circuiting. Any discrepancy emits an un-overridable `blocking` validation issue and marks `ReconciliationReport.allPassed` as `false` so export remains fail-closed.
- **Created** `packages/rating_core/test/reconcile/reconciler_test.dart`: Tests `buildRanking` end-to-end reconciliation, `computeSortScanRanking` on non-contiguous rows, zero-sale toggles, inactive employees, empty days, and unknown-ID guards, plus every failure mode of `reconcileDay` (including `secondaryRowsOverride` field diffs and all ranking invariant violations). It achieves 100% line and 100% branch coverage across `lib/src/reconcile/`.
- **Changed** `packages/rating_core/lib/src/ranking/ranking_builder.dart`: Updated `buildRanking` to run `reconcileDay` on `computeGroupedRanking` output, merge validation and reconciliation issues, and attach the resulting `ReconciliationReport`.
- **Changed** `packages/rating_core/lib/rating_core.dart`: Exported `src/reconcile/reconciler.dart` and `src/reconcile/sort_scan_ranking.dart`.
- **Changed** `packages/rating_core/test/ranking/ranking_builder_test.dart`: Updated the two `buildRanking` tests that previously expected S07's placeholder `reconciliation == null` / `canExport == false` to verify `reconciliation!.allPassed == true` and `canExport == true`, keeping `rankValidatedDay` assertions unchanged.
- **Changed** `DECISIONS.md`: Added `D-023` documenting the dual computation architecture and blocking 5-part reconciliation rules wired into `buildRanking`.
- **Changed** `PROGRESS.md`: Marked `S08` complete and updated `Current step: S09`.

## 3) Commands run and their results
- `Set-Location packages/rating_core; dart format .; dart analyze --fatal-infos; dart test --coverage=coverage --branch-coverage; dart run coverage:format_coverage --lcov --in=coverage --out=coverage/lcov.info --report-on=lib --check-ignore`:
  - Exit code `0`: `34` files formatted, `0` analyzer issues, `117` tests passed.
  - Coverage on `lib/src/reconcile/`: `reconciler.dart` `85/85` lines / `34/34` branches; `sort_scan_ranking.dart` `55/55` lines / `20/20` branches (`140/140` lines = `100.00%`, `54/54` branches = `100.00%`).
  - Coverage on `lib/src/ranking/ranking_builder.dart`: `64/64` lines / `19/19` branches (`100.00%`).
  - Overall `packages/rating_core/lib/`: `1142/1142` lines (`100.00%`), `435/435` branches (`100.00%`).
- `Set-Location packages/rating_core; dart format --output=none --set-exit-if-changed .; dart analyze --fatal-infos; dart test; dart pub get --enforce-lockfile`:
  - Exit code `0`: `34` files formatted (`0` changed), `0` analyzer issues, `117` tests passed, lockfile enforced cleanly.
- `flutter analyze; flutter test; dart run tool/guard_no_network.dart; dart run tool/guard_data_files.dart`:
  - Exit code `0`: `0` analyzer issues, `14` root tests passed, no-network guard passed (`22` Dart files, `2` pubspecs scanned), data-file guard passed (`84` candidate paths checked, `20` ignore self-checks passed).
- Pure Dart check (`Select-String` on `packages/rating_core/lib` for `package:flutter|dart:io|dart:ui|\bDateTime\b`, and on `lib/src/reconcile/` and `lib/src/ranking/` for `\bdouble\b`):
  - Exit code `0` with zero matches.
- `git add packages/rating_core DECISIONS.md PROGRESS.md; git commit -m "S08: Second computation path and reconciliation"; git diff --stat HEAD~1; git status`:
  - Exit code `0`: Pre-commit data-file and no-network guards passed; committed `53d6005` on `main` (`8` files changed under `packages/rating_core`, `DECISIONS.md`, and `PROGRESS.md`), working tree clean.

## 4) Decisions made
- **D-023** (Confirmed in `DECISIONS.md`): Dual computation uses grouped-map vs independent sort-then-scan; reconciliation enforces row accounting, money accounting (`approvedInputSum == rankingTotalSum + userExcludedSum`), file total cross-check (`fileReportedTotal == validated.approvedInputSum`), dual parity, and ranking invariants as un-overridable blocking checks wired into `buildRanking`.

## 5) Open questions
- None.

## 6) Next step
S09 Known-answer tests from the mock fixture
