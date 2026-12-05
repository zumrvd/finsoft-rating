STEP S25 of 36: Confirm, 7-step safe export, startup crash recovery, and failure-injection tests (M4)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S24 built the `ready` preview and control summary. This critical step implements `ConfirmAndExport`, the `exporting` & `failed` UI states (disabling Confirm immediately to prevent double exports), the exact 7-step atomic export sequence, post-run backup, startup crash recovery, and failure-injection tests proving nothing is half-written or corrupted on crashes. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md, and the blueprint sections on errors, recovery and backups (the exact 7-step export sequence and startup recovery), interface (Rating states), and testing and acceptance (failure-injection tests). Use section names, not numbers.

GOAL
Production `ConfirmAndExport` use case + `StartupRecoveryService` + `exporting`/`failed` UI states, verified by automated failure-injection tests at every step of the export pipeline.

HARD RULES FOR THIS STEP
- **Exact 7-step safe export sequence:**
  1. Re-verify `ranking.canExport == true`, all `needsConfirmation` issues confirmed with reasons, and `v2` correction reason present if `versionNo > 1`.
  2. Write `.xlsx` to private temp path via `ExcelResultExporter` (`ResultExporter`).
  3. Read-back verify the temp `.xlsx` row-by-row and grand total (`roundTripVerify`).
  4. Compute output `.xlsx` SHA-256 hash.
  5. Atomically rename/move to non-overwriting final output path (`Rating_YYYY-MM-DD.xlsx` or `_v2.xlsx`).
  6. Single DB transaction: insert `run_rows`, `run_issues`, flip `runs.status` to `'final'`, store `outputSha256`/`outputPath`, append `run_finalized` to `audit_log`.
  7. Archive read-only copies of source + result `.xlsx` in archive dir + trigger post-run SQLite backup (`BackupService`).
- **Double-export guard:** Pressing Confirm immediately moves state to `exporting`, disables the button, and rejects concurrent invocations in `RatingController`.
- **Startup crash recovery:** On app startup, `StartupRecoveryService` inspects any leftover `draft` runs or orphan temp/output `.xlsx` files: if a valid verified export file & matching draft exist before step 6 completed, surface recovery or quarantine the orphan cleanly with an audit entry so the DB never sits in an inconsistent state.
- **100% Azerbaijani via `app_az.arb`.** No new dependencies. Do not touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S24 ticked and `"Current step: S25"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `lib/application/use_cases/confirm_and_export.dart`
- `lib/application/services/startup_recovery_service.dart`
- `lib/features/rating/widgets/export_progress_and_error_view.dart`
- `lib/features/rating/rating_controller.dart` & `rating_page.dart`
- `lib/app/startup.dart` (invoke `StartupRecoveryService`)
- `lib/l10n/app_az.arb`
- `test/application/confirm_and_export_failure_injection_test.dart`
- `test/application/startup_recovery_test.dart`
- `test/features/rating/exporting_failed_widget_test.dart`

SPECIFICATION
- Inject filesystem/exporter/DB fault hooks (or mock interfaces) in `confirm_and_export_failure_injection_test.dart` to simulate failure at:
  1. Step 2 (temp write IO failure) -> zero output file, run remains `draft`.
  2. Step 3 (read-back verification mismatch) -> temp deleted, zero output file, run remains `draft`.
  3. Step 5 (rename failure) -> zero final file, run remains `draft`.
  4. Step 6 (DB transaction failure after rename) -> run remains `draft` (caught by recovery), failure state explains clearly in Azerbaijani and preserves retry/recovery path without double-finalizing.
  5. Double-tap Confirm -> second call ignored while `exporting`.
- `startup_recovery_test.dart`:
  - Leftover orphan draft with missing/corrupt temp file -> quarantined cleanly + `run_quarantined` audit entry.
  - Draft with valid verified `.xlsx` recovered or cleanly resolved per recovery rule.

TESTS
- `confirm_and_export_failure_injection_test.dart` (all 5 scenarios + full happy-path 7-step end-to-end test creating real `.xlsx`, finalizing DB, archiving source+result, creating backup).
- `startup_recovery_test.dart`.
- `exporting_failed_widget_test.dart` (verifies Confirm disabled while `exporting`, `failed` view shows exact Azerbaijani error + retry/back action using ARB getters).

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-040`: `ConfirmAndExport` executes the 7-step atomic export sequence with double-click lock and post-run backup; `StartupRecoveryService` quarantines or repairs interrupted `draft` runs on startup without losing auditability. Confirmed.
- `PROGRESS.md`: tick S25 only after all acceptance checks pass; set `"Current step: S26"`.

DO NOT
Build the `done` Share menu yet (S26 — keep a minimal `done` placeholder or transition ready for S26). Leave `.xlsx` or `.db` test artifacts inside the repo. Touch `packages/rating_core` or `documents/`. Start S26.

ACCEPTANCE
- `flutter analyze`, `flutter test` (paste failure-injection & recovery test results), `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S25: Confirm, safe 7-step export, and crash recovery"` on `main`.

Now write your 5-line plan, do the step, and write the full report (matching AGENTS.md's report format) to `handoff/S25_report.md` (and also reply with a brief confirmation in chat).
