# S23 Report — `Sürətli yoxlama` review screen

**Plan (stated before work):**
1. Rules first: AGENTS.md + DECISIONS A-028 (no typed reasons, pop-up instead) and A-029 (git `main` as `zumrvd`).
2. Use case: issue decisions without reasons (`confirmIssue`, `excludeRow`, `addStatus`) and the review model for a ready day.
3. Pure review session (queue, approvals, red rows, allowances, edits, undo) plus an audit port.
4. Views: issue list, two-pane comparison, dialogs A/B, result card counts.
5. Tests, mutation checks, docs, this report, commit to `main`.

**Branch note:** committed straight to `main` (A-021, A-029). Author `zumrvd`.

## 1) Done

- **Rules updated (owner, in chat):**
  - A-028: no typed reason anywhere. Each decision asks `Əminsiniz?` in a pop-up; `Ləğv et` is focused, Esc or a click outside means no. The stored reason is the fixed code `user_confirmed`, so the core and audit rules stay the same.
  - A-029: commit to `main` as `zumrvd` / `zverdiyevaa9@gmail.com`. Both are in AGENTS.md.
- **Review, part 1 — issue list** (while the day is not ready):
  - Blocking issues first, then issues that need a confirmation. Each card shows the title, sheet/row/column, details and only the actions the core allows.
  - `Təsdiqlə` for confirmation issues; `Sətri çıxar` for row issues that may be excluded; add an unknown status to the approved or excluded list (new parser-profile version, same staged copy re-checked).
  - Other blocking issues say "fix the file". No override exists for them.
- **Review, part 2 — two-file comparison** (once nothing blocks):
  - Left: the file's rows as read (`Orijinal · yalnız oxunur`, hidden-column tag). Right: the computed ranking (`Yekun · redaktə olunur`). Both panes align the current pair on a guide line with a 250 ms scroll (instant when the system turns animations off).
  - Orange rows: `Satış yoxdur`, `Başqa tarix`. Red rows: a total different from the computed one (from an F2 edit until S25 re-reads Excel).
  - Keys: Enter approves (held Enter = one row), Ctrl+Enter approves the whole reason group, ↑/↓ move, F2 or double-click edits a total, Ctrl+Z undoes, Space re-aligns.
  - Enter on a red row opens dialog A. `İcazəni ləğv et` takes an allowance back. `Hamısını təsdiqlə` never touches red rows.
  - `Bitir` is locked while rows are open. With allowed red rows, dialog B lists them first. After Bitir the result card shows `Yoxlamaya bax` and the allowed pill; status stays `Təsdiqlənməyib` and share stays locked (S25).
- **Audit, fail closed:** every decision writes one hash-chained entry before the screen changes. If the write fails, nothing changes and a message says why.
- **Result card:** counts now come from the review (open red/orange rows); total follows edits; the "final rating already exists" warning moved here from the old interim page.
- **Accessibility:** approved-line text darkened to `#555C66` (guide colour read 3.5:1). The contrast test covers every review row pair.

## 2) Files created or changed

**New files:**

- `lib/application/review/review_session.dart` — The review's brain, in pure Dart with no Flutter. It builds the two lists from the checked day and keeps an immutable session: which rows are approved, allowed or edited, the queue order, undo, and the event each action produces for the audit log.
- `lib/application/ports/audit_recorder.dart` — A small interface: "write this decision to the audit log". The review uses it so the screen never talks to the database directly.
- `lib/data/audit/drift_audit_recorder.dart` — The real version of that interface. It appends to the existing hash-chained audit log and turns any database error into an `AuditFailure` instead of crashing.
- `lib/app/issue_l10n.dart` — Turns each core issue code and its parameters into Azerbaijani text: title, place in the file and detail lines. Every code is handled, so a new code fails to compile until it gets text.
- `lib/features/rating/widgets/review_view.dart` — The review page shell. It shows the comparison when the day is ready, otherwise a top bar with `Geri` and the issue list.
- `lib/features/rating/widgets/review_issues_view.dart` — The issue list: one card per open issue with its colour, place, details and allowed buttons. Each button asks `Əminsiniz?` first.
- `lib/features/rating/widgets/review_dialogs.dart` — The three pop-ups: the `Əminsiniz?` question, dialog A (allow a red row) and dialog B (finish with allowed red rows). In each the safe button holds the focus and Esc means no.
- `lib/features/rating/widgets/review_comparison_view.dart` — The two-pane comparison screen: top bar, toolbar, both lists with the guide line and arrow, totals footer, inline total editor and bottom bar. It handles the keyboard and calls the controller for every decision.
- `test/application/review_session_test.dart` — 16 tests on the guide's mock day: queue order, red rows from edits, group approve and undo, approve-all skipping red, finish, and the edit-text parser.
- `test/features/rating/review_widget_test.dart` — 13 widget tests on the real app with a mock source: pane alignment, dialog A focus and Esc, edit back to OK, queue order, held Enter, Ctrl+Enter and Ctrl+Z, Bitir and dialog B, revoke, issue list exclude / add status, and a failing audit write.

**Changed:** `AGENTS.md`, `DECISIONS.md` (A-028, A-029, D-042), `NOTES.md` (S23 list), `PROGRESS.md`, `handoff/RESUME.md`, `lib/app/app.dart`, `lib/app/failure_l10n.dart`, `lib/app/providers.dart`, `lib/application/ports/app_failure.dart`, `lib/application/use_cases/import_day.dart`, `lib/features/rating/rating_controller.dart`, `rating_page.dart`, `rating_state.dart`, `widgets/rating_status_views.dart` (interim page removed), `widgets/result_view.dart`, `lib/l10n/app_az.arb` (+ generated), `lib/theme/tokens.dart`, `lib/widgets/app_button.dart`, `test/application/import_day_test.dart`, `test/features/rating/rating_intake_widget_test.dart`, `test/theme/tokens_test.dart`.

## 3) Commands run and results

| Command | Result |
|---|---|
| `flutter test` | 418 passed |
| `flutter analyze` | No issues |
| `dart format lib test tool` / core `--set-exit-if-changed` | clean |
| core `dart analyze --fatal-infos` / `dart test` | No issues / 204 passed (core unchanged) |
| `dart run tool/guard_no_network.dart` | exit 0 |
| `dart run tool/guard_data_files.dart` | exit 0 |

**Red evidence and mutation checks (honest note):** `review_session.dart` was written before its tests; red was shown by moving the file aside (compile errors). The `ImportDay` and widget tests were written after the code, so each was checked by breaking the code on purpose:

| Mutation | Caught by |
|---|---|
| Ignore a failed audit write | `a failed audit write changes nothing and says why` |
| Let held Enter repeat | `holding Enter approves one row only` |
| `approveAll` includes red rows | `"Hamısını təsdiqlə" never touches a red row` |
| `isExcludable` ignores the code list | first survived → new test `only row issues of an excludable code offer "Sətri çıxar"` added, then caught |

All mutations were reverted (files compared byte-for-byte).

**Tests changed because of A-028 (not weakened):** the "needs a reason" use-case test became "confirm stores `user_confirmed`; a second confirm has nothing to confirm"; the missing-status widget test now drives the pop-up (cancel, then yes). The ready result's orange count is now the review's open rows.

## 4) Decisions made

- A-028, A-029 (owner) and D-042 (S23 scope) in `DECISIONS.md`.
- Review state is kept in memory only until S25 saves the draft file.
- 13 unspecified design points in `NOTES.md` → "S23".

## 5) Open questions

1. How is a corrected version (v2) confirmed now that reasons are gone (S24)?
2. Should approvals, allowances and edits survive an app restart before export, or is S25's draft file enough?
3. Still open from before: S25 draft file timing (A-024), Settings place (S31), 11–13 px text, the letter ə on the owner's PC.

## 6) Next step

S24 Preview and control summary (re-scope per DESIGN §9–10).
