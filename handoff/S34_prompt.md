STEP S34 of 36: Backup and restore screens and rotating 14-day privacy-safe logger (M7)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S16 built `BackupService` and `DbIntegrityChecker`, and S33 added the data folder layout and startup folder check (A-002). This step builds the Backup & Restore UI (in Settings and as a startup recovery dialog when `PRAGMA integrity_check` fails) and the rotating 14-day diagnostic logger (`AppFileLogger`) that logs strictly codes, counts, and IDs—never employee names or money amounts. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (including the Owner amendments A-001…A-012, which override older entries), and the blueprint sections on security (rotating 14-day logs with codes, counts, IDs only) and errors, recovery and backups (Restore UI tested before go-live, startup integrity check prompt). Use section names, not numbers.

GOAL
Working Backup & Restore UI (`BackupRestoreTab` in `SettingsDialog` + `CorruptedDbRestoreDialog` at startup) and `AppFileLogger` (rotating daily files, 14-day retention, PII-free structured entries) with thorough tests.

HARD RULES FOR THIS STEP
- **Privacy-safe logging ONLY:** `AppFileLogger` accepts typed log events `{timestampUtc, level, eventCode, count?, entityId?, errorCode?}` and NEVER accepts free-form strings containing employee names, file customer rows, or monetary amounts. Add a unit test verifying log formatting rejects/never emits names or money values.
- **Safe restore workflow:**
  1. User can select an existing verified backup from the list OR pick a `.db` backup file via `file_picker`.
  2. `BackupService.verifyBackupFile` MUST pass BEFORE touching the live database.
  3. Require explicit user confirmation explaining that restoring replaces the current database (and saves a pre-restore safety copy).
  4. Close DB, restore atomically, re-open DB, run `PRAGMA integrity_check` + `AuditLogService.verifyChain()`, and refresh Riverpod providers cleanly.
- **100% Azerbaijani via `app_az.arb`.** No new dependencies. Do not touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S33 ticked and `"Current step: S34"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `lib/data/logging/app_file_logger.dart`
- `lib/features/settings/widgets/backup_restore_tab.dart` & `settings_dialog.dart`
- `lib/app/widgets/corrupted_db_restore_dialog.dart` & `lib/app/startup.dart`
- `lib/app/providers.dart` (wire `AppFileLogger` into the error boundary and key app actions: startup, import, export, backup, restore)
- `lib/l10n/app_az.arb`
- `test/data/app_file_logger_test.dart`
- `test/features/settings/backup_restore_widget_test.dart`
- `test/app/corrupted_db_recovery_test.dart`

TESTS
- `app_file_logger_test.dart`:
  - Writes structured events (`eventCode`, `count`, `entityId`) to daily log file `finsoft_YYYY-MM-DD.log`.
  - Automatically prunes log files older than 14 days while keeping files <= 14 days old.
  - Verifies log lines contain only codes/counts/IDs (zero names/amounts).
- `backup_restore_widget_test.dart`:
  - Triggers manual backup, verifies new backup appears with verified badge.
  - Restores an earlier backup into a temp live DB after modifying live data, confirming live DB reverts cleanly to the restored snapshot and passes `PRAGMA integrity_check`.
  - Refuses a corrupted backup file with clear Azerbaijani error.
- `corrupted_db_recovery_test.dart`:
  - Simulates startup `corruptDatabase` failure -> presents `CorruptedDbRestoreDialog` -> lets user pick a valid backup and recover cleanly.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-049`: Rotating 14-day diagnostic logger writes structured JSON/line events with codes, counts, and IDs only (never names or amounts); backup restore validates `PRAGMA integrity_check` prior to overwrite, saves a pre-restore copy, and verifies post-restore chain integrity. Confirmed.
- `PROGRESS.md`: tick S34 only after all acceptance checks pass; set `"Current step: S35"`.

DO NOT
Log employee names, raw Excel rows, or sales amounts in log files. Leave `.db` or `.log` test artifacts in the repo. Touch `packages/rating_core` or `documents/`. Start S35.

ACCEPTANCE
- `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S34: Backup and restore UI and 14-day logger"` on `main`.

Now write your 5-line plan, do the step, write the full report (AGENTS.md format) to `handoff/S34_report.md` BEFORE committing and include it in the step commit (A-011), then reply with a brief confirmation in chat and STOP.
