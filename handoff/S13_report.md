# S13 Report — Schema tables, immutability triggers, and audit hash chain (M2)

## 1) Done
- Pinned `crypto: 3.0.8` and `uuid: 4.6.0` (exact versions, no `^`) in `pubspec.yaml` and locked `pubspec.lock`.
- Defined the complete v1 `STRICT` SQLite schema in `lib/data/db/schema_tables.dart` (`app_meta`, `employees`, `employee_aliases`, `parser_profiles`, `runs`, `run_rows`, `run_issues`, `audit_log`, `settings`) with `CHECK` constraints on monetary bounds, counts, ranks, status/severity enums, and boolean flags, plus `UNIQUE(run_date, version_no)` on `runs`.
- Created `lib/data/db/triggers.dart` to install the partial unique index `idx_employees_active_name_key` (`WHERE is_active = 1`) and 7 SQLite immutability triggers (`trg_audit_log_no_update`, `trg_audit_log_no_delete`, `trg_runs_final_no_update`, `trg_runs_final_no_delete`, `trg_run_rows_final_no_insert`, `trg_run_rows_final_no_update`, `trg_run_rows_final_no_delete`), and to verify trigger presence on every database open.
- Wired all tables and triggers into `AppDatabase` (`lib/data/db/app_database.dart`) and regenerated `lib/data/db/app_database.g.dart`.
- Implemented `AuditLogService` (`lib/data/audit/audit_log_service.dart`) with transactional `append(...)` using genesis `'0' * 64` and `SHA-256(prev_hash + '|' + canonical_json)`, plus `verifyChain()` returning `AuditChainVerificationResult(isValid, totalEntries, brokenAtSeq?)`.
- Added `test/data/schema_immutability_test.dart` and `test/data/audit_chain_test.dart`, updated `DECISIONS.md` (`D-028`) and `PROGRESS.md` (ticked S13, set `Current step: S14`), and committed on `main` (`e0343f3`).

## 2) Files created or changed
- `lib/data/db/schema_tables.dart` (created): Defines all 9 Drift `STRICT` tables for FinSoft Rating v1 with `CHECK` constraints on monetary minor-unit bounds, non-negative counts, ranks, active flags, and status/severity enums. Keeping table definitions in a dedicated file isolates schema structure from database connection and migration wiring.
- `lib/data/db/triggers.dart` (created): Installs the partial unique index for active employee `name_key` values and 7 SQLite `BEFORE INSERT/UPDATE/DELETE` triggers that abort any mutation of `audit_log` or finalized `runs` and `run_rows`. It also verifies on every database open that all 7 triggers exist in `sqlite_master`.
- `lib/data/audit/audit_log_service.dart` (created): Implements `AuditLogService` for appending hash-chained `audit_log` entries inside transactions and verifying the entire chain from the 64-zero genesis hash. Each entry hash covers `prev_hash` and a deterministic-key JSON object of the entry's metadata fields (codes, counts, and entity IDs only).
- `lib/data/db/app_database.dart` & `lib/data/db/app_database.g.dart` (changed): Registered all 9 tables in `@DriftDatabase`, installed the partial index and triggers in `onCreate`, and added trigger verification in `beforeOpen`.
- `test/data/schema_immutability_test.dart` (created): Verifies `CHECK` constraints, partial unique index behavior for active vs. inactive employees, draft-to-final transitions, and SQLite `ABORT` errors when mutating finalized `runs`/`run_rows` or `audit_log`.
- `test/data/audit_chain_test.dart` (created): Verifies empty and 5-entry `audit_log` hash chains and confirms `verifyChain()` detects disk tampering on both `entry_hash` (at `seq = 3`) and `prev_hash` (at `seq = 2`).
- `pubspec.yaml` & `pubspec.lock` (changed): Added exact pins `crypto: 3.0.8` and `uuid: 4.6.0`.
- `DECISIONS.md` (changed): Added `D-028` documenting `crypto`/`uuid` pins, canonical `audit_log` hash-chain format, and SQLite immutability triggers.
- `PROGRESS.md` (changed): Ticked S13 and set `Current step: S14`.

## 3) Commands run and their results
- `flutter pub get --enforce-lockfile`: exited 0 (`Got dependencies!`).
- `dart run build_runner build --delete-conflicting-outputs`: exited 0 (`Built with build_runner/aot in 6s; wrote 4 outputs.`).
- `flutter analyze`: exited 0 (`No issues found!`).
- `flutter test`: exited 0 (`00:01 +29: All tests passed!`, proving triggers abort mutations on finalized `runs`/`run_rows` and `audit_log`, and `verifyChain()` catches tampering at exact `seq`).
- `dart run tool/guard_no_network.dart`: exited 0 (`No-network guard passed (29 Dart file(s), 2 pubspec(s) scanned).`).
- `dart run tool/guard_data_files.dart`: exited 0 (`Data-file guard passed (102 candidate path(s) checked, 20 ignore self-check(s) passed).`).
- `Set-Location packages/rating_core; dart analyze --fatal-infos; dart test`: exited 0 (`No issues found!`, `All tests passed!` — 143 tests).
- `git diff --stat HEAD~1`: 11 files changed, zero edits to `packages/rating_core` or `documents/`.
- `git status`: `nothing to commit, working tree clean` on `main` (`e0343f3`).

## 4) Decisions made
- **D-028 (Confirmed):** Pinned `crypto: 3.0.8` and `uuid: 4.6.0`; standardized the `audit_log` hash chain as `SHA-256(prev_hash + '|' + canonical_json)` from genesis `'0' * 64`; enforced immutability of finalized `runs`/`run_rows` and `audit_log` via 7 SQLite triggers verified on every open.

## 5) Open questions
- None.

## 6) Next step
- S14: Employee and alias repositories
