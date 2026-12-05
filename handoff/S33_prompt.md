STEP S33 of 36: Data folder layout and protection check (M7)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). The owner removed database encryption (A-002, supersedes D-009) and PIN (A-001; S32 cancelled). Protection now relies on keeping ALL app data inside the current Windows user's own profile (`%LOCALAPPDATA%\FinSoftRating`, which Windows already restricts to that user) plus a BitLocker recommendation in the runbook. This step makes that layout explicit, checks it at startup, and shows it in Settings. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (including the Owner amendments A-001…A-012, which override older entries; especially A-002 and A-006), and the blueprint sections on security and database. Use section names, not numbers.

GOAL
One `DataLocations` source of truth for every private folder, a startup check that fails closed with a clear Azerbaijani message when a folder is unusable, and a read-only "Məlumatların yeri" section in Settings.

HARD RULES FOR THIS STEP
- No `icacls`, no ACL changes, no BitLocker/`manage-bde`/PowerShell probing, no admin rights, no encryption. Read-only checks only.
- No new dependencies. Do not touch `packages/rating_core`.
- **100% Azerbaijani via `app_az.arb`.**

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S31 ticked, S32 cancelled, and `"Current step: S33"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `lib/data/files/data_locations.dart` (resolves `root = %LOCALAPPDATA%\FinSoftRating` via `path_provider`, and `db/`, `backups/`, `archive/`, `staging/`, `logs/` beneath it; the user-chosen export folder and optional secondary backup folder come from settings)
- `lib/data/files/data_location_checker.dart` (creates missing private folders; verifies each is writable with a create-write-read-delete probe file; verifies private folders are inside the user profile; returns typed failures)
- `lib/app/startup.dart` & `lib/app/providers.dart` (use `DataLocations` everywhere instead of ad-hoc paths; run the checker before opening the DB)
- `lib/features/settings/widgets/data_location_section.dart` & `settings_dialog.dart` (read-only list of folder paths with "Qovluğu aç" buttons, plus a fixed Azerbaijani note recommending BitLocker, managed by IT)
- `lib/l10n/app_az.arb`
- `test/data/data_location_checker_test.dart`, `test/features/settings/data_location_section_widget_test.dart`

SPECIFICATION
- Startup order: resolve `DataLocations` -> run checker -> open DB -> integrity checks. Any checker failure shows a full-screen Azerbaijani error naming the folder and the problem (not writable / not found / outside profile) and does not open the DB.
- The export folder (settings) is checked when exporting (S25 path), not at startup; an unwritable export folder blocks export with a clear message and leaves the run as `draft`.
- `git grep` must show no hard-coded data paths outside `data_locations.dart`.

TESTS
- Checker on a temp root: creates folders; reports a read-only folder as not writable (simulate via an injected filesystem probe if Windows ACLs can't be set in tests); reports a path outside the given profile root.
- Startup refuses to open the DB when the checker fails.
- Settings section renders all paths and the BitLocker note using ARB getters.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-048`: Data-at-rest protection per A-002: all private data under `%LOCALAPPDATA%\FinSoftRating` via `DataLocations`, read-only startup folder check that fails closed, BitLocker recommended (not probed), no encryption, no ACL changes. Confirmed.
- `PROGRESS.md`: tick S33 only after all acceptance checks pass; set `"Current step: S34"`.

DO NOT
Change ACLs, probe BitLocker, add encryption or PIN, run shell commands. Implement Backup/Restore UI or the logger yet (S34). Touch `packages/rating_core` or `documents/`. Start S34.

ACCEPTANCE
- `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S33: Data folder layout and protection check"` on `main`.

Now write your 5-line plan, do the step, write the full report (AGENTS.md format) to `handoff/S33_report.md` BEFORE committing and include it in the step commit (A-011), then reply with a brief confirmation in chat and STOP.
