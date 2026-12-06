# S19 Report — Parser profile configuration and Excel sales reader

**Plan (stated before work):**
1. Pin `xml` (newest version that works with Dart 3.12). Put `ParserProfile` in the application layer, so the port does not import the data layer. Add the `SalesSource` port.
2. Let the S18 zip checker also return the bytes of the parts it verified (`readVerifiedXlsxParts`).
3. `ExcelDateParser`, then `xlsx_workbook_reader.dart` (workbook, shared strings, one sheet), then `ExcelSalesSource` (header search, row sorting, killable worker).
4. Tests first (red), then the code. Fixtures from S17, plus small workbooks built in memory.
5. D-034, PROGRESS, this report, commit, push.

## 1) Done

- **`ParserProfile`** (`lib/application/ports/parser_profile.dart`):
  - Holds every Section 6 field: sheet, header search rows (30), max data rows (50,000), column aliases (3 required, 3 optional), approved and excluded statuses, number format, date patterns, the serial-date and time-of-day switches, and total-row labels.
  - The constructor checks every value. `fromJson` / `fromJsonString` return `invalidConfigJson` with the bad key as `detailCode`. Unknown keys are refused, so a typo can never quietly fall back to a default.
  - Missing keys take the mock defaults, so the S15 built-in v1 config still loads.
  - `defaultMockProfile()` matches `finsoft_mock_basic.xlsx`. Its statuses are `approved` / `cancelled` (A-007); no Azerbaijani status words are invented.
- **`SalesSource` port** (`lib/application/ports/sales_source.dart`):
  - `readDay(...)` returns `SalesReading`: the `DayInput` plus the staged path, SHA-256, size, sheet, header row and column letters.
  - Failures: `UnrecognizedLayoutFailure` ("Format tanınmadı": found vs expected headers, missing or ambiguous columns, sheet list), and `SalesSourceFailure` (`corruptWorkbook`, `tooManyRows`, `readTimeout`, `readFailed`).
- **`ExcelDateParser`**:
  - Text dates follow only the configured patterns (ISO, `dd.MM.yyyy`, `dd/MM/yyyy`), tried in order. It never guesses `dd/MM` vs `MM/dd`.
  - Excel serial numbers are converted with whole-day integer arithmetic: no `DateTime`, no `double`. Day 60, the fictitious 1900-02-29, is refused, and 1904-system workbooks are supported.
  - A time part is refused unless the profile's `allowTimeOfDay` drops it.
- **`ExcelSalesSource`**:
  - Runs the S18 gate first (copy-first, SHA-256, container checks).
  - Then parses in the S18 killable worker. The worker re-reads the staged copy through the same verified zip reader, so it parses exactly the bytes that passed the checks.
  - Reads cached values only, and never evaluates a formula. A formula with no cached value sets `hasUncachedFormula`.
  - Finds the header in the top N rows with `buildStatusKey` folding. A missing required column or a duplicate header stops with found vs expected headers; it never guesses.
  - Emits every row after the header with its real Excel row number. Rows missing from the file become blank rows, so blanks inside the data are counted.
  - Sorts each row as blank, invalid (an error or boolean cell, with its column letter), total (by configured label) or data.
  - Cleans text with `normalizeDisplayName`. Amounts go through `MoneyParser` (`parseNumber` for numbers, `parseText` for text).
  - Detects hidden sheets, rows and columns, filters, and merged cells in the data area.
  - `maxDataRows` is enforced. A DOCTYPE or malformed XML is refused. Every failure deletes the staged copy.

## 2) Files created or changed

**New files (each in 2–3 plain sentences):**
- `lib/application/ports/parser_profile.dart`: the settings that describe one FinSoft export layout: which sheet, which header names mean which column, which status words count, and how numbers and dates are written. It checks itself and converts to and from the JSON stored in `parser_profiles`. A bad or mistyped setting is refused with the name of the key.
- `lib/application/ports/sales_source.dart`: the contract for "read one day's sales file". It defines the reading result and the two kinds of refusal. "Format tanınmadı" keeps the headers it found, so S22 can show them and offer column mapping.
- `lib/data/excel/excel_date_parser.dart`: turns a date cell into a calendar date, or says it cannot, without guessing. Text dates must match a configured pattern exactly. Excel's day numbers are converted with whole-day arithmetic, including Excel's famous 1900 leap-year bug.
- `lib/data/excel/xlsx_workbook_reader.dart`: reads the XML inside an `.xlsx`: the sheet list, the shared text table, and one worksheet's cells, hidden rows and columns, filters and merges. It keeps only cached values and marks formulas without one. It refuses malformed XML, DTDs and out-of-order rows.
- `lib/data/excel/excel_sales_source.dart`: the actual reader. It runs the safety gate, then reads the staged copy in a separate worker that is killed on timeout. It finds the header, turns each row into a core `RawSaleRow` with its exact location, and sets the structural flags.
- `test/data/parser_profile_test.dart` (25 tests), `test/data/excel_date_parser_test.dart` (9 tests), `test/data/excel_sales_source_test.dart` (22 tests): the step's tests. Results are in §3.
- `test/data/xlsx_test_builder.dart`: builds small fake workbooks in a temp folder for edge cases the S17 fixtures do not have: DOCTYPE, prefixed XML, error cells, 1904 dates, `zeroHeight`. Nothing it writes is committed.
- `handoff/S19_report.md`: this report.

**Changed:**
- `lib/data/excel/xlsx_container_inspector.dart`: new `readVerifiedXlsxParts` / `XlsxParts`. The same checks now also return the verified bytes of the parts the reader asks for. `inspectXlsxContainer` keeps its old behaviour, and all 36 S18 gate tests still pass.
- `pubspec.yaml` / `pubspec.lock`: `xml: 7.0.1` (exact). The lock adds `xml 7.0.1` and the transitive `petitparser 7.0.2`.
- `DECISIONS.md`: D-034. `PROGRESS.md`: S19 ticked, "Current step: S20".
- Not touched: `packages/rating_core/**`, `documents/**`, `test/fixtures/**`.

## 3) Commands run and their results

**Pre-flight:**
- `git status` clean; "Current step: S19"; S18 ticked.
- `flutter test` +215 and core `dart test` +182: all passed. Analyzer: no issues.

**Red** (the real port types plus stubs for the profile, date parser and reader; tests written first): `00:01 +3 -53: Some tests failed.` Three tests passed trivially against the stubs:
- the date parser's "refuses day 60 / junk" (the stub returned `null`);
- "serials are refused when turned off" (`null`);
- "a parser crash fails closed" (the stub always returned `readFailed`).

All three are meaningful against the real code. Full red output is in the session scratchpad.

**Mutation checks** (break one rule, run the reader tests, then restore):

| Mutation | Result |
|---|---|
| DOCTYPE refusal removed | `+21 -1: Some tests failed.` |
| Ambiguous-header check disabled (first match used) | `+21 -1: Some tests failed.` |
| Formula with no cached value read as an empty cell | `+20 -2` (`Expected: true / Actual: <false>`) |
| Restored | `+22: All tests passed!` |

**`excel_sales_source_test.dart`: all 22 pass:**
```
ExcelSalesSource on the S17 fixtures finsoft_mock_basic.xlsx feeds buildRanking: 8,870.50 and 12 rows
ExcelSalesSource on the S17 fixtures finsoft_mock_edge_cases.xlsx: header row 3, blanks, total row, multiple dates, negative / over-ceiling / duplicate rows
ExcelSalesSource on the S17 fixtures finsoft_mock_hidden_and_filter.xlsx fills every structural flag
ExcelSalesSource on the S17 fixtures finsoft_mock_uncached_formula.xlsx sets hasUncachedFormula and buildRanking blocks
ExcelSalesSource on the S17 fixtures finsoft_mock_unrecognized_headers.xlsx fails with found vs expected headers and leaves no staged file
ExcelSalesSource on the S17 fixtures finsoft_mock_no_status_col.xlsx sets missingStatusColumn
ExcelSalesSource on the S17 fixtures finsoft_mock_status_variants.xlsx: case/padding variants approve; blank and pending block as unknownStatus
ExcelSalesSource on the S17 fixtures finsoft_mock_datetime_and_serial.xlsx: serials exact, time cell is unparseable by default, dd.MM.yyyy only when configured
ExcelSalesSource on the S17 fixtures finsoft_mock_duplicate_headers.xlsx is refused as ambiguous, never guessed
ExcelSalesSource on the S17 fixtures finsoft_mock_formula_injection.xlsx reads payloads as inert text that stays unresolved
ExcelSalesSource refusals and limits a gate refusal is returned as is and nothing stays staged
ExcelSalesSource refusals and limits more rows than maxDataRows is refused and cleaned up
ExcelSalesSource refusals and limits a named sheet is read even when hidden; a missing one lists the sheets
ExcelSalesSource refusals and limits a header below headerSearchMaxRows is not found
ExcelSalesSource refusals and limits a parse that runs too long is killed, refused and cleaned up
ExcelSalesSource refusals and limits a parser crash fails closed and is cleaned up
ExcelSalesSource on synthetic workbooks a DOCTYPE in a part is refused as a corrupt workbook
ExcelSalesSource on synthetic workbooks malformed XML is refused as a corrupt workbook
ExcelSalesSource on synthetic workbooks prefixed namespaces, missing r attributes, rich shared strings, cached formula values, text cleaning and error cells
ExcelSalesSource on synthetic workbooks the first visible sheet is used; no visible sheet is refused
ExcelSalesSource on synthetic workbooks date1904 workbooks convert serials from 1904-01-01
ExcelSalesSource on synthetic workbooks zeroHeight hides every row not explicitly shown; title merges above the header are not data merges
```

Key assertions in those tests:
- **Basic fixture:** `buildRanking` with the mock roster plus the `Aysel M.` alias gives `canExport` true, 9 rows read, 7 approved, 1 excluded by status, 1 excluded by date, input and ranking totals `887050`, and 12 ranked rows.
- **Edge cases fixture:** blank rows 6, 13 and 18; total row 19 with file total `157951.50`.
- **Hidden and filter fixture:** hidden sheets `['Arxiv','Sistem']`, hidden rows `[5]`, hidden columns `['E']`, filter and merged-cell flags both true.

**Final green (fresh run):**

| Command | Result |
|---|---|
| `flutter pub get --enforce-lockfile` | exit 0 |
| `flutter analyze` | `No issues found!` |
| `flutter test` | `00:11 +271: All tests passed!` (215 before, +56) |
| `dart format --output=none --set-exit-if-changed .` | `Formatted 112 files (0 changed)` |
| core `dart analyze --fatal-infos` | `No issues found!` |
| core `dart test` | `00:03 +182: All tests passed!` |
| `dart run tool/guard_no_network.dart` | `Telemetry guard passed (56 Dart file(s), 2 pubspec(s), 2 lockfile(s) scanned).` |
| `dart run tool/guard_data_files.dart` | `Data-file guard passed (236 candidate path(s) checked, 20 ignore self-check(s) passed).` |
| leftover `/tmp/finsoft_*` folders | 0 |

## 4) Decisions made

All are recorded under D-034.
- **`xml 7.0.1`, not `excel` and not `archive`.** It gives direct access to `<v>` vs `<f>`, cell types, and the hidden, filter and merge markup. 7.0.1 is the newest version that supports the project's Dart 3.12 (7.1+ needs 3.13). The zip side reuses the S18 verified reader, so no `archive` package is needed. No DTD is ever accepted.
- **`ParserProfile` lives in `lib/application/ports/`, not `lib/data/excel/` as the prompt's file list says.** The port's signature takes a profile, and AGENTS §3 forbids application → data imports. AGENTS outranks the step prompt.
- **`readDay` returns `SalesReading` (which contains the `DayInput`).** S25 must archive the exact staged bytes, and S22 needs the header row and column letters.
- **Profile JSON:** missing keys take the mock defaults (the S15 v1 config still loads); unknown keys are refused. An alias shared by two columns is refused. The status rules reuse `RatingSettings`, so A-007 lives in one place.
- **Rows:** gaps between header and last row become blank rows. Rows and cells out of order mean `corruptWorkbook`, which guarantees unique row indices. Error and boolean cells in mapped columns become `invalidStructure`, with the column letter. Hidden rows are read and flagged, never dropped.
- **Total rows:** a label matches alone or before a non-letter (`Cəmi:`), but not as part of a longer word.
- **Text amounts are passed to `parseText` raw.** A hidden character fails closed instead of being cleaned into a number. Names and statuses are cleaned. Text is capped at 1,000 characters, and longer names still fail the core length check.
- **`zeroHeight="1"` flags every row that is not explicitly shown.** This may over-report; over-reporting only asks for confirmation. Hidden columns past the last used column are not flagged, because they hide nothing.

## 5) Open questions

1. **Branch:** the prompt says `main`; this session can only push to `claude/ecstatic-ritchie-tnjnv4`.
2. **The S15 built-in profile row still stores the v1 config** (statuses only). It loads correctly with defaults. Should S21 or S31 write the full v2 JSON when the profile is first saved? I did not change S15 code, because it is outside this step.
3. **Real FinSoft layout:** header names, number format, date format and total labels are all mock defaults until the first real export is mapped (S22 / S31).
4. **New codes need Azerbaijani text in S21:** `SalesSourceFailureCode` (4), `LayoutProblem` (4), and `ProfileFailureCode.invalidConfigJson` detail keys.

## 6) Next step

S20 Exporter with round-trip check and atomic write. Not started.
