STEP S16A of 36: M2 audit fixes and telemetry guard (M2, corrective)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). M2 (S12–S16 + S14A/S14B) passed the PM audit with a GO, plus a list of gaps. The owner also removed the offline-only policy (A-013: internet allowed, telemetry still forbidden). This small corrective step closes the gaps before M3 starts. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (Owner amendments A-001…A-015; especially A-013), and `handoff/S15_report.md`, `handoff/S16_report.md`.

GOAL
Immutability that REPLACE cannot bypass, final runs that always carry a recorded decision for every resolved issue, safer backup/restore error paths, no recurring externalId ambiguity, and a telemetry guard instead of a network ban.

HARD RULES FOR THIS STEP
- Test first: each fix gets a failing test before the code change (paste red output in the report).
- No new dependencies. Do not modify `packages/rating_core`.
- Every fallible path returns `Result`; no exception may escape `createBackup`, `verifyBackupFile` or `restoreBackup`.

PRE-FLIGHT (change nothing yet)
1. `git status` clean on `main`; `PROGRESS.md` shows `"Current step: S16A"`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FIXES
G1. `INSERT OR REPLACE` bypass (verified): with `recursive_triggers=OFF`, REPLACE deletes the conflicting row without firing BEFORE DELETE triggers, so a final run / profile version can be silently replaced.
- Set `PRAGMA recursive_triggers = ON` in `lib/data/db/db_pragmas.dart`, verify it on open like the other pragmas (fail closed if not 1).
- Tests: `INSERT OR REPLACE` on a final run, a quarantined run, a stored `parser_profiles` version, and an `audit_log` row each fails.

G2. Final run decisions (AGENTS §2.2 "user decides and records a reason"): `finalizeRun` (`drift_run_repository.dart`, `_checkResolutions`) must refuse unless EVERY issue in the ranking with `isResolved == true` (confirmations, manual mappings, row exclusions) has a matching stored resolution with non-empty `resolution_reason`, `resolved_by` and `resolved_at`; and every stored resolution names an issue present in the ranking. Add `resolved_issue_count` to the `run_finalized` audit metadata. Tests for: missing reason, missing resolution, extra unknown resolution, happy path count.

G3. Integrity check before migrations: run `PRAGMA integrity_check` at the start of `onUpgrade` too (Drift runs migrations before `beforeOpen`), so a corrupt file is refused before any migration. Test with a fake v0->v1 upgrade path on a corrupted file if feasible; otherwise a unit test on the extracted check function, and correct D-031's wording.

G4. Restore rollback safety (`sqlite_backup_service.dart`): wrap `closeLiveDb()` and the whole rollback in typed error handling; rollback copies the safety copy to a temp file next to the live DB and renames it (never copies straight over the live file); on rollback failure return `restoreFailedSafetyCopyKept` with the safety copy basename. Test: injected failure AFTER the rename (post-restore verification fails) restores the original live DB; injected failure during rollback returns the typed failure and leaves the safety copy.

G5. Retention: never prune the backup just created (exclude it explicitly); delete leftover `*.tmp` backup files older than 1 hour at the start of `createBackup`; errors in pruning/listing are caught, audited as `backup_prune_failed`, and do not turn a successful backup into an exception. Tests: clock jumped backwards >30 days keeps the new file; stale `.tmp` removed; listing failure does not throw.

G6. `verifyBackupFile` cleanup: scratch-folder deletion errors are caught and never replace the verification result. Test with an injected deleter that throws.

G7. External ID: core matches external IDs across inactive employees too, so uniqueness must cover ALL employees, not only active ones. Change the partial unique index to a full unique index on non-null `external_id`, update the repository check, `verifyInstalled`, and tests (inactive + active sharing an ID is rejected).

G8. Telemetry guard (A-013): change `tool/guard_no_network.dart` so it no longer bans HTTP/network packages or `dart:io` `HttpClient`; it bans only analytics/telemetry/crash-reporting packages (sentry, firebase_analytics, firebase_crashlytics, appcenter, bugsnag, datadog, mixpanel, amplitude, segment, posthog, etc.). Keep the CLI name for CI compatibility, update its tests and the guard's doc comment, and update D-010 with an implementation note.

FILES TO CREATE OR CHANGE
- `lib/data/db/db_pragmas.dart`, `lib/data/db/app_database.dart`, `lib/data/db/schema_tables.dart`, `lib/data/db/triggers.dart` (+ regenerated `.g.dart`)
- `lib/data/repositories/drift_run_repository.dart`, `drift_roster_repository.dart`
- `lib/data/backup/sqlite_backup_service.dart`
- `tool/guard_no_network.dart` and its test
- `test/data/...` (new/updated tests)
- `DECISIONS.md`, `PROGRESS.md`

DOCUMENTATION
- No new `D-` numbers. Add "Implementation note (S16A)" bullets under D-010, D-028, D-030 and D-031; mark A-013 `Implemented in S16A`.
- `PROGRESS.md`: tick S16A only after all acceptance checks pass; set `"Current step: S17"`.

DO NOT
Touch `packages/rating_core` or `documents/`. Start S17.

ACCEPTANCE
- Red-then-green evidence for G1–G7.
- `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test`, `dart format --set-exit-if-changed`, both guards, and `packages/rating_core` checks pass; CI green.
- Write the full report (AGENTS.md format) to `handoff/S16A_report.md` BEFORE committing and include it in the commit.
- `git status` clean after commit `"S16A: M2 audit fixes and telemetry guard"` on `main`.

Now write your 5-line plan, do the step, write the report, commit, and reply with a brief confirmation in chat. Then STOP.
