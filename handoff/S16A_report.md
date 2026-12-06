# S16A Report — M2 audit fixes and telemetry guard

**Plan (stated before work):**
1. G1/G3: `db_pragmas.dart`, `app_database.dart`, new `test/data/replace_bypass_test.dart`, `migration_test.dart`.
2. G2: `drift_run_repository.dart`, `app_failure.dart`, `run_repository_test.dart`.
3. G4–G6: `sqlite_backup_service.dart`, `backup_service.dart`, `backup_service_test.dart`.
4. G7: `triggers.dart`, `drift_roster_repository.dart`, `roster_collision_test.dart`, `trigger_content_verification_test.dart`.
5. G8 + docs: `tool/guard_no_network.dart` and its test, `DECISIONS.md`, `PROGRESS.md`, `README.md`.

## 1) Done

All eight audit gaps are closed. Each of G1–G7 had a failing test before its code change (red output in §3).

- **G1, REPLACE bypass.** `PRAGMA recursive_triggers = ON` is set on every open and read back. If it is not 1, the open fails closed (`openFailed`, `recursive_triggers_not_enabled`). `INSERT OR REPLACE` now aborts on:
  - a final run;
  - a quarantined run;
  - a stored parser-profile version;
  - an `audit_log` row.

  Before the fix, all four were silently replaced (confirmed by the red run).
- **G2, final runs carry every decision.** `finalizeRun` refuses with the new `RunFailureCode.decisionMissing` unless every ranking issue with `isResolved == true` has a resolution with a non-empty reason:
  - `resolution_missing` when there is no resolution;
  - `resolution_reason_missing` when the reason is blank.

  A row exclusion (`userExcludedRow`) is matched through `params.sourceIssueId`, because the core keys the operator's exclusion by the issue that caused it. A resolution must still name an issue of the ranking (or such a source issue); otherwise it fails with `resolution_for_unknown_issue`. The stored exclusion row now carries its reason, `resolved_by` and `resolved_at`. `run_finalized` adds `resolved_issue_count`. Drafts keep only the unknown-resolution check, since a draft may still have open decisions.
- **G3, integrity before migrations.** `onUpgrade` runs `PRAGMA integrity_check` first. Schema steps go through a new `migrateSchema` hook, which is empty in v1. The test uses a real fake upgrade: a v2 test subclass opens a damaged v1 file. It is refused with `corruptDatabase`, and the migration step never runs. I corrected D-031's wording.
- **G4, restore rollback.**
  - A throwing `closeLiveDb` returns `restoreFailed` (`close_live_db`), and the live file is untouched.
  - Rollback copies the safety copy to `<live>.rollback.tmp`, then renames it over the live file. It never copies straight onto the live file.
  - If the rollback fails, the result is the new `restoreFailedSafetyCopyKept`, with the safety copy's basename as `detailCode`. The safety copy is kept.
- **G5, retention.**
  - The backup just written is never pruned, via `selectForPruning(protect:)`. This holds even when the clock jumped back.
  - `createBackup` first deletes `<backup name>.tmp` files older than 1 hour in the primary folder and in an existing secondary folder.
  - Listing and delete errors are caught. Each one is audited as `backup_prune_failed` (folder, step, detail code, count) and never fails the backup.
- **G6, verify cleanup.** `verifyBackupFile` catches errors when it creates, closes or deletes its scratch folder. A cleanup error never replaces the result.
- **G7, external ID.** `idx_employees_external_id ON employees(external_id) WHERE external_id IS NOT NULL` covers all employees. It replaces the active-only index and is verified by content on open. The repository checks active and inactive employees on every create and update.
- **G8, telemetry guard (A-013).** `tool/guard_no_network.dart` keeps its name, so CI is unchanged.
  - It no longer bans `http`, `HttpClient`/sockets, URL literals or `url_launcher`.
  - It bans analytics, telemetry and crash-reporting packages (sentry, crashlytics, analytics, appcenter, bugsnag, datadog, mixpanel, amplitude, segment, posthog, and similar). It matches whole words of the package name.
  - It now also scans `pubspec.lock`, so a transitive telemetry package fails CI.
- **No exception escapes** `createBackup`, `verifyBackupFile` or `restoreBackup` for file-system, SQLite or `DbFailure` errors. The caller's `closeLiveDb` is caught as any throwable.

## 2) Files created or changed

**New files (each in 2–3 plain sentences):**
- `test/data/replace_bypass_test.dart`: proves that `INSERT OR REPLACE` cannot swap a final run, a quarantined run, a stored parser profile or an audit entry. It also checks that `recursive_triggers` is on after every open. Without that pragma, SQLite's REPLACE deletes the old row without firing the protective delete triggers.
- `handoff/S16A_report.md`: this report.

**Changed:**
- `lib/data/db/db_pragmas.dart`: `recursive_triggers = ON`, verified.
- `lib/data/db/app_database.dart`: integrity check at the start of `onUpgrade`; `migrateSchema` hook.
- `lib/data/db/triggers.dart`: `idx_employees_external_id` (all employees); the constant is renamed to `externalIdIndex`.
- `lib/data/repositories/drift_run_repository.dart`: decision check, exclusion matching by source issue, and `resolved_issue_count`.
- `lib/data/repositories/drift_roster_repository.dart`: external ID is unique across all employees.
- `lib/data/backup/sqlite_backup_service.dart`:
  - a `BackupFileOps` seam (copy, rename, list, delete folder; the real file system by default, and tests inject failures);
  - safe rollback;
  - protected new backup, stale `.tmp` cleanup and `backup_prune_failed`;
  - guarded cleanup.
- `lib/application/ports/app_failure.dart`: `RunFailureCode.decisionMissing`.
- `lib/application/ports/backup_service.dart`: `BackupFailureCode.restoreFailedSafetyCopyKept`.
- `tool/guard_no_network.dart` and `test/tool/guard_no_network_test.dart`: the telemetry guard and its tests (rewritten for the new rule).
- Tests: `run_repository_test.dart` (+4), `migration_test.dart` (+1), `backup_service_test.dart` (+7), `roster_collision_test.dart` (one test replaced, one added), `trigger_content_verification_test.dart` (new index name).
- `DECISIONS.md`:
  - S16A notes under D-010, D-028, D-029, D-030 and D-031;
  - the D-031 startup bullet corrected;
  - A-013 marked "Implemented in S16A".
- `PROGRESS.md`: S16A ticked; "Current step: S17".
- `README.md`: the guard comment now says "no telemetry packages".
- Not touched: `packages/rating_core/**`, `documents/**`, `pubspec.yaml`, `pubspec.lock`. The generated `.g.dart` is unchanged, because the schema columns did not change; `build_runner` left the tree unchanged.

## 3) Commands run and their results

**Pre-flight (before any change):** `flutter analyze` No issues; `flutter test` +146 passed; core `dart analyze --fatal-infos` No issues; core `dart test` +182 passed; both guards passed. `PROGRESS.md` showed "Current step: S16A".

**Red evidence (each before its fix):**

G1 (`test/data/replace_bypass_test.dart`):
```
recursive_triggers is ON after open [E]
  Expected: <1>
    Actual: <0>
INSERT OR REPLACE cannot overwrite a final run [E]
  Expected: throws <Instance of 'SqliteException'>
    Actual: <Instance of 'Future<String>'>
INSERT OR REPLACE cannot overwrite a quarantined run [E]   (same)
INSERT OR REPLACE cannot overwrite a stored parser profile [E]   (same, Future<void>)
INSERT OR REPLACE cannot overwrite an audit_log row [E]   (same, Future<void>)
00:00 +0 -5: Some tests failed.
```
G2 (`run_repository_test.dart`):
```
finalizeRun decisions (S16A G2) a resolved issue without a reason is refused [E]
  Expected: <Instance of 'Err<Object?, AppFailure>'> with `code`: RunFailureCode:<RunFailureCode.decisionMissing>
    Actual: Ok<StoredRun, AppFailure>:<Ok(Instance of 'StoredRun')>
finalizeRun decisions (S16A G2) a resolved issue without any resolution is refused [E]
  Expected: ... RunFailureCode.decisionMissing
    Actual: Ok<StoredRun, AppFailure>:<Ok(Instance of 'StoredRun')>
finalizeRun decisions (S16A G2) a row exclusion is matched through its source issue ... [E]
  Bad state: expected Ok, got RunFailure(code: invalidInput, detailCode: resolution_for_unknown_issue)
00:01 +22 -3: Some tests failed.
```
"A resolution for an issue not in the ranking is refused" passed at once, because S15 already enforced it. I kept it as a regression lock.

G3 (`migration_test.dart`):
```
S16A G3: a corrupt file is refused before any migration step runs [E]
  Expected: false
    Actual: <true>
00:00 +4 -1: Some tests failed.
```
The file was refused by `beforeOpen`, but only after the migration step had run on it.

G4 / G5 / G6 (`backup_service_test.dart`):
```
retention S16A G5: a clock jumped back >30 days never prunes the new backup [E]
  Expected: true
    Actual: <false>
retention S16A G5: stale .tmp backups older than 1 hour are removed first [E]
  Expected: false
    Actual: <true>
retention S16A G5: a listing failure is audited and does not fail the backup [E]
  FileSystemException: injected list failure, path = ''
restoreBackup S16A G4: damage found after the rename rolls back via temp + rename [E]
  Expected: an object with length of <2>
     Which: has length of <1>
restoreBackup S16A G4: a failing rollback returns a typed failure and keeps the safety copy [E]
  Expected: ... BackupFailureCode.restoreFailedSafetyCopyKept
    Actual: Err<void, AppFailure>:<Err(BackupFailure(code: restoreFailed, detailCode: sqlite_11))>
restoreBackup S16A G4: a failing closeLiveDb is a typed failure, live untouched [E]
  Bad state: injected close failure
verifyBackupFile cleanup (S16A G6) a scratch-folder delete error never replaces the result [E]
  FileSystemException: injected delete failure, path = ''
00:02 +18 -7: Some tests failed.
```
Before these tests, I added the `BackupFileOps` seam as a pure refactor and confirmed it green (18/18), so the red runs above test the behaviour and not missing API.

G7 (`roster_collision_test.dart`, `trigger_content_verification_test.dart`):
```
a missing or altered external-ID index fails verification [E]
an inactive holder still blocks its externalId (S16A G7) [E]
  Expected: <Instance of 'Err<Object?, AppFailure>'> with `code`: RosterFailureCode:<RosterFailureCode.duplicateExternalId>
    Actual: Ok<Employee, AppFailure>:<Ok(Employee(id: id-4, fullName: Test İşçi İki, externalId: M-001, isActive: true))>
unique index blocks a raw inactive + active externalId pair (S16A G7) [E]
  Expected: throws <Instance of 'SqliteException'>
    Actual: <Instance of 'Future<void>'>
00:00 +29 -3: Some tests failed.
```
G8: the new tests failed to compile first (`Method not found: 'isTelemetryPackage'`, `'scanLockfile'`).

**Green (final, fresh run):**

| Command | Result |
|---|---|
| `flutter pub get --enforce-lockfile` | exit 0 |
| `flutter analyze` | `No issues found!` |
| `flutter test` | `00:08 +163: All tests passed!` (146 before) |
| `dart format --output=none --set-exit-if-changed .` (root) | `Formatted 94 files (0 changed)` |
| core `dart analyze --fatal-infos` | `No issues found!` |
| core `dart test` | `00:02 +182: All tests passed!` |
| core `dart format --output=none --set-exit-if-changed .` | `Formatted 48 files (0 changed)` |
| `dart run tool/guard_no_network.dart` | `Telemetry guard passed (45 Dart file(s), 2 pubspec(s), 2 lockfile(s) scanned).` exit 0 |
| `dart run tool/guard_data_files.dart` | `Data-file guard passed (196 candidate path(s) checked, 20 ignore self-check(s) passed).` exit 0 |
| `dart run build_runner build --delete-conflicting-outputs` | no generated file changed |
| leftover `/tmp/finsoft_*` folders; `*.db*` files in the repo | 0; none |
| `git diff packages documents` | empty |

Test count: 146 → 163 (+17).
- G1: +5.
- G2: +4.
- G3: +1.
- G4: +3.
- G5: +3.
- G6: +1.
- G7: +1 net (one replaced, one added).
- Guard: 10 → 9 tests, rewritten for the new rule.

**CI:** not observable from this session. The CI file was not changed: same guard command, and no new steps.

## 4) Decisions made

No new D- numbers; every decision is a note under an existing entry.
- **G7 replaces one test on purpose.** The S14B test "inactive holder does not block; reactivation then does" encoded the old active-only rule, which the audit called a bug. It is replaced by the stricter "an inactive holder still blocks its externalId" (create and update), plus a raw-SQL index test. This tightens the test; nothing was weakened. Schema v1 changed in place, because no user database exists yet (pre-release, as for the S15 follow-up). A dev database with the old index would fail closed on open (`missing_index_idx_employees_external_id`).
- **G2 failure code.** I added a dedicated `RunFailureCode.decisionMissing` instead of reusing `invalidInput`, so the Rating page (S24) can say "a decision needs a reason" rather than "bad input". The rule applies to `finalizeRun` only; drafts can still be saved with open decisions.
- **G5 stale-file rule.** Only `<valid backup name>.tmp` files are touched, and only when their file modification time is more than 1 hour older than the injected clock. Younger ones may belong to a backup still running. Foreign `.tmp` files are never touched.
- **G5 audit shape.** One `backup_prune_failed` entry per folder and step that had a problem (codes and counts only, no paths). `backup_created` adds `stale_tmp_deleted_count`.
- **G4 seam.** `BackupFileOps` is a small constructor dependency (copy, rename, list, delete folder) instead of test-only hooks inside the service. Production always uses the default.
- **G8 scope.** Matching uses whole words of the package name (`sentry_flutter` and `flutter_segment` are banned; `segmented_button_slide` is allowed). I also scan `pubspec.lock`, because a transitive crash reporter would leak just the same; this closes D-010's "direct dependencies only" limitation for telemetry. The `url_launcher` path restriction was dropped with the rest of the offline rule (A-013).
- I added a note under **D-029** too (not in the prompt's list), because its external-ID text would otherwise be wrong.

## 5) Open questions

1. **Branch.** The prompt says to commit on `main`; this session may only push to `claude/ecstatic-ritchie-tnjnv4`. The commit is there.
2. **Restore failures are still not audit-logged** (this was S16 open question 2). With `restoreFailedSafetyCopyKept`, the UI (S30) should tell the user the safety copy's file name and log a `backup_restore_failed` entry once a database opens again. Should it?
3. **New codes need Azerbaijani text in S21:** `decisionMissing`, `restoreFailedSafetyCopyKept`.

## 6) Next step

S17 Fixture generator (mock and hostile files). Not started.
