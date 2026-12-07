# S25 Report — Draft file, safe approval export, startup recovery

**Plan (stated before work):**
1. Ports: the exporter can rename on write, apply allowed amounts and verify a file again; the file store can rename without overwriting and clean temp files; the run repository records the draft file.
2. New use case `ConfirmAndExport`: write the draft file at the result, rename it, approve it (re-check, hash check, archive, finalize, backup).
3. New `StartupRecoveryService` plus a one-time notice; folders created at startup.
4. Controller, result card and review bottom bar wired to the file; ARB keys.
5. Real-file failure-injection tests, recovery tests, widget tests, mutation checks, docs, this report, commit.

**Re-scope (owner answer, A-031):** the draft file is written as soon as the result shows, even when nothing needs review. The old S25 prompt (export only on Confirm, 7-step export with a separate exporting page) predates A-024 and the design guide. Its steps now happen in two places: writing at the result, and archive + finalize + backup on approval.

**Branch note:** committed straight to `main` (A-021, A-029). Author `zumrvd`.

## 1) Done

- **Draft file at the result:**
  - A ready day writes `Reytinq_2026-12-02.xlsx` (or `_v2`) into the export folder right away. The steps are temp file → read back and compare → SHA-256 → rename, which never overwrites (`_2`, `_3`). The path and hash are saved on the draft run and audit-logged.
  - The result card shows `Yekun fayl hazırdır` and a `Təsdiqlənməyib` pill.
  - Every later decision that changes the ranking writes the file again. The old file is deleted only if nobody changed it.
  - A failed write shows the reason with `Yenidən yaz`. `Bitir` stays locked until a file exists.
  - Renaming on the result renames the real file and records the new path.
- **Approval (`Bitir` → summary → `Təsdiqlə`):**
  1. Re-check the day.
  2. Rewrite the file if allowed red rows changed amounts.
  3. The file's hash must be unchanged.
  4. Re-read the file against the ranking.
  5. Copy the source and the result into `archive/<date>/`, with both hashes checked.
  6. Finalize the run in one database transaction.
  7. Back up.
  - The button is locked before anything starts, so a double press approves once.
  - Any failure in steps 1–6 keeps the run a draft and the review open. The reason shows in the bottom bar and a toast, and pressing again retries without making second archive copies.
  - A backup failure keeps the run final. The result shows a warning, `backup_failed` is audit-logged and the next start tries again.
  - Success: toast `Fayl təsdiqləndi`, pill `Təsdiqlənib`, rename hidden.
- **Startup recovery:**
  - Deletes leftover `*.xlsx.tmp` files.
  - Closes (quarantines) every draft left by a crash and never finishes it by itself.
  - Deletes its file only if it is untouched; an edited file is kept and listed.
  - A one-time dialog says what happened. A clean start shows nothing.

## 2) Files created or changed

**New files:**

- `lib/application/use_cases/confirm_and_export.dart`: the export flow. It writes the draft file at the result, renames it, and on approval does the hash check, the archive, the finalize and the backup in a fixed order. Every failure comes back as a value saying exactly what was already done, so a retry never repeats a finished step.
- `lib/application/services/startup_recovery_service.dart`: runs once at startup to clean up after a crash or power cut. It removes half-written temp files, closes unapproved drafts as evidence, and deletes a draft file only when it is exactly as the app wrote it.
- `lib/app/recovery_notice.dart`: shows the recovery result to the user once, in a small dialog, after the main window appears. It shows nothing after a clean start.
- `test/application/confirm_and_export_failure_injection_test.dart`: 12 tests with a real database, real `.xlsx` files and a real backup in a temp folder. They break each step on purpose (write, read-back, rename, archive, database, backup, edited file) and check that nothing is left half done.
- `test/application/startup_recovery_test.dart`: 7 tests for crash recovery: an untouched file is deleted, an edited file is kept, temp files are removed, final runs are never touched, and app startup passes the report on.
- `test/app/recovery_notice_test.dart`: 3 widget tests for the recovery dialog (its lines, nothing after a clean start, and the failure line).
- `test/helpers/export_env.dart`: shared real-file test setup (database, mock roster, fixture day, export/archive/backup folders) used by the two tests above.
- `test/helpers/failing_ports.dart`: small wrappers that make the run repository, the file store or the exporter fail on purpose, to test each failure point.

**Changed:**

- Ports: `result_exporter.dart` (base name, allowed amounts, `verifyFile`, `fileMismatch`), `file_store.dart` (`renameNoOverwrite`, `removeLeftoverExportTemps`), `run_repository.dart` (`recordDraftOutput`).
- Adapters: `excel_result_exporter.dart`, `local_file_store.dart`, `drift_run_repository.dart`.
- App: `startup.dart` (folders, recovery, backup retry), `providers.dart`, `app.dart`, `failure_l10n.dart`.
- Rating feature: `rating_state.dart`, `rating_controller.dart`, `widgets/result_view.dart`, `widgets/review_comparison_view.dart`.
- Localization: `lib/l10n/app_az.arb` (+ generated).
- Tests: `review_widget_test.dart` (+5 tests, in-memory file fakes), `rating_intake_widget_test.dart`.
- Docs: `DECISIONS.md` (A-031, D-044), `NOTES.md`, `PROGRESS.md`, `handoff/RESUME.md`.

## 3) Commands run and results

| Command | Result |
|---|---|
| `flutter test` | 452 passed (was 425) |
| `flutter analyze` | No issues |
| `dart format lib test tool` | clean |
| core `dart analyze --fatal-infos` / `dart test` | No issues / 204 passed (core unchanged) |
| `dart run tool/guard_no_network.dart` | passed |
| `dart run tool/guard_data_files.dart` | passed |
| no `.xlsx`/`.db` left outside `test/fixtures` | confirmed |

**Test order:** the use case and the service were written before their tests in this step, so they were checked with mutations instead of red output:

| Mutation | Caught by |
|---|---|
| Approval lock removed | `a double press approves once` |
| Hash check skipped | `a draft file edited after it was written is refused…` |
| Recovery deletes edited files | `a draft file the user changed is kept and listed` |
| Backup failure un-finalizes | backup tests (use case and widget) |
| Archive copies not passed on after a DB failure | `step 7: … never finalizes twice` |
| Untouched-check removed on replace | `a new draft file replaces an untouched older one but never an edited one` |

All mutations were reverted.

## 4) Decisions made

- A-031 (owner): write the draft file at the result.
- D-044: S25 scope, step order, retry rules, allowed-amount handling, recovery behaviour, default folders.
- 6 unspecified look points in `NOTES.md` → "S25".

## 5) Open questions

1. Should review choices (approvals, allowances, F2 edits) survive an app restart before approval? Today a crash quarantines the draft and the day is imported again.
2. Still open: Settings place (S31), 11–13 px text, the letter ə on the owner's PC.

## 6) Next step

S26 Done state and Share menu.
