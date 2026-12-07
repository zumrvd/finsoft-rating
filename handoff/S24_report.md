# S24 Report — Control summary and corrected version (v2)

**Plan (stated before work):**
1. `ImportDay`: v2 confirmation (`confirmCorrection`, fixed reason code, supersedes the last final run), flag carried through re-checks.
2. Controller and result: the v2 pop-up opens by itself on the result (no → back to the drop zone), `v2 — Düzəliş` pill, review and Bitir locked until yes.
3. Bitir always opens one dialog with the control summary (plus dialog B's lines when red rows were allowed).
4. ARB keys, tests first, mutation checks.
5. Docs, this report, commit to `main`.

**Re-scope (owner answers, A-030):** v2 is confirmed with a pop-up only (no typed reason). The control summary sits inside the Bitir dialog. The old prompt's ranking table and `>= 14pt` table are not built: the guide's review already shows the final file (A-017). The export button is S25.

**Branch note:** committed straight to `main` (A-021, A-029). Author `zumrvd`.

## 1) Done

- **Corrected version (v2) gate:**
  - A day that already has a final run saves nothing until the user decides.
  - The result shows a pop-up at once: "Bu tarix üçün yekun reytinq var". It explains that version 1 stays locked and asks whether to create v2. `İmtina et` is focused.
  - `İmtina et`, Esc or a click outside drops the file and goes back to the drop zone.
  - `Düzəliş edilmiş versiya yarat (v2)` saves a v2 draft that points to the final run it corrects (stored reason `user_confirmed`, audit-logged by the run repository). A toast confirms it and the result card shows a blue `v2 — Düzəliş` pill.
  - The yes is kept through later decisions on the same file (confirming issues, adding statuses).
  - Until the yes, `Sürətli yoxlama` and `Bitir` are locked. A version above 1 with no final run to point to fails closed.
- **Control summary in the Bitir dialog:**
  - Date and version; rows read, approved, excluded by status (one line per status), other date, blank, excluded by you, rejected.
  - Checks with a green tick or a red cross: row accounting, money accounting (`approved = ranking + excluded`), the file's own total row (matched / mismatched / none), the double calculation, the ranking rules.
  - With allowed red rows: the edited final-file total, under dialog B's list.
  - The first 12 characters of the source file's SHA-256.
  - `Geri qayıt` (focused) keeps the review open. `Təsdiqlə` (or danger `Davam et` with allowed red rows) finishes the review.
- **Dialog widget:** it can now hold a scrolling content area, and long button labels wrap to a second line instead of overflowing.

## 2) Files created or changed

**New files:**

- `lib/features/rating/widgets/control_summary.dart` — Shows the control figures in the Bitir dialog. It only displays what the core's reconciliation already computed, with a tick or a cross per check, so the screen cannot disagree with the engine.
- `lib/features/rating/widgets/correction_gate.dart` — Wraps the result card. When the day already has a final run, it asks the v2 question once, right after the result appears; a no returns to the drop zone, a yes saves the v2 draft.

**Changed:** `lib/application/use_cases/import_day.dart` (`correctionConfirmed`, `needsCorrection`, `confirmCorrection`, two new failure codes), `lib/app/failure_l10n.dart`, `lib/features/rating/rating_controller.dart` (`confirmCorrection`, Bitir guard), `rating_page.dart`, `widgets/result_view.dart` (v2 pill, locked review button), `widgets/review_dialogs.dart` (`askCorrection`, `askFinish` replaces `askFinishWithAllowed`), `widgets/review_comparison_view.dart`, `lib/widgets/app_dialog.dart`, `lib/l10n/app_az.arb` (+ generated), `test/application/import_day_test.dart`, `test/features/rating/review_widget_test.dart`, `DECISIONS.md` (A-030, D-043), `NOTES.md`, `PROGRESS.md`, `handoff/RESUME.md`.

## 3) Commands run and results

| Command | Result |
|---|---|
| `flutter test` | 425 passed |
| `flutter analyze` | No issues |
| `dart format lib test tool` | 0 changed |
| core `dart analyze --fatal-infos` / `dart test` | No issues / 204 passed (core unchanged) |
| `dart run tool/guard_no_network.dart` | passed |
| `dart run tool/guard_data_files.dart` | passed |

**Red first:** the three new `ImportDay` tests failed to compile before the code existed (`confirmCorrection`, `needsCorrection`, `noCorrectionNeeded` missing). The widget tests were written after the views, so they were checked with mutations:

| Mutation | Caught by |
|---|---|
| Re-check drops the v2 yes | `the v2 confirmation survives later decisions on the same day` |
| v2 draft saved without the yes | v2 widget test (`nothing saved before the yes`) and `no v1 draft is written over it` |
| Gate switched off (`needsCorrection` always false) | 4 tests (use case and widget) |

All mutations reverted (byte-for-byte check).

**Not covered by tests:** the red-cross lines of the summary. A ready day always passes every check, so the failed branches cannot be reached through the app.

## 4) Decisions made

- A-030 (owner): v2 with a pop-up only; summary inside the Bitir dialog.
- D-043: S24 scope, gate behaviour, summary content, dialog changes.
- 5 unspecified look points in `NOTES.md` → "S24".

## 5) Open questions

1. S25: write the draft file as soon as the result shows (A-024), or only on approval?
2. Should review choices survive an app restart before export?
3. Still open: Settings place (S31), 11–13 px text, the letter ə on the owner's PC.

## 6) Next step

S25 Confirm, safe export, startup recovery.
