# FinSoft Rating

Offline Windows desktop application for generating daily employee sales rankings from FinSoft `.xlsx` shift exports.

- **Packages:** `finsoft_rating` (Flutter Windows app) and `rating_core` (pure Dart core)
- **Interface & Outputs:** 100% Azerbaijani (`app_az.arb`, Azerbaijani `.xlsx` sheet names and headers)
- **Blueprint:** [documents/BLUEPRINT.md](documents/BLUEPRINT.md)
- **Workspace Rules:** [AGENTS.md](AGENTS.md)

## Core Principles

1. **Fail closed:** Any validation, format, parsing, or reconciliation failure blocks export with an exact location (`sheet`, `row`, `column`) and clear Azerbaijani explanation.
2. **No silent guessing:** Unrecognized layouts, unresolved names, fuzzy matches, duplicate-looking rows, hidden data, or multiple dates require explicit user review and an audit-logged decision.
3. **Exact integer money:** All monetary amounts are stored and summed as integer minor units (cents). Zero `double` arithmetic in `rating_core`.
4. **Full reconciliation:** Row accounting, money accounting, total-row cross-checks, dual independent computation, ranking invariants, and `.xlsx` write-then-read-back verification must all agree before finalizing.
5. **Human confirmation:** Nothing is exported until the user reviews the control summary and confirms.
6. **Reproducible & immutable:** Source and output SHA-256 hashes are recorded; finalized runs are immutable; `audit_log` is append-only and hash-chained.
7. **Strictly offline & private:** Zero network calls, telemetry, crash reporters, or update checks.

## Architecture

Strict one-way dependencies across three layers plus adapters:

- **Presentation (`lib/features/{rating,employees,history}`, `lib/app`):** Flutter Windows UI only (Riverpod, max 3 main pages).
- **Application:** Use cases (`ImportDay`, `ConfirmAndExport`, `ManageRoster`) orchestrating core and ports.
- **Core (`packages/rating_core`):** Pure Dart package (`money`, `names`, `ranking`, `validation`, `reconcile`) with zero Flutter, filesystem, database, clock, or network imports.
- **Adapters (`lib/data`):** `SalesSource`, `RosterRepository`, `RunRepository`, `ResultExporter`, `Clock`, `FileStore`.

## Milestones

- `M0` — Scaffold (`rating_core`, strict lints, `windows-latest` CI, `DECISIONS.md`, no-network check)
- `M1` — Core logic + >=95% line / 100% critical branch coverage + 1,000-dataset `tool/reference_check.py` parity
- `M2` — SQLite (`drift`) schema, triggers, migrations, audit chain, backups
- `M3` — Excel parser profiles, safety gates, and round-trip exporter
- `M4` — Rating page, 7-step safe export, crash recovery
- `M5` — Employees roster page
- `M6` — History page (integrity verification & corrected versions)
- `M7` — Hardening (encryption/permissions, PIN/auto-lock, backup/restore UI, full Azerbaijani l10n)
- `M8` — Windows installer, clean-machine verification, Azerbaijani user runbook

## Repository Rules

- **Mock data only:** Never commit real FinSoft exports, real employee names, or real sales figures. `.xlsx` files are only permitted inside `test/fixtures/`.
- **Dependencies:** Pin exact versions from `pub.dev` and commit `pubspec.lock`.

## Development

### Prerequisites
- Windows 10/11 with Visual Studio Build Tools (Desktop development with C++)
- Flutter SDK `3.44.8` (Dart `3.12.2`) with Windows desktop enabled (`flutter config --enable-windows-desktop`)

### Common Commands
```powershell
# Get dependencies
pushd packages/rating_core; dart pub get; popd
flutter pub get

# Static analysis
pushd packages/rating_core; dart analyze; popd
flutter analyze

# Tests
pushd packages/rating_core; dart test; popd
flutter test

# Run Windows desktop app
flutter run -d windows
```

### Checks
Run these local checks before committing:

```powershell
# Static analysis
flutter analyze
pushd packages/rating_core; dart analyze --fatal-infos; popd

# Unit and widget tests
flutter test
pushd packages/rating_core; dart test; popd

# Repository safety guards (no telemetry packages, no disallowed data files)
dart run tool/guard_no_network.dart
dart run tool/guard_data_files.dart

# 1,000-dataset Dart-vs-Python differential check & perturbation self-test
dart run tool/run_differential_check.dart
dart run tool/run_differential_check.dart --self-test

# One-time local git pre-commit hook setup
git config core.hooksPath tool/hooks

# Optional: run OSV-Scanner locally if installed
osv-scanner --lockfile=pubspec.lock --lockfile=packages/rating_core/pubspec.lock
```
