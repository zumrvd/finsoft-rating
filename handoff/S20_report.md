# S20 Report — Excel result exporter and round-trip check

**Plan (stated before work):**
1. Add the `ResultExporter` port with `ExportLabels` (every workbook text is injected), `ExportRequest`, `ExportResult` and `ExportFailure`.
2. Build a cell model (`ExportWorkbook`), then encode it as hand-written OOXML in a stored zip. No new dependency.
3. Add a read-back verifier that reuses the S18/S19 gate checks and readers, and add a formula scan to the reader.
4. Write the tests first (red), then the code, then the golden fixture.
5. Add D-035, update PROGRESS and the fixture README, write this report, commit and push.

**Branch note:** the prompt says to commit on `main`. As in every step so far, the work is committed and pushed to `claude/ecstatic-ritchie-tnjnv4`, the branch this session is allowed to push to.

**M3 Gate: ready for review.** S17 through S20 are done: fixtures, gate checks, the parser and the exporter with round-trip checking.

## 1) Done

- **The port** (`lib/application/ports/result_exporter.dart`):
  - `ExportLabels` holds every text the file shows. S20 uses `ExportLabels.azerbaijaniDefaults()`; S21 will fill it from `app_az.arb`. The exporter writes no text of its own.
  - `ExportRequest` carries the ranking, version, source SHA-256, output folder, labels, an optional control sheet and the confirmed notes.
  - `ExportResult` returns the path, file name, SHA-256 and size.
  - `ExportFailure` has 7 codes: `notExportable`, `invalidInput`, `invalidLabels`, `outputDirMissing`, `writeFailed`, `roundTripMismatch`, `renameFailed`.
- **The workbook** (`ExcelResultExporter`):
  - The `Reytinq` sheet has a title and date row, then the frozen headers `Yer | Əməkdaş | Satış sayı | Məbləğ`, one row per ranked employee, and a bold `Cəmi` total row.
  - The optional `Yoxlama` sheet holds the row accounting, the grand total, the user-excluded amount, the source hash, the status breakdown and the confirmation notes.
  - Text is always an inline string cell. Money is a numeric cell in `#,##0.00`, and counts are numeric in `0` (A-003). There are zero `<f>` elements. Print setup is A4, fit to width.
  - Files are byte-identical for equal input: stored zip with fixed timestamps.
- **Safe write sequence:**
  1. Validate the request.
  2. Build the model.
  3. Write `<final name>.tmp` in the output folder.
  4. Verify the temp file.
  5. Compute the SHA-256 of the bytes on disk.
  6. Re-resolve the final name, then rename.

  Any failure deletes the temp file, so no partial or unverified file ever stays.
- **Naming (A-004):** `Reytinq_2026-12-02.xlsx`, then `_v2`, `_v3` and so on. A taken name gets `_2`, `_3`, and the existing file is never touched.
- **Verifier** (`verifyExportedWorkbook`) checks, in order:
  1. the same gate checks as imports;
  2. no `<f>` element in any part, in any namespace;
  3. exact sheet names and order, all sheets visible;
  4. no hidden rows or columns;
  5. every cell's type, value and style, with no extra cells or rows;
  6. an independent semantic check of each ranked row (rank, name, count, amount re-parsed by core `MoneyParser`) plus the grand total.
- **Reader change:** `XlsxCell` now carries its style index, and `xmlPartContainsFormula` was added.
- **Golden file:** `test/fixtures/golden_rating_2026_12_02.xlsx` (10,635 bytes) holds the blueprint ranking. I opened it in openpyxl and converted it with LibreOffice; both read the right sheets, values, number formats, freeze at A3 and paper size 9.

## 2) Files created or changed

**New files:**
- `lib/application/ports/result_exporter.dart`: the contract for "write the confirmed ranking to a file". It lists every label the file shows, what a request contains, and how an export can fail. The UI and the export use case depend only on this, not on Excel code.
- `lib/data/excel/export_workbook.dart`: a plain description of the workbook before it becomes bytes: sheets, rows, and cells that are either text or number, each with a style. The writer and the verifier share it, so "what we meant to write" is one object both sides check.
- `lib/data/excel/excel_result_exporter.dart`: builds the cell model from the ranking, turns it into a real `.xlsx` file, and runs the safe write sequence: temp file, verify, hash, rename. It also picks a file name that never replaces an existing file.
- `lib/data/excel/excel_output_reader_verifier.dart`: opens the written file again with the same safe readers used for imports and compares every cell with the model. It also re-checks the ranking numbers on their own and refuses any formula, so a writer bug cannot slip through.
- `test/data/excel_result_exporter_test.dart`: 11 tests covering the golden file, naming, cell types, formula-injection names, tampered and corrupted files, and bad input.
- `test/fixtures/golden_rating_2026_12_02.xlsx`: the expected export for the blueprint mock day, compared part by part and cell by cell. The test regenerates it only when run with `UPDATE_GOLDENS=1`.

**Changed:**
- `lib/data/excel/xlsx_workbook_reader.dart`: reads the cell style and adds the formula scan.
- `test/fixtures/README.md`: added the golden row and noted that the generator does not make it.
- `DECISIONS.md` (D-035), `PROGRESS.md` (S20 ticked; current step S21), this report.

Nothing in `packages/rating_core` or `documents/` changed. No dependency was added.

## 3) Commands run and results

**Red (tests first, against stubs):** `flutter test test/data/excel_result_exporter_test.dart` failed all 11 tests (`+0 -11`) because the stubs returned nothing.

**Mutation checks** (break the code on purpose; the tests must fail; then restore):

| Mutation | Result |
|---|---|
| Verifier skips everything after the formula scan | 1 test fails |
| Total amount written as `<f>` | 5 tests fail |
| No `_k` suffix on a taken name | 1 test fails |
| Names written as `t="str"` instead of inline | 2 tests fail |

After restoring the code: 11/11 pass.

**Tests (11):**
1. the blueprint ranking exports, verifies, has zero `<f>` and matches the golden workbook
2. naming: v1, v2, and a taken name gets `_2` without touching the first file
3. cell types: money and counts numeric with their styles, text everywhere else
4. formula-injection names stay literal inline text and read back exactly
5. a tampered read-back fails closed with `roundTripMismatch` and leaves no file
6. a corrupted temp file fails closed too
7. a ranking that cannot be exported writes nothing
8. bad labels, version, hash and folder are refused
9. without the control sheet only the ranking sheet is written
10. the verifier refuses any `<f>` element, even with the right sheet name
11. the verifier refuses a missing or unreadable file

**Green:**

| Command | Result |
|---|---|
| `flutter pub get --enforce-lockfile` | exit 0 |
| `flutter analyze` | No issues found |
| `flutter test` | +282: All tests passed (271 before, plus 11) |
| `dart format --output=none --set-exit-if-changed .` | 0 changed |
| `packages/rating_core`: `dart analyze --fatal-infos` | No issues found |
| `packages/rating_core`: `dart test` | +182: All tests passed |
| `dart run tool/guard_no_network.dart` | passed |
| `dart run tool/guard_data_files.dart` | passed (golden `.xlsx` is under `test/fixtures/`) |
| leftover `/tmp/finsoft_*` folders | 0 |

## 4) Decisions made

- **D-035:** locks the export structure: sheet and label texts, layout, cell types and styles, zero formulas, print setup, A-004 naming with `_k`, temp file plus rename, and the mandatory read-back verifier. Also records the stored zip with no new dependency and how to regenerate the golden file.
- **Rank header:** the prompt says `Sıra` in its hard rules (as an example) and `Yer` in the spec. I used `Yer` from the spec. It is one label in `ExportLabels`, so it is easy to change.
- The output folder must already exist. Text with control characters is refused, never stripped.

## 5) Open questions

1. Is committing on `claude/ecstatic-ritchie-tnjnv4` instead of `main` still fine?
2. Rank header: is `Yer` right, or do you prefer `Sıra`?
3. The run date on the sheet is ISO text (`2026-12-02`). Should it be `02.12.2026` or a real Excel date cell?
4. The status breakdown shows status words as they appear in the file. The mock data uses `approved` / `cancelled` (English data, A-007). Real exports will show FinSoft's own words.
5. S21 must supply the ARB labels and localized `ExportNote` titles. S25 will run the full 7-step export (database, archive, audit).

## 6) Next step

S21
