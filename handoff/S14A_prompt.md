STEP S14A of 36: Core correctness fixes from the S02–S14 audit (M1 re-gate)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). M1 (`packages/rating_core`) and S12–S14 are committed. A PM audit found real correctness gaps in the core that can produce a wrong or misleading ranking without blocking. This corrective step fixes them in `packages/rating_core` and in the Python oracle `tool/reference_check.py`, then re-runs the full M1 gate. This step is explicitly allowed to modify `packages/rating_core`. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (especially the "Owner amendments" section A-001…A-010, and D-021, D-022, D-023), and the blueprint sections on ranking rules and money safety and validation. Use section names, not numbers.

GOAL
Every finding below is fixed, covered by a failing-first test, mirrored in `tool/reference_check.py`, and the M1 gate (coverage + 1,000-dataset differential check) passes again.

HARD RULES FOR THIS STEP
- Test first: for each fix, write the test, run it, and see it FAIL on the current code before changing the code. Paste the red output in the report.
- Fail closed: when unsure, the new behavior blocks or requires confirmation; it never silently passes.
- No user-facing text in core (issue codes + params only). No `double`, no `dart:io`, no new dependencies.
- Do not weaken, skip or delete any existing test. If an existing test encodes the old (wrong) behavior, change its expectation only where this prompt explicitly changes the rule, and list every such test in the report.
- `tool/reference_check.py` must implement each new rule from THIS prompt's text (not by copying your Dart code line by line).

PRE-FLIGHT (change nothing yet)
1. `git status` clean on `main`; `git log --oneline -5`; `PROGRESS.md` shows `"Current step: S14A"`.
2. Run all repo-root and `packages/rating_core` baseline checks, plus the M1 coverage command and `dart run tool/run_differential_check.dart` (or the documented M1 gate command). Record the baseline numbers.

FIXES (each = new issue code or rule + tests)

F1. Status token normalization (A-007). Today statuses use `trim().toLowerCase()`, so `"TƏSDİQLƏNİB"` lowercases to `"təsdi̇qləni̇b"` (dotted-i + combining U+0307) and never matches `"təsdiqlənib"`.
- Add a public core function `buildStatusKey(String raw)` that applies the SAME folding as `buildNameKey` (NFC, strip invisible/control chars, trim, collapse inner whitespace, case-fold with `I/İ/ı/i` as one letter; no other diacritic folding). Use it for row statuses and for every configured status token.
- Tests: `"TƏSDİQLƏNİB"`, `"Təsdiqlənib"`, `" təsdiqlənib "`, `"TƏSDIQLƏNIB"` all match a configured `"təsdiqlənib"`; `"Tesdiqlenib"` does NOT.

F2. Explicit excluded statuses + unknown status gate (A-007).
- `RatingSettings` gains `excludedStatuses` (`Set<String>`, normalized via `buildStatusKey`, default EMPTY). `approvedStatuses ∩ excludedStatuses` must be empty (constructor rejects overlap).
- Row status in `approvedStatuses` -> approved. In `excludedStatuses` -> `excludedByStatus` (info, as today). In neither (including blank status when the status column exists) -> new code `unknownStatus`, severity BLOCKING, one issue per distinct status key with params `status`, `count`, and the first row's location. It is cleared only by changing settings (the UI in S23 offers "add to approved list" / "add to excluded list", which saves a new parser profile version) — never by a checkbox.
- Tests: unknown status blocks `canExport`; blank status blocks; adding it to `excludedStatuses` clears it and counts the row as excluded_status; row accounting still holds.

F3. Manual mapping needs a reason and leaves a trace (D-021).
- A resolution that maps an unresolved row to an employee is valid only if `confirmed == true`, `mappedEmployeeId != null` AND `reason.trim().isNotEmpty`. Otherwise the row stays `unresolvedEmployee` (blocking).
- A valid manual mapping keeps the issue in `RankingResult.issues` with `isResolved = true` (and the mapped employee ID + reason available to the caller) so the decision is auditable.
- Tests: empty and whitespace reasons keep the run blocked; a valid mapping is present as resolved in the result.

F4. Ambiguous match is resolvable like an unresolved name (blueprint: "ambiguous nameKey is treated as unresolved").
- Row-level `ambiguousEmployeeMatch` stays BLOCKING but can be cleared by the same resolutions as `unresolvedEmployee` (map to one of the candidate employees with a reason, or exclude the row with a reason). Params list the candidate employee IDs.
- Roster-level ambiguity detection (`_buildRosterIndex`) must also detect a name key colliding with another employee's alias key, and an alias key shared by two employees.
- Tests for each.

F5. Selected date with no rows (blueprint: other-date rows "raise an issue", never dropped silently).
- If at least one data row exists and zero rows match `selectedDate`, raise new code `noRowsForSelectedDate`, BLOCKING (params: selected date, count of rows on other dates).
- If rows exist for the selected date but zero rows are approved after status filtering, raise new code `noApprovedRows`, NEEDS CONFIRMATION (reason required).
- Tests for both; the existing all-rows-on-date paths are unchanged.

F6. Unique row indices.
- `validateDay` (or `DayInput` construction) rejects duplicate `rowIndex` values within the same sheet with a BLOCKING `invalidRowStructure` issue (params: sheet, rowIndex). Issue IDs must stay unique.
- Test with two rows sharing a `rowIndex`.

F7. Negative employee totals (A-010).
- If an employee's final total after all confirmations is below zero, raise new code `negativeEmployeeTotal`, BLOCKING (params: employeeId). The user must exclude rows (with reasons) to proceed. This keeps the rule "zero-sale active employees are at the bottom sharing the last rank" always true.
- Test: one confirmed negative row larger than the employee's positive rows blocks; excluding it clears.

F8. File total scope (open business question, A-009).
- `RatingSettings` gains `fileTotalScope` enum: `approvedPlusUserExcluded` (current behavior, DEFAULT) and `allDetailRows` (sum of every data row for the selected date regardless of status, plus other-date rows if the profile says so — keep it to: all data rows that are not blank/total rows). Reconciler compares the file's total row against the chosen scope.
- Tests for both scopes; default unchanged so existing known-answer tests stay valid.

ORACLE AND GATE
- Update `tool/reference_check.py` with F1–F8 (from this text). Add deterministic dataset generators that exercise each new code (uppercase Azerbaijani statuses, unknown/blank statuses, empty-reason mappings, ambiguous names, wrong selected date, duplicate row indices, negative totals, both total scopes).
- Re-run the M1 gate: >=95% line coverage overall, 100% branch coverage on money parsing, validation status/resolution paths, reconciliation and ranking; 1,000-dataset differential check with zero mismatches. Paste exact numbers.
- Known-answer test (`8,870.50`, ranks `1, 2, 2, 4`, zero-sale order `Ç, L, O, R, Ş, T, Ü`) must still pass unchanged — the mock profile uses `approvedStatuses = {approved}`, `excludedStatuses = {cancelled}`.

FILES TO CREATE OR CHANGE
- `packages/rating_core/lib/src/names/name_normalizer.dart` (or a new `status_key.dart`) + export from `lib/rating_core.dart`
- `packages/rating_core/lib/src/domain/rating_settings.dart`, `validation_issue.dart`
- `packages/rating_core/lib/src/validation/day_validator.dart`
- `packages/rating_core/lib/src/reconcile/reconciler.dart`, `packages/rating_core/lib/src/ranking/ranking_builder.dart` (only as needed for F7/F8)
- `packages/rating_core/test/...` (new and updated tests)
- `tool/reference_check.py`, `tool/run_differential_check.dart` (generators)

DOCUMENTATION
- `DECISIONS.md`: do NOT add new `D-` numbers (D-030…D-051 are reserved by later prompts). Instead update the amendment entries A-007, A-009, A-010 from `Assumed/Planned` to `Implemented in S14A` with a one-line implementation note each, and add an "Implementation note (S14A)" bullet under D-021 (mapping reason + resolved trace, ambiguous resolvable) and D-023 (file total scope).
- `PROGRESS.md`: tick S14A only after all acceptance checks pass; set `"Current step: S14B"`.

DO NOT
Touch `lib/` app code except where a compile error in existing app tests forces a minimal call-site update (list it). Touch `documents/`. Add dependencies. Start S14B.

ACCEPTANCE
- Red-then-green evidence for F1–F8 in the report.
- `packages/rating_core`: `dart analyze --fatal-infos` zero issues, `dart test` all pass, coverage numbers meet the gate.
- `dart run tool/run_differential_check.dart` (1,000 datasets) zero mismatches.
- Repo root: `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- Write the full report (AGENTS.md format) to `handoff/S14A_report.md` BEFORE committing, and include it in the commit.
- `git status` clean after commit `"S14A: Core correctness fixes from audit"` on `main`.

Now write your 5-line plan, do the step, write the report, commit, and reply with a brief confirmation in chat. Then STOP.
