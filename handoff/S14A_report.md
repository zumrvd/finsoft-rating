# S14A Report — Core correctness fixes from the S02–S14 audit (M1 re-gate)

## 1) Done

All eight audit findings (F1–F8) are fixed in `packages/rating_core`. Each one was test-first: I wrote the test, watched it fail on the old code, then fixed the code. Each rule is also written into the Python oracle from the prompt text, and the M1 gate passes again.

- **F1 status keys (A-007):** new public `buildStatusKey(raw)`. It uses the same folding as `buildNameKey`. It is applied to row statuses and to every configured status token. `TƏSDİQLƏNİB`, `Təsdiqlənib`, ` təsdiqlənib `, `TƏSDIQLƏNIB` (plus zero-width/NBSP and `I+U+0307` variants) all match `təsdiqlənib`. `Tesdiqlenib` does not.
  - Note: on the Dart VM, `toLowerCase()` already maps `İ`→`i`, so the uppercase case alone did not fail. The real gaps were invisible characters and inner whitespace. These were red, and all four spellings are now locked in by tests.
- **F2 excluded statuses + unknown gate (A-007):** `RatingSettings.excludedStatuses` (normalized, default empty). The constructor rejects empty tokens and any overlap with `approvedStatuses`.
  - A status in neither list, including a blank status when the status column exists, raises blocking `unknownStatus:<key>`. There is one issue per distinct key, sorted, with params `status`, `count`, `sheet`, `row`, and the first row's location and row index. These rows count as `rejected`, so row accounting still balances.
  - No resolution can clear it; only a settings change can. A missing status column keeps its existing confirmation path.
- **F3 mapping reason + trace (D-021):** a mapping is valid only if `confirmed`, `mappedEmployeeId` is present in the roster, and the reason is non-blank after trimming. Otherwise the row stays `unresolvedEmployee` (blocking).
  - A valid mapping stays in `RankingResult.issues` under the same ID with `isResolved = true` and params `resolution=mapped` and `mappedEmployeeId`. The reason stays in the caller's `IssueResolution` under that ID.
- **F4 ambiguous names:** row-level `ambiguousEmployeeMatch` stays blocking. It now lists `candidateEmployeeIds`.
  - It can be cleared by exclusion with a reason (→ `userExcludedRow`) or by a reasoned mapping to one of the candidates. A mapping to a non-candidate stays blocking.
  - Roster-level detection now also catches a name key colliding with another employee's alias key, and an alias key shared by two employees. Two active employees with the same name are still caught as before.
- **F5 selected date:** blocking `noRowsForSelectedDate:global` (params `selectedDate`, `otherDateCount`) when data rows exist but none is on the date. `noApprovedRows:global` (needs confirmation with a reason; params `selectedDate`, `dateRowCount`) when rows exist for the date but none is approved.
- **F6 unique row indices:** a repeated `rowIndex` raises blocking `invalidRowStructure:duplicateRowIndex:<n>` (params `reason`, `sheet`, `rowIndex`). Validation then stops and every row is counted as rejected, so no row-scoped issue ID can collide.
- **F7 negative totals (A-010):** blocking `negativeEmployeeTotal:<employeeId>` (params `employeeId`) when a final total is below zero after all confirmations and exclusions. Exactly zero is allowed.
- **F8 file total scope (A-009):** `FileTotalScope { approvedPlusUserExcluded (default), allDetailRows }`.
  - `allDetailRows` is the sum of every `RowKind.data` amount, whatever the status or date. Blank and total rows never count.
  - If any data row has no amount, that sum is unknown and the check fails closed.
  - The reconciler issue now carries `scope` and `expectedTotal`.
- **Oracle and generator:** `tool/reference_check.py` implements F1–F8 from this prompt's text. `tool/run_differential_check.dart` now cycles 24 scenario buckets instead of 16. Buckets 16–23 cover uppercase Azerbaijani statuses, unknown/blank statuses, empty-reason mappings, ambiguous matches, wrong selected date / no approved rows, duplicate row indices, negative totals, and the `allDetailRows` scope (match, approved-only, off-by-one). JSON now carries `excludedStatuses` and `fileTotalScope`.
  - **Mutation check:** I disabled each F-rule in the oracle one at a time. Every one of the 8 mutations was caught by the 1,000-dataset run, so the check is sensitive to each new rule (output in §3).
- The known-answer test passes unchanged (`8,870.50`, ranks `1, 2, 2, 4`, zero-sale order `Ç, L, O, R, Ş, T, Ü`) with the mock profile `approvedStatuses = {approved}`, `excludedStatuses = {cancelled}`.

### Red-then-green evidence

Every F-test was first run against the old code. Where a new API was needed, I first added only the empty API surface (an enum value, or a stored but unused field) so the test compiled and failed on behaviour, not on a compile error. All F-tests then went green, and the full suite stayed green after each fix (148 → 156 → 161 → 170 → 173 → 175 → 178 → 182).

```text
--- F1 red ---
F1 red (stub buildStatusKey = trim().toLowerCase(), validateDay unchanged):
00:00 +0 -1: buildStatusKey folds Azerbaijani uppercase and I/İ/ı/i like buildNameKey [E]
  Expected: 'təsdiqlənib'
    Actual: '\u200Btəsdiqlənib'
00:00 +0 -2: buildStatusKey collapses inner whitespace and never folds other diacritics [E]
  Expected: 'ləğv edilib'
    Actual: 'ləğv   edilib'
00:00 +0 -3: RatingSettings + validateDay use buildStatusKey configured tokens are normalized via buildStatusKey [E]
  Expected: Set:['təsdiqlənib', 'ləğv edilib']
    Actual: Set:['təsdiqlənib', 'ləğv   edilib']
00:00 +0 -4: RatingSettings + validateDay use buildStatusKey uppercase Azerbaijani statuses match a configured token [E]
  Expected: <5>
    Actual: <4>
00:00 +1 -4: Some tests failed.
(Before the stub: compile error "Method not found: 'buildStatusKey'".)
--- F2 red ---
00:00 +0 -1: RatingSettings.excludedStatuses defaults to empty and normalizes tokens via buildStatusKey [E]
  Expected: Set:['ləğv edilib', 'cancelled']
    Actual: Set:[' LƏĞV   EDİLİB ', 'Cancelled']
00:00 +0 -2: RatingSettings.excludedStatuses rejects empty tokens and overlap with approvedStatuses [E]
  Expected: throws <Instance of 'ArgumentError'>
    Actual: <Closure: () => RatingSettings>
00:00 +0 -3: unknownStatus gate a status in neither list is BLOCKING and blocks canExport [E]
  Expected: an object with length of <1>
    Actual: []
00:00 +0 -4: unknownStatus gate a confirmation resolution cannot clear an unknown status [E]
  Expected: false
    Actual: <true>
00:00 +0 -5: unknownStatus gate blank status (status column present) is an unknown status [E]
00:00 +0 -6: unknownStatus gate distinct unknown keys get one issue each, sorted by key [E]
  Expected: ['unknownStatus:aaa|1|3', 'unknownStatus:zzz|2|2']
    Actual: []
00:00 +0 -7: unknownStatus gate adding the status to excludedStatuses clears it and counts the row as excluded_status [E]
  Expected: contains 'unknownStatus:'
    Actual: MappedListIterable<ValidationIssue, String>:[
00:00 +1 -7: Some tests failed.
--- F3 red ---
00:00 +0 -1: mapping with empty/whitespace reason "[]" keeps the row unresolved and blocking [E]
  Bad state: No element
  dart:collection                               ListBase.singleWhere
  test/audit/f3_mapping_reason_test.dart 56:35  main.<fn>
00:00 +0 -2: mapping with empty/whitespace reason "[32, 32, 32]" keeps the row unresolved and blocking [E]
  Bad state: No element
  dart:collection                               ListBase.singleWhere
  test/audit/f3_mapping_reason_test.dart 56:35  main.<fn>
00:00 +0 -3: mapping with empty/whitespace reason "[9, 10]" keeps the row unresolved and blocking [E]
  Bad state: No element
  dart:collection                               ListBase.singleWhere
  test/audit/f3_mapping_reason_test.dart 56:35  main.<fn>
00:00 +0 -4: a valid mapping stays in the result as a resolved, auditable issue [E]
  Bad state: No element
  dart:collection                               ListBase.singleWhere
  test/audit/f3_mapping_reason_test.dart 73:33  main.<fn>
--- F4 red ---
00:00 +0 -1: row-level ambiguousEmployeeMatch stays BLOCKING without a resolution and lists candidate IDs [E]
  Expected: 'e1,e2'
    Actual: <null>
00:00 +0 -2: row-level ambiguousEmployeeMatch mapping to a candidate with a reason clears it and leaves a trace [E]
  Expected: true
    Actual: <false>
00:00 +2 -3: row-level ambiguousEmployeeMatch excluding the row with a reason clears it as a user exclusion [E]
  Expected: true
    Actual: <false>
00:00 +2 -4: row-level ambiguousEmployeeMatch inactive name collision is resolvable by mapping to a candidate [E]
  Expected: contains pair 'candidateEmployeeIds' => 'e5,e6'
    Actual: {'scope': 'nameKey', 'key': 'fərid əliyev', 'matchCount': '2'}
00:00 +2 -5: roster-level ambiguity detects a name key colliding with another employee alias key [E]
  Bad state: No element
  dart:collection                                 ListBase.singleWhere
00:00 +2 -6: roster-level ambiguity detects an alias key shared by two employees [E]
  Expected: 'e3,e4'
    Actual: <null>
00:00 +3 -6: Some tests failed.
--- F5 red ---
00:00 +0 -1: zero rows on the selected date is BLOCKING noRowsForSelectedDate [E]
  Bad state: No element
  dart:collection                              ListBase.singleWhere
00:00 +0 -2: rows on the date but none approved needs a confirmation with reason [E]
  Bad state: No element
  dart:collection                              ListBase.singleWhere
00:00 +1 -2: Some tests failed.
--- F6 red ---
00:00 +0 -1: two rows sharing a rowIndex block with invalidRowStructure [E]
  Expected: an object with length of <1>
    Actual: []
     Which: has length of <0>
00:00 +0 -2: a rowIndex repeated on another sheet is also rejected [E]
  Bad state: No element
  dart:collection                                 ListBase.singleWhere
  test/audit/f6_unique_row_index_test.dart 73:34  main.<fn>
00:00 +0 -2: Some tests failed.
--- F7 red ---
00:00 +0 -1: a confirmed negative row larger than the positives blocks [E]
  Bad state: No element
  dart:collection                               ListBase.singleWhere
  test/audit/f7_negative_total_test.dart 48:33  main.<fn>
00:00 +2 -1: Some tests failed.
--- F8 red ---
00:00 +1 -1: allDetailRows compares against every data row amount [E]
  Expected: true
    Actual: <false>
00:00 +1 -2: allDetailRows fails closed when a data row has no amount [E]
  Expected: false
    Actual: <true>
00:00 +2 -2: Some tests failed.
--- Oracle red (new generator vs. unchanged reference_check.py) ---
Differential check FAILED: [ds_0020] grandTotalMinor mismatch: expected 990550, got 0.
```

## 2) Files created or changed

### New files (plain explanations)
- `packages/rating_core/lib/src/names/status_key.dart` — Defines `buildStatusKey`, the single way status words are compared. It reuses the name-key folding, so case, `I/İ/ı/i`, invisible characters and extra spaces never cause a mismatch. Other Azerbaijani letters (`Ə/E`, `Ş/S`…) stay distinct.
- `packages/rating_core/test/audit/f1_status_key_test.dart` — Proves that uppercase, mixed-case, padded and invisible-character spellings of a status all match the configured word, and that a different spelling (`Tesdiqlenib`) does not. It checks this both for the function itself and for full validation.
- `packages/rating_core/test/audit/f2_unknown_status_test.dart` — Proves that any status in neither list (including blank) blocks export with one issue per distinct word, and that a confirmation cannot clear it. It also proves that adding the word to the excluded list counts the row as excluded and keeps the row totals balanced.
- `packages/rating_core/test/audit/f3_mapping_reason_test.dart` — Proves that a manual employee mapping with an empty or whitespace reason keeps the run blocked. It also proves that a valid mapping stays visible as a resolved issue carrying the chosen employee ID.
- `packages/rating_core/test/audit/f4_ambiguous_match_test.dart` — Proves that an ambiguous row lists its candidate employees and can be cleared only by a reasoned mapping to a candidate or a reasoned exclusion. It also proves that roster-level checks catch name/alias and alias/alias collisions, and that an employee's own matching alias is not flagged.
- `packages/rating_core/test/audit/f5_selected_date_test.dart` — Proves that a selected date with no rows blocks, and that a date with rows but no approved rows needs a reasoned confirmation. The normal path raises neither issue.
- `packages/rating_core/test/audit/f6_unique_row_index_test.dart` — Proves that two rows sharing a row number block the run and that every issue ID stays unique. This also holds when the repeated number is on another sheet.
- `packages/rating_core/test/audit/f7_negative_total_test.dart` — Proves that an employee whose net total goes below zero blocks export, and that excluding the negative row with a reason clears it. A net total of exactly zero is still allowed.
- `packages/rating_core/test/audit/f8_file_total_scope_test.dart` — Proves the default total-row rule is unchanged. It also proves the "all detail rows" option compares the file total against every data row, and fails closed if a data row has no amount.

### Changed files
- `packages/rating_core/lib/rating_core.dart` — exports `status_key.dart`.
- `packages/rating_core/lib/src/domain/rating_settings.dart` — `buildStatusKey` normalization, `excludedStatuses` (+ overlap check), `FileTotalScope` enum and `fileTotalScope` setting.
- `packages/rating_core/lib/src/domain/validation_issue.dart` — new codes `unknownStatus`, `noRowsForSelectedDate`, `negativeEmployeeTotal` (blocking) and `noApprovedRows` (needs confirmation).
- `packages/rating_core/lib/src/validation/day_validator.dart` — F1–F7 logic: duplicate-row-index gate, status classification, selected-date checks, shared ambiguous/unresolved resolution handling with resolved traces, roster ambiguity union, negative totals, and the `allDetailRowsSum`.
- `packages/rating_core/lib/src/validation/validated_day.dart` — `allDetailRowsSum` (nullable, so it fails closed).
- `packages/rating_core/lib/src/reconcile/reconciler.dart` — file total compared against the configured scope.
- `packages/rating_core/test/fixtures/mock_blueprint_dataset.dart` — `mockBlueprintExcludedStatuses = {'cancelled'}` (the mock profile).
- `tool/reference_check.py`, `tool/run_differential_check.dart` — oracle rules and generators (see §1).
- `DECISIONS.md`, `PROGRESS.md`, `handoff/S14A_report.md`.
- No `lib/` app code and no `documents/` file was touched.

### Existing tests changed because this prompt changes the rule (no test deleted, skipped or loosened)
1. `test/known_answer_test.dart` (7 `RatingSettings` call sites) — settings now pass `excludedStatuses: mockBlueprintExcludedStatuses`, as the prompt prescribes (F2). All assertions are unchanged.
2. `test/ranking/ranking_builder_test.dart` "sums positive and negative approved rows…" — settings now declare `excludedStatuses: {'cancelled'}` for its `Cancelled` row (F2). Assertions unchanged.
3. `test/properties/ranking_properties_test.dart` `_settingsWithConfirmations` — both settings objects now declare `excludedStatuses: {'cancelled', 'pending'}` for the generator's statuses (F2).
4. `test/properties/ranking_properties_test.dart` "zero-amount invariance…" — inputs where every row is on another date now get an explicit check that the run is blocked (`canExport == false`, F5) before returning. This replaces the old assumption that such a day exports an all-zero ranking, which was audit finding #5. All other inputs are checked exactly as before.
5. `test/validation/day_validator_test.dart` "excludes non-approved statuses…" — settings declare `excludedStatuses: {'pending', 'cancelled'}`. The blank-status row now expects a blocking `unknownStatus:` (rejected) instead of an info exclusion (F2).
6. `test/validation/day_validator_test.dart` "unresolvedEmployee supports mappedEmployeeId…" — the valid mapping on row 2 now appears as a resolved trace issue, and an `isResolved` check was added (F3).
7. `test/validation/day_validator_test.dart` "detects row-level ambiguity…" — the expected issue list now starts with `ambiguousEmployeeMatch:roster:nigar həsənova`, because that roster has exactly the name/alias collision F4 adds (F4).

## 3) Commands run and their results

**Environment:** the container had no Dart or Flutter, so I installed Flutter **3.44.8** (Dart **3.12.2**, matching D-003) under `/opt/flutter-sdk`. Everything below ran on Linux, not Windows; Windows CI remains the authority.

**Pre-flight baseline (before any change):**
- `git status`: clean. Branch `claude/ecstatic-ritchie-tnjnv4` (the session's assigned branch, not `main`). HEAD `4de5cd8`. `PROGRESS.md` showed `Current step: S14A`.
- `dart analyze --fatal-infos`: No issues found!
- `dart format --set-exit-if-changed`: 39 files, 0 changed.
- `dart test`: +143, all passed.
- Coverage: lines 1142/1142 (100%), branches 435/435 (100%).
- Differential check: 1000/1000 matched (exportable=377, blocked=623). Self-test passed.
- `flutter analyze`: No issues found!
- `flutter test`: +34, all passed.
- Both guards passed.

**Final, in `packages/rating_core`:**
- `dart pub get --enforce-lockfile`: OK.
- `dart format --output=none --set-exit-if-changed .`: Formatted 48 files (0 changed).
- `dart analyze --fatal-infos`: No issues found!
- `dart test --coverage=coverage --branch-coverage` + `dart run coverage:format_coverage --lcov --in=coverage --out=coverage/lcov.info --report-on=lib --check-ignore`: **+182: All tests passed!** (`coverage/` deleted afterwards).

| Module | Lines | Branches |
|---|---|---|
| domain | 262/262 (100%) | 106/106 (100%) |
| money | 162/162 (100%) | 102/102 (100%) |
| names | 90/90 (100%) | 37/37 (100%) |
| ranking | 64/64 (100%) | 19/19 (100%) |
| reconcile | 146/146 (100%) | 57/57 (100%) |
| validation | 522/522 (100%) | 148/148 (100%) |
| **OVERALL** | **1246/1246 (100%)** | **469/469 (100%)** |

**Final, at the repo root:**
- `dart run tool/run_differential_check.dart`: **1000/1000 datasets matched (exportable=291, blockedOrUnconfirmed=709)**, zero mismatches.
- `dart run tool/run_differential_check.dart --self-test`: passed (1-minor-unit and 1-rank perturbations were detected).
- **Coverage of the new rules in the 1,000 datasets** (number of datasets with each blocking code): `unknownStatus` 38, `noRowsForSelectedDate` 27, `invalidRowStructure` 53, `negativeEmployeeTotal` 47, `ambiguousEmployeeMatch` 53, `unresolvedEmployee` 32, `totalRowMismatch` 64.
  - Resolved mapping traces: 15. Resolved ambiguous traces: 4. `noApprovedRows` confirmed: 13.
  - `allDetailRows` scope: 18 matched, 23 mismatched. Exportable runs with uppercase Azerbaijani statuses: 10.
- **Oracle mutation check** (each rule disabled in the oracle on its own; the original oracle was restored after):
  - F1 → `[ds_0041] grandTotalMinor mismatch`
  - F2 → `[ds_0066] grandTotalMinor mismatch`
  - F3 → `[ds_0043] canExport mismatch`
  - F4 → `[ds_0068] blockingIssueCodes mismatch`
  - F5 → `[ds_0021] canExport mismatch`
  - F6 → `[ds_0022] canExport mismatch`
  - F7 → `[ds_0023] grandTotalMinor mismatch`
  - F8 → `[ds_0072] blockingIssueCodes mismatch`
- `flutter analyze`: No issues found!
- `flutter test`: +34, all passed.
- `dart run tool/guard_no_network.dart`: passed (36 Dart files, 2 pubspecs).
- `dart run tool/guard_data_files.dart`: passed (170 paths, 20 self-checks).
- `dart format tool` had also reformatted the two guard scripts, which are out of scope for this step. I reverted them with `git checkout`, so only my edits to `run_differential_check.dart` remain.

## 4) Decisions made

No new `D-` numbers. A-007, A-009 and A-010 were updated to "Implemented in S14A", and implementation notes were added under D-021 and D-023.

- **Resolved mapping trace severity:** a valid mapping keeps its issue ID with `severity = needsConfirmation` and `isResolved = true`, following the existing `userExcludedRow` pattern. It is not a "resolved blocking" issue.
  - Why: `IssueSeverity.blocking` is documented as "hard stop, no override", and `canExport` / `hasBlockingIssues` ignore `isResolved` for blocking issues. Keeping that invariant is the fail-closed choice, and it leaves the known-answer test unchanged.
- **Mapping reason is not in the issue params.** It stays in the caller's `IssueResolution` (same ID). Params hold codes, IDs, counts and amounts only, never free text.
- **Unknown status scope:** checked on rows for the run date. Rows on other dates are already excluded by date and reported. The `unknownStatus` rows count as `rejected`.
- **Blank `unknownStatus` ID** is `unknownStatus:` (empty key). It cannot be cleared by adding it to a list, because empty tokens are rejected, so a blank status always blocks. This is the safest reading of "including blank".
- **Duplicate row index:** checked across all sheets, which is stricter than "same sheet". Issue IDs only contain the row index, so this is what keeps them unique. Validation stops and all rows are counted as rejected.
- **`noRowsForSelectedDate`** fires when any data row exists (even one with an unparseable date) and none matches the effective date.
- **Roster ambiguity:** a key is ambiguous if it reaches more than one distinct employee (active names plus alias targets, active or not), or if two active employees share the name. This is a superset of the old rule. An inactive employee's name colliding with someone's alias is not flagged, because the active match wins at row level.
- **`allDetailRows` with a missing amount:** the sum is treated as unknown, so the total check fails (blocking).

## 5) Open questions

1. **A-009 is still open:** which rows does the real FinSoft total row sum? The default stays `approvedPlusUserExcluded` until an anonymized real export settles it.
2. **Roster-level name/alias collisions block every run** until the roster is fixed. This is intended, and S14B B5 should prevent such collisions at write time; please confirm that is the expected user flow.
3. **Branch:** this session commits to `claude/ecstatic-ritchie-tnjnv4` (the assigned development branch), not `main` as the prompt says. Merge when ready.
4. **Platform:** everything was verified on Linux with Flutter 3.44.8. Please confirm on the `windows-latest` CI run.

## 6) Next step

S14B — DB hardening (trigger bypass, run_issues immutability, trigger content check, audit tail anchor, roster collisions), SQLCipher removal (A-002), CI gate.
