# S22B Report — Remove aliases, enforce the `ad. soyad` name format

**Plan (stated before work):**
1. Core: remove `EmployeeAlias`, `RosterSnapshot.aliases`, `saveAlias` and the mapping of an unmatched name. Add `isValidRosterName`.
2. Python oracle and differential generator: the same removal.
3. Database and app: drop `employee_aliases`, the repository alias methods, failure codes and ARB keys. The repository refuses names that are not `ad. soyad`. Mock seed becomes the 12 guide names.
4. Tests: new tests red first, then update the old ones.
5. Docs, this report, commit to `main`.

**Branch note:** committed straight to `main` (A-021).

## 1) Done

- **No aliases anywhere** (A-018):
  - The alias type, table, repository methods and messages are gone.
  - An input name that does not match a roster name exactly stays **blocking**. Even a confirmed, reasoned mapping to a real employee is ignored.
  - Excluding that row with a reason is still possible. That is the general "exclude a row" rule, which is audit-logged and counted as user-excluded money; it is not alias matching. (See open question 2.)
- **Name format** (A-020):
  - New core function `isValidRosterName`. It accepts exactly `ad. soyad` in lower-case English letters (`orkhan. hasanov`), at most 100 characters.
  - The roster repository cleans outer and double spaces, then refuses anything else with the new code `invalidNameFormat` and an Azerbaijani message. It never changes letters for the user.
- **Mock data follows the new rules:**
  - The debug roster is the 12 names from the design guide.
  - All spreadsheet fixtures use the same spelling. The blueprint's row 8 is now `aysel. mammadova` instead of `Aysel M.`, so the mock day matches the roster with no help and is ready to export.
  - The golden export file was regenerated.
- **Oracle kept in step:** the Python reference and the 1,000-dataset generator follow the same rules. The check gives 1000/1000 matched.

## 2) Files created or changed

**New files:**
- `packages/rating_core/lib/src/names/roster_name.dart`: one small function that says whether a name is written `ad. soyad` in lower-case English letters. It is pure (no database, no UI), so the same rule can be used anywhere and tested on its own.
- `packages/rating_core/test/names/roster_name_format_test.dart`: 23 tests listing names that must pass and names that must fail (Azerbaijani letters, capitals, no dot, double spaces, hyphens, formula signs, an invisible character, a too-long name).
- `test/data/roster_name_format_test.dart`: 11 tests on the real database. Wrong names are refused and write nothing; spaces are cleaned; a formula sign keeps its own error; an edit to a wrong name is refused; there is no alias table; the mock roster is the 12 guide names.

**Changed:**
- **Core:**
  - `employee.dart`: the alias type is removed.
  - `validation_issue.dart`: `saveAlias` is removed.
  - `day_validator.dart`: no alias index, no mapping of unmatched names.
  - `rating_core.dart`: exports `roster_name.dart`.
- **Core tests (rewritten to the new rule, not weakened):**
  - `known_answer_test`: the blueprint ranking now comes from the exact spelling, and a mapping now leaves the run blocked.
  - `f3_mapping_reason_test` and `day_validator_test`: a mapping no longer rescues an unmatched name.
  - `f4_ambiguous_match_test`: the 3 alias-collision tests are replaced by 2 name-key tests.
  - `ranking_builder_test`: a case-only match replaces the alias match.
  - `ranking_properties_test`: an upper-case, extra-space spelling replaces the alias spelling.
  - `domain_types_test`: alias checks removed.
  - `fixtures/mock_blueprint_dataset.dart`: new `row8Name` option.
- **App:**
  - Ports and errors: `roster_repository.dart`, `app_failure.dart`.
  - Repositories: `drift_roster_repository.dart`, `drift_run_repository.dart` (no `saveAlias` in stored resolutions).
  - Database: `schema_tables.dart`, `app_database.dart`, regenerated `app_database.g.dart`.
  - Messages and seed: `failure_l10n.dart`, `app_az.arb` and generated files, `mock_roster_seed.dart`.
  - Comments only: `providers.dart`, `import_day.dart`, `employees_page.dart`.
- **Tools:** `tool/reference_check.py`, `tool/run_differential_check.dart`, `tool/generate_fixtures.dart`.
- **Fixtures:** all mock `.xlsx` files regenerated, golden export regenerated, `test/fixtures/README.md`.
- **App tests:**
  - Names converted to `ad. soyad`: `excel_sales_source_test`, `excel_result_exporter_test`, `generate_fixtures_test`, `rating_intake_widget_test`, `startup_test`, `run_repository_test`, `backup_service_test`.
  - Rewritten: `roster_repository_test` (alias test replaced by a snapshot test where only the exact spelling matches).
  - `import_day_test`: the mock day is now ready, not blocked.
  - `migration_test`: no `employee_aliases` table.
- `DECISIONS.md` (D-039), `PROGRESS.md`, this report.

**Tests removed with the feature:** 9 tests in `roster_collision_test` ("name key vs alias key" and "addAlias completeness") and 3 alias tests in core `f4`. They tested only the alias feature the owner removed (A-018). Two replacement tests cover the remaining roster ambiguity.

## 3) Commands run and results

**Red runs:**
- Core: `dart test test/names/roster_name_format_test.dart test/audit/f3_mapping_reason_test.dart test/validation/day_validator_test.dart`:
  - compile error `Method not found: 'isValidRosterName'`;
  - f3: `Expected: false, Actual: <true>` (the mapping still resolved);
  - validator: `Expected: <0>, Actual: <1>`.
- App: `flutter test test/data/roster_name_format_test.dart`: compile error `Member not found: 'invalidNameFormat'`.

**Mutation checks** (break on purpose, a test must fail, then restore; restored files compared byte for byte):

| Mutation | Result |
|---|---|
| Name pattern with an optional dot | core: 1 test fails |
| Repository skips the format check | app: 7 tests fail |
| Python oracle maps unmatched names again | differential check fails at `ds_0019` (grand total mismatch) |

**Green:**

| Command | Result |
|---|---|
| `flutter pub get --enforce-lockfile` | exit 0 |
| `dart run build_runner build` and `flutter gen-l10n` | generated files current |
| `flutter analyze` | No issues found |
| `flutter test` | +342: All tests passed (340 before, +11 new, −9 removed with the feature) |
| `dart format --output=none --set-exit-if-changed .` (root and core) | 0 changed |
| `dart run tool/guard_no_network.dart` | passed |
| `dart run tool/guard_data_files.dart` | passed |
| `packages/rating_core`: `dart analyze --fatal-infos` | No issues found |
| `packages/rating_core`: `dart test` | +204: All tests passed (182 before) |
| core coverage gate (`check_core_coverage.dart`) | passed (ranking 64/64 lines, 19/19 branches; reconcile 146/146, 57/57; validation 507/507, 140/140) |
| `dart run tool/run_differential_check.dart` | 1000/1000 matched (288 exportable) |
| leftover `/tmp/finsoft_*` folders | 0 |

## 4) Decisions made

- **D-039** records:
  - what was removed;
  - the exact name pattern;
  - the check order (formula sign, empty, too long, format);
  - that excluding an unmatched row with a reason stays;
  - that matching among ambiguous candidates stays;
  - that the core does not enforce the format on `Employee`, so the ranking rules and the 1,000-dataset oracle stay format-agnostic; the roster repository is the gate;
  - the fixture changes and the rare short spelling in the generator.
- A-018 is marked implemented.

## 5) Open questions

1. **Sort order.** Names are now English letters, but sorting still uses the Azerbaijani alphabet. The two orders differ only at `q`, `x` and `w`: Azerbaijani puts `x` after `h` and `q` after `k`, and `w` is not in the alphabet. Keep the Azerbaijani order, or switch to plain English a–z?
2. **Excluding an unmatched row.** An unmatched name blocks the run. The chief can still exclude that row with a written reason, and the sale then leaves the ranking. Keep that, or make an unmatched name a hard stop with no way past it?
3. **Compound names.** The strict pattern refuses hyphenated or two-word surnames (`aliyeva-huseynova`). Is that right for every real employee?
4. **AGENTS.md still mentions aliases** in its name-matching rule ("human confirms and saves alias"). DECISIONS overrides it, but should I update AGENTS.md to match?
5. Still open from S22A: does the real FinSoft export already write names as `ad. soyad`, and where does the read-only roster come from?

## 6) Next step

S22C
