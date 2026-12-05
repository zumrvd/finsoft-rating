STEP S09 of 36: Known-answer tests from the mock fixture (rating_core)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S03–S08 built the full core pipeline (`Money`, `nameKey`, `AzerbaijaniCollation`, domain types, `validateDay`, `buildRanking`, and `reconcileDay`). This step locks the exact known-answer dataset from `documents/BLUEPRINT.md` into permanent regression tests inside `packages/rating_core`. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md, and the blueprint sections on ranking rules, money safety and validation, and testing and acceptance (especially the 12-employee Mock Roster and the 9-row `finsoft_mock_basic.xlsx` reference CSV and expected numbers). Use section names, not numbers.

GOAL
A reusable mock fixture helper (for tests only) and comprehensive known-answer tests verifying the exact blueprint numbers (`8,870.50`, 9 rows read, 7 approved, 1 excluded by status, 1 excluded by date, 12 ranked, 7 zero-sale ordered `Ç, L, O, R, Ş, T, Ü`) both before and after resolving `"Aysel M."`.

HARD RULES FOR THIS STEP
- Mock data only (use the exact 12 fictional employees and 9 rows from `documents/BLUEPRINT.md`).
- Pure Dart test code only under `packages/rating_core/test/`. Do not add production code unless a genuine bug in S03–S08 is uncovered (if so, fix it cleanly and document why).
- No new dependencies. No `.xlsx` files created yet (S17 does Excel fixtures).

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S08 ticked and `"Current step: S09"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE (under packages/rating_core/test and docs)
- `packages/rating_core/test/fixtures/mock_blueprint_dataset.dart`
- `packages/rating_core/test/known_answer_test.dart`

SPECIFICATION

1) `mock_blueprint_dataset.dart` (test helper)
Define the exact 12 fictional active employees from BLUEPRINT Section 11:
- `Nigar Əliyeva`
- `Elçin Hüseynov`
- `Günel Qasımova`
- `İlkin Rzayev`
- `Aysel Məmmədova`
- `Tural Quliyev`
- `Çinarə Babayeva`
- `Ramin Əhmədov`
- `Şəfa Nəbiyeva`
- `Ülvi Cəfərov`
- `Leyla Isgəndərova`
- `Orxan Həsənli`
And build the exact 9-row dataset for `2026-12-02` (parsing amounts via `MoneyParser(MoneyFormat.plain)` and dates via `LocalDate.tryParse` so the test exercises the real parsers too):
1. `2026-12-02`, `Nigar Əliyeva`, `Approved`, `1520.50`
2. `2026-12-02`, `Nigar Əliyeva`, `Approved`, `1900.00`
3. `2026-12-02`, `Elçin Hüseynov`, `Approved`, `1200.00`
4. `2026-12-02`, `Elçin Hüseynov`, `Approved`, `900.00`
5. `2026-12-02`, `GÜNEL QASIMOVA`, `Approved`, `2100.00`
6. `2026-12-02`, `İlkin Rzayev`, `Approved`, `950.00`
7. `2026-12-02`, `Ramin Əhmədov`, `Cancelled`, `400.00`
8. `2026-12-02`, `Aysel M.`, `Approved`, `300.00`
9. `2026-12-01`, `Tural Quliyev`, `Approved`, `500.00`

2) `known_answer_test.dart`
Assert exact behavior for:
a. **Before resolving `"Aysel M."` (with `selectedDate: 2026-12-02`):**
   - `buildRanking` blocks (`canExport == false`) with `unresolvedEmployee` for row 8 (`"Aysel M."`, `300.00`).
   - Also test without `selectedDate` (`selectedDate: null`): blocks with `multipleDatesPresent` listing `2026-12-01` and `2026-12-02`.
b. **After resolving `"Aysel M."` -> `Aysel Məmmədova` (both via `EmployeeAlias` and via `IssueResolution.mappedEmployeeId`):**
   - `canExport == true`, `reconciliation.allPassed == true`, zero blocking/unconfirmed issues.
   - Row accounting: `9` read, `7` approved (`Nigar` x2, `Elçin` x2, `Günel` x1, `İlkin` x1, `Aysel` x1), `1` excluded by status (`Cancelled`: 1), `1` excluded by date (`2026-12-01`), `0` blank, `0` rejected.
   - Grand total = `Money.fromMinorUnits(887050)` (`"8870.50"`).
   - Exactly `12` employees ranked:
     1. `Nigar Əliyeva`: `3420.50` (`342050`), rank 1
     2. `Elçin Hüseynov`: `2100.00` (`210000`), rank 2
     3. `Günel Qasımova`: `2100.00` (`210000`), rank 2 (display spelling `"Günel Qasımova"`, NOT `"GÜNEL QASIMOVA"`, sorted after `Elçin` because `E` < `G`)
     4. `İlkin Rzayev`: `950.00` (`95000`), rank 4 (competition jump `1, 2, 2, 4`!)
     5. `Aysel Məmmədova`: `300.00` (`30000`), rank 5
     6–12 (all `0.00`, all sharing rank `6`, exact Azerbaijani order):
        `Çinarə Babayeva`, `Leyla Isgəndərova`, `Orxan Həsənli`, `Ramin Əhmədov`, `Şəfa Nəbiyeva`, `Tural Quliyev`, `Ülvi Cəfərov`.
c. **User-exclusion scenario for `"Aysel M."`:**
   - Excluding row 8 with a valid reason produces ranking total `8570.50` (`857050`), `userExcludedAmount = 300.00`, `userExcludedCount = 1`, and balanced reconciliation.
d. **Matching total row cross-check:**
   - Adding a `RowKind.totalOrSubtotal` row with `8870.50` passes; changing it to `8870.51` blocks with `totalRowMismatch`.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-024`: Blueprint Section 11 12-employee mock roster and 9-row known-answer fixture locked into regression tests (`8,870.50` grand total, competition rank `1, 2, 2, 4`, zero-sale order `Ç, L, O, R, Ş, T, Ü`). Confirmed.
- `PROGRESS.md`: tick S09 only after all acceptance checks pass; set `"Current step: S10"`.

DO NOT
Add dependencies. Create any `.xlsx` files. Use any real names or figures. Touch `lib/` (app), `tool/`, or `documents/`. Start S10.

ACCEPTANCE
- `packages/rating_core`: `dart analyze --fatal-infos`, `dart test` (show full known-answer test pass output), `dart format --output=none --set-exit-if-changed .`, `dart pub get --enforce-lockfile` pass.
- Repo root: `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `git diff --stat HEAD~1` touches only `packages/rating_core`, `DECISIONS.md`, `PROGRESS.md`.
- `git status` clean after commit `"S09: Known-answer tests from mock fixture"` on `main`.

Now write your 5-line plan, do the step, and write the full report (matching AGENTS.md's report format) to `handoff/S09_report.md` (and also reply with a brief confirmation in chat).
