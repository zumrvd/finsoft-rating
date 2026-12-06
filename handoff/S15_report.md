# S15 Report — Run, issue, profile, and settings repositories

## 1) Done

There are three new persistence ports and three Drift implementations. I wrote the tests first and saw them fail before writing any code (§3). All acceptance checks pass.

**Pre-flight deviation (please note):** the prompt asks for S14B to be ticked first. It is **not ticked**: its only open item is the Windows-only `flutter build windows --debug` + `sqlcipher*.dll` check, which cannot run on this Linux machine. You asked me to do S15 anyway, and S15 does not depend on that check, so I went ahead. S14B stays unticked in `PROGRESS.md` until you run it on Windows.

- **`ProfileRepository` / `DriftProfileRepository`**
  - Every save inserts version `latest + 1`, marks it active, and marks older versions inactive. An old version can still be read by ID with its exact config.
  - `ensureDefaultProfileExists` creates the built-in `default` v1 once. It holds only the mock statuses `approved` / `cancelled` (A-007, no invented Azerbaijani words).
  - Inputs are checked: the name must not be blank, and the config must be a JSON object.
  - New database rules:
    - a trigger blocks any change to a stored version (only `is_active` may change);
    - a trigger blocks deletes;
    - `version_no` must be unique;
    - at most one version can be active.
- **`SettingsRepository` / `DriftSettingsRepository`**
  - It stores the 9 typed keys from the prompt. Unset keys read as defaults: ceiling `10000000` minor units, `FileTotalScope.approvedPlusUserExcluded`, `₼`, `flagZeroAmounts = true`, folders `null`.
  - Every value is checked on write, and again on load (a tampered value or unknown stored key fails closed). Unknown keys are rejected, including `autoLockMinutes`, `archiveRetentionMonths` and `approvedStatuses`.
  - `null` resets a key to its default. The exception is `currencySymbol`, which must always be a non-blank symbol and is screened for formula prefixes.
  - The audit entry `settings_updated` carries the key name only, never the value.
- **`RunRepository` / `DriftRunRepository`**
  - **Drafts.** `createOrReplaceDraftRun` saves the single draft for a date, together with its issues and operator decisions. Saving again replaces it. A partial unique index means the database also allows at most one draft per date.
    - `versionNo` must equal `getNextVersionForDate` (1 if the date has no final run, otherwise the highest final version + 1). This also makes it impossible to reuse the version of a final run.
    - A v2+ draft needs a non-empty `correctionReason` and a `supersedesRunId` naming the latest final run of the same date. A v1 draft may carry neither.
    - The source hash must be 64 lowercase hex characters, and the parser profile must exist.
  - **Finalize.** `finalizeRun` does everything in one transaction:
    1. checks the run exists, is `draft`, and `canExport` is true;
    2. checks the date, source hash and version match the draft, and the row totals add up to `rankingTotalSum`;
    3. replaces the draft issues, inserts `run_rows` and `run_issues` while the run is still `draft`, flips it to `final` with the hashes, the archive paths (required), the totals and `finalizedAt`, and appends `run_finalized`.

    If any step fails, nothing is kept.
  - **Quarantine.** `markRunQuarantined` works on drafts only. The reason must be a snake_case code and is stored in the audit log only. The `runs` triggers now lock **quarantined** runs as well as final ones; S14B had already locked their rows and issues.
  - **Reading.** `findDraftRuns` lists drafts for startup recovery. `listRuns` returns newest date first, then highest version. `getRunDetail` returns the run with its rows (by rank) and issues (in stored order).
  - **Audit.** Audit entries hold IDs, hashes, counts, dates, version numbers and reason codes only. A test checks that no employee name, amount, reason text or path appears in them.
- **Verify on open:** every new index and trigger is added to `DbTriggers.verifyInstalled`, and a test drops each one to prove it is caught.

## 2) Files created or changed

**New files (each in 2–3 plain sentences):**
- `lib/application/ports/run_repository.dart`: the contract for saving and reading runs, plus the plain data types it returns (`StoredRun`, `StoredRunRow`, `StoredRunIssue`, `RunDetail`, `RunStatus`). The UI and use cases depend on this file, not on the database. Money is plain integer minor units.
- `lib/application/ports/profile_repository.dart`: the contract for parser profiles and the `ParserProfileRecord` type. It says that profiles are only ever added as new versions, never edited.
- `lib/application/ports/settings_repository.dart`: the list of allowed setting keys (`SettingKey`), the typed `AppSettings` snapshot with its defaults, and the contract for reading and changing settings. Status words are deliberately not settings; they live in the parser profile.
- `lib/data/repositories/drift_run_repository.dart`: stores runs in SQLite. Each save, finalize or quarantine happens in one transaction together with its audit entry, so a crash or error leaves nothing half-written. It refuses any ranking that does not exactly match the draft it finalizes.
- `lib/data/repositories/drift_profile_repository.dart`: stores parser profile versions. Saving always adds a new version and switches the active flag; old versions stay readable forever, so every past run can show the exact profile it used.
- `lib/data/repositories/drift_settings_repository.dart`: stores settings as JSON in the `settings` table. Each value is checked on save and checked again on load, so a broken or tampered value stops the app safely instead of being guessed.
- `test/data/run_repository_test.dart`: 20 tests covering drafts, versions, finalize round-trip and refusals, trigger immutability, quarantine, corrected v2 runs, and an audit privacy check. All names, hashes and amounts are mock data.
- `test/data/profile_settings_repository_test.dart`: 11 tests for profile versioning, profile database rules, settings defaults, round-trip, invalid values, tampered storage, and audit privacy.
- `handoff/S15_report.md`: this report.

**Changed:**
- `lib/application/ports/app_failure.dart`: adds `RunFailure`, `ProfileFailure` and `SettingsFailure` with their code enums.
- `lib/data/db/triggers.dart`:
  - new indexes `idx_runs_one_draft_per_date`, `idx_parser_profiles_version_no` and `idx_parser_profiles_one_active`;
  - new triggers `trg_parser_profiles_no_content_update` and `trg_parser_profiles_no_delete`;
  - the `runs` triggers now also lock `quarantined`;
  - `requiredIndexNames` is verified on open.
- `test/data/trigger_content_verification_test.dart`: one test per new index and trigger.
- `test/data/run_immutability_triggers_test.dart`: **fixture only.** Its seed put two drafts on the same date, which the new rule forbids. The draft now has its own date (`2026-12-04`). Every assertion is unchanged.
- `DECISIONS.md`: D-030 added. `PROGRESS.md`: S15 ticked, current step S16 (with the S14B note).
- Not touched: `packages/rating_core/**`, `documents/**`, `pubspec.yaml`, `pubspec.lock` (no new dependencies).

## 3) Commands run and their results

### Red

1. Tests first, no implementation: compile failure (`Error when reading 'lib/data/repositories/drift_profile_repository.dart'`, `Type 'DriftRunRepository' not found`).
2. I then added stub repositories that return `databaseError/todo`, to get failures on behaviour rather than on compilation: **28 of 28 tests failed**, for example:
```
DriftProfileRepository new versions increment, old ones stay readable and inactive [E]
DriftSettingsRepository rejects invalid values and unknown keys, storing nothing [E]
finalizeRun round-trip stores rows, issues, evidence and flips to final [E]
corrected v2 runs v2 needs a non-empty reason and the latest final run [E]
audit chain stays valid and holds no names or amounts [E]
00:00 +0 -28: Some tests failed.
```
3. Once the repositories were written, only the schema-level tests stayed red, as expected:
```
draft runs database allows at most one draft per date [E]
  Expected: throws <Instance of 'SqliteException'>   Actual: <Instance of 'Future<void>'>
immutability of a final run (SQLite triggers) a quarantined run header cannot change either [E]
parser_profiles immutability (SQLite) content of a stored version cannot be changed or deleted [E]
parser_profiles immutability (SQLite) at most one active version and unique version numbers [E]
```
4. Verify-on-open (mutation: the new names removed from the required lists):
```
00:00 +4 -1: dropping idx_runs_one_draft_per_date fails verification [E]
00:00 +4 -2: dropping idx_parser_profiles_version_no fails verification [E]
00:00 +4 -3: dropping idx_parser_profiles_one_active fails verification [E]
00:00 +4 -4: dropping trg_parser_profiles_no_content_update fails verification [E]
00:00 +4 -5: dropping trg_parser_profiles_no_delete fails verification [E]
```
After the DDL change, the S14B trigger test failed in its **seed** step (`UNIQUE constraint failed: runs.run_date`), because its fixture had two drafts on one date. I fixed the fixture as described in §2, without touching any assertion.

### Green (final, fresh)

| Command | Result |
|---|---|
| `flutter pub get --enforce-lockfile` | exit 0 |
| `flutter analyze` | `No issues found!` exit 0 |
| `dart analyze --fatal-infos` (core) | `No issues found!` exit 0 |
| `flutter test` | `00:06 +122: All tests passed!` exit 0 (was 86 before S15) |
| new repo tests only | `00:00 +31: All tests passed!` (20 run + 11 profile/settings) |
| `dart test` (core) | `00:02 +182: All tests passed!` exit 0 |
| `dart format --output=none --set-exit-if-changed .` | `Formatted 88 files (0 changed)` exit 0 |
| `dart run tool/guard_no_network.dart` | `No-network guard passed (42 Dart file(s), 2 pubspec(s) scanned).` exit 0 |
| `dart run tool/guard_data_files.dart` | `Data-file guard passed (186 candidate path(s) checked, 20 ignore self-check(s) passed).` exit 0 |
| `dart run build_runner build --delete-conflicting-outputs` | working tree unchanged (no schema-table change in S15) |
| `git status --short packages documents` | empty: core and docs untouched |

I did not re-run the core coverage gate or the differential check: `packages/rating_core` did not change in this step, and both passed in S14B.

## 4) Decisions made

All are recorded under D-030.
- **Three extra `finalizeRun` parameters.** The core `RankingResult` carries only the date, so `finalizeRun` also takes `sourceSha256` and `versionNo`; without them the prompt's mismatch check is impossible. The core also keeps operator reasons outside the ranking, so the method takes `resolutions` too. `createOrReplaceDraftRun` takes `parserProfileId`, `issues`, `resolutions`, row counts, `correctionReason` and `supersedesRunId`.
- **Strict versions.** `versionNo` must equal the next version. A v2+ draft must supersede the latest final run (`versionNo - 1`) of the same date. This blocks gaps and wrong links.
- **Fail-closed extras:**
  - finalize refuses a ranking whose row totals do not equal `rankingTotalSum`;
  - any write refuses a resolution that names an issue not in the list;
  - row counts must satisfy `0 <= approved <= read`.
- **Issue storage.** `run_issues.params_json` holds `{issueId, params, rowIndex, isResolved, resolution?}`. There is no column for the core issue ID or the mapping/exclusion decision, and changing the schema was out of scope.
- **Database rules beyond the prompt:** the `runs` triggers lock `quarantined` runs (the prompt says quarantined runs are immutable like final ones), and parser profiles get content and delete triggers, unique versions, and a single active version.
- **Default profile content** is minimal (`configVersion`, `approvedStatuses`, `excludedStatuses`). S19 defines the full format.
- **Currency symbol** cannot be reset to none, because it is always shown. It is capped at 8 characters and screened for formula prefixes.

## 5) Open questions

1. **S14B Windows check**, still open from S14B:
   ```
   flutter build windows --debug
   dir build\windows\x64\runner\Debug\
   ```
   Confirm no `sqlcipher*.dll` is listed, then tick S14B.
2. **Quarantine vs. re-run of the same day (needed before S25).** The blueprint's `UNIQUE(run_date, version_no)` still counts a quarantined run. After a crash quarantines draft v1, `getNextVersionForDate` still returns 1 (no final run exists), but a new v1 draft is refused with `versionConflict`. A test documents this; it fails safely and keeps no partial state. Options:
   - (a) make the unique index ignore quarantined runs (recommended, small schema change);
   - (b) let quarantined runs advance the version number (but then v2 would need a correction reason and a final run to supersede).

   Which do you want?
3. **Branch.** The prompt says to commit on `main`. This session may only push to `claude/ecstatic-ritchie-tnjnv4`, so the commit is there.
4. **New failure codes need Azerbaijani text in S21.** The new `RunFailureCode`, `ProfileFailureCode` and `SettingsFailureCode` values are codes only.

## 6) Next step

S16 Backup service and startup integrity check (not started).
