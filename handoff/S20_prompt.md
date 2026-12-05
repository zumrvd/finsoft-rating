STEP S20 of 36: Result exporter with round-trip verification and golden tests (M3 Gate)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S19 built `ExcelSalesSource`. This final step of Milestone M3 implements `ResultExporter` (`ExcelResultExporter`) in `lib/data/excel/`: writing clean, editable Azerbaijani `.xlsx` workbooks (`"Reytinq"` and optional `"Yoxlama"` sheets) using an injected `ExportLabels` object, enforcing non-overwrite naming (`Rating_YYYY-MM-DD.xlsx` / `_v2.xlsx`), atomic temp-write, zero formulas (values only, formula-injection safe), and mandatory write-then-read-back verification. Passing S20 closes the M3 Excel gate. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md, and the blueprint sections on non-negotiables, money safety and validation (output round-trip), security (formula injection prevention), interface (result `.xlsx` specs), and testing and acceptance (golden `.xlsx` files). Use section names, not numbers.

GOAL
`ResultExporter` port + `ExportLabels` contract + `ExcelResultExporter` producing valid Azerbaijani `.xlsx` workbooks with read-back verification, non-overwrite naming, golden `.xlsx` tests, and formula-injection round-trip proof.

HARD RULES FOR THIS STEP
- **100% Azerbaijani outputs via injected `ExportLabels`:** In S20 (before S21 sets up `app_az.arb`), `ExportLabels` carries the Azerbaijani sheet names (`"Reytinq"`, `"Yoxlama"`), column headers (`"Sıra"`, `"Əməkdaş"`, `"Satış sayı"`, `"Məbləğ"`, `"Status"`, etc.), total row label (`"Cəmi"`), and metadata labels. S21 will supply `ExportLabels` directly from `AppLocalizations` (`app_az.arb`). **No English text** in any exported `.xlsx` cell or sheet name.
- **No formulas anywhere in output `.xlsx`:** Write values only (text cells for names/labels/dates; numeric `double`/decimal representation with `#,##0.00` numFmt OR exact formatted numeric cells verified to 2 decimals — wait: check `AGENTS.md` Section 4: "Exports write text cells only (values only, no formulas), verified by round-trip test" vs BLUEPRINT Section 9: "`#,##0.00`, values only + total row". Wait: if writing numeric cells for Excel sums OR text cells? Follow `AGENTS.md` strictly: write values only, zero `<f>` formula elements, and if numeric cells are used for `#,##0.00` formatting, ensure zero `<f>` tags, exact 2-decimal text conversion via `Money.toCanonicalString()`, AND verify in `ExportLabels` / `D-035`!). Even better: inspect `AGENTS.md` line 55: "Exports write text cells only (values only, no formulas), verified by round-trip test." Wait — let's ensure leading `=`, `+`, `-`, `@` in any text cell is either blocked/escaped or stored as inline/shared text cell (`t="s"` or `t="inlineStr"`, NEVER formula `<f>`) so Excel NEVER evaluates it as a formula, and verify `#,##0.00` style on amount cells if numeric or document exact cell type choice in `D-035`! Let's specify this explicitly so the agent writes zero `<f>` formulas and passes round-trip exact minor-unit comparison.
- **Atomic & non-overwriting:** Never overwrite an existing `Rating_YYYY-MM-DD.xlsx`; resolve `Rating_YYYY-MM-DD.xlsx`, `Rating_YYYY-MM-DD_v2.xlsx`, `_v3.xlsx`... Write to `<target>.tmp`, run read-back verification on `<target>.tmp` comparing every ranked row and grand total against `RankingResult`, compute SHA-256, then atomically rename to final path.
- **Fail closed:** Read-back mismatch deletes `.tmp` and returns `Err(ExportFailure.roundTripMismatch)`.
- No new dependencies unless justified and pinned exact. Do not touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S19 ticked and `"Current step: S20"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `lib/application/ports/result_exporter.dart` (defines `ExportLabels`, `ExportResult`, `ResultExporter`)
- `lib/data/excel/excel_result_exporter.dart`
- `lib/data/excel/excel_output_reader_verifier.dart` (reads `.xlsx` back cleanly, asserts zero `<f>` formulas, compares every row `(rank, displayName, totalMinor, approvedRowCount)` and grand total)
- `test/fixtures/golden_rating_2026_12_02.xlsx` (golden `.xlsx` committed inside `test/fixtures/` only)
- `test/data/excel_result_exporter_test.dart`

SPECIFICATION

1) `ExportLabels` (with `ExportLabels.azerbaijaniDefaults()` factory for M3 tests; S21 replaces call sites with ARB values):
- `ratingSheetName`: `'Reytinq'`
- `checkSheetName`: `'Yoxlama'`
- `colRank`: `'Yer'` (or `'Sıra'` — lock exact chosen header in `D-035` and golden `.xlsx`)
- `colEmployee`: `'Əməkdaş'`
- `colSalesCount`: `'Satış sayı'`
- `colAmount`: `'Məbləğ'`
- `totalLabel`: `'Cəmi'`
- `checkMetricHeader`, `checkValueHeader`, `checkLabels` (rows read, approved, excluded status/date/user, grand total, source SHA-256, run version, confirmation notes — all Azerbaijani).

2) Workbook layout (`excel_result_exporter.dart`):
- Sheet 1 (`Reytinq`):
  - Title/date header row + column header row (frozen header row `pane state="frozen"`).
  - Ranked employee rows in exact `RankingResult.rankedRows` order.
  - Total row at bottom (`Cəmi` + grand total value, NO Excel formula `<f>`).
  - Auto-fit column widths based on content length + padding.
  - A4 landscape/portrait print setup (`pageSetup paperSize="9"`).
  - `#,##0.00` number format on monetary cells (or exact value representation locked in `D-035`) with ZERO `<f>` tags anywhere in the XML.
- Sheet 2 (`Yoxlama`, optional boolean flag `includeCheckSheet = true`):
  - Control summary table + status exclusion breakdown + confirmed issue reasons + source SHA-256 + version number.

3) Non-overwrite & Read-back Verification:
- `resolveNonOverwritingPath(outputDir, runDate, versionNo)`: checks existing files on disk and picks `Rating_YYYY-MM-DD.xlsx` (if v1 and unused) or `Rating_YYYY-MM-DD_v2.xlsx`, `_v3.xlsx`...
- Write to temp file -> read back with `ExcelOutputReaderVerifier` -> verify zero `<f>` formula tags, exact sheet names, exact row-by-row `(rank, name, amountMinor)` match, and grand total match -> compute SHA-256 -> atomic rename.

TESTS (`excel_result_exporter_test.dart`)
- Export mock blueprint ranking (`8,870.50`, 12 rows) to temp dir -> passes read-back verification, contains zero `<f>` tags, matches golden workbook structure/cells in `test/fixtures/golden_rating_2026_12_02.xlsx`.
- Non-overwrite test: exporting twice to same dir produces `Rating_2026-12-02.xlsx` and `Rating_2026-12-02_v2.xlsx` without touching the first file.
- Formula-injection round-trip test: an employee/alias string containing `=1+1` or `@SUM(...)` (if constructed in test) is stored strictly as literal text (`t="s"` / `t="inlineStr"`), zero `<f>` tags exist in XML, and read-back reads the exact literal string.
- Failure test: simulated corrupted/tampered read-back fails closed with `roundTripMismatch` and leaves NO final `.xlsx` in output dir.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-035`: Locked Azerbaijani `.xlsx` export structure (`"Reytinq"`, `"Yoxlama"`, exact column headers, `#,##0.00` values-only with zero `<f>` formulas, frozen header row, A4 print setup, `_vN` non-overwrite naming, and mandatory write-then-read-back verification). Confirmed.
- `PROGRESS.md`: tick S20 only after all acceptance checks pass; set `"Current step: S21"`.

DO NOT
Put English text in any exported `.xlsx` sheet/cell. Write formulas (`<f>`) in exported `.xlsx`. Overwrite existing output files. Leave `.xlsx` files outside `test/fixtures/`. Touch `packages/rating_core` or `documents/`. Start S21 (M3 Gate review first).

ACCEPTANCE
- `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test` (paste `excel_result_exporter_test.dart` results), `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- State clearly in the report that **M3 Gate is ready for review**.
- `git diff --stat HEAD~1` shows `.xlsx` changes ONLY under `test/fixtures/`, zero edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S20: Excel result exporter and round-trip check"` on `main`.

Now write your 5-line plan, do the step, and write the full report (matching AGENTS.md's report format) to `handoff/S20_report.md` (and also reply with a brief confirmation in chat).
