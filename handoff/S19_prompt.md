STEP S19 of 36: Parser profile configuration and Excel sales reader (M3)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S18 built the copy-first `ExcelFileGate` and isolate safety checks. This step defines `ParserProfile` (matching BLUEPRINT Section 6) and implements `ExcelSalesSource` (`SalesSource` port) in `lib/data/excel/` to read validated `.xlsx` files into `rating_core.DayInput`, preserving exact sheet/row/column coordinates, detecting structural flags, rejecting uncached formulas, and surfacing `"Format tanınmadı"` metadata without guessing. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (including the Owner amendments A-001…A-012, which override older entries), and the blueprint sections on reading the FinSoft export, money safety and validation, and what we know, assume and don't know. Use section names, not numbers.

GOAL
`SalesSource` port, `ParserProfile` config model (JSON-serializable for DB `parser_profiles`), and isolate-backed `ExcelSalesSource` that reads `.xlsx` files strictly by profile and produces `DayInput` (or `UnrecognizedLayoutFailure` with found vs expected headers).

HARD RULES FOR THIS STEP
- Dependency allowance: Add `excel` (exact pinned version, no `^`) OR use `archive` + `xml` directly for OOXML `sharedStrings` + `sheet*.xml` + `workbook.xml` parsing (note: direct `archive` + `xml` gives 100% deterministic access to cached `<v>` vs `<f>` formulas, `hidden` attributes on sheets/rows/cols, `autoFilter`, `mergeCells`, and exact cell types `s`/`n`/`inlineStr`/`b`/`e`, whereas `package:excel` may hide XML flags; if you add `excel` or `xml`, pin exact versions and log in `DECISIONS.md`).
- **Values only:** Read cached cell values ONLY. Any cell with a formula (`<f>`) and NO cached value (`<v>`) MUST set `hasUncachedFormula = true` (blocking in `rating_core`). Never evaluate formulas.
- **No silent guessing:** If required columns (`employeeName`, `amount`, `date`) are not found in the top 30 rows using configured `columnAliases`, fail with `UnrecognizedLayoutFailure(foundHeadersByRow, expectedColumns)` so S22 can display found vs expected headers and offer interactive column mapping.
- **Strict money conversion:** Numeric cells (`num`) pass through `MoneyParser.parseNumber`; text cells pass through `MoneyParser.parseText` using the profile's `MoneyFormat`.
- **No `double` arithmetic** anywhere on money; convert Excel numeric strings/values strictly via `MoneyParser`. Do not touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S18 ticked and `"Current step: S19"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `lib/application/ports/sales_source.dart`
- `lib/data/excel/parser_profile.dart`
- `lib/data/excel/excel_date_parser.dart` (strict ISO `YYYY-MM-DD`, configured `dd.MM.yyyy` / `dd/MM/yyyy` / Excel serial date conversion using integer calendar days from 1899-12-30 handling Excel 1900 leap-year bug cleanly)
- `lib/data/excel/excel_sales_source.dart`
- `test/data/parser_profile_test.dart`
- `test/data/excel_sales_source_test.dart`

SPECIFICATION

1) `ParserProfile` (`parser_profile.dart`)
JSON-serializable config matching BLUEPRINT Section 6:
- `sheetName` (optional; default first visible sheet or named sheet), `headerSearchMaxRows` (default `30`), `maxDataRows` (default `50000`)
- `columnAliases`: required `employeeName`, `amount`, `date`; optional `status`, `employeeId`, `saleId`
- `approvedStatuses` and `excludedStatuses` (`Set<String>`, matched through core `buildStatusKey`, A-007). `defaultMockProfile()` uses `{'approved'}` / `{'cancelled'}`. Do NOT invent Azerbaijani status words; real words are configured from the manager's real export. These two sets are the single source fed into `RatingSettings` (they are not stored in the settings table).
- `numberFormat`: `decimalSeparator`, `thousandsSeparators`, `currencySymbols` (validated into `MoneyFormat`)
- `dateFormats`: exactly the configured patterns (never auto-detect `dd/MM` vs `MM/dd`) + Excel serial toggle + `allowTimeOfDay` (default `false`: a date cell with a time part is an `unparseableDate` row issue; when `true` the time is dropped and the date kept)
- `totalRowLabels`: tokens identifying summary/total rows (e.g. `total`, `cəmi`, `yekun`, `ümumi`)
- `ParserProfile.defaultMockProfile()` factory matching `finsoft_mock_basic.xlsx`.

2) `ExcelSalesSource` (`excel_sales_source.dart`)
Implements `SalesSource.readDay({required String sourcePath, required ParserProfile profile, LocalDate? selectedDate, required String tempRootDir})`:
1. Call `ExcelFileGate.stageAndValidate(...)` (copy-first + SHA-256 + gate checks).
2. Parse inside the killable isolate helper from S18 (`runInKillableIsolate`) with timeout:
   - Detect structural flags: hidden sheets, hidden rows, hidden columns, active `autoFilter`, `mergeCells` intersecting the data region.
   - Scan top `headerSearchMaxRows` (30) rows to match header columns via `buildStatusKey`-style folding of headers and aliases. If required headers aren't matched, or ANY mapped column matches more than one header cell (duplicate/ambiguous header) -> return `Err(UnrecognizedLayoutFailure(...))`.
   - Every emitted row carries a unique `(sheet, rowIndex)` (real Excel row number); S14A core rejects duplicates.
   - Record whether optional `status` column is missing (`missingStatusColumn = true`).
   - Enforce `maxDataRows` (50,000) limit.
   - Classify each row after header: `blank` (all mapped cells empty), `totalOrSubtotal` (employee/first text matches `totalRowLabels` or row sits after data with total label + parsed amount), or `data`.
   - Clean text cells via `normalizeDisplayName`, cap length, strip zero-width/control/NBSP chars.
   - Parse amounts via `MoneyParser`, dates via `ExcelDateParser`, keep exact `CellLocation(sheet, row, column)`.
3. Return `DayInput` (containing `sourceSha256`, `structuralFlags`, `rows`, `selectedDate`) ready for `rating_core.buildRanking`.

TESTS (`excel_sales_source_test.dart`)
Test against S17 fixtures:
- `finsoft_mock_basic.xlsx` -> feeds directly into `rating_core.buildRanking` (with mock roster + `"Aysel M."` alias) and yields exact `8,870.50` (`887050`) and 12 ranked rows!
- `finsoft_mock_edge_cases.xlsx` -> detects total row, multiple dates, negative/over-ceiling/duplicate rows, blank rows.
- `finsoft_mock_hidden_and_filter.xlsx` -> populates `hiddenSheets`, `hiddenRows`, `hiddenColumns`, `activeFilters`, `mergedCellsInData`.
- `finsoft_mock_uncached_formula.xlsx` -> sets `hasUncachedFormula = true`, causing `buildRanking` to block.
- `finsoft_mock_unrecognized_headers.xlsx` -> returns `UnrecognizedLayoutFailure` listing exact found headers vs expected columns.
- `finsoft_mock_no_status_col.xlsx` -> sets `missingStatusColumn = true`.
- `finsoft_mock_status_variants.xlsx` -> `APPROVED` / ` Approved ` are approved; blank and `pending` produce blocking `unknownStatus` in `buildRanking`.
- `finsoft_mock_datetime_and_serial.xlsx` -> serial dates convert exactly; the time-fraction cell is an `unparseableDate` issue with default profile; `02.12.2026` parses only when `dd.MM.yyyy` is configured.
- `finsoft_mock_duplicate_headers.xlsx` -> `UnrecognizedLayoutFailure` (ambiguous column), never a guess.
- `finsoft_mock_formula_injection.xlsx` -> reads payload safely as inert text string (never evaluated) and surfaces as unresolved/flagged.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-034`: `ExcelSalesSource` parses OOXML cached values only inside an isolate (pin exact `excel`/`xml`/`archive` versions), scans top 30 rows for configured header aliases, surfaces unrecognized layouts with found headers rather than guessing, and converts Excel serial/text dates into `LocalDate`. Confirmed.
- `PROGRESS.md`: tick S19 only after all acceptance checks pass; set `"Current step: S20"`.

DO NOT
Implement `.xlsx` writing/exporting yet (S20). Add UI screens. Leave `.xlsx` files outside `test/fixtures/`. Touch `packages/rating_core` or `documents/`. Start S20.

ACCEPTANCE
- `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test` (paste `excel_sales_source_test.dart` results), `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S19: Parser profile and Excel reader"` on `main`.

Now write your 5-line plan, do the step, write the full report (AGENTS.md format) to `handoff/S19_report.md` BEFORE committing and include it in the step commit (A-011), then reply with a brief confirmation in chat and STOP.
