STEP S28 of 36: Employees Excel import (M5 Gate)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S27 built the Employees CRUD page. This step completes Milestone M5 by adding Excel roster import (`ImportEmployeesFromExcel` + preview dialog) so the chief can bulk-import employees from an `.xlsx` file safely through the S18 file gates with preview, conflict/formula checks, and single-transaction commit. Passing S28 closes the M5 Employees Page gate. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (including the Owner amendments A-001…A-012, which override older entries), and the blueprint sections on what we know, assume and don't know (roster import), security (untrusted `.xlsx`, formula injection), and database (single-transaction mutations). Use section names, not numbers.

GOAL
Safe `.xlsx` employee import pipeline (`ImportEmployeesFromExcel` + `EmployeeImportDialog` wired to `EmployeesPage`) that inspects candidate rows through `ExcelFileGate`, categorizes them (`Yeni`, `Mövcud / Keçiləcək`, `Xətalı / Bloklanmış`), lets the user review and confirm, and inserts valid new employees in one transaction with an audit log entry.

HARD RULES FOR THIS STEP
- **Reuse S18 security gates:** All imported employee `.xlsx` files MUST pass `ExcelFileGate.stageAndValidate` (copy-first, `.xlsx`-only, isolate, timeout, no macros/external links/zip bombs) and read cached values only.
- **Reject unsafe rows cleanly:** Any row with empty name, over-length name, formula-injection prefix (`=`, `+`, `-`, `@`), or duplicate `nameKey` within the file itself is flagged in the preview (`Xətalı`) and NEVER imported. Existing active employees matching by `nameKey` (or `externalId`) are shown as `Mövcud` and skipped (never duplicated).
- **Single-transaction import + audit:** Confirming imports all `Yeni` rows in one `db.transaction` with `employees_bulk_imported` in `audit_log` (counts only, no employee names in audit log).
- **100% Azerbaijani via `app_az.arb`.** No new dependencies. Do not touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S27 ticked and `"Current step: S28"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `lib/data/excel/excel_roster_reader.dart` (uses `ExcelFileGate` + isolate OOXML reader to extract candidate `(fullName, externalId)` rows with coordinates)
- `lib/application/use_cases/import_employees_from_excel.dart` (preview + transactional commit)
- `lib/features/employees/widgets/employee_import_dialog.dart`
- `lib/features/employees/employees_controller.dart` & `employees_page.dart` (wire `"Excel-dən idxal"`)
- `lib/l10n/app_az.arb`
- `test/application/import_employees_test.dart`
- `test/features/employees/employee_import_widget_test.dart`

TESTS
- `import_employees_test.dart`:
  - Uses `test/fixtures/employees_import_mock.xlsx`: classifies new employees, skips existing `nameKey` matches, flags formula-prefix rows & duplicate rows inside the sheet.
  - Rejects `hostile_macro.xlsm` / `hostile_corrupt.xlsx` at file gate.
  - Commits `Yeni` rows atomically and verifies `audit_log` chain + count-only metadata.
- `employee_import_widget_test.dart`: renders preview table with `Yeni` / `Mövcud` / `Xətalı` badges, verifies Confirm disabled if zero `Yeni` rows, verifies import refreshes `EmployeesPage` list using ARB getters.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-043`: Employee Excel import passes through `ExcelFileGate`, classifies rows into `new` / `existing_skipped` / `invalid` before confirmation, skips existing `nameKey`s, rejects formula prefixes, and commits new rows in a single transaction. Confirmed.
- `PROGRESS.md`: tick S28 only after all acceptance checks pass; set `"Current step: S29"`.

DO NOT
Build History page yet (S29–S30). Allow importing `.xls`/`.xlsm` or formula-prefixed names. Leave `.xlsx` outside `test/fixtures/`. Touch `packages/rating_core` or `documents/`. Start S29 (M5 Gate review first).

ACCEPTANCE
- `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- State clearly in the report that **M5 Gate is ready for review**.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S28: Employees Excel import"` on `main`.

Now write your 5-line plan, do the step, write the full report (AGENTS.md format) to `handoff/S28_report.md` BEFORE committing and include it in the step commit (A-011), then reply with a brief confirmation in chat and STOP.
