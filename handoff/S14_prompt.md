STEP S14 of 36: Employee and alias repositories (M2)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S13 created the SQLite schema, triggers, and `AuditLogService`. This step defines the application ports (`Actor`, `Clock`, `RosterRepository`) and implements `DriftRosterRepository` in `lib/data/repositories/` with formula-injection guards, duplicate `nameKey` protection, soft deactivation, alias management, and audit logging. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md, and the blueprint sections on architecture, ranking rules (names), database, and security (formula injection & Actor). Use section names, not numbers.

GOAL
Application port interfaces (`Actor`, `Clock`, `RosterRepository`) and `DriftRosterRepository` with transactional employee & alias CRUD, formula-prefix blocking, soft-only deactivation, and hash-chained audit logging.

HARD RULES FOR THIS STEP
- Every repository mutation accepts `Actor(id, role)` and runs in a single SQLite transaction that writes both the data change and an `audit_log` entry (with IDs/codes only, NEVER employee names or amounts in `audit_log`).
- Formula injection prevention: reject any employee `fullName` or `aliasName` whose trimmed or untrimmed normalized form starts with `=`, `+`, `-`, or `@`.
- Duplicate `nameKey` rejection: reject creating or reactivating an employee whose `buildNameKey(fullName)` collides with an existing active employee, or adding an alias whose `buildNameKey(aliasName)` collides with an active employee or existing alias.
- Never hard-delete an employee (`deactivate` sets `is_active = 0`).
- No new dependencies. Do not modify `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S13 ticked and `"Current step: S14"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `lib/application/ports/actor.dart`
- `lib/application/ports/clock.dart`
- `lib/application/ports/roster_repository.dart`
- `lib/data/clock/system_clock.dart`
- `lib/data/repositories/drift_roster_repository.dart`
- `test/data/roster_repository_test.dart`

SPECIFICATION

1) Ports (`lib/application/ports/`)
- `final class Actor { final String id; final String role; const Actor({required this.id, required this.role}); }`
- `abstract interface class Clock { DateTime nowUtc(); }` + `SystemClock` in `lib/data/clock/system_clock.dart`.
- `abstract interface class RosterRepository`:
  - `Future<Result<RosterSnapshot, AppFailure>> loadRosterSnapshot()`
  - `Future<Result<List<Employee>, AppFailure>> listEmployees({bool includeInactive = true})`
  - `Future<Result<List<EmployeeAlias>, AppFailure>> listAliases({String? employeeId})`
  - `Future<Result<Employee, AppFailure>> createEmployee({required String fullName, String? externalId, required Actor actor})`
  - `Future<Result<Employee, AppFailure>> updateEmployee({required String employeeId, required String fullName, String? externalId, required Actor actor})`
  - `Future<Result<Employee, AppFailure>> setEmployeeActive({required String employeeId, required bool isActive, required Actor actor})`
  - `Future<Result<EmployeeAlias, AppFailure>> addAlias({required String employeeId, required String aliasName, required Actor actor})`
  - `Future<Result<void, AppFailure>> removeAlias({required String aliasId, required Actor actor})`

2) `DriftRosterRepository`
- Normalize names via `normalizeDisplayName` and `buildNameKey` from `package:rating_core/rating_core.dart`.
- Reject empty names, names exceeding `maxEmployeeNameLength`, and formula-injection prefixes (`=`, `+`, `-`, `@`) with typed `RosterFailure` (`AppFailure` subtype/code).
- Wrap every write in `db.transaction(...)` and call `auditLogService.append(...)` in the same transaction (`actionCode`: `employee_created`, `employee_updated`, `employee_deactivated`, `employee_reactivated`, `alias_added`, `alias_removed`; `metadataJson` contains ONLY non-PII counts/flags such as `{"has_external_id": true}`).
- `loadRosterSnapshot()` returns `RosterSnapshot` ready for `rating_core.buildRanking`.

TESTS (`roster_repository_test.dart`)
- Create, list, update, deactivate, and reactivate employee; verify `audit_log` entry count & `verifyChain()` valid.
- Formula prefixes (`=SUM(A1)`, `+cmd`, `-10`, `@evil`, and leading space before `=`) are rejected cleanly without modifying DB or audit log.
- Duplicate active `nameKey` (including `"İlkin"` vs `"ILKIN"`) is rejected; deactivated employee's `nameKey` can be reused by a new employee, while reactivating the old one fails if conflict exists.
- Alias addition, duplicate alias rejection, alias removal, and `loadRosterSnapshot()` round-trip into `rating_core`.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-029`: Roster mutations reject leading `=`, `+`, `-`, `@` (after trim/control-strip), block duplicate active `nameKey`s, enforce soft-only deactivation, and log non-PII action codes atomically with `Actor`. Confirmed.
- `PROGRESS.md`: tick S14 only after all acceptance checks pass; set `"Current step: S15"`.

DO NOT
Implement UI screens or Excel employee import yet (S27/S28). Put names or amounts into `audit_log`. Add dependencies. Touch `packages/rating_core` or `documents/`. Start S15.

ACCEPTANCE
- `flutter analyze`, `flutter test` (paste `roster_repository_test.dart` results), `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests still pass.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S14: Employee and alias repositories"` on `main`.

Now write your 5-line plan, do the step, and write the full report (matching AGENTS.md's report format) to `handoff/S14_report.md` (and also reply with a brief confirmation in chat).
