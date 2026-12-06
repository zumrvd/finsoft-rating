# S16 Report — Backup service and startup integrity check (M2 Gate)

## 1) Done

**M2 Gate is ready for review.** S12–S16 are all ticked in `PROGRESS.md`, and every check passes (§3).

**Before S16 (separate commit `0fbdc0b`), following your answers:**
- S14B ticked, since you confirmed its Windows check.
- The quarantine fix you approved (option a from the S15 report). The table-level `UNIQUE(run_date, version_no)` is replaced by the verified partial index `idx_runs_date_version_live … WHERE status <> 'quarantined'`. A crash-quarantined run keeps its evidence but frees its version number, so the day can be redone as v1.
- Test-first:
  - the old "fails closed" test now expects the re-run to succeed (red, then green);
  - a new test proves that two live runs still cannot share a date and version.
- D-030 has a follow-up note.

**S16:**
- **`DbIntegrityChecker`** (`lib/data/db/db_integrity_checker.dart`) has three checks:
  - `checkDatabase(db)` runs `PRAGMA integrity_check` on an open database.
  - `checkFile(path)` runs it on a file opened read-only.
  - `verifyTriggersPresent(db)` checks the required triggers and indexes by content.

  `Ok` only for the single row `ok`. Anything else, including `SQLITE_CORRUPT` / `NOTADB` errors, returns `DbFailure(corruptDatabase)`.
- **Startup integrity check:** `AppDatabase.beforeOpen` now runs `PRAGMA integrity_check` before anything else, and refuses a corrupt file with `DbFailure(corruptDatabase)`.
- **`BackupService` port** (`lib/application/ports/backup_service.dart`) and **`SqliteBackupService`** (`lib/data/backup/`).
  - **createBackup:**
    1. writes `VACUUM INTO <name>.tmp`. This is a transactional snapshot of the live WAL database, so there is no raw file copy and no new dependency;
    2. verifies the snapshot, then renames it to `finsoft_rating_YYYYMMDD_HHMMSS_mmm.db` (UTC). An existing name is never overwritten;
    3. copies to the secondary folder if one is set: `.tmp`, same SHA-256, integrity check, rename;
    4. prunes both folders;
    5. logs `backup_created` with basename, SHA-256, size, reason code and counts. Folder paths are never logged.

    On failure it deletes the `.tmp`, logs `backup_failed`, returns `backupFailed`, and runs are never touched. If the secondary copy fails, the primary is kept, both entries are logged, and `secondaryCopyFailed` is returned.
  - **verifyBackupFile** never changes the file. It checks:
    - read-only integrity;
    - `user_version == AppDatabase.currentSchemaVersion`;
    - a scratch copy in the system temp folder, opened as a full `AppDatabase` (pragmas, triggers and indexes by content);
    - the audit chain and tail anchor;
    - a readable `app_meta`.
  - **Retention:** keep the newest backup of each of the 30 most recent backup days, the first backup of every month (forever), and always the newest. Files that are not backup names are never touched.
  - **listBackups:** newest first, with file name, `createdAt` (from the name), size and `isVerified`.
  - **restoreBackup:**
    1. verifies the backup first; if that fails, the live database is not even closed;
    2. closes the live database;
    3. keeps `<live>.pre_restore_<stamp>.db` (never auto-deleted);
    4. copies to `.restore.tmp`, deletes stale `-wal` / `-shm` / `-journal`, and renames over the live file;
    5. reopens it as a full `AppDatabase` (integrity, triggers by content), verifies the chain, and appends `backup_restored`.

    Any failure puts the safety copy back and returns `restoreFailed`.
- **Migration harness** (`test/data/migration_test.dart`): `schemaTablesByVersion` (v1 today); `user_version`; STRICT on every table; repeated opens do not change or duplicate anything; a file with a newer `user_version` is refused (`migrationFailed`).
- No temporary `.db` file is left behind: all tests use `Directory.systemTemp` folders deleted in `tearDown`. After the run, the repo and `/tmp` have none.

## 2) Files created or changed

**New files (each in 2–3 plain sentences):**
- `lib/application/ports/backup_service.dart`: the contract for creating, listing, verifying and restoring backups, with the `BackupInfo` / `BackupResult` types and the typed `BackupFailure`. The app and the later UI depend on this file, not on SQLite.
- `lib/data/backup/sqlite_backup_service.dart`: makes backups with SQLite's `VACUUM INTO`, checks every new file before keeping it, and prunes old ones by the 30-day + monthly rule. Restore checks the backup first, keeps a safety copy of the current database, and puts it back if anything goes wrong.
- `lib/data/db/db_integrity_checker.dart`: asks SQLite whether a database file is healthy (`PRAGMA integrity_check`) and whether all protective triggers are still in place. The app runs it on every start, so a damaged database is refused instead of used.
- `test/data/backup_service_test.dart`: 18 tests with real temporary database files. They cover backup, the secondary copy, failures, retention, full restore, refusing tampered or corrupt backups, rollback, listing, and the integrity checker.
- `test/data/migration_test.dart`: 4 tests that pin down what schema v1 looks like and that reopening is harmless. It is the place where a future v2 adds its upgrade test.
- `handoff/S16_report.md`: this report.

**Changed:**
- `lib/data/db/app_database.dart`: `currentSchemaVersion` constant; startup integrity check in `beforeOpen`.
- `DECISIONS.md`: D-031 added. `PROGRESS.md`: S16 ticked, "Current step: S17 (M2 Gate ready for review)".
- In the pre-S16 commit `0fbdc0b`: `schema_tables.dart` (+ regenerated `.g.dart`), `triggers.dart`, `run_repository_test.dart`, `trigger_content_verification_test.dart`, `DECISIONS.md`, `PROGRESS.md`.
- Not touched: `packages/rating_core/**`, `documents/**`, `pubspec.yaml`, `pubspec.lock`.

## 3) Commands run and their results

**Spike (before coding):** in Python's sqlite3 3.53.1, `VACUUM INTO` from a WAL database gave `user_version (1,)`, the trigger was present, `journal_mode` was `delete`, and `integrity_check` returned `ok`. So `VACUUM INTO` is enough, and the backup is a plain single file.

**Red (stub service and checker returning "todo"):** 15 failing:
```
createBackup writes a verified, audited snapshot named by UTC time [E]
createBackup copies to the secondary folder and verifies the copy [E]
createBackup a failing secondary copy keeps the primary and is reported [E]
createBackup a failed backup returns a failure, logs it, and keeps the run [E]
createBackup rejects a malformed reason code and an empty folder [E]
retention keeps 30 newest days, first backup of each month, and newest [E]
retention createBackup prunes the folder with that policy [E]
restoreBackup restores every row, the audit chain and triggers [E]
restoreBackup a backup with a broken audit chain is refused, live unchanged [E]
restoreBackup a corrupted backup is refused without touching the live file [E]
restoreBackup a missing backup file is refused [E]
listBackups lists newest first with size and verification flag [E]
DbIntegrityChecker a healthy database passes [E]
DbIntegrityChecker a corrupted file fails closed with corruptDatabase [E]
DbIntegrityChecker startup refuses to open a corrupted database [E]
00:01 +6 -15: Some tests failed.
```
Some tests passed against the stub, and I want to be honest about why:
- **The 4 migration tests** lock in behaviour that already existed.
- **"never prunes the newest"** passed because an empty prune list passes it trivially.
- **"a missing trigger fails verifyTriggersPresent"** passed because the stub returned `Err`.
- **"a failure while replacing rolls back"** was added after the code. It shows a failed restore leaves the live data intact. The "replace succeeded but verification failed" rollback cannot be reached through the public API, because the backup was already fully verified before the replacement.

Quarantine fix (pre-S16 commit): `markRunQuarantined a quarantined run frees its version: the day can be redone as v1 [E]`, then green.

**Green (final, fresh):**

| Command | Result |
|---|---|
| `flutter pub get --enforce-lockfile` | exit 0 |
| `flutter analyze` | `No issues found!` exit 0 |
| `dart analyze --fatal-infos` (core) | `No issues found!` exit 0 |
| `flutter test` | `00:07 +146: All tests passed!` exit 0 (124 before S16) |
| backup + migration tests | `00:01 +22: All tests passed!` (18 backup, 4 migration) |
| `dart test` (core) | `00:03 +182: All tests passed!` exit 0 |
| `dart format --output=none --set-exit-if-changed .` | `Formatted 93 files (0 changed)` exit 0 |
| `dart run tool/guard_no_network.dart` | `No-network guard passed (45 Dart file(s), 2 pubspec(s) scanned).` exit 0 |
| `dart run tool/guard_data_files.dart` | `Data-file guard passed (192 candidate path(s) checked, 20 ignore self-check(s) passed).` exit 0 |
| `build_runner build` | working tree unchanged |
| `find . -name "*.db*"` (excluding `.dart_tool`, `build`) | none |
| leftover `finsoft_*` folders in `/tmp` (`TMPDIR=/tmp`) | 0 |
| `git status --short packages documents` | empty: untouched |

Backup and migration tests that passed (from `flutter test -r expanded`):
- **createBackup**: writes a verified, audited snapshot named by UTC time; copies to the secondary folder and verifies the copy; a failing secondary copy keeps the primary and is reported; a failed backup returns a failure, logs it, and keeps the run; rejects a malformed reason code and an empty folder.
- **retention**: keeps 30 newest days, first backup of each month, and newest; never prunes the newest backup and ignores foreign files; createBackup prunes the folder with that policy.
- **restoreBackup**: restores every row, the audit chain and triggers; a backup with a broken audit chain is refused, live unchanged; a corrupted backup is refused without touching the live file; a failure while replacing rolls back to the live data; a missing backup file is refused.
- **listBackups**: newest first with size and verification flag.
- **DbIntegrityChecker**: a healthy database passes; a corrupted file fails closed with `corruptDatabase`; startup refuses to open a corrupted database; a missing trigger fails `verifyTriggersPresent`.
- **migration**: the current schema version has a fixture entry; a new v1 file has `user_version` 1, the v1 tables, all STRICT; reopening runs `beforeOpen` again without duplicating anything; a file from a newer schema version is refused.

## 4) Decisions made

All are recorded under D-031.
- **`VACUUM INTO` instead of the Backup API.** It is built in, transactional, keeps the schema and `user_version`, and needs no dependency.
- **Backup names use UTC.** Local-time names could repeat or jump when daylight saving time changes.
- **What "30 daily" means.** It is the newest backup of each of the 30 most recent days that have a backup. Several backups on one day collapse to the newest. The first backup of each month is kept forever. The same rule applies to the secondary folder.
- **Verification uses a scratch copy.** It runs on a temp copy so the full open-time checks (pragmas, triggers by content, audit chain) can run without ever writing to the backup itself.
- **`restoreBackup` also takes an `Actor`,** so the `backup_restored` audit entry has an author. The pre-restore safety copy is never deleted automatically.
- **Secondary-copy failure keeps the primary** and returns `secondaryCopyFailed`, so the user is warned instead of losing the primary backup.
- **Pruning cannot fail a backup.** A file that cannot be deleted is counted in the audit entry (`prune_failed_count`).

## 5) Open questions

1. **Branch.** The prompt says to commit on `main`; this session may only push to `claude/ecstatic-ritchie-tnjnv4`. Both commits (`0fbdc0b` and the S16 commit) are there.
2. **Restore failures are not audit-logged.** The live database is closed at that point. S25/S30 could log a `backup_restore_failed` entry once the database is reopened. Should they?
3. **New failure codes need Azerbaijani text later.** `BackupFailureCode` values are codes only; the text comes in S21.

## 6) Next step

M2 Gate review, then S17 Fixture generator (mock and hostile files). Not started.
