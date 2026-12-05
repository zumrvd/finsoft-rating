STEP S16 of 36: Backup service, startup integrity check, and migration test harness (M2 Gate)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S12–S15 built the `drift` database, triggers, audit chain, and all repositories. This final step of Milestone M2 adds `BackupService` (using SQLite Backup / `VACUUM INTO` + integrity verification + retention pruning), startup `PRAGMA integrity_check`, verified restore-to-temp testing, and a schema migration test harness. Passing S16 closes the M2 Data gate. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (including the Owner amendments A-001…A-012, which override older entries), and the blueprint sections on database, errors, recovery and backups, and testing and acceptance (migration tests). Use section names, not numbers.

GOAL
Production `BackupService` + `DbIntegrityService` in `lib/data/backup/`, verified backup-and-restore tests, startup `PRAGMA integrity_check` detection of corrupted DBs, and automated migration test harness ready for future schema versions.

HARD RULES FOR THIS STEP
- Backups MUST use SQLite's transactional snapshot (`VACUUM INTO ?` or `sqlite3` Backup API — never raw file copy of an open WAL database while connections are active).
- Every created backup MUST be immediately verified with `PRAGMA integrity_check` on the backup file (and audit-logged); invalid backups are deleted and return failure.
- Retention policy: keep up to 30 daily backups + 1 monthly snapshot per month (never deleting the newest backup if disk pruning triggers), plus optional copy to a configured secondary backup directory.
- Tests MUST clean up all temporary `.db` files in `Directory.systemTemp` so zero `.db` files exist inside the repo.
- No new dependencies unless strictly required (check `sqlite3` package's `backup` or `VACUUM INTO` support first). Do not touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S15 ticked and `"Current step: S16"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `lib/application/ports/backup_service.dart`
- `lib/data/backup/sqlite_backup_service.dart`
- `lib/data/db/db_integrity_checker.dart`
- `test/data/backup_service_test.dart`
- `test/data/migration_test.dart`

SPECIFICATION

1) `DbIntegrityChecker` (`db_integrity_checker.dart`)
- Runs `PRAGMA integrity_check;` on an `AppDatabase` or file path; returns `Ok` iff result is single row `'ok'`, else `Err(DbFailure.corruptDatabase)`.
- Also verifies expected triggers exist (`verifyTriggersPresent`).

2) `BackupService` (`sqlite_backup_service.dart`)
- `createBackup({required String backupDir, String? secondaryBackupDir, required String reasonCode, required Actor actor})`:
  1. Generate timestamped filename `finsoft_rating_YYYYMMDD_HHMMSS_mmm.db` (write to `.tmp` first, or `VACUUM INTO` a temp path then verify + atomic rename to `.db`).
  2. Open the created backup read-only with `sqlite3` and run `PRAGMA integrity_check;` + verify `app_meta` / `audit_log` readability.
  3. Copy atomically to `secondaryBackupDir` if configured (and verify).
  4. Prune old daily backups beyond 30 while preserving 1st-of-month / monthly snapshots.
  5. Record `backup_created` in `audit_log` (path basename/hash/size only, no PII).
- `listBackups(String backupDir)`: returns metadata (`fileName`, `createdAt`, `sizeBytes`, `isVerified`).
- `verifyBackupFile(String backupPath)`: runs `PRAGMA integrity_check` + trigger/schema sanity check.
- `restoreBackup({required String backupPath, required String liveDbPath, required Future<void> Function() closeLiveDb})`:
  1. Verify `backupPath` passes `PRAGMA integrity_check` BEFORE touching `liveDbPath`.
  2. Close live DB handle cleanly.
  3. Save a pre-restore safety copy of `liveDbPath` (`*.pre_restore.db` or in temp/safety folder).
  4. Copy backup atomically over `liveDbPath` (cleaning stale `-wal`/`-shm` sidecars) and re-open/verify `PRAGMA integrity_check`, trigger verification (by content, S14B) and `AuditLogService.verifyChain()` (including the tail anchor). If any check fails, put the pre-restore safety copy back and return failure.
- A failed backup never blocks or undoes a finalized run: it returns a typed failure, writes `backup_failed` to `audit_log`, and the caller (S25) shows a warning and retries on next startup.
- Backups are plain SQLite files (no encryption, A-002).

3) Tests
- `backup_service_test.dart`:
  - Write real sample rows (`Employee`, finalized `Run`, `audit_log`), trigger `createBackup`, close/mutate or delete temp live DB, run `restoreBackup`, verify all rows + `audit_log` hash chain + triggers are 100% restored.
  - Retention test: create >30 mock-named daily backups across multiple months and verify pruning keeps 30 dailies + monthly snapshots.
  - Restore-rollback test: a backup that passes `integrity_check` but has a broken audit chain is refused and the live DB is unchanged.
  - Corruption test: overwrite bytes in a temp DB file and verify `DbIntegrityChecker` fails closed with `corruptDatabase`, and `restoreBackup` refuses a corrupted backup file without overwriting live DB.
- `migration_test.dart`:
  - Scaffold versioned schema fixture test verifying opening v1 schema, checking `PRAGMA user_version`, `STRICT` tables, and idempotent `beforeOpen` re-runs (ready for future v2+ migrations).

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-031`: Backups use SQLite `VACUUM INTO` / Backup API with mandatory post-write `PRAGMA integrity_check`, atomic staging, 30 daily + monthly retention, optional secondary backup directory, and pre-restore safety copy. Confirmed.
- `PROGRESS.md`: tick S16 only after all acceptance checks pass; set `"Current step: S17"`.

DO NOT
Implement Excel parsing/exporting or UI screens yet. Leave `.db` files in the repo. Touch `packages/rating_core` or `documents/`. Start S17 (M2 Gate review first).

ACCEPTANCE
- `flutter analyze`, `flutter test` (paste test count & backup/restore/migration outputs), `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- State clearly in the report that **M2 Gate is ready for review**.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S16: Backup service and startup integrity check"` on `main`.

Now write your 5-line plan, do the step, write the full report (AGENTS.md format) to `handoff/S16_report.md` BEFORE committing and include it in the step commit (A-011), then reply with a brief confirmation in chat and STOP.
