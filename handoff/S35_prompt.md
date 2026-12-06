STEP S35 of 36: Full Azerbaijani language, accessibility, and integration audit (M7 Gate)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S31, S33 and S34 completed Settings, the data-folder protection check, Backup/Restore UI, and rotating logs (S32 PIN was cancelled by A-001). This final step of Milestone M7 performs a thorough audit of Azerbaijani terminology, `app_az.arb` completeness (ensuring zero hardcoded UI strings or leftover English text anywhere), `ExportLabels` ARB wiring, desktop accessibility (`>=14pt`, keyboard navigation, icon+text severities), and writes end-to-end Flutter integration tests. Passing S35 closes the M7 Hardening gate. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (including the Owner amendments A-001…A-012, which override older entries) (especially D-004 and D-035), and the blueprint sections on interface and testing and acceptance. Use section names, not numbers.

GOAL
Zero English or hardcoded user-facing strings across `lib/` and `.xlsx` outputs, polished corporate Azerbaijani terminology across `app_az.arb`, verified accessibility & keyboard operability, and a passing `integration_test/` suite covering the full app workflow.

HARD RULES FOR THIS STEP
- **Zero hardcoded UI text:** Scan all `lib/` Dart files (especially `lib/features/` and `lib/app/`) for any `Text('...')`, `tooltip: '...'`, `label: '...'`, `hintText: '...'`, or `ExportLabels` defaults that bypass `AppLocalizations` (`app_az.arb`). Move or eliminate every single one so 100% of user-facing strings come from `lib/l10n/app_az.arb`.
- **Azerbaijani quality audit:** Check every key in `lib/l10n/app_az.arb` for:
  - Proper Azerbaijani characters (`Ə/ə, İ/ı, Ö/ö, Ü/ü, Ş/ş, Ç/ç, Ğ/ğ` — no ASCII `e/i/o/u/s/c/g` stand-ins).
  - Consistent corporate terminology across Rating, Employees, History, Settings, Export sheets (`Reytinq`, `Yoxlama`), and errors.
  - Natural, respectful, unambiguous corporate tone.
- **Accessibility check:** Verify base/table text `>= 14pt`, high contrast, `Semantics` labels on icon-only buttons, keyboard `Tab` traversal & `Enter`/`Escape` dialog actions, and icon + text on all status/severity badges.
- No new dependencies. Do not touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S34 ticked and `"Current step: S35"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `lib/l10n/app_az.arb` (polish wording, fix any typos/diacritics, fill any missing keys)
- Any `lib/app/` or `lib/features/` widget where hardcoded strings, font size `<14`, missing `Semantics`, or keyboard focus gaps are found
- `tool/guard_l10n.dart` (optional/lightweight static check or unit test under `test/l10n/arb_completeness_test.dart` verifying `app_az.arb` parses cleanly, has no placeholder `TODO`/`TBD` or English boilerplate, and `ExportLabels` uses ARB)
- `integration_test/app_workflow_test.dart` (full app integration test: startup -> Rating import `finsoft_mock_basic.xlsx` -> resolve `"Aysel M."` -> export -> verify History -> verify integrity -> Employees search/edit (no add, A-014) -> Settings open/save)

SPECIFICATION
1. Run an exhaustive scan of `lib/` for `Text(`, `SnackBar`, `AlertDialog`, `Tooltip`, `InputDecoration`, `DataColumn`, `NavigationRailDestination`, `ExportLabels` — fix any non-ARB string.
2. Audit `app_az.arb` end-to-end and verify `flutter gen-l10n` passes cleanly with zero untranslated/missing placeholders.
3. Build `integration_test/app_workflow_test.dart` running against isolated temp directories (cleaned up in `tearDownAll`) and verify it passes on Windows (`flutter test integration_test/app_workflow_test.dart -d windows` or `flutter test integration_test/`).

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-050`: Locked corporate Azerbaijani terminology glossary (key terms across UI, `.xlsx` exports, and error messages) and confirmed 100% `app_az.arb` coverage + accessibility baseline. Confirmed.
- `PROGRESS.md`: tick S35 only after all acceptance checks pass; set `"Current step: S36"`.

DO NOT
Leave any English user-facing strings or mock-only hardcoded labels in `lib/`. Leave `.xlsx`/`.db` files outside `test/fixtures/`. Touch `packages/rating_core` or `documents/`. Start S36 (M7 Gate review first).

ACCEPTANCE
- `flutter gen-l10n`, `flutter analyze`, `flutter test`, `flutter test integration_test/app_workflow_test.dart` (state exact device/runner used and result), `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` all pass.
- `packages/rating_core` analyzer & tests pass.
- State clearly in the report that **M7 Gate is ready for review**.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S35: Azerbaijani terminology, accessibility, and integration audit"` on `main`.

Now write your 5-line plan, do the step, write the full report (AGENTS.md format) to `handoff/S35_report.md` BEFORE committing and include it in the step commit (A-011), then reply with a brief confirmation in chat and STOP.
