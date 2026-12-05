STEP S14B of 36: Database hardening, encryption removal, and CI gate fixes (M2)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S14A fixed core correctness. The PM audit also found database and CI gaps, and the owner dropped database encryption (A-002: SQLCipher removed; data protection = per-user Windows profile folder + BitLocker recommendation). This step fixes those before S15 builds on top. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (Owner amendments A-001…A-010, D-009, D-011, D-027, D-028, D-029), and the blueprint sections on database and security. Use section names, not numbers.

GOAL
Immutability that cannot be bypassed, roster states that can never permanently block a run, plain (unencrypted) SQLite, and CI that enforces the M1 gate on every push.

HARD RULES FOR THIS STEP
- Test first: every fix gets a failing test before the code change (paste red output in the report).
- No new dependencies. Do not modify `packages/rating_core`.
- Migrations: the schema is pre-release and no real user database exists yet, so you MAY change the v1 schema/triggers in place (state this in the report). Keep `PRAGMA user_version` handling intact.

PRE-FLIGHT (change nothing yet)
1. `git status` clean on `main`; `PROGRESS.md` shows `"Current step: S14B"`; S14A ticked.
2. Run all repo-root and `packages/rating_core` baseline checks.

FIXES

B1. Trigger bypass on `run_rows` (verified exploit): `trg_run_rows_final_no_update` checks only `OLD.run_id`, so `UPDATE run_rows SET run_id = '<final run>'` moves rows INTO a finalized run.
- The update trigger must block when EITHER `OLD.run_id` OR `NEW.run_id` belongs to a run whose status is `final` (or `quarantined`).
- Test: the exact exploit (move a draft row into a final run) fails; plus insert/update/delete on a final run's rows fail.

B2. `run_issues` immutability: add `BEFORE INSERT/UPDATE/DELETE` triggers on `run_issues` mirroring `run_rows` (block when OLD or NEW run is final/quarantined). Tests for all three operations.

B3. Trigger/index verification by content: `verifyInstalled` must compare each trigger's normalized SQL (`sqlite_master.sql`, whitespace-collapsed) against the expected definition, and also check the partial unique index `idx_employees_active_name_key` exists with the expected SQL. A renamed-but-gutted trigger must fail verification. Test it.

B4. Audit chain tail anchor: store the latest `audit_log` sequence number and hash in `app_meta` inside the same transaction as every append; `verifyChain()` checks the tail matches. Truncating the last N entries must be detected. Test it.

B5. Roster collisions (must never create a permanently blocking state):
- `createEmployee`, `updateEmployee`, `setEmployeeActive(true)` reject a name key that equals ANY existing alias key of another employee.
- `addAlias` rejects an alias key equal to any active employee name key or any existing alias key (already partly done — make it complete).
- `externalId`: trimmed, formula-prefix screened (`=`, `+`, `-`, `@`), and unique among active employees (partial unique index + repository check).
- Tests for each collision path.

B6. Remove SQLCipher (A-002).
- Remove `hooks.user_defines.sqlite3.source: sqlcipher` from `pubspec.yaml`; plain `sqlite3` native assets only. Remove `PRAGMA key` handling and any key parameter from `AppDatabase` open paths. Remove the SQLCipher spike test and replace it with a test asserting the DB opens without a key, `PRAGMA cipher_version` returns no row (not SQLCipher), and `sqlite_version() >= 3.37.0` (STRICT support).
- `flutter build windows --debug` must succeed and the build output must no longer contain `sqlcipher*.dll`. Paste the file list check.
- Update D-009 status to `Superseded by A-002` (keep the history text).

B7. CI gate (D-011): add to `.github/workflows/ci.yml` (windows job):
- `dart format --output=none --set-exit-if-changed .` for both packages (run the formatter once in this step so the tree is formatted; commit that separately inside this step's single commit is fine).
- `dart run build_runner build --delete-conflicting-outputs` then `git diff --exit-code` (generated code is fresh).
- `rating_core` coverage gate (fail under the M1 thresholds) and the 1,000-dataset differential check (`python3` + `tool/reference_check.py` via `tool/run_differential_check.dart`; use `actions/setup-python` pinned by tag).

B8. Stale decision text: D-022 ("reconciliation stays null until S08") — append "Superseded by D-023 (S08)". D-007/D-008 — clarify that `.cursor/rules/finsoft-rating.mdc` is only a pointer to AGENTS.md (the single rules file).

FILES TO CREATE OR CHANGE
- `lib/data/db/triggers.dart`, `schema_tables.dart`, `app_database.dart` (+ regenerated `app_database.g.dart`), `db_pragmas.dart`
- `lib/data/audit/...` (audit service tail anchor), `lib/data/repositories/drift_roster_repository.dart`
- `pubspec.yaml`, `pubspec.lock`
- `.github/workflows/ci.yml`
- `test/data/...` (new/updated tests)
- `DECISIONS.md`, `PROGRESS.md`

DOCUMENTATION
- Do NOT add new `D-` numbers (reserved by later prompts). Update A-002 to `Implemented in S14B` and append "Implementation note (S14B)" bullets under D-011, D-027, D-028 and D-029 describing B1–B7.
- `PROGRESS.md`: tick S14B only after all acceptance checks pass; set `"Current step: S15"`.

DO NOT
Touch `packages/rating_core` or `documents/`. Build S15 repositories. Add dependencies.

ACCEPTANCE
- Red-then-green evidence for B1–B5.
- `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test`, `dart format --set-exit-if-changed`, guards, and `packages/rating_core` checks pass.
- `flutter build windows --debug` succeeds; no `sqlcipher` DLL in `build\windows\x64\runner\Debug\`; `git grep -n "sqlcipher\|PRAGMA key" -- lib pubspec.yaml` returns nothing.
- Write the full report (AGENTS.md format) to `handoff/S14B_report.md` BEFORE committing, and include it in the commit.
- `git status` clean after commit `"S14B: Database hardening, encryption removal, CI gate"` on `main`.

Now write your 5-line plan, do the step, write the report, commit, and reply with a brief confirmation in chat. Then STOP.
