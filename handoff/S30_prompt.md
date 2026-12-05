STEP S30 of 36: History integrity verification and corrected v2 flow (M6 Gate)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S29 built the `HistoryPage` list and detail view. This final step of Milestone M6 implements `"Bütövlüyü yoxla"` (Verify Integrity: verifying the `audit_log` SHA-256 hash chain, SQLite `PRAGMA integrity_check` + triggers, and archived source/result `.xlsx` SHA-256 hashes against stored DB digests) and `"Düzəliş edilmiş versiya yarat (v2)"` (launching a corrected `v2` workflow from History into the Rating page). Passing S30 closes the M6 History Page gate. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (including the Owner amendments A-001…A-012, which override older entries), and the blueprint sections on non-negotiables, money safety and validation (v2 corrected version), database, and security (SHA-256 Verify action on History). Use section names, not numbers.

GOAL
`VerifyIntegrity` application use case + UI results dialog/banner on `HistoryPage`, plus working `"Düzəliş edilmiş versiya yarat (v2)"` handoff to `RatingPage` with pre-selected `runDate` and `supersedesRunId`.

HARD RULES FOR THIS STEP
- **Verify everything independently:** `VerifyIntegrity` MUST recompute:
  1. `DbIntegrityChecker.checkIntegrity()` (`PRAGMA integrity_check` == `'ok'`) + `verifyTriggersPresent()`.
  2. `AuditLogService.verifyChain()` across all `audit_log` rows.
  3. For each finalized run (or selected run + all runs): compute live SHA-256 of archived source `.xlsx` and archived output `.xlsx` and compare with `runs.source_sha256` and `runs.output_sha256`. The archive is never auto-deleted (A-006), so a missing archived file is always a failure. The exported copy in the export folder is the manager's working file and may legitimately be edited: report its status separately as information (`dəyişdirilib` / `tapılmadı`), never as an integrity failure.
  4. Record `integrity_verified` (with pass/fail summary counts, zero PII) in `audit_log`.
- **Corrected v2 launch:** Clicking `"Düzəliş edilmiş versiya yarat (v2)"` on a finalized run switches navigation to `RatingPage`, pre-populates correction context (`targetDate = run.runDate`, `supersedesRunId = run.id`), and prompts for mandatory reason + new/re-checked `.xlsx` file without touching `v1`.
- **100% Azerbaijani via `app_az.arb`.** No new dependencies. Do not touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S29 ticked and `"Current step: S30"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `lib/application/use_cases/verify_integrity.dart`
- `lib/features/history/widgets/integrity_verification_dialog.dart`
- `lib/features/history/history_controller.dart` & `history_page.dart`
- `lib/features/rating/rating_controller.dart` & `lib/app/app.dart` (clean provider-driven tab switch + `v2` correction context handoff without tight coupling between feature widgets)
- `lib/l10n/app_az.arb`
- `test/application/verify_integrity_test.dart`
- `test/features/history/history_verify_and_v2_widget_test.dart`

TESTS
- `verify_integrity_test.dart`:
  - Valid DB + valid audit chain + matching archived source & output `.xlsx` -> returns all checks green.
  - Modifying 1 byte of the archived output `.xlsx` on disk -> fails closed, names the exact run date/version with hash mismatch!
  - Missing archived file -> flagged clearly as missing/unverified.
  - Broken audit chain -> caught at exact `seq`.
- `history_verify_and_v2_widget_test.dart`:
  - Clicking `"Bütövlüyü yoxla"` renders detailed Azerbaijani verification pass/fail report using ARB getters.
  - Clicking `"Düzəliş edilmiş versiya yarat (v2)"` switches to `RatingPage` in `v2` correction mode for that date without altering `v1`.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-045`: History integrity verification validates `PRAGMA integrity_check`, SQLite immutability triggers, full `audit_log` hash chain, and live SHA-256 hashes of archived `.xlsx` files; `v2` correction handoff initializes a separate versioned draft on `RatingPage` via Riverpod state. Confirmed.
- `PROGRESS.md`: tick S30 only after all acceptance checks pass; set `"Current step: S31"`.

DO NOT
Modify finalized `v1` rows or allow deleting history runs. Build Settings/data-folder check/Restore yet (S31, S33, S34). Touch `packages/rating_core` or `documents/`. Start S31 (M6 Gate review first).

ACCEPTANCE
- `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- State clearly in the report that **M6 Gate is ready for review**.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S30: History verify and corrected v2 flow"` on `main`.

Now write your 5-line plan, do the step, write the full report (AGENTS.md format) to `handoff/S30_report.md` BEFORE committing and include it in the step commit (A-011), then reply with a brief confirmation in chat and STOP.
