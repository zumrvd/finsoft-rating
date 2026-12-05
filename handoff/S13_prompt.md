STEP S13 of 36: Schema tables, immutability triggers, and audit hash chain (M2)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S12 set up `AppDatabase` with `drift`, strict PRAGMAs, and resolved `D-009`. This step creates the full v1 SQLite schema (`employees`, `employee_aliases`, `parser_profiles`, `runs`, `run_rows`, `run_issues`, `audit_log`, `settings`), SQLite `STRICT` + `CHECK` constraints, immutability triggers on finalized runs and `audit_log`, and the SHA-256 hash-chained `AuditLogger`. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md, and the blueprint sections on database, security, and errors, recovery and backups. Use section names, not numbers.

GOAL
Complete v1 SQLite schema with `STRICT` tables and `CHECK` constraints, database triggers enforcing immutability of `final` runs/`run_rows` and `audit_log`, and a hash-chained `AuditLogService` (`SHA-256(prev_hash + canonical_entry)`) with verification method and tests.

HARD RULES FOR THIS STEP
- Dependency allowance: You MAY add `crypto` and `uuid` (exact pinned versions, no `^`) to root `pubspec.yaml` and log them in `DECISIONS.md`.
- All monetary columns are `INTEGER` minor units (`CHECK (amount_minor BETWEEN -1000000000000000000 AND 1000000000000000000)` or appropriate bounds); all dates are `TEXT` `YYYY-MM-DD`; all timestamps are UTC ISO-8601 `TEXT`.
- Audit entries NEVER contain full sales rows, employee names, or raw amounts (codes, counts, entity IDs, hashes only).
- Database triggers MUST enforce immutability at SQLite level (not merely in Dart code): `UPDATE` or `DELETE` on `audit_log` raises `ABORT`; `UPDATE` or `DELETE` on `runs` when `OLD.status = 'final'` (except allowed archive metadata if immutable, or better: make `final` row 100% immutable after atomic transition!) and `UPDATE`/`DELETE` on `run_rows` belonging to a `final` run raises `ABORT`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S12 ticked and `"Current step: S13"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `lib/data/db/schema_tables.dart` (or table definitions imported into `app_database.dart`)
- `lib/data/db/triggers.dart` (SQLite triggers for immutability)
- `lib/data/db/app_database.dart` + generated `app_database.g.dart` (keep schema version `1` or bump with explicit test if needed; since S12 hasn't shipped, keep v1 or document exact migration table)
- `lib/data/audit/audit_log_service.dart`
- `test/data/schema_immutability_test.dart`
- `test/data/audit_chain_test.dart`

SPECIFICATION

1) Tables (`STRICT` + `CHECK` constraints)
Create tables matching BLUEPRINT Section 7:
- `employees`: `id` TEXT PK, `full_name` TEXT NOT NULL, `name_key` TEXT NOT NULL, `external_id` TEXT NULL, `is_active` INTEGER NOT NULL CHECK (`is_active IN (0, 1)`), `created_at` TEXT NOT NULL, `updated_at` TEXT NOT NULL. Partial unique index on `name_key` where `is_active = 1`.
- `employee_aliases`: `id` TEXT PK, `employee_id` TEXT NOT NULL REFERENCES `employees(id)`, `alias_name` TEXT NOT NULL, `alias_key` TEXT NOT NULL UNIQUE, `created_at` TEXT NOT NULL.
- `parser_profiles`: `id` TEXT PK, `version_no` INTEGER NOT NULL CHECK (`version_no >= 1`), `name` TEXT NOT NULL, `config_json` TEXT NOT NULL, `is_active` INTEGER NOT NULL CHECK (`is_active IN (0, 1)`), `created_at` TEXT NOT NULL.
- `runs`: `id` TEXT PK, `run_date` TEXT NOT NULL, `version_no` INTEGER NOT NULL CHECK (`version_no >= 1`), `status` TEXT NOT NULL CHECK (`status IN ('draft', 'final', 'quarantined')`), `source_sha256` TEXT NOT NULL, `output_sha256` TEXT NULL, `output_path` TEXT NULL, `archive_source_path` TEXT NULL, `archive_output_path` TEXT NULL, `parser_profile_id` TEXT NOT NULL REFERENCES `parser_profiles(id)`, `grand_total_minor` INTEGER NOT NULL, `rows_read` INTEGER NOT NULL CHECK (`rows_read >= 0`), `rows_approved` INTEGER NOT NULL CHECK (`rows_approved >= 0`), `correction_reason` TEXT NULL, `supersedes_run_id` TEXT NULL REFERENCES `runs(id)`, `created_at` TEXT NOT NULL, `finalized_at` TEXT NULL, UNIQUE (`run_date`, `version_no`).
- `run_rows`: `id` TEXT PK, `run_id` TEXT NOT NULL REFERENCES `runs(id)`, `employee_id` TEXT NOT NULL REFERENCES `employees(id)`, `employee_name_snapshot` TEXT NOT NULL, `rank` INTEGER NOT NULL CHECK (`rank >= 1`), `total_minor` INTEGER NOT NULL, `approved_row_count` INTEGER NOT NULL CHECK (`approved_row_count >= 0`), `is_active_snapshot` INTEGER NOT NULL CHECK (`is_active_snapshot IN (0, 1)`).
- `run_issues`: `id` TEXT PK, `run_id` TEXT NOT NULL REFERENCES `runs(id)`, `issue_code` TEXT NOT NULL, `severity` TEXT NOT NULL CHECK (`severity IN ('blocking', 'needs_confirmation', 'info')`), `location_json` TEXT NULL, `params_json` TEXT NOT NULL, `confirmed` INTEGER NOT NULL CHECK (`confirmed IN (0, 1)`), `resolution_reason` TEXT NULL, `resolved_by` TEXT NULL, `resolved_at` TEXT NULL.
- `audit_log`: `seq` INTEGER PRIMARY KEY AUTOINCREMENT, `id` TEXT NOT NULL UNIQUE, `occurred_at` TEXT NOT NULL, `actor_id` TEXT NOT NULL, `actor_role` TEXT NOT NULL, `action_code` TEXT NOT NULL, `entity_type` TEXT NOT NULL, `entity_id` TEXT NOT NULL, `metadata_json` TEXT NOT NULL, `prev_hash` TEXT NOT NULL, `entry_hash` TEXT NOT NULL.
- `settings`: `key` TEXT PRIMARY KEY, `value_json` TEXT NOT NULL, `updated_at` TEXT NOT NULL.

2) Immutability Triggers (`triggers.dart`)
Install in `onCreate` (and verify existence in `beforeOpen`):
- `trg_audit_log_no_update`: BEFORE UPDATE ON `audit_log` -> `RAISE(ABORT, 'audit_log is append-only')`
- `trg_audit_log_no_delete`: BEFORE DELETE ON `audit_log` -> `RAISE(ABORT, 'audit_log is append-only')`
- `trg_runs_final_no_update`: BEFORE UPDATE ON `runs` WHEN `OLD.status = 'final'` -> `RAISE(ABORT, 'finalized run is immutable')`
- `trg_runs_final_no_delete`: BEFORE DELETE ON `runs` WHEN `OLD.status = 'final'` -> `RAISE(ABORT, 'finalized run is immutable')`
- `trg_run_rows_final_no_insert`: BEFORE INSERT ON `run_rows` WHEN `(SELECT status FROM runs WHERE id = NEW.run_id) = 'final'` -> `RAISE(ABORT, 'cannot add rows to finalized run')`
- `trg_run_rows_final_no_update`: BEFORE UPDATE ON `run_rows` WHEN `(SELECT status FROM runs WHERE id = OLD.run_id) = 'final'` -> `RAISE(ABORT, 'cannot modify rows of finalized run')`
- `trg_run_rows_final_no_delete`: BEFORE DELETE ON `run_rows` WHEN `(SELECT status FROM runs WHERE id = OLD.run_id) = 'final'` -> `RAISE(ABORT, 'cannot delete rows of finalized run')`

3) Hash-Chained Audit Log (`audit_log_service.dart`)
- Genesis `prev_hash` = `'0' * 64` (64 zeros).
- Canonical entry payload: deterministic ordered JSON or pipe/length-prefixed canonical string of `(id, occurred_at, actor_id, actor_role, action_code, entity_type, entity_id, metadata_json)` — explicitly documented in `D-028`.
- `entry_hash = sha256(utf8.encode('$prevHash|$canonicalEntry'))`.
- `append(...)` runs inside a transaction (`SELECT entry_hash FROM audit_log ORDER BY seq DESC LIMIT 1` -> insert next entry).
- `verifyChain()` scans `audit_log` ordered by `seq ASC`, recomputes every hash from genesis, returns `AuditChainVerificationResult(isValid, totalEntries, brokenAtSeq?)`.

TESTS
- `schema_immutability_test.dart`:
  - `CHECK` constraint failures (invalid `status`, negative `rows_read`, invalid `is_active`).
  - Partial unique index blocks duplicate active `name_key`, allows same `name_key` when one is inactive (`is_active = 0`).
  - Draft `runs` and `run_rows` can be updated and finalized once; once `status = 'final'`, any `UPDATE`/`DELETE` on `runs` or `INSERT`/`UPDATE`/`DELETE` on `run_rows` throws SQLite abort error.
  - Any `UPDATE` or `DELETE` on `audit_log` throws SQLite abort error.
- `audit_chain_test.dart`:
  - Empty log verifies valid (`totalEntries: 0`).
  - Multi-entry chain verifies valid (`totalEntries: 5`).
  - Tampering test (using a test-only DB without trigger or opening raw SQLite with triggers dropped in test to simulate disk tampering) detects broken `entry_hash` or broken `prev_hash` link at the exact `seq`.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-028`: Pinned `crypto` and `uuid` exact versions; defined canonical SHA-256 `audit_log` hash chain format (`SHA-256(prev_hash + '|' + canonical_json)`) and SQLite triggers locking `final` `runs`/`run_rows` and `audit_log`. Confirmed.
- `PROGRESS.md`: tick S13 only after all acceptance checks pass; set `"Current step: S14"`.

DO NOT
Implement repositories yet (S14–S15). Touch `packages/rating_core` or `documents/`. Leave `.db` files in workspace. Start S14.

ACCEPTANCE
- `dart run build_runner build --delete-conflicting-outputs` succeeds.
- `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- Paste test results proving triggers block mutation and `verifyChain()` catches tampering.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S13: Schema, triggers, and audit chain"` on `main`.

Now write your 5-line plan, do the step, and write the full report (matching AGENTS.md's report format) to `handoff/S13_report.md` (and also reply with a brief confirmation in chat).
