# S14 Report — Employee and alias repositories (M2)

## 1) Done
- Defined application-layer ports in `lib/application/ports/`: `Actor` (`actor.dart`), `Clock` (`clock.dart`), `AppFailure` / `RosterFailure` (`app_failure.dart`), and `RosterRepository` (`roster_repository.dart`).
- Implemented `SystemClock` (`lib/data/clock/system_clock.dart`) and `DriftRosterRepository` (`lib/data/repositories/drift_roster_repository.dart`) with `normalizeDisplayName`/`buildNameKey` normalization, formula-injection prefix blocking (`=`, `+`, `-`, `@` checked after left-trimming and control-character stripping), duplicate active `nameKey` and colliding `aliasKey` protection, soft-only deactivation (`is_active = 0`), and atomic `db.transaction` + `AuditLogService.append` logging (non-PII codes/flags/IDs only).
- Added `test/data/roster_repository_test.dart` verifying employee lifecycle + valid `audit_log` chain, formula-injection and length/empty-name rejections without DB/audit side effects, duplicate active `nameKey` (`"İlkin"` vs `"ILKIN"`) + deactivation reuse/reactivation conflict, and alias CRUD + `loadRosterSnapshot()` round-trip into `rating_core.buildRanking`.
- Updated `DECISIONS.md` (`D-029`) and `PROGRESS.md` (ticked S14, set `Current step: S15`), and committed on `main` (`cf5bf02`).

## 2) Files created or changed
- `lib/application/ports/actor.dart` (created): Defines the immutable `Actor(id, role)` value object passed into all repository and use-case mutations. It identifies who performed an action for the audit log without storing display names or PII.
- `lib/application/ports/clock.dart` (created): Defines the `Clock` port (`nowUtc()`) so application and data services can obtain UTC timestamps cleanly and accept deterministic fake clocks in tests.
- `lib/application/ports/app_failure.dart` (created): Defines the base `AppFailure` class and `RosterFailure` / `RosterFailureCode` for typed, machine-readable error reporting. Carrying codes only ensures no English prose leaks into the data/application boundary.
- `lib/application/ports/roster_repository.dart` (created): Defines the `RosterRepository` interface for loading `RosterSnapshot`, listing/creating/updating/soft-deactivating employees, and managing aliases. Keeping this contract in `lib/application/ports/` preserves strict one-way dependency boundaries.
- `lib/data/clock/system_clock.dart` (created): Implements `Clock` using `DateTime.now().toUtc()`. It provides the production UTC clock adapter for repositories and services.
- `lib/data/repositories/drift_roster_repository.dart` (created): Implements `RosterRepository` on top of `AppDatabase` and `AuditLogService`, enforcing name normalization, formula-injection prefix blocking, duplicate `nameKey`/`aliasKey` checks, and soft-only deactivation. Every write executes inside a single SQLite transaction that records both the roster change and a non-PII `audit_log` entry.
- `test/data/roster_repository_test.dart` (created): Tests employee lifecycle, `verifyChain()` audit integrity, non-PII audit metadata, formula-injection rejection, empty/oversized name rejection, duplicate `nameKey` (`"İlkin"` vs `"ILKIN"`), deactivation/reactivation conflicts, alias CRUD, and `loadRosterSnapshot()` round-tripping into `rating_core.buildRanking`.
- `DECISIONS.md` (changed): Added `D-029` documenting formula-injection checks, duplicate active `nameKey` rules, soft deactivation, and atomic non-PII `Actor` audit logging.
- `PROGRESS.md` (changed): Ticked S14 and set `Current step: S15`.

## 3) Commands run and their results
- `flutter analyze`: exited 0 (`No issues found!`).
- `flutter test`: exited 0 (`00:02 +34: All tests passed!`, including all 5 tests in `test/data/roster_repository_test.dart`).
- `dart run tool/guard_no_network.dart`: exited 0 (`No-network guard passed (35 Dart file(s), 2 pubspec(s) scanned).`).
- `dart run tool/guard_data_files.dart`: exited 0 (`Data-file guard passed (109 candidate path(s) checked, 20 ignore self-check(s) passed).`).
- `Set-Location packages/rating_core; dart analyze --fatal-infos; dart test`: exited 0 (`No issues found!`, `All tests passed!` — 143 tests).
- `git diff --stat HEAD~1`: 9 files changed, zero edits to `packages/rating_core` or `documents/`.
- `git status`: `nothing to commit, working tree clean` on `main` (`cf5bf02`).

## 4) Decisions made
- **D-029 (Confirmed):** Roster and alias mutations reject leading `=`, `+`, `-`, `@` (checked both after left-trimming and after `normalizeDisplayName` control-character stripping), block duplicate active `nameKey`s and colliding `aliasKey`s, enforce soft-only deactivation, and log non-PII action codes atomically with `Actor`.

## 5) Open questions
- None.

## 6) Next step
- S15: Run, rows, issues and profile repositories
