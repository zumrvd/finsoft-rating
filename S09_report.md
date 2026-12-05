# S09 Report — Known-answer tests from the mock fixture (`rating_core`)

## 1) Done
- Locked the `documents/BLUEPRINT.md` Section 11 reference dataset (12 fictional active employees and 9 rows for `2026-12-02`) into reusable pure-Dart test helpers and permanent regression tests under `packages/rating_core/test/`.
- Verified before-resolution blocking behavior:
  - With `selectedDate: null`, `buildRanking` blocks (`canExport == false`) with `multipleDatesPresent` listing `2026-12-01` and `2026-12-02`.
  - With `selectedDate: 2026-12-02`, `buildRanking` blocks (`canExport == false`) with `unresolvedEmployee` for row 8 (`"Aysel M."`, `300.00`).
- Verified resolved behavior via both `EmployeeAlias` and `IssueResolution.mappedEmployeeId`:
  - `canExport == true`, `reconciliation.allPassed == true`, `dualPathMatched == true`, `invariantsPassed == true`, and zero blocking or unconfirmed issues.
  - Row accounting: `9` read, `7` approved, `1` excluded by status (`cancelled: 1`), `1` excluded by date (`2026-12-01`), `0` blank, `0` rejected, `0` user-excluded.
  - Money accounting: `approvedInputSum = 887050` (`8870.50`), `rankingTotalSum = 887050` (`"8870.50"`), `userExcludedSum = 0`.
  - Ranked all `12` employees: `1` Nigar Əliyeva (`3420.50`), `2` Elçin Hüseynov (`2100.00`), `2` Günel Qasımova (`2100.00`, canonical roster casing rather than `"GÜNEL QASIMOVA"`), `4` İlkin Rzayev (`950.00`), `5` Aysel Məmmədova (`300.00`), and `6` for all `7` zero-sale employees in Azerbaijani alphabetical order (`Çinarə Babayeva`, `Leyla Isgəndərova`, `Orxan Həsənli`, `Ramin Əhmədov`, `Şəfa Nəbiyeva`, `Tural Quliyev`, `Ülvi Cəfərov`).
- Verified user-exclusion scenario for row 8 (`"Aysel M."`): `canExport == true`, balanced reconciliation, `rankingTotalSum = 857050` (`"8570.50"`), `userExcludedSum = 30000` (`"300.00"`), and `userExcludedCount = 1`.
- Verified file total-row cross-check: adding a `RowKind.totalOrSubtotal` row with `"8870.50"` passes (`fileTotalMatched == true`, `canExport == true`), while `"8870.51"` blocks (`fileTotalMatched == false`, `canExport == false`) with `ValidationIssueCode.totalRowMismatch`.
- Updated `DECISIONS.md` (`D-024`) and `PROGRESS.md` (ticked S09, set `Current step: S10`), and committed as `c73ebe6` (`"S09: Known-answer tests from mock fixture"`) on `main`.

## 2) Files created or changed
- `packages/rating_core/test/fixtures/mock_blueprint_dataset.dart` (created, 175 lines): Defines the exact 12 fictional active employees and builds the 9-row `2026-12-02` dataset from `documents/BLUEPRINT.md` Section 11, parsing amounts through `MoneyParser(MoneyFormat.plain)` and dates through `LocalDate.tryParse`. Exposes reusable helpers (`buildMockBlueprintRoster`, `buildMockBlueprintRows`, `buildMockBlueprintDay`, `buildMockBlueprintTotalRow`) so multiple regression tests can test alias mapping, resolution overrides, user exclusions, and total-row checks against the same canonical data.
- `packages/rating_core/test/known_answer_test.dart` (created, 403 lines): Permanent regression test suite exercising `buildRanking` on the blueprint dataset before and after resolving `"Aysel M."`, checking exact row counts, integer minor-unit sums, competition ranks (`1, 2, 2, 4`), canonical roster casing, and Azerbaijani zero-sale ordering (`Ç, L, O, R, Ş, T, Ü`). It also locks in user-exclusion accounting (`8570.50` ranking total plus `300.00` excluded) and the `totalRowMismatch` guard (`8870.50` passes vs `8870.51` blocks).
- `DECISIONS.md` (modified): Added `D-024` locking the Blueprint Section 11 12-employee mock roster and 9-row known-answer fixture into regression tests.
- `PROGRESS.md` (modified): Ticked `S09` and advanced `Current step: S10`.

## 3) Commands run and their results
- `Push-Location packages/rating_core; dart format .; dart format --output=none --set-exit-if-changed .; dart analyze --fatal-infos; dart test -r expanded test/known_answer_test.dart; Pop-Location` — **Passed** (exit 0): formatted 36 files (0 changed on check), `No issues found!`, and all 6 tests in `test/known_answer_test.dart` passed:
  - `+0: Blueprint Section 11 known-answer dataset blocks with multipleDatesPresent when selectedDate is null and lists 2026-12-01 and 2026-12-02`
  - `+1: Blueprint Section 11 known-answer dataset blocks with unresolvedEmployee for row 8 ("Aysel M.", 300.00) when selectedDate is 2026-12-02`
  - `+2: Blueprint Section 11 known-answer dataset produces exact blueprint ranking and reconciliation when "Aysel M." is resolved via EmployeeAlias`
  - `+3: Blueprint Section 11 known-answer dataset produces exact blueprint ranking and reconciliation when "Aysel M." is resolved via IssueResolution.mappedEmployeeId`
  - `+4: Blueprint Section 11 known-answer dataset balances reconciliation and excludes 300.00 when row 8 ("Aysel M.") is excluded by user`
  - `+5: Blueprint Section 11 known-answer dataset passes when a total row matches 8870.50 and blocks with totalRowMismatch when changed to 8870.51`
- `Push-Location packages/rating_core; dart analyze --fatal-infos; dart test; dart format --output=none --set-exit-if-changed .; dart pub get --enforce-lockfile; Pop-Location` — **Passed** (exit 0): `No issues found!`, `123` tests (`+123: All tests passed!`), 36 files formatted (0 changed), lockfile dependencies verified.
- `flutter analyze; flutter test; dart run tool/guard_no_network.dart; dart run tool/guard_data_files.dart` — **Passed** (exit 0): `No issues found!`, `14` root tests passed (`+14: All tests passed!`), `No-network guard passed (22 Dart file(s), 2 pubspec(s) scanned)`, `Data-file guard passed (86 candidate path(s) checked, 20 ignore self-check(s) passed)`.
- `git commit -m "S09: Known-answer tests from mock fixture"` — **Passed** (exit 0, commit `c73ebe6`): pre-commit guards passed; `4 files changed, 583 insertions(+), 2 deletions(-)`.
- `git diff --stat HEAD~1; git status; git log --oneline -2` — **Passed** (exit 0): `git diff --stat HEAD~1` shows only `DECISIONS.md`, `PROGRESS.md`, `packages/rating_core/test/fixtures/mock_blueprint_dataset.dart`, and `packages/rating_core/test/known_answer_test.dart`; working tree is clean on `main`.

## 4) Decisions made
- Recorded `D-024` in `DECISIONS.md` confirming the Blueprint Section 11 12-employee mock roster and 9-row known-answer fixture as a permanent regression baseline (`8,870.50` grand total, competition rank `1, 2, 2, 4`, zero-sale order `Ç, L, O, R, Ş, T, Ü`).
- No production code under `packages/rating_core/lib/` needed changes; all existing S03–S08 behavior matched the blueprint numbers exactly.

## 5) Open questions
- None.

## 6) Next step
- S10 Property-based tests
