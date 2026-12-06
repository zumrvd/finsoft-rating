STEP S27 of 36: Employees list, edit, alias management, and soft deactivation (M5)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). Milestone M4 (Rating Page) passed all gates in S26. This first step of Milestone M5 builds the `ManageRoster` application use case and the `EmployeesPage` (`lib/features/employees/`): searchable active/inactive roster list, edit employee dialog (no add, A-014) enforcing formula-injection & duplicate `nameKey` rules, alias management, and soft deactivation/reactivation. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (including the Owner amendments A-001…A-012, which override older entries), and the blueprint sections on architecture (`ManageRoster`), ranking rules (names), database (deactivate only), security (formula injection), and interface. Use section names, not numbers.

GOAL
Complete `ManageRoster` use case + `EmployeesPage` widget + Riverpod controller supporting full employee & alias CRUD with formula-prefix blocking, duplicate `nameKey` rejection, soft-only deactivation, and audit logging.

HARD RULES FOR THIS STEP
- **100% Azerbaijani via `app_az.arb`:** All headings, search hints, active/inactive filters, validation errors (empty name, leading `=,+,-,@`, duplicate `nameKey`), confirmation dialogs, and alias labels live in `app_az.arb`. Tests use `AppLocalizations` getters.
- **Zero business logic in widgets:** Validation and persistence run through `ManageRoster` + `RosterRepository` + `rating_core.normalizeDisplayName` / `buildNameKey`.
- **Never hard-delete:** Only `Deaktiv et` (`is_active = false`) and `Aktivləşdir` (`is_active = true`, checking `nameKey` conflict first).
- No new dependencies. Do not touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S26 ticked and `"Current step: S27"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `lib/application/use_cases/manage_roster.dart`
- `lib/features/employees/employees_controller.dart`
- `lib/features/employees/employees_page.dart`
- `lib/features/employees/widgets/employee_editor_dialog.dart`
- `lib/features/employees/widgets/employee_aliases_dialog.dart`
- `lib/l10n/app_az.arb`
- `test/application/manage_roster_test.dart`
- `test/features/employees/employees_page_widget_test.dart`

SPECIFICATION
1) `ManageRoster` (`manage_roster.dart`):
   - `listRoster({String query, bool includeInactive})` (sorted using `AzerbaijaniCollation.compare`!).
   - `updateEmployee`, `toggleActive`, `addAlias`, `removeAlias` (NO `addEmployee` on this page, A-014) — all passing `Actor`, validating via `RosterRepository`, and returning `Result<..., AppFailure>`.
2) `EmployeesPage` (`employees_page.dart`):
   - Search bar (`Ad və ya ID üzrə axtar`), segmented filter (`Aktiv` / `Hamısı` / `Deaktiv`), `"Excel-dən idxal"` primary button as placeholder hook (wired in S28). No "add employee" button (A-014); empty roster state explains that employees are added via Excel import or while resolving names on the Rating page.
   - Roster table (`>=14pt`): `Ad Soyad`, `Xarici ID`, `Alternativ adlar (say)`, `Status` (`Aktiv` / `Deaktiv`), and row actions (`Düzəliş et`, `Alternativ adlar`, `Deaktiv et` / `Aktivləşdir`).
   - Inline/dialog validation displays exact Azerbaijani errors from `AppFailure` when user enters `=SUM(A1)` or a duplicate `nameKey` such as `"ILKIN"` when `"İlkin"` exists.

TESTS
- `manage_roster_test.dart`: Azerbaijani collation sorting, edit/deactivate/reactivate (employees seeded via repository in tests), duplicate `nameKey` blocked, formula prefix blocked, alias add/remove, audit chain intact.
- `employees_page_widget_test.dart`: renders roster, filters active/inactive, searches with Azerbaijani characters, verifies NO add-employee button exists, rejects `=evil` input in the edit dialog, deactivates with confirmation dialog using ARB getters.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-042`: `EmployeesPage` sorts displayed employees via `AzerbaijaniCollation`, enforces soft-only deactivation, and validates formula-prefix / duplicate `nameKey` rules through `ManageRoster`. Confirmed.
- `PROGRESS.md`: tick S27 only after all acceptance checks pass; set `"Current step: S28"`.

DO NOT
Implement Excel employee import yet (S28) or History page (S29–S30). Touch `packages/rating_core` or `documents/`. Start S28.

ACCEPTANCE
- `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S27: Employees page CRUD and aliases"` on `main`.

Now write your 5-line plan, do the step, write the full report (AGENTS.md format) to `handoff/S27_report.md` BEFORE committing and include it in the step commit (A-011), then reply with a brief confirmation in chat and STOP.
