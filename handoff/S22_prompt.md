STEP S22 of 36: Rating page file intake, checks state, date picker, and column mapping (M4)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S21 built the app shell, `app_az.arb`, and Riverpod providers. This step builds the `ImportDay` application use case and the first two Rating page states (`idle` and `checking`): drag-and-drop / file picker intake, gate & layout checking, multiple-date selection, missing-status-column gate, and interactive `"Sütunları uyğunlaşdır"` (Map columns) when an unrecognized layout is encountered. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (including the Owner amendments A-001…A-012, which override older entries), and the blueprint sections on reading the FinSoft export (steps 6–7), interface (Rating states), and what we know, assume and don't know. Use section names, not numbers.

GOAL
Working `ImportDay` use case + `RatingNotifier` state machine (`idle`, `checking`, plus transitioning cleanly into `blocked` / `needsConfirmation` / `ready` data models) and UI for dropping/picking `.xlsx`, handling multiple dates, confirming missing status column, and mapping unknown columns into a new immutable `parser_profile` version.

HARD RULES FOR THIS STEP
- **100% Azerbaijani via `app_az.arb`:** Add all new UI strings (dropzone instructions, `"Fayl seç"`, `"Format tanınmadı"`, `"Sütunları uyğunlaşdır"`, date selection prompt, missing status confirmation, gate error explanations) to `lib/l10n/app_az.arb`. Tests MUST use `AppLocalizations` getters.
- Dependency allowance: Add `desktop_drop` and `file_picker` to root `pubspec.yaml` pinned to **exact versions (no `^`)**. Log in `DECISIONS.md`.
- **No silent guessing:** If `ExcelSalesSource` returns `UnrecognizedLayoutFailure`, show exact found headers vs expected columns and offer interactive column mapping (`employeeName`, `amount`, `date`, optional `status`, `employeeId`, `saleId`), which saves a NEW `parser_profile` version via `ProfileRepository` and re-runs `ImportDay`!
- Keep business logic inside `ImportDay` / `rating_core`, zero business logic in Flutter widgets. Do not touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S21 ticked and `"Current step: S22"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `lib/application/use_cases/import_day.dart`
- `lib/features/rating/rating_state.dart`
- `lib/features/rating/rating_controller.dart`
- `lib/features/rating/rating_page.dart`
- `lib/features/rating/widgets/drop_intake_view.dart`
- `lib/features/rating/widgets/column_mapping_dialog.dart`
- `lib/l10n/app_az.arb` (add S22 strings)
- `test/application/import_day_test.dart`
- `test/features/rating/rating_intake_widget_test.dart`

SPECIFICATION

1) `ImportDay` Use Case (`import_day.dart`)
- Orchestrates:
  1. Load active `ParserProfile` (from `ProfileRepository`), `RosterSnapshot` (from `RosterRepository`), and `RatingSettings` (from `SettingsRepository`).
  2. Call `SalesSource.readDay(...)` (copy-first + gates + parse).
  3. On `UnrecognizedLayoutFailure`, return structured `ImportUnrecognizedLayout` state (found headers + row previews) — never guess.
  4. Discover distinct dates in `DayInput`. If `selectedDate == null` and >1 distinct dates exist, return `ImportNeedsDateSelection(distinctDates, dayInput)` so user picks the target date explicitly.
  5. Build `RatingSettings` from settings + active profile (`approvedStatuses`/`excludedStatuses` come from the profile, A-007), run `rating_core.buildRanking(dayInput, roster, settings)` and create/update a `draft` run in `RunRepository` (storing `sourceSha256`, `parserProfileId`) so progress survives crashes.
  6. If the chosen date already has a `final` run, return that fact with the result so the UI warns immediately (the v2 dialog itself is S24).

2) UI (`idle` & `checking` + intake dialogs)
- `idle`: Clean centered dropzone (`desktop_drop`) + accessible primary button (`Fayl seç` via `file_picker` filtered to `.xlsx`) + clear hint on expected format & latest finalized run status.
- `checking`: Progress indicator + non-blocking status text while isolate runs.
- Multiple dates selector dialog/banner: lists exact `YYYY-MM-DD` dates found in file; selecting one re-runs `ImportDay` with `selectedDate`.
- `"Sütunları uyğunlaşdır"` (`column_mapping_dialog.dart`): displays found headers from the top rows, lets user pick dropdowns for required (`Əməkdaş adı`, `Məbləğ`, `Tarix`) and optional (`Status`, `Əməkdaş ID`, `Satış ID`) columns, saves new profile version (`ProfileRepository.saveNewProfileVersion`), and immediately re-imports.
- Missing status column prompt: surfaces explicit confirmation prompt when `missingStatusColumn` is flagged.

TESTS
- `import_day_test.dart`:
  - Valid `finsoft_mock_basic.xlsx` without date triggers date selection (`2026-12-01`, `2026-12-02`); selecting `2026-12-02` transitions into `buildRanking` draft.
  - `finsoft_mock_unrecognized_headers.xlsx` returns found headers without guessing; saving mapped profile version and re-running succeeds.
  - Hostile `.xlsm` fixture fails closed with exact localized error code.
- `rating_intake_widget_test.dart`:
  - Renders `idle` view, verifies primary action button, simulates file path selection via mocked `SalesSource`/`FilePicker`, tests column-mapping dialog & date picker interactions using ARB getters.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-037`: Pinned `desktop_drop` and `file_picker` exact versions; `ImportDay` persists draft runs immediately and requires explicit user selection for multiple dates or unrecognized column layouts. Confirmed.
- `PROGRESS.md`: tick S22 only after all acceptance checks pass; set `"Current step: S23"`.

DO NOT
Implement the full Issues resolution panel (S23), Preview summary (S24), or Export (S25). Add English strings in `app_az.arb` or widgets. Touch `packages/rating_core` or `documents/`. Start S23.

ACCEPTANCE
- `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S22: Rating page file intake and checks state"` on `main`.

Now write your 5-line plan, do the step, write the full report (AGENTS.md format) to `handoff/S22_report.md` BEFORE committing and include it in the step commit (A-011), then reply with a brief confirmation in chat and STOP.
