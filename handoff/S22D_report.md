# S22D Report — Bugün stages on the real engine

**Plan (stated before work):**
1. Use case: split `ImportDay` into `read` → preview, `selectDate` → preview, and `check(preview, onStep)` with a staged-copy re-hash. Nothing is saved before confirm.
2. Controller and state: add `RatingPreview` and `RatingLoading`, pace the steps at 750 ms, add rename and the review toggle.
3. Views: drop zone, preview, loading and result card per DESIGN.md Steps 8–9. Add an interim review screen and the new step-strip mapping.
4. Sidebar keyboard focus (proposed in S22C).
5. Tests red first, then mutation checks, docs, this report, commit to `main`.

**Branch note:** committed straight to `main` (A-021). Author `zumrvd`.

## 1) Done

- **The four Bugün stages now run on the real engine:**
  - **Drop:** dashed, striped zone with "Son iş" under it.
  - **Preview:** "Bu düzgün fayldır?" with pills for file name, date, row count, found columns and hidden columns, a read-only grid of the data rows, and two buttons: "Yanlış fayl" and "Düzgün fayl — davam et".
  - **Loading:** three lines tied to real work, each shown at least 750 ms.
  - **Result:** a card with the renamable output name, the summary, the "Təsdiqlənməyib" pill, and "Sürətli yoxlama" with the blocking and warning counts.
- **Nothing is saved before confirm.** The preview reads and checks the file but writes nothing to the database. "Yanlış fayl" deletes the staged copy.
- **Fail closed between the stages.** Before the checks run, the staged copy is hashed again. If the hash differs from the previewed one, or the copy has gone, the run stops with an Azerbaijani message and the copy is deleted.
- **Step strip:**
  - preview: 1 done, 2 active;
  - loading and result: 1 and 2 done, 3 active.
- **Interim review page:** the review button opens a simple page with the old checked-day details, until S23 builds the real `Sürətli yoxlama`.
- **Sidebar keyboard:** Tab reaches every row. Enter or Space opens it. A 1 px outline shows focus.
- **Glyph fix:** Montserrat has no `✕` or `⚠`. Checked against the font's character map: all Azerbaijani letters, `₼`, `·` and `—` are present. The two count pills now use icons.

## 2) Files created or changed

**New files:**
- `lib/application/output_file_name.dart`: builds the default output name (`Reytinq_2026-12-02`) and cleans a name the user types. Only `A–Z a–z 0–9 _ - .` and space are kept, as A-025 says. An empty result keeps the old name, so a file can never get a blank name.
- `lib/features/rating/widgets/preview_view.dart`: the "Bu düzgün fayldır?" screen. It shows what the app found in the file (date, rows, columns) before anything is checked or saved. The user decides whether it is the right file.
- `lib/features/rating/widgets/loading_view.dart`: the three loading lines. Each line is waiting, active (spinner) or done (check). Which line is active comes from the real step the engine is on, not from a timer alone.
- `lib/features/rating/widgets/result_view.dart`: the result card. It shows the output name (renamable), the totals summary, the approval pill, and the review button with the counts. Buttons for later steps are shown but locked.
- `test/application/output_file_name_test.dart`: 3 tests for the default name and the cleaning rule (bad characters removed, outer spaces trimmed, empty keeps the old name).

**Changed:**
- **Use case and ports:**
  - `import_day.dart`: the split, the `ImportCheckStep` steps and the `stagedCopyChanged` code.
  - `file_store.dart` and `local_file_store.dart`: new `sha256OfFile` and `readFailed`.
  - `failure_l10n.dart`: the two new messages.
- **Rating feature:**
  - State and logic: `rating_state.dart`, `rating_controller.dart`, `rating_page.dart`.
  - Views: `drop_intake_view.dart` (rewritten), `rating_status_views.dart` (restyled; `CheckedView` became `ReviewView`).
- **Shell:** `app.dart` (review title, strip hidden), `step_strip.dart` (new mapping), `app_sidebar.dart` (keyboard).
- **Shared widgets and theme:**
  - `app_button.dart`: autofocus, long labels shorten with an ellipsis.
  - `read_only_grid.dart`: fixed-width columns, optional footer.
  - `tokens.dart`: new sizes, colours, text styles and the 750 ms duration.
- **Text:** `app_az.arb` and the generated files: about 30 new keys, 3 reworded, `ratingLastFinal` removed.
- **Tests:** `import_day_test`, `rating_intake_widget_test`, `app_shell_test`, `excel_file_gate_test`, `tokens_test`.
- **Docs:** `DECISIONS.md` (D-041), `NOTES.md` (13 S22D points), `PROGRESS.md`, this report.

**Tests removed:** none. Tests that used `run`, or expected `selectDate` to run the checks, were moved to the new `read` → preview → `check` flow with the same assertions.

## 3) Commands run and results

**Red runs (before the code existed):**
- `flutter test test/application/import_day_test.dart test/application/output_file_name_test.dart test/data/excel_file_gate_test.dart` gave compile errors:
  - `'ImportPreview' isn't a type`;
  - `The method 'read' isn't defined for the type 'ImportDay'`;
  - `The method 'sha256OfFile' isn't defined`;
  - `Error when reading 'lib/application/output_file_name.dart': No such file`.
- `flutter test test/features/rating/rating_intake_widget_test.dart` gave a compile error: `Error when reading 'lib/features/rating/widgets/loading_view.dart': No such file`.
- `flutter test test/app/app_shell_test.dart`: the sidebar keyboard test failed `[E]` because Enter on Tarixçə did not change the page.

**Mutation checks** (break on purpose, a test must fail, then restore; each file compared by SHA-256 after restore):

| Mutation | Result |
|---|---|
| Staged-copy hash check skipped | 1 test fails |
| No 750 ms pacing | 1 test fails |
| Preview strip shows chip 1 active | 1 test fails |
| Name filter keeps every character | 2 tests fail |
| Share button enabled | 1 test fails |
| Draft saved before step 3 is reported | 1 test fails |
| Sidebar loses `ActivateIntent` | 1 test fails |

**Green:**

| Command | Result |
|---|---|
| `flutter pub get --enforce-lockfile` | exit 0 |
| `flutter gen-l10n` and `dart run build_runner build` | exit 0, generated files current |
| `flutter analyze` | No issues found |
| `flutter test` | +384: All tests passed (372 before) |
| `dart format --output=none --set-exit-if-changed .` (root and core) | 0 changed |
| `dart run tool/guard_no_network.dart` | passed |
| `dart run tool/guard_data_files.dart` | passed |
| `packages/rating_core`: `dart analyze --fatal-infos` | No issues found |
| `packages/rating_core`: `dart test` | +204: All tests passed (core unchanged) |
| core coverage gate | passed (ranking 64/64 lines, 19/19 branches; reconcile 146/146, 57/57; validation 507/507, 140/140) |
| leftover `/tmp/finsoft_*` folders | 0 |

## 4) Decisions made

- **D-041** records:
  - the use-case split and the nothing-saved-before-confirm rule;
  - the staged-copy re-hash and the new failure codes;
  - the real loading steps and the 750 ms minimum;
  - the strip mapping;
  - the result-card scope until S25/S26;
  - the interim review page;
  - sidebar keyboard use.
- **NOTES.md** lists 13 small S22D points the guide does not specify, for example:
  - "Yekun faylın adı" instead of "Yekun fayl hazırdır", because no file exists yet;
  - the extra "Yeni fayl" button;
  - found columns shown in file order;
  - icons instead of the missing glyphs.

## 5) Open questions

1. **Result label.** The guide's result says "Yekun fayl hazırdır", but the file is only written in S25. Should S25 write the draft file as soon as the result shows (A-024 says it is a draft until `Bitir`), or only on approval? Until then the card says "Yekun faylın adı".
2. **Still open from S22C:**
   - where Settings opens (S31);
   - whether the guide's 11–13 px text is fine;
   - a check of the letter ə on your PC;
   - whether `zumrvd` is the right author name.

## 6) Next step

S23
