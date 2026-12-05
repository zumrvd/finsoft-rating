STEP S31 of 36: Settings dialog and parser profile column-mapping UI (M7)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). Milestone M6 (History Page) passed all gates in S30. This first step of Milestone M7 (Hardening) replaces the gear-icon placeholder with the full `SettingsDialog` (`lib/features/settings/`): configurable validation rules, folders, currency symbol, and parser profile column-mapping / status / format editor saving new immutable profile versions. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (including the Owner amendments A-001…A-012, which override older entries), and the blueprint sections on what we know, assume and don't know, reading the FinSoft export (`parser_profile`), database (`settings`, `parser_profiles`), and interface (Settings/Profile dialogs behind gear icon). Use section names, not numbers.

GOAL
Complete `SettingsDialog` behind the gear icon (preserving the 3-main-page cap) with tabs/sections for General Rules & Folders and FinSoft Export Profile (column aliases, approved status words, number/date format, total row labels), validated and persisted with audit logging.

HARD RULES FOR THIS STEP
- **Max 3 main pages:** Settings/Profile MUST live in a modal dialog behind the gear icon, never as a 4th side-navigation page.
- **No `double` for money settings:** Per-row ceiling input MUST be parsed via `MoneyParser` (`rating_core`) and stored as `int` minor units.
- **Immutable profile versions:** Saving parser profile edits calls `ProfileRepository.saveNewProfileVersion(...)` (`version_no + 1`), never overwriting historical versions referenced by past `runs`.
- No PIN/auto-lock (A-001) and no archive retention setting (A-006, archive is never auto-deleted).
- **100% Azerbaijani via `app_az.arb`.** No new dependencies. Do not touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S30 ticked and `"Current step: S31"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `lib/features/settings/settings_controller.dart`
- `lib/features/settings/settings_dialog.dart`
- `lib/features/settings/widgets/parser_profile_tab.dart`
- `lib/features/settings/widgets/general_settings_tab.dart` (leaves placeholder slots for the data-folder status in S33 & Backup/Restore in S34)
- `lib/app/app.dart` (wire gear icon to `SettingsDialog`)
- `lib/l10n/app_az.arb`
- `test/features/settings/settings_dialog_widget_test.dart`

SPECIFICATION
1) `GeneralSettingsTab`:
   - Per-row ceiling amount (parsed with `MoneyParser`), `flagZeroAmounts` toggle.
   - Export folder, Archive folder, Primary backup folder, Optional secondary backup folder (directory pickers via `file_picker`).
   - Currency symbol (A-008, default `₼`, max 5 chars, no formula-prefix characters), file total scope (A-009) with a short explanation.
2) `ParserProfileTab`:
   - Shows active profile `versionNo` and allows viewing/editing:
     - Target sheet name (optional) & header search depth (`1..30`)
     - Column aliases for `employeeName`, `amount`, `date`, `status`, `employeeId`, `saleId`
     - Approved status words and excluded status words (chip lists; approved must be non-empty; the two lists must not overlap after `buildStatusKey` folding, A-007)
     - Date formats (explicit list) and `allowTimeOfDay` toggle
     - Decimal separator / thousands separators / currency symbols (validated cleanly against `MoneyFormat` constructor rules before saving!)
     - Total row labels (`cəmi`, `total`, `yekun`, etc.)
   - Saving validates all fields, creates new `ParserProfile` version, writes `settings_updated` / `profile_version_created` to `audit_log`.

TESTS (`settings_dialog_widget_test.dart`)
- Opens `SettingsDialog` from gear icon, edits ceiling (`"50000.00"` -> `5000000` minor units), rejects `"abc"` ceiling, an overlapping approved/excluded status word, and an empty approved list using ARB getters.
- Edits parser profile approved statuses and column aliases, verifies new profile version `v2` is created (leaving `v1` untouched) and audit entry recorded.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-046`: Settings and parser profile editor live inside a gear-icon dialog (maintaining 3-page limit), validate money ceilings via `MoneyParser`, reject overlapping status lists, and append immutable `parser_profiles` versions. Confirmed.
- `PROGRESS.md`: tick S31 only after all acceptance checks pass; set `"Current step: S33"` (S32 is cancelled, A-001).

DO NOT
Add a 4th main page to `NavigationRail`. Implement the data-folder check (S33) or backup/restore UI (S34). Add PIN, auto-lock or encryption (cancelled, A-001/A-002). Touch `packages/rating_core` or `documents/`. Start S33.

ACCEPTANCE
- `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S31: Settings dialog and parser profile UI"` on `main`.

Now write your 5-line plan, do the step, write the full report (AGENTS.md format) to `handoff/S31_report.md` BEFORE committing and include it in the step commit (A-011), then reply with a brief confirmation in chat and STOP.
