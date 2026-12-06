# S18 Report — Excel file gates and SHA-256 staging

**Plan (stated before work):**
1. `FileStore` port and `LocalFileStore`: copy-first with a size cap, SHA-256, immutable archive (`_v2`…), cleanup, stale sweep.
2. `runInKillableIsolate` in `lib/data/isolates/`: `Isolate.spawn`, timeout, `kill(immediate)`, exit confirmation.
3. `xlsx_container_inspector.dart` (pure ZIP/OOXML checks, no new dependency), `excel_gate_failure.dart`, `excel_file_gate.dart`.
4. `test/data/excel_file_gate_test.dart` first (red), then the code.
5. D-033, PROGRESS, report, commit, push.

## 1) Done

- **`FileStore` + `LocalFileStore`** (`lib/application/ports/file_store.dart`, `lib/data/files/local_file_store.dart`):
  - `stageCopyToPrivateTemp` streams the source to `<uuid>.part` while hashing, then renames it to `<uuid><ext>`. With `maxBytes`, it stops as soon as the copy passes that size and deletes the partial file, so a huge file is never fully read.
  - `archiveFileImmutable` hashes both the source and the copy, refuses unsafe target names, and never overwrites (`name_v2.ext`, `_v3`, …).
  - `deleteTempFile` is best effort.
  - `removeStaleStagedFiles` deletes only file names the store creates (UUID names), and only when older than 24 h. S21 calls it at startup on the staging folder under `%LOCALAPPDATA%`; no app startup exists before S21.
- **`runInKillableIsolate`** (`lib/data/isolates/killable_isolate.dart`, for reuse in S19):
  - Uses `Isolate.spawn` with one port for both the answer and the exit notice, so the order of the two is guaranteed.
  - On timeout it calls `kill(priority: Isolate.immediate)` and waits up to 2 s for the exit: `timeout` / `killed`, or `kill_unconfirmed`.
  - A worker exception becomes `crashed`, carrying only the exception type, never its message.
- **`ExcelFileGate.stageAndValidate`** (`lib/data/excel/`):
  - Checks the extension first (`.xlsx`, case-insensitive), then copies with `maxBytes = maxFileBytes` (copy-first), then runs `inspectXlsxContainer` on the copy in the killable worker.
  - Every refusal deletes the staged copy.
  - On success it returns `StagedSpreadsheet(tempCopyPath, sha256, byteSize, entryCount)`.
- **`inspectXlsxContainer`** (`xlsx_container_inspector.dart`) runs these checks in order:
  1. Size `1..maxFileBytes`.
  2. An OLE header means `passwordProtectedOrLegacy`; anything without the zip magic is corrupt.
  3. The end record must be valid, with no zip64 and no multi-disk; entry count at most `maxZipEntries`.
  4. Entry names must be safe: no `..`, `.`, leading `/`, `\`, `:` or NUL, and no duplicates. Encrypted entries are refused; only stored or deflated entries are accepted.
  5. Declared total uncompressed size within 50 MB, and compression ratio at most 100:1 per entry and overall.
  6. No `vbaProject.bin` (macro); no `xl/externalLinks/`. `[Content_Types].xml` and `xl/workbook.xml` must be present.
  7. Declared sizes are never trusted: each entry is inflated in 1 KB input steps with a hard cap at its declared size, and its real size and CRC-32 are compared with the header.
  8. No macro-enabled content type, no `<externalReferences>`, and no external-link relationship.
- **No new dependency.** It uses `dart:io`'s raw `ZLibDecoder` and the `crypto` and `uuid` packages already in the project. `archive` was never in the project (D-032), so there was nothing to move.

## 2) Files created or changed

**New files (each in 2–3 plain sentences):**
- `lib/application/ports/file_store.dart`: the contract for copying untrusted files into the app's own folders before anything reads them, and for keeping archive copies that are never overwritten. It also defines the typed `FileStoreFailure` and the `StagedFile` result (path, SHA-256, size).
- `lib/data/files/local_file_store.dart`: the real implementation on the local disk. Copies are written under a temporary name and renamed when complete, hashed while copying, and stopped early if a file is too big. It also cleans up leftovers older than 24 hours.
- `lib/data/isolates/killable_isolate.dart`: runs a piece of work in a separate worker. If the work takes too long, the worker is really killed (not just ignored), so a hostile file cannot keep the computer busy in the background. S19 reuses it for parsing.
- `lib/data/excel/excel_gate_failure.dart`: the list of reasons a spreadsheet can be refused (wrong type, too big, macro, external link, zip bomb, and so on). These are codes only; S21 adds the Azerbaijani text.
- `lib/data/excel/xlsx_container_inspector.dart`: looks inside the copied `.xlsx` (which is a zip) without trusting anything it claims about itself. It checks names, sizes, compression, checksums and forbidden parts. It refuses on the first problem with an exact code.
- `lib/data/excel/excel_file_gate.dart`: the single front door for a user's spreadsheet. It checks the extension, makes the private copy with its SHA-256, runs the inspector in the killable worker, and deletes the copy if anything fails.
- `test/data/excel_file_gate_test.dart`: 36 tests (results in §3).
- `handoff/S18_report.md`: this report.

**Changed:**
- `DECISIONS.md`: D-033.
- `PROGRESS.md`: S18 ticked; "Current step: S19".
- Not touched: `packages/rating_core/**`, `documents/**`, `pubspec.yaml`, `pubspec.lock`, fixtures.

## 3) Commands run and their results

**Pre-flight:**
- `git status` clean; "Current step: S18"; S17 ticked.
- `flutter analyze` and core `dart analyze --fatal-infos`: no issues.
- `flutter test` +179 and core `dart test` +182: all passed.
- Both guards passed.

**Red** (stub types that return "todo", tests written first): `00:00 +4 -32: Some tests failed.` All 32 failed for the missing behaviour. The four that passed against the stubs passed trivially:
- the unsafe archive name test (the stub always returned `Err`);
- `deleteTempFile` on a missing file (the stub did nothing);
- the worker crash test (the stub returned `crashed`);
- the throwing-inspector test (the stub returned `inspectionFailed`).

All four are meaningful against the real code.

**Kill proven by mutation:** I commented out `isolate.kill(...)` and the test failed:
```
runInKillableIsolate a timed-out worker is really killed [E]
  Expected: 'killed'
    Actual: 'kill_unconfirmed'
```
With the code restored, it passes again.

**One flaky test fixed honestly.** In 1 of 5 full-suite runs, the kill test failed with `FormatException: Invalid number`. The kill had landed between the worker's truncate and write of the heartbeat file, so the test read an empty file. The kill itself worked. The heartbeat now appends one byte per beat and the test compares lengths, so a kill can never leave a torn value. The assertions are as strict as before. Since the fix: 8/8 isolated runs and 3/3 full-suite runs pass.

**`excel_file_gate_test.dart`: all 36 pass** (`00:01 +36: All tests passed!`):
```
LocalFileStore stages a private copy with the SHA-256 of the copied bytes
LocalFileStore a copy past maxBytes fails tooLarge and leaves nothing
LocalFileStore a missing source fails sourceMissing
LocalFileStore archive copies are verified and never overwrite (_v2, _v3)
LocalFileStore archive refuses an unsafe target name
LocalFileStore deleteTempFile ignores a missing file
LocalFileStore startup sweep deletes staged files older than 24 h only
runInKillableIsolate returns the computed value
runInKillableIsolate an exception in the worker is a typed crash
runInKillableIsolate a timed-out worker is really killed
ExcelFileGate finsoft_mock_basic.xlsx passes, staged privately with SHA-256
ExcelFileGate rejects macro .xlsm as extensionNotXlsx and leaves no staged file
ExcelFileGate rejects macro renamed .xlsx as macroNotAllowed and leaves no staged file
ExcelFileGate rejects .xlsm bytes renamed .xlsx as macroNotAllowed and leaves no staged file
ExcelFileGate rejects legacy .xls as extensionNotXlsx and leaves no staged file
ExcelFileGate rejects legacy bytes renamed .xlsx as passwordProtectedOrLegacy and leaves no staged file
ExcelFileGate rejects corrupt as corruptOrInvalidXlsx and leaves no staged file
ExcelFileGate rejects encrypted as passwordProtectedOrLegacy and leaves no staged file
ExcelFileGate rejects zip bomb as zipBombOrOversized and leaves no staged file
ExcelFileGate rejects external link as externalLinksNotAllowed and leaves no staged file
ExcelFileGate rejects .csv as extensionNotXlsx and leaves no staged file
ExcelFileGate rejects no extension as extensionNotXlsx and leaves no staged file
ExcelFileGate rejects zero bytes as fileEmpty and leaves no staged file
ExcelFileGate rejects plain text named .xlsx as corruptOrInvalidXlsx and leaves no staged file
ExcelFileGate rejects parent-dir entry name as corruptOrInvalidXlsx and leaves no staged file
ExcelFileGate rejects backslash entry name as corruptOrInvalidXlsx and leaves no staged file
ExcelFileGate rejects absolute entry name as corruptOrInvalidXlsx and leaves no staged file
ExcelFileGate rejects missing xl/workbook.xml as corruptOrInvalidXlsx and leaves no staged file
ExcelFileGate a zip-bomb entry that lies about its size is caught while inflating
ExcelFileGate a changed byte in a stored part fails the CRC check
ExcelFileGate a zip with an encrypted entry is refused
ExcelFileGate a file over maxFileBytes is refused before it is fully copied
ExcelFileGate more entries than maxZipEntries is refused
ExcelFileGate an inspection that runs too long is killed, refused and cleaned up
ExcelFileGate an inspector that throws fails closed and is cleaned up
ExcelFileGate every normal S17 workbook fixture passes
```

**Green (final, fresh run):**

| Command | Result |
|---|---|
| `flutter pub get --enforce-lockfile` | exit 0 |
| `flutter analyze` | `No issues found!` |
| `flutter test` (3 runs) | `00:10 +215: All tests passed!` each time (179 before, +36) |
| `dart format --output=none --set-exit-if-changed .` | `Formatted 103 files (0 changed)` |
| core `dart analyze --fatal-infos` | `No issues found!` |
| core `dart test` | `00:02 +182: All tests passed!` |
| `dart run tool/guard_no_network.dart` | `Telemetry guard passed (51 Dart file(s), 2 pubspec(s), 2 lockfile(s) scanned).` exit 0 |
| `dart run tool/guard_data_files.dart` | `Data-file guard passed (226 candidate path(s) checked, 20 ignore self-check(s) passed).` exit 0 |
| leftover `/tmp/finsoft_*` folders | 0 |

**CI:** not observable from this session.

## 4) Decisions made

All are recorded under D-033.
- **`Isolate.spawn` + kill, not `Isolate.run`.** The prompt's spec mentions `Isolate.run(...).timeout(...)`, but its hard rule requires killing the worker. The hard rule wins, because `Isolate.run` keeps running after a timeout.
- **The size limit is enforced during the copy too.** `maxBytes` stops the copy early, so a multi-GB file is never fully copied. The in-worker size check stays as the authoritative check on the copy.
- **Every entry is inflated and verified**, not just `[Content_Types].xml` and `xl/workbook.xml`. Otherwise a zip-bomb entry with a falsified header that is not one of those parts would pass the gate. The test with the falsified bomb header proves this is caught (`size_mismatch`). Inflation is capped at each entry's declared size, so at most 50 MB is ever produced. Only the three parts that are scanned stay in memory.
- **Extra refusals beyond the prompt's list, all fail closed:** zip-level encrypted entries (`passwordProtectedOrLegacy`); zip64 or multi-disk archives; duplicate entry names; `.` path segments, `:` and NUL characters; CRC mismatch; an entry shorter than declared; and external links declared through `<externalReferences>` or a relationship, not only through the `externalLinks/` folder.
- **Worker errors carry the exception type only.** Exception messages can contain file content or paths, and logs must never hold them.
- **Staged copies keep the original extension in lowercase** (`<uuid>.xlsx`). Only names this store creates are swept.

## 5) Open questions

1. **Branch.** The prompt says `main`; this session can only push to `claude/ecstatic-ritchie-tnjnv4`.
2. **Limits from my S17 proposal.** The prompt fixed 50 MB uncompressed and 100:1, so those are used. Real FinSoft files must fit inside them; the first real export will tell. All limits are configurable through `ExcelGateConfig`, and S19 will put them in the parser profile and settings.
3. **New codes need Azerbaijani text in S21:** `ExcelGateFailureCode` (11 values) and `FileStoreFailureCode` (5 values).

## 6) Next step

S19 Parser profile and Excel sales source. Not started.
