STEP S24 of 36: Rating page preview table, control summary, and corrected v2 gate (M4)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S23 built the `blocked` and `needsConfirmation` workflows. This step builds the `ready` state on the Rating page: the ranked preview table, the Control Summary card proving every reconciliation check balanced, and the existing-finalized-date gate (`"Düzəliş edilmiş versiya yarat (v2)"` with mandatory reason) before the chief can press Confirm. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (including the Owner amendments A-001…A-012, which override older entries), and the blueprint sections on non-negotiables (a human confirms), money safety and validation (existing finalized date -> v2), and interface (Rating states). Use section names, not numbers.

GOAL
Complete `ready` state UI (`PreviewRankingTable` + `ControlSummaryCard` + `ExistingRunVersionDialog` for `v2` corrections) where the Confirm Export button is enabled ONLY when `ranking.canExport == true` and (if a finalized run already exists for `runDate`) a valid `v2` correction reason has been recorded.

HARD RULES FOR THIS STEP
- **100% Azerbaijani via `app_az.arb`:** All preview headers, summary metrics, reconciliation badges, existing-run warning, and `"Düzəliş edilmiş versiya yarat (v2)"` prompts live in `app_az.arb`. Tests use `AppLocalizations` getters.
- **Never overwrite finalized dates:** Before entering `ready` (or before enabling Confirm), check `RunRepository.getNextVersionForDate(runDate)`. If `versionNo > 1` (meaning `v1` already finalized for that date), block silent continuation and require explicit user confirmation to create `v2` with a mandatory non-empty `correctionReason` (`supersedesRunId` linked to the latest finalized run).
- All displayed money values use `MoneyFormatter` (zero `double`).
- No new dependencies. Do not touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S23 ticked and `"Current step: S24"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `lib/features/rating/widgets/control_summary_card.dart`
- `lib/features/rating/widgets/preview_ranking_table.dart`
- `lib/features/rating/widgets/corrected_version_dialog.dart`
- `lib/features/rating/rating_controller.dart` & `rating_page.dart`
- `lib/l10n/app_az.arb`
- `test/features/rating/preview_ready_widget_test.dart`

SPECIFICATION

1) `ControlSummaryCard`
Shows clear, scannable Azerbaijani control figures:
- Run date (`YYYY-MM-DD`) & Version badge (`v1` or `v2 — Düzəliş`)
- Rows read / Approved rows / Excluded by status (expandable per-status breakdown) / Excluded by date / Blank rows / User-excluded rows
- Approved input total vs Ranking total (must match identically), plus File's own total row check (matched / absent)
- Dual-path verification badge (`İkiqat hesablama uyğundur`) & Ranking invariants badge
- Source file SHA-256 (short prefix + tooltip/copy)

2) `PreviewRankingTable`
- Accessible high-contrast `>=14pt` table showing: `Yer` (rank), `Əməkdaş` (roster spelling), `Satış sayı`, `Məbləğ` (formatted with `MoneyFormatter`), and inactive badge if an inactive employee had approved sales.
- Primary action button: `"Təsdiqlə və ixrac et"` (Confirm and Export) — enabled ONLY when `ranking.canExport == true` and `v2` correction gate (if applicable) is satisfied. (Click invokes placeholder hook wired in S25.)

3) `CorrectedVersionDialog`
- Shown automatically when `runDate` already has a `final` run in `RunRepository`: explains that `v1` is immutable and cannot be overwritten, offers `"Düzəliş edilmiş versiya yarat (v2)"` with mandatory non-empty reason input, or `"İmtina et"` (cancel back to `idle`).

TESTS (`preview_ready_widget_test.dart`)
- Renders `ready` state for mock blueprint result (`8,870.50`, 12 rows, 9 read, 7 approved, 1 status, 1 date): verifies all control summary numbers, rank `1, 2, 2, 4` rows, and enabled Confirm button using ARB getters.
- Verifies Confirm button is disabled when `canExport == false`.
- Verifies existing finalized run for `2026-12-02` prompts `CorrectedVersionDialog`, rejects empty reason, and enables `v2` preview when a reason is provided.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-039`: `ready` state displays full row/money/dual-path reconciliation summary before export and gates any re-run of a finalized date behind an explicit `v2` correction confirmation with mandatory reason. Confirmed.
- `PROGRESS.md`: tick S24 only after all acceptance checks pass; set `"Current step: S25"`.

DO NOT
Implement actual `.xlsx` export writing or `ConfirmAndExport` yet (S25) or Share menu (S26). Touch `packages/rating_core` or `documents/`. Start S25.

ACCEPTANCE
- `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S24: Rating page preview and control summary"` on `main`.

Now write your 5-line plan, do the step, write the full report (AGENTS.md format) to `handoff/S24_report.md` BEFORE committing and include it in the step commit (A-011), then reply with a brief confirmation in chat and STOP.
