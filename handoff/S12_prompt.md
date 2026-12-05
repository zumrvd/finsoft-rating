STEP S12 of 36: Database schema, engine settings, migrations scaffold, and SQLCipher Windows spike (M2)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). Milestone M1 (`rating_core`) passed all gates in S11. This step begins Milestone M2 (Data) in the root package (`lib/data/`): setting up `drift` + SQLite with strict engine settings, the Blueprint `app_meta` table + migrations scaffold, and executing the early `drift` + SQLCipher Windows feasibility spike so `D-009` is decided now rather than at S33. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (especially D-009), and the blueprint sections on database, security, and errors, recovery and backups. Use section names, not numbers.

GOAL
Working `drift` SQLite database opener (`AppDatabase`) configured with `foreign_keys = ON`, `journal_mode = WAL`, `synchronous = FULL`, `STRICT` tables, schema version 1 + single-row `app_meta` table, migration hook scaffold, typed `DbFailure`, and a completed Windows `drift` + SQLCipher feasibility spike updating `D-009`.

HARD RULES FOR THIS STEP
- Dependency allowance: Add `drift`, `sqlite3`, `sqlite3_flutter_libs` (or `sqlcipher_flutter_libs` if the spike confirms clean Windows operation), `path` (if needed), and dev dependencies `drift_dev`, `build_runner` to root `pubspec.yaml`, ALL pinned to **exact versions (no `^`)**. Log every added package and reason in `DECISIONS.md`.
- Do NOT add any `.db` / `.sqlite` files inside the repository; all DB tests must use `NativeDatabase.memory()` or `Directory.systemTemp` (cleaned up in `tearDown`).
- Do NOT modify `packages/rating_core`.
- Keep all data code strictly inside `lib/data/` (no UI screens yet).
- Do NOT weaken lint rules for handwritten code; if `build_runner` generates `*.g.dart` code that trips strict rules (e.g. `always_declare_return_types`), configure `drift_dev` options or exclude `**/*.g.dart` only in `analysis_options.yaml` and document it in `DECISIONS.md`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S11 ticked and `"Current step: S12"`. Confirm M1 gate is passed. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks (`flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart`, `dart analyze --fatal-infos`, `dart test`).

DO, IN THIS ORDER

1) SQLCipher Windows Feasibility Spike (`D-009`)
- Test whether `sqlcipher_flutter_libs` + `drift` (`NativeDatabase` with `PRAGMA key = ...`) compiles, loads native DLLs cleanly on Windows (`flutter test` AND `flutter build windows --debug`), supports SQLite `STRICT` tables (`sqlite_version() >= 3.37.0`), and reads/writes encrypted SQLite cleanly without CMake/ABI/DLL issues (including in `flutter test` on a clean checkout where `build/` hasn't been pre-populated).
- **Fail-safe decision rule:** If `sqlcipher_flutter_libs` works cleanly and reliably in BOTH `flutter test` and `flutter build windows --debug` (with `STRICT` tables working), select it and mark `D-009` Confirmed (SQLCipher). If it fails to build, fails DLL loading in `flutter test` on Windows, lacks `STRICT` table support, or pulls unstable pins, remove it cleanly, use `sqlite3_flutter_libs`, and update `D-009` to Confirmed: Windows file permissions (ACL) + BitLocker fallback (implemented in S33). Never leave a half-working encryption layer.

2) Database Engine & Migrations Scaffold (`lib/data/db/`)
- Create `lib/data/db/app_database.dart` (with `part 'app_database.g.dart';`):
  - Enable `PRAGMA foreign_keys = ON;`
  - Enable `PRAGMA journal_mode = WAL;` on file-backed DBs (in-memory DBs report `'memory'`, handle gracefully).
  - Enable `PRAGMA synchronous = FULL;`
  - Define Blueprint Section 7 single-row `AppMeta` table (`app_meta`, `isStrict => true`):
    - `id`: `INTEGER PRIMARY KEY CHECK (id = 1)`
    - `schema_version`: `INTEGER NOT NULL CHECK (schema_version >= 1)`
    - `app_version`: `TEXT NOT NULL`
    - `created_at`: `TEXT NOT NULL` (UTC ISO-8601)
  - Schema version `1` with `MigrationStrategy` (`onCreate`, `onUpgrade`, `beforeOpen` running PRAGMAs and verifying them).
- Create `lib/data/db/db_pragmas.dart`: helper applying and asserting required PRAGMAs (`foreign_keys == 1`, `synchronous == 2`, `journal_mode == 'wal'` on file DBs, plus `sqlite_version` check).
- Create `lib/data/db/db_failure.dart`: typed `DbFailureCode` (`corruptDatabase`, `migrationFailed`, `constraintViolation`, `immutableRecord`, `openFailed`) and `DbFailure` — codes/metadata only, no user-facing English prose.

3) Tests (`test/data/db_engine_test.dart`)
- Verify `PRAGMA foreign_keys` is `1` and an FK violation fails (create two temporary test tables inside the temp DB via `customStatement` and assert inserting a dangling child fails).
- Verify `PRAGMA synchronous` is `2` (`FULL`).
- Verify `app_meta` enforces `STRICT` typing and single-row `CHECK (id = 1)` constraint.
- Verify file-backed temp DB sets `journal_mode` to `wal` and creates/reads `app_meta`.
- Verify `MigrationStrategy` `onCreate` and `beforeOpen` work on fresh temp DB, and `schemaVersion` matches `1`.
- If SQLCipher succeeded in step 1, verify encrypted file cannot be opened without the key and opens cleanly with the key.

DOCUMENTATION
- `DECISIONS.md`:
  - Update `D-009` status from `Open` to `Confirmed` with exact Windows spike evidence (SQLCipher OR Windows ACL + BitLocker fallback).
  - Add `D-027`: Pinned `drift`, `sqlite3`, `<flutter_libs>`, `drift_dev`, `build_runner` (and `path` if used) exact versions with justification, and SQLite PRAGMA baseline (`foreign_keys=ON`, `WAL`, `synchronous=FULL`, `STRICT`). Confirmed.
- `PROGRESS.md`: tick S12 only after all acceptance checks pass; set `"Current step: S13"`.

DO NOT
Add domain business tables yet (`employees`, `runs`, `audit_log` belong to S13). Add UI screens. Leave `.db` files in the workspace. Touch `packages/rating_core` or `documents/`. Start S13.

ACCEPTANCE
- `dart run build_runner build --delete-conflicting-outputs` succeeds cleanly.
- `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test` (paste test count & DB engine test results), `flutter build windows --debug`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` all pass.
- `packages/rating_core` analyzer & tests still pass (`dart analyze --fatal-infos`, `dart test`, `dart pub get --enforce-lockfile`).
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S12: Database scaffold and SQLCipher spike"` on `main`.

Now write your 5-line plan, do the step, and write the full report (matching AGENTS.md's report format) to `handoff/S12_report.md` (and also reply with a brief confirmation in chat).
