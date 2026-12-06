# S17 Report — Excel mock and hostile fixtures

**Plan (stated before work):**
1. `tool/generate_fixtures.dart`: a pure-Dart OOXML and ZIP writer, deterministic.
2. Generate the fixtures in `test/fixtures/`, plus `test/fixtures/README.md`.
3. `test/tool/generate_fixtures_test.dart`: existence, freshness (byte equality), guard acceptance and content traits.
4. `DECISIONS.md` (D-032) and `PROGRESS.md`.
5. Report, commit and push.

## 1) Done

- **`tool/generate_fixtures.dart`** builds all 18 fixtures in memory, in a fixed order, and writes them to `test/fixtures/`. It can also write to another folder given as the first argument. A run takes about 1.5 s.
  - **No new dependency.** OOXML parts are plain strings, and the ZIP container is written by hand (local headers, central directory, CRC-32).
  - **Deterministic.** Every entry is dated 1980-01-01 00:00, and normal entries are stored uncompressed. The zip bomb uses a hand-written deflate stream, so no platform zlib is involved and Windows and Linux produce the same bytes.
- **Fixtures (all mock data):**
  - The 17 files the prompt lists.
  - One extra: `hostile_macro_as_xlsx.xlsx`, a macro workbook with an `.xlsx` extension. The gate must look inside instead of trusting the file name.
  - `finsoft_mock_basic.xlsx` is the blueprint reference dataset, row for row.
  - The zip bomb is a valid small workbook plus 200 MiB of spaces. It is 209,408 bytes on disk (203,267 compressed for that entry), a ratio of about 1000:1, and the sizes in its headers are honest.
- **Independent check (Python, `-I`):**
  - `zipfile.testzip()` passes on every zip fixture.
  - The bomb inflates to exactly 209,715,200 bytes with a valid CRC.
  - `openpyxl` loads every workbook with the expected values; serial dates come back as `2026-12-02 00:00` and `2026-12-02 18:00`.
- **`test/fixtures/README.md`** documents each file's purpose.
- Nothing was written outside `test/fixtures/`. No parser, exporter or `rating_core` change.

## 2) Files created or changed

**New files (each in 2–3 plain sentences):**
- `tool/generate_fixtures.dart`: the script that creates every test spreadsheet, normal and hostile, from code. Running it again always gives exactly the same bytes, so the committed files can be checked against it. It writes the Excel container by hand, so it can create broken or dangerous files on purpose: macros, missing formula values, hidden sheets, a zip bomb.
- `test/tool/generate_fixtures_test.dart`: 16 tests.
  - The corpus is complete, and every committed file equals a fresh build byte for byte.
  - The data guard accepts all fixture paths, and the README mentions each file.
  - Each file really has its trait: blueprint rows; hidden sheet, row and column, filter and merge; `<f>` without `<v>`; injection text as a string; status, date and duplicate-header variants; macro part; external link; OLE headers; truncated zip; the bomb really inflates past 200 MiB.
- `test/fixtures/*.xlsx|.xlsm|.xls` (18 files): the generated corpus. S18–S20 test the file gates, the parser and the exporter against it. A file must never be edited by hand; change the generator instead.
- `test/fixtures/README.md`: one line per fixture saying what it contains and what the app must do with it. It also says how to regenerate the files.
- `handoff/S17_report.md`: this report.

**Changed:**
- `DECISIONS.md`: D-032 added.
- `PROGRESS.md`: S17 ticked; "Current step: S18".
- Merged the new PM commit `19d4e7f` (A-016 schema versioning rule) from `origin/main` before starting.
- Not touched: `packages/rating_core/**`, `documents/**`, `pubspec.yaml`, `pubspec.lock`, `lib/**`.

## 3) Commands run and their results

**Pre-flight:**
- `git status` clean; `PROGRESS.md` showed "Current step: S17" and S16 ticked.
- `flutter analyze` and core `dart analyze --fatal-infos`: no issues.
- `flutter test` +163 and core `dart test` +182: all passed.
- Both guards passed.

**Red:**
- The test was written first. With no generator, it failed to compile:
  ```
  test/tool/generate_fixtures_test.dart:6:8: Error: Error when reading 'tool/generate_fixtures.dart': No such file or directory
  test/tool/generate_fixtures_test.dart:35:17: Error: Method not found: 'buildFixtures'.
  test/tool/generate_fixtures_test.dart:37:14: Error: Undefined name 'fixtureDir'.
  ```
- Freshness check proven: I changed one byte of `finsoft_mock_basic.xlsx` by hand.
  ```
  every fixture exists, is non-empty and is byte-identical to a fresh build (deterministic, committed output is current) [E]
  00:00 +15 -1: Some tests failed.
  ```
  After regenerating: `+16: All tests passed!`

**Green (final, fresh run):**

| Command | Result |
|---|---|
| `dart run tool/generate_fixtures.dart` | `Generated 18 fixture(s) in test/fixtures.` (a re-run leaves the files byte-identical) |
| `flutter pub get --enforce-lockfile` | exit 0 |
| `flutter analyze` | `No issues found!` |
| `flutter test` | `00:09 +179: All tests passed!` (163 before, +16) |
| `dart format --output=none --set-exit-if-changed .` | `Formatted 96 files (0 changed)` |
| core `dart analyze --fatal-infos` | `No issues found!` |
| core `dart test` | `00:02 +182: All tests passed!` |
| `dart run tool/guard_no_network.dart` | `Telemetry guard passed (45 Dart file(s), 2 pubspec(s), 2 lockfile(s) scanned).` exit 0 |
| `dart run tool/guard_data_files.dart` | `Data-file guard passed (218 candidate path(s) checked, 20 ignore self-check(s) passed).` exit 0 |
| `git check-ignore -v test/fixtures/finsoft_mock_basic.xlsx` | matched by the negation rule `!**/test/fixtures/**/*.xlsx`, so it is not ignored |
| `find` for `*.xlsx` / `*.xls` / `*.xlsm` outside `test/fixtures/` | none |
| Python `zipfile.testzip()` / bomb inflate / `openpyxl` load | all OK; bomb = 209,715,200 bytes |

**CI:** not observable from this session.

## 4) Decisions made

All are recorded under D-032.
- **No `archive` / `xml` dependency.** The prompt allowed them, but the hand-written container is smaller, fully deterministic, and gives exact control over hostile entries. The parser step (S19) will choose its own dependency and log it.
- **Zip bomb design.** One dynamic-Huffman deflate block (2 bits per 258 bytes) instead of zlib output, so the bytes are the same on every platform. The headers state the real 200 MiB, so S18 can refuse it from the central directory (declared size or ratio) without inflating. The size and ratio thresholds themselves are S18's decision.
- **Basic fixture dates are ISO text**, as in the blueprint CSV. Excel serial dates, including one with a time, are in `finsoft_mock_datetime_and_serial.xlsx`.
- **Edge-case total row** = the sum of every detail amount (`157951.5`, `allDetailRows` scope, A-009), because the real FinSoft meaning is still unknown.
- **Mock headers are English** (`Date, Employee, Status, Amount`), as in the blueprint's reference CSV. These are input files, not app output. The employee-import mock uses Azerbaijani headers (`Ad Soyad`, `İşçi kodu`); S28 defines the real template.
- **OLE files are header-shaped fakes.** `hostile_legacy.xls` and `hostile_encrypted.xlsx` are not real workbooks or encrypted packages. They have the OLE magic number and fake directory entry names, which is what a gate inspects.

## 5) Open questions

1. **Branch.** The prompt says `main`; this session can only push to `claude/ecstatic-ritchie-tnjnv4`.
2. **Real FinSoft layout still unknown.** The fixtures assume one sheet and a header in row 1 (row 3 in the edge-case file). As soon as a real export is available (anonymized by you), its layout should become one more fixture via the generator. Real files must never be committed.
3. **Zip-bomb limits for S18:** the blueprint gives only the 10 MB file limit. S18 needs a maximum total uncompressed size and a maximum ratio (proposal: 100 MB and 100:1, logged as configurable defaults).

## 6) Next step

S18 File gates, copy-first, SHA-256. Not started.
