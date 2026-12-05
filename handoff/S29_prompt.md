STEP S29 of 36: History list and run detail view (M6)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). Milestone M5 (Employees Page) passed all gates in S28. This first step of Milestone M6 builds the `HistoryPage` (`lib/features/history/`): listing all past runs (finalized and quarantined), filtering by date/status, inspecting any run's full immutable snapshot (`run_rows`, resolved `run_issues`, source/output SHA-256, `v2` correction reason & superseded link), and opening archived files. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (including the Owner amendments A-001…A-012, which override older entries), and the blueprint sections on database (`runs`, `run_rows`, `run_issues`, archive), interface (History page), and security. Use section names, not numbers.

GOAL
Read-only `HistoryPage` + `HistoryController` displaying chronological run history (`v1`, `v2`, `final`, `quarantined`) and a detailed inspection pane showing frozen ranked rows, confirmed issues with reasons, SHA-256 hashes, and safe file-open actions.

HARD RULES FOR THIS STEP
- **100% Azerbaijani via `app_az.arb`:** All list headers, status badges (`Yekun`, `Karantin`, `Düzəliş v2`), detail sections, SHA-256 labels, and empty states come from `app_az.arb`. Tests use `AppLocalizations` getters.
- **Strictly read-only history:** `HistoryPage` NEVER edits or deletes historical `runs` or `run_rows`.
- **No `url_launcher` anywhere (A-005):** `open_filex` / Explorer folder reveal open local archived `.xlsx` files via the injected `ShareActions`-style file-opener port.
- No new dependencies. Do not touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S28 ticked and `"Current step: S29"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `lib/features/history/history_controller.dart`
- `lib/features/history/history_page.dart`
- `lib/features/history/widgets/run_detail_panel.dart`
- `lib/l10n/app_az.arb`
- `test/features/history/history_page_widget_test.dart`

SPECIFICATION
1) Run list (`history_page.dart`):
   - Ordered by `run_date DESC`, `version_no DESC`.
   - Each card/row shows: `run_date`, `vN`, status badge (`Yekun` / `Karantin`), `grand_total` (`MoneyFormatter`), `rows_approved / rows_read`, and `finalized_at` (formatted local display).
   - Date/status filter controls.
2) Run detail panel (`run_detail_panel.dart`):
   - Header metadata: `source_sha256`, `output_sha256`, `parser_profile_id`, `correction_reason` (if `v2`), `archive_output_path` / `archive_source_path`, and `"Arxiv faylını aç"` / `"Qovluğu aç"` buttons (handling missing file gracefully with Azerbaijani error).
   - Ranked rows table (snapshot from `run_rows`, proving historical names remain exactly as exported).
   - Issues & confirmations accordion/list (`run_issues` with `resolution_reason` and `resolved_at`).
   - Placeholder action slots for `"Bütövlüyü yoxla"` and `"Düzəliş edilmiş versiya yarat (v2)"` (wired in S30).

TESTS (`history_page_widget_test.dart`)
- Empty history renders clean Azerbaijani empty-state message.
- Populated history (`v1` and `v2` finalized runs + 1 quarantined run) lists runs in order, selects a run, displays snapshot rows, confirmed issue reasons, SHA-256 prefixes, and invokes mocked open-file handler using ARB getters.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-044`: `HistoryPage` displays immutable `run_rows` and `run_issues` snapshots ordered by `run_date DESC, version_no DESC` and provides read-only inspection and archived-file opening. Confirmed.
- `PROGRESS.md`: tick S29 only after all acceptance checks pass; set `"Current step: S30"`.

DO NOT
Implement integrity verification or `v2` launch action yet (S30). Import `url_launcher`. Touch `packages/rating_core` or `documents/`. Start S30.

ACCEPTANCE
- `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S29: History list and run detail view"` on `main`.

Now write your 5-line plan, do the step, write the full report (AGENTS.md format) to `handoff/S29_report.md` BEFORE committing and include it in the step commit (A-011), then reply with a brief confirmation in chat and STOP.
