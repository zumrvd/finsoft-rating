STEP S07 of 36: Ranking v1 (rating_core)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S06 implemented `validateDay`. This step implements the primary ranking computation (`buildRanking`) inside `packages/rating_core`: summing integer `Money` per employee, appending zero-sale active employees (when enabled in settings), sorting by total descending -> Azerbaijani collation -> employee ID, and assigning competition ranks (`1, 2, 2, 4`). Dual-path reconciliation comes in S08. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md, and the blueprint sections on ranking rules and testing (coverage targets). Use section names, not numbers.

GOAL
Pure `buildRanking(DayInput day, RosterSnapshot roster, RatingSettings settings)` (plus `rankValidatedDay` and `computeGroupedRanking`) returning `RankingResult` with exact grouped sums, zero-sale active employees, Azerbaijani tie-breaking, and competition ranks. 100% line and branch coverage target on ranking logic. No UI, no files, no database.

HARD RULES FOR THIS STEP
- Pure Dart in `packages/rating_core/lib`: no Flutter, no `dart:io`, no network, no `double`, no `DateTime`.
- Exported names ALWAYS use the canonical `Employee.fullName` from `roster`, never raw input spelling.
- Inactive employees appear in the ranking ONLY if they have approved sales (and S06 raised `inactiveEmployeeWithSales`); inactive employees with zero sales MUST NOT appear.
- If `validated.hasBlockingIssues` is true, return empty `rankedRows` and `reconciliation: null` (`canExport` is false).
- Never fake `dualPathMatched: true` before S08: in S07, `rankValidatedDay` leaves `reconciliation: null` (so `canExport` stays fail-closed `false` until S08 attaches real reconciliation).

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S06 ticked and `"Current step: S07"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks (`flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart`, `dart analyze --fatal-infos`, `dart test`).

FILES TO CREATE OR CHANGE (all under packages/rating_core except docs)
- `packages/rating_core/lib/src/ranking/ranking_builder.dart`
- `packages/rating_core/lib/rating_core.dart` (export `ranking_builder.dart`)
- `packages/rating_core/test/ranking/ranking_builder_test.dart`

SPECIFICATION
In `ranking_builder.dart`:
1. `RankingResult buildRanking(DayInput day, RosterSnapshot roster, RatingSettings settings)`:
   - Call `validateDay(day, roster, settings)`.
   - If `validated.hasBlockingIssues`, return `RankingResult` with `runDate: validated.effectiveDate`, `rankedRows: const <RankedEmployeeRow>[]`, `issues: validated.issues`, `statusExclusionCounts: validated.statusExclusionCounts`, `reconciliation: null`.
   - Otherwise call `rankValidatedDay(validated, roster, settings)`.
2. `RankingResult rankValidatedDay(ValidatedDay validated, RosterSnapshot roster, RatingSettings settings)`:
   - Compute `rankedRows` via `computeGroupedRanking(validated, roster, settings)`.
   - Return `RankingResult` with `runDate: validated.effectiveDate`, `rankedRows: rankedRows`, `issues: validated.issues`, `statusExclusionCounts: validated.statusExclusionCounts`, `reconciliation: null` (reconciliation added in S08).
3. `List<RankedEmployeeRow> computeGroupedRanking(ValidatedDay validated, RosterSnapshot roster, RatingSettings settings)`:
   - Build lookup map of `roster.employees` by `id`.
   - Aggregate `Money` sums and `approvedRowCount` per `employeeId` using `Money.+` (exact `MoneyOverflowException` protection).
   - If `settings.allowZeroSaleActiveEmployees` is `true`, include every active employee from `roster.employees` with `Money.zero` and `approvedRowCount: 0` if not already in the map.
   - Include inactive employees ONLY if they already appear in the map (i.e. `approvedRowCount > 0`).
   - Sort entries (`settings.tieBreakerMode` = `TieBreakerMode.azerbaijaniAlphabetThenId`):
     1. `total` descending (`b.total.compareTo(a.total)`).
     2. `AzerbaijaniCollation.compare(a.displayName, b.displayName)` ascending.
     3. `a.employeeId.compareTo(b.employeeId)` ascending.
   - Assign competition ranks (`1, 2, 2, 4`):
     - If empty, return empty unmodifiable list.
     - First row gets `rank = 1`.
     - For `i >= 1`: if `rows[i].total == rows[i - 1].total`, `rank = prevRank`; else `rank = i + 1`.
     - Consequence: all zero-sale employees have `total == Money.zero`, so they all sit at the bottom sharing the last rank (e.g. if 5 employees have positive sales and 7 have `0.00`, the 7 zero-sale employees all get rank `6`, sorted by Azerbaijani alphabet).

TESTS (`ranking_builder_test.dart`)
Cover every branch and edge case:
- Multi-row summation per employee (positive + negative approved confirmation = net total; exact minor units).
- Roster display spelling preserved even when input matched via uppercase or alias.
- Competition ranking `1, 2, 2, 4` on tied positive amounts, tied via Azerbaijani collation (`Ç`, `Ə`, `I` vs `İ`, `Ö`, `Ş`, `Ü`).
- Zero-sale active employees all appear at the bottom sharing the last rank, sorted alphabetically in Azerbaijani; and omitted when `settings.allowZeroSaleActiveEmployees` is `false`.
- All-zero day (confirmed empty file with `selectedDate` or all zero-sale employees): every active employee gets rank `1`.
- Empty roster + empty file returns empty `rankedRows`.
- Inactive employee: excluded when 0 sales; included when approved sales exist (with `inactiveEmployeeWithSales` issue present and `canExport == false`).
- Blocking issue from `validateDay` returns empty `rankedRows` and `canExport == false`.
- Employee ID tie-breaker when two employees share both total and identical display name.

COVERAGE
Measure line and branch coverage on `lib/src/ranking/` with `dart test --coverage=coverage --branch-coverage`; report both (must achieve 100% line and 100% branch coverage on `lib/src/ranking/`).

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-022`: Competition ranking (`1, 2, 2, 4`) with tie-breakers `total desc -> Azerbaijani alphabet asc -> employee ID asc`; all zero-sale active employees share the bottom rank (when `allowZeroSaleActiveEmployees` is true); inactive employees appear only if they have approved sales (requiring confirmation); `reconciliation` stays `null` until S08 so export remains fail-closed. Confirmed.
- `PROGRESS.md`: tick S07 only after all acceptance checks pass; set `"Current step: S08"`.
- Doc comments on all public symbols.

DO NOT
Implement the second independent computation path or fake a passing `ReconciliationReport` (that belongs to S08). Add dependencies. Touch `lib/` (app), `tool/`, or `documents/`. Start S08.

ACCEPTANCE
- `packages/rating_core`: `dart analyze --fatal-infos`, `dart test`, `dart format --output=none --set-exit-if-changed .`, `dart pub get --enforce-lockfile` pass.
- Repo root: `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- Pure Dart checks: zero `package:flutter|dart:io|dart:ui|DateTime|double` in `packages/rating_core/lib/src/ranking/` (and no Flutter/IO/DateTime anywhere in `packages/rating_core/lib`).
- Coverage of `lib/src/ranking/` reported (100% line and branch).
- `git diff --stat HEAD~1` touches only `packages/rating_core`, `DECISIONS.md`, `PROGRESS.md`.
- `git status` clean after commit `"S07: Ranking v1"` on `main`.

Now write your 5-line plan, do the step, and write the full report (matching AGENTS.md's report format) to `handoff/S07_report.md` (and also reply with a brief confirmation in chat).
