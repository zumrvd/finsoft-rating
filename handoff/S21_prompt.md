STEP S21 of 36: App shell, theme, Azerbaijani ARB localization, providers, and debug mock seed (M4)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). Milestone M3 (Excel) passed all gates in S20. This first step of Milestone M4 builds the Flutter Windows app shell, Material 3 accessible theme, `l10n` (`lib/l10n/app_az.arb` — 100% Azerbaijani), Riverpod dependency graph, `AppStartup` (DB integrity check + debug-only mock roster seed), global error boundary, and 3-page navigation shell (`Rating`, `Employees`, `History`) + gear button. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (including the Owner amendments A-001…A-012, which override older entries), and the blueprint sections on architecture, database (release empty vs debug mock seed), interface, and errors, recovery and backups (global error boundary). Use section names, not numbers.

GOAL
Runnable Windows desktop shell (`FinSoftRatingApp`) with 100% Azerbaijani ARB localization, Riverpod providers wiring core + data repositories, debug-only mock roster/profile seeding, >=14pt high-contrast Material 3 theme, minimum `1000 x 650` window size, and global error boundary.

HARD RULES FOR THIS STEP
- **100% Azerbaijani rule starts NOW:** Every single user-facing string (page titles, buttons, errors, `ExportLabels`, window title / labels) MUST live in `lib/l10n/app_az.arb` and be read via generated `AppLocalizations`. Move the S01 placeholder in `lib/app/app.dart` and the `ExportLabels` values from S20 into `app_az.arb`. Zero English user-facing strings; zero hardcoded Azerbaijani literals in widgets.
- **Tests MUST use generated ARB getters** (`AppLocalizations.of(context)`), NOT hardcoded string literals.
- Dependency allowance: Add `flutter_riverpod`, `flutter_localizations` (SDK), `intl`, `path_provider`, `window_manager` (and `mocktail` in `dev_dependencies` if helpful) to root `pubspec.yaml`, ALL pinned to **exact versions (no `^`)**. Log in `DECISIONS.md`.
- Each feature folder (`rating`, `employees`, `history`) exposes ONE embeddable top-level widget driven by Riverpod providers (no hardcoded routes or global singletons).
- Release builds (`!kDebugMode`) MUST start with an empty roster (no mock employees inserted in release!). Debug builds seed the 12 fictional mock employees + default parser profile once if empty.
- Do NOT touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S20 ticked and `"Current step: S21"`. Confirm M3 gate is passed. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `pubspec.yaml` & `pubspec.lock` (`generate: true` under `flutter:`, pinned packages)
- `l10n.yaml`
- `lib/l10n/app_az.arb` (Azerbaijani strings for shell, navigation, common actions, `ExportLabels`, startup/DB/file/validation failure messages)
- `lib/app/theme.dart` (Material 3, >=14pt body/label typography, high contrast, icon+color tokens for severities)
- `lib/app/providers.dart` (Riverpod providers for `AppDatabase`, repositories, `ExcelSalesSource`, `ExcelResultExporter`, `BackupService`, `Actor`, `ExportLabels` from ARB)
- `lib/app/startup.dart` (resolves the private data folder under `%LOCALAPPDATA%\FinSoftRating` via `path_provider` (A-002), opens DB, runs `DbIntegrityChecker` (integrity + trigger content + audit chain tail), ensures default `ParserProfile`, seeds 12 mock employees in `kDebugMode` only when DB is empty; on any startup failure shows an Azerbaijani error screen instead of the app, never a half-working app)
- `lib/app/error_boundary.dart` & `lib/main.dart` (`FlutterError.onError`, `PlatformDispatcher.instance.onError`, `window_manager` min `1000x650`)
- `lib/app/app.dart` (hosts `ProviderScope`, `AppLocalizations`, `NavigationRail` for 3 pages + gear icon button)
- `lib/features/rating/rating_page.dart` (placeholder connected to ARB)
- `lib/features/employees/employees_page.dart` (placeholder connected to ARB)
- `lib/features/history/history_page.dart` (placeholder connected to ARB)
- `lib/app/money_formatter.dart` (UI-edge Azerbaijani money formatter using `Money.minorUnits`, zero `double`)
- `test/widget_test.dart` & `test/app/app_shell_test.dart` & `test/app/money_formatter_test.dart`

SPECIFICATION
- `MoneyFormatter` (A-008): UI-edge-only formatting of `Money` as `1 250,50 ₼` (space thousands separator U+00A0 or regular space — pick one and lock it in D-036, comma decimal, currency symbol from `SettingsRepository.currencySymbol`, default `₼`) using pure integer string math on `minorUnits` — zero `double`. Negative: `-1 250,50 ₼`.
- `AppFailure` -> Azerbaijani message mapper (`lib/app/failure_l10n.dart`) taking `(AppLocalizations l10n, AppFailure failure)` so all core/data/excel failure codes map cleanly to localized messages.
- Navigation rail items (all from `app_az.arb`): `Reytinq`, `Əməkdaşlar`, `Tarixçə`, plus gear icon `Ayarlar` (opening placeholder dialog until S31).

TESTS
- `app_shell_test.dart`: pumps `FinSoftRatingApp` with in-memory/temp Riverpod overrides, verifies 3 destinations switch cleanly using generated ARB getters, verifies >=14pt base text style, verifies `ExportLabels` provider pulls Azerbaijani sheet/column labels from ARB.
- `startup_test.dart`: verifies debug seed inserts 12 mock employees only when `seedMockRoster: true` and leaves DB empty when `seedMockRoster: false` (release behavior).
- `money_formatter_test.dart`: verifies positive, negative, zero, and large minor-unit formatting without `double`.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-036`: Pinned `flutter_riverpod`, `intl`, `path_provider`, `window_manager` (and `mocktail` dev) exact versions; enabled `app_az.arb` single-source Azerbaijani localization, `>=14pt` Material 3 theme, `1000x650` min window, and debug-only mock roster seeding. Confirmed.
- `PROGRESS.md`: tick S21 only after all acceptance checks pass; set `"Current step: S22"`.

DO NOT
Hardcode English or Azerbaijani user-facing strings in Dart files (everything user-facing goes in `app_az.arb`). Implement Rating intake/issues/export workflows yet (S22–S26). Touch `packages/rating_core` or `documents/`. Start S22.

ACCEPTANCE
- `flutter gen-l10n` (or `flutter pub get --enforce-lockfile`) generates `AppLocalizations` with zero warnings.
- `flutter analyze`, `flutter test` (paste test count), `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S21: App shell, ARB localization, and providers"` on `main`.

Now write your 5-line plan, do the step, write the full report (AGENTS.md format) to `handoff/S21_report.md` BEFORE committing and include it in the step commit (A-011), then reply with a brief confirmation in chat and STOP.
