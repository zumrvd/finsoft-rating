STEP S15 of 36: Run, rows, issues, parser profile, and settings repositories (M2)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S14 built `RosterRepository`. This step defines the remaining persistence ports (`RunRepository`, `ProfileRepository`, `SettingsRepository`) and implements them over `AppDatabase` in `lib/data/repositories/`. This covers draft/final runs, immutable `final` run snapshots (`run_rows` + `run_issues`), corrected `v2` versioning, immutable `parser_profiles` versions, and `settings`. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (including the Owner amendments A-001…A-012, which override older entries), and the blueprint sections on database, money safety and validation (v2 corrected runs), reading the FinSoft export (`parser_profile`), and errors, recovery and backups. Use section names, not numbers.

GOAL
Transactional `DriftRunRepository`, `DriftProfileRepository`, and `DriftSettingsRepository` supporting draft persistence, atomic finalization (verified by SQLite triggers), corrected `v2` run creation, versioned immutable parser profiles, and typed settings.

HARD RULES FOR THIS STEP
- Single-transaction multi-row writes (`runs` + `run_rows` + `run_issues` + `audit_log`).
- Never overwrite a `final` run (`v1` stays untouched forever; corrections create `v2` with `supersedesRunId` and mandatory non-empty `correctionReason`).
- `parser_profiles` are versioned and immutable: editing a profile inserts a new row with `version_no = max + 1`, marks it active, and marks earlier versions inactive so historical runs always reference the exact profile version used.
- Audit entries hold codes, counts, hashes, and IDs only — never employee names or sales amounts.
- No new dependencies. Do not modify `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S14, S14A and S14B ticked and `"Current step: S15"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `lib/application/ports/run_repository.dart`
- `lib/application/ports/profile_repository.dart`
- `lib/application/ports/settings_repository.dart`
- `lib/data/repositories/drift_run_repository.dart`
- `lib/data/repositories/drift_profile_repository.dart`
- `lib/data/repositories/drift_settings_repository.dart`
- `test/data/run_repository_test.dart`
- `test/data/profile_settings_repository_test.dart`

SPECIFICATION

1) `ProfileRepository` & `DriftProfileRepository`
- `ParserProfileRecord`: `id`, `versionNo`, `name`, `configJson`, `isActive`, `createdAt`.
- `getActiveProfile()`, `getProfileById(String id)`, `listProfiles()`, `saveNewProfileVersion({required String name, required String configJson, required Actor actor})` (always inserts `versionNo = latest + 1`), `ensureDefaultProfileExists(Actor actor)`.

2) `SettingsRepository` & `DriftSettingsRepository`
- Key-value typed wrapper over `settings` table for app config (`perRowCeilingMinor`, `tieBreakerMode`, `fileTotalScope`, `currencySymbol` (default `₼`, A-008), `exportDir`, `archiveDir`, `backupDir`, `secondaryBackupDir`, `flagZeroAmounts`), reading defaults cleanly when unset, validating every value on write (reject unknown keys and invalid values with a typed failure), and writing with audit entry (`settings_updated`, key name only, never the value if it is a path).
- NOT in settings: `approvedStatuses` / `excludedStatuses` live only in the parser profile (A-007); no `autoLockMinutes` (A-001); no `archiveRetentionMonths` (A-006, archive is never auto-deleted).

3) `RunRepository` & `DriftRunRepository`
- `createOrReplaceDraftRun(...)`: saves/updates a `draft` run (`status = 'draft'`) for `(runDate, versionNo)` + draft issues; fails if that `(runDate, versionNo)` is already `final`.
- `getNextVersionForDate(LocalDate date)`: returns `1` if no final run exists for `date`, else `maxFinalVersion + 1`.
- `findDraftRuns()`: used by startup recovery in S25.
- `finalizeRun({required String draftRunId, required RankingResult ranking, required String outputSha256, required String outputPath, required String archiveSourcePath, required String archiveOutputPath, required Actor actor})` (archive paths are REQUIRED: S25 archives the verified files before finalizing, so a final run always points at its archived evidence):
  - Inside one `db.transaction`:
    1. Verify run exists and is `draft`, `ranking.canExport` is true, and the run's stored `sourceSha256`, `runDate` and `versionNo` match the ranking being finalized (refuse a mismatched ranking).
    2. Insert `run_rows` (with `employeeNameSnapshot`, `rank`, `totalMinor`, `approvedRowCount`, `isActiveSnapshot`) and `run_issues` (including confirmation flags/reasons) WHILE status is still `draft`.
    3. Update `runs` setting `status = 'final'`, `outputSha256`, `outputPath`, `archiveSourcePath`, `archiveOutputPath`, `grandTotalMinor`, `rowsRead`, `rowsApproved`, `finalizedAt`. (Because triggers block changes AFTER `status = 'final'`, inserting child `run_rows` happens just before flipping `status` to `'final'`.)
    4. Append `run_finalized` to `audit_log`.
- `markRunQuarantined(String draftRunId, String reasonCode, Actor actor)` (for startup crash recovery). `quarantined` runs are immutable like `final` ones (S14B triggers).
- At most one `draft` per `runDate` (enforce with a partial unique index or repository check + test).
- `listRuns()`, `getRunDetail(String runId)` (returns run + rows + issues).

TESTS
- `run_repository_test.dart`:
  - Draft -> finalize round-trip saves `run_rows`, `run_issues`, and flips `status` to `'final'`.
  - Attempting to modify or overwrite a finalized run, its `run_rows` or its `run_issues` fails at SQLite trigger level.
  - `finalizeRun` with a ranking whose source hash/date differs from the draft is refused; a second `finalizeRun` on the same run is refused.
  - Corrected `v2` run for same `runDate` succeeds with `versionNo == 2`, `supersedesRunId == v1.id`, `correctionReason`, leaving `v1` intact; empty `correctionReason` on `v2` is rejected.
  - `audit_log` chain remains valid across all operations and contains zero employee names or raw amounts.
- `profile_settings_repository_test.dart`:
  - Profile versioning increments `versionNo`, keeps old versions readable by ID, and updates `isActive`.
  - Settings defaults, round-trip persistence, invalid value rejection (negative ceiling, unknown key, unknown `fileTotalScope`).

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-030`: `parser_profiles` are append-only versioned rows; `finalizeRun` inserts `run_rows`/`run_issues` in the same transaction immediately before flipping `runs.status` to `'final'` (after which SQLite triggers enforce permanent immutability); `v2` runs require non-empty `correctionReason` and `supersedesRunId`. Confirmed.
- `PROGRESS.md`: tick S15 only after all acceptance checks pass; set `"Current step: S16"`.

DO NOT
Write Excel `.xlsx` files or UI code yet. Add dependencies. Touch `packages/rating_core` or `documents/`. Start S16.

ACCEPTANCE
- `flutter analyze`, `flutter test` (paste counts and new repo test results), `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S15: Run, issue, profile, and settings repositories"` on `main`.

Now write your 5-line plan, do the step, write the full report (AGENTS.md format) to `handoff/S15_report.md` BEFORE committing and include it in the step commit (A-011), then reply with a brief confirmation in chat and STOP.
