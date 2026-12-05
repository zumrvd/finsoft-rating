STEP S23 of 36: Rating page issues panel and human resolutions (M4)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S22 built `ImportDay` and the `idle`/`checking` Rating states. This step implements the `blocked` and `needsConfirmation` states: the grouped Issues panel (`blocking`, `needsConfirmation`, `info` with icon + text), the unresolved employee resolver (map to existing employee with fuzzy `"Bunu nəzərdə tuturdunuz?"` suggestions + optional save-as-alias, add new employee, or exclude with reason), and warning confirmation checkboxes with mandatory reason fields. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (including the Owner amendments A-001…A-012, which override older entries), and the blueprint sections on non-negotiables (no silent guessing), ranking rules (names/aliases), and money safety and validation (severities). Use section names, not numbers.

GOAL
Full `blocked` and `needsConfirmation` interactive workflow on the Rating page: every blocking issue explains exact `sheet / row / column` and blocks export; every confirmation issue requires explicit checkbox + non-empty reason; every employee resolution / alias / exclusion re-runs `rating_core.buildRanking` and records an audit entry.

HARD RULES FOR THIS STEP
- **100% Azerbaijani via `app_az.arb`:** All issue titles, severity badges, coordinates, button labels, fuzzy suggestion prompts, validation errors, and confirmation prompts live in `app_az.arb`. Tests use `AppLocalizations` getters.
- **No silent auto-mapping:** Fuzzy matching (e.g. folding `Ə/E`, `Ö/O`, `Ü/U`, `Ş/S`, `Ç/C`, `Ğ/G` + Levenshtein distance <= 2 for suggestions ONLY) NEVER auto-resolves an employee. It only displays ranked suggestions in the UI for human selection.
- **No override on blocking issues:** Unparseable amounts, uncached formulas, repeated sale IDs, reconciliation mismatches, and unresolved names cannot be bypassed by a checkbox.
- **Mandatory reason:** Any confirmation (`negativeAmount`, `overRowCeiling`, `possibleDuplicateRow`, `hiddenStructure`, `activeFilterOrMergedCells`, `missingStatusColumn`, `inactiveEmployeeWithSales`, `userExcludedRow`) is invalid until `confirmed == true` AND `reason.trim().isNotEmpty`.
- Persist issue resolutions and audit entries (`issue_confirmed`, `employee_mapped`, `alias_added`, `row_excluded`) via repositories/draft run. Do not touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S22 ticked and `"Current step: S23"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `lib/application/services/fuzzy_name_suggester.dart` (pure Dart UI-assist suggestion helper using `normalizeDisplayName` + diacritic-folded Levenshtein distance — strictly advisory!)
- `lib/application/use_cases/resolve_issues.dart` (applies map/create/exclude/confirm actions, saves aliases/employees via `RosterRepository`, updates draft `RunRepository`, appends audit log, re-runs `buildRanking`)
- `lib/features/rating/widgets/issues_panel.dart`
- `lib/features/rating/widgets/unresolved_employee_dialog.dart`
- `lib/features/rating/rating_controller.dart` & `rating_page.dart`
- `lib/l10n/app_az.arb` (add all issue-code Azerbaijani messages & resolution UI labels)
- `test/application/fuzzy_name_suggester_test.dart`
- `test/application/resolve_issues_test.dart`
- `test/features/rating/issues_panel_widget_test.dart`

SPECIFICATION
1) `IssuesPanel`:
   - Severity badges with BOTH icon AND Azerbaijani label (`Bloklayıcı` = error icon, `Təsdiq tələb olunur` = warning icon, `Məlumat` = info icon).
   - Displays exact location (`Səhifə / Sətir / Sütun`) and localized issue explanation generated from `ValidationIssueCode` + `params` (never leaking raw secrets/logs, showing what the chief needs to decide, e.g. unresolved name & amount).
   - Action for `unresolvedEmployee`: opens `UnresolvedEmployeeDialog` with 3 explicit options:
     a. **Mövcud əməkdaşa bağla** (Map to existing employee, showing top fuzzy `"Bunu nəzərdə tuturdunuz?"` matches first, plus optional checkbox `"Bunu həmişəlik alternativ ad (alias) kimi yadda saxla"`).
     b. **Yeni əməkdaş əlavə et** (opens inline validated name input enforcing formula-prefix & duplicate `nameKey` rules).
     c. **Sətri səbəblə çıxar** (Exclude row with mandatory reason).
   - Action for `needsConfirmation` items: checkbox + text input for reason (cannot submit empty/whitespace reason).
   - Action for `ambiguousEmployeeMatch` (S14A F4): same dialog as unresolved, but the map option lists only the candidate employees.
   - Action for `unknownStatus` (A-007, blocking): two explicit buttons `"Təsdiqlənmiş statuslara əlavə et"` / `"Xaric edilən statuslara əlavə et"`, each with a confirmation showing the exact status text and row count; saves a NEW parser profile version via `ProfileRepository`, writes `profile_version_created` audit entry, and re-runs `ImportDay`. No checkbox override.
   - Manual mapping (option a) REQUIRES a non-empty reason (S14A F3).
2) Re-computation:
   - Whenever any resolution changes, `RatingController` re-runs `buildRanking` immediately. Only when `ranking.canExport == true` does state transition to `ready`.

TESTS
- `fuzzy_name_suggester_test.dart`: suggests `Aysel Məmmədova` for `"Aysel M."` / `"Aysel Memmedova"`, suggests `İlkin Rzayev` for `"Ilkin Rzayev"`, never mutates or auto-applies anything.
- `resolve_issues_test.dart`: mapping `"Aysel M."` -> `Aysel Məmmədova` with a reason and `saveAlias: true` persists alias in DB, writes `audit_log`, and transitions mock blueprint run (`8,870.50`) from `blocked` to `ready`. Also tests: mapping with empty reason is rejected; excluding row with reason; rejecting empty confirmation reasons; `unknownStatus` resolved by adding `pending` to the excluded list creates profile v2 and the run re-validates.
- `issues_panel_widget_test.dart`: renders blocking vs confirmation vs info icons+text, verifies Confirm/Ready stays locked until blocking & confirmation issues are resolved.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-038`: Advisory fuzzy name matching (diacritic-folded edit distance) suggests candidates in UI only and never auto-maps without explicit human confirmation; all issue confirmations require non-empty reasons and persist to draft runs + audit log. Confirmed.
- `PROGRESS.md`: tick S23 only after all acceptance checks pass; set `"Current step: S24"`.

DO NOT
Implement Preview/Export/Share states yet (S24–S26). Auto-map any fuzzy name silently. Add new dependencies unless needed. Touch `packages/rating_core` or `documents/`. Start S24.

ACCEPTANCE
- `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S23: Rating page issues panel and resolutions"` on `main`.

Now write your 5-line plan, do the step, write the full report (AGENTS.md format) to `handoff/S23_report.md` BEFORE committing and include it in the step commit (A-011), then reply with a brief confirmation in chat and STOP.
