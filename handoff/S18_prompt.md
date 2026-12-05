STEP S18 of 36: File gates, copy-first staging, SHA-256, and isolate runner (M3)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S17 created the mock and hostile Excel fixtures inside `test/fixtures/`. This step builds the untrusted file intake pipeline (`FileStore` and `ExcelFileGate`) in `lib/data/files/`: copy-first to a private temp directory, SHA-256 calculation, strict `.xlsx` gate checks (rejecting `.xlsm`, `.xls`, `.csv`, encrypted/OLE files, corrupt zips, macros, external links, oversized files, zip bombs), and an isolate execution wrapper with timeout. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (including the Owner amendments A-001…A-012, which override older entries), and the blueprint sections on reading the FinSoft export (steps 1–3) and security (untrusted `.xlsx` isolate parsing + limits). Use section names, not numbers.

GOAL
Production `FileStore` & `ExcelFileGate` rejecting all hostile fixtures deterministically in an isolated worker with timeout, returning `StagedSpreadsheet(tempCopyPath, sha256, byteSize, entryCount)` on success.

HARD RULES FOR THIS STEP
- Copy-first: NEVER read or parse directly from the user's original source path; copy to a private app temp folder first, compute SHA-256 on the copied bytes, and run all inspection on the copy.
- Fail closed on: extension != `.xlsx`, zero-byte file, file size > `maxFileBytes` (default 10 MB), OLE/CFBF signature (`D0 CF 11 E0` = `.xls` or password-protected encrypted OOXML), non-ZIP magic bytes, corrupt ZIP, total uncompressed ZIP size > `maxUncompressedBytes` (default 50 MB) or compression ratio > `maxCompressionRatio` (default 100:1) or ZIP entry count > `maxZipEntries` (default 2,000), presence of `vbaProject.bin` / macro content types, or `externalLinks/` entries.
- Run ZIP/gate inspection in a worker isolate with a timeout (default 15 seconds, configurable for tests). IMPORTANT: `Isolate.run(...).timeout(...)` does NOT stop the worker — it keeps running. Use `Isolate.spawn` with a `ReceivePort` and call `isolate.kill(priority: Isolate.immediate)` on timeout (put this in a reusable `runInKillableIsolate` helper in `lib/data/isolates/` that S19 reuses), and test that a timed-out worker is actually killed.
- Clean up failed/rejected staged temp files so temp storage does not leak.
- No new dependencies unless strictly needed (`archive` + `crypto` are already available from S13/S17; if `archive` was dev-only in S17, move it to `dependencies:` pinned exact and document). Do not touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S17 ticked and `"Current step: S18"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `lib/application/ports/file_store.dart`
- `lib/data/files/local_file_store.dart`
- `lib/data/excel/excel_file_gate.dart`
- `lib/data/excel/excel_gate_failure.dart`
- `test/data/excel_file_gate_test.dart`

SPECIFICATION

1) `FileStore` (`file_store.dart` + `local_file_store.dart`)
- `stageCopyToPrivateTemp(String sourcePath, {required String tempRootDir})`: copies atomically to a UUID temp filename, computes SHA-256 hex digest, returns `StagedFile(tempPath, sha256, byteSize)`.
- `archiveFileImmutable(String sourcePath, String archiveDir, String targetFileName)`: copies to temp in `archiveDir`, verifies SHA-256 matches, renames without overwriting (`_v2` if needed).
- `deleteTempFile(String tempPath)`: best-effort cleanup on abort/rejection.

2) `ExcelFileGate` (`excel_file_gate.dart`)
- `ExcelGateConfig`: `maxFileBytes = 10 * 1024 * 1024`, `maxUncompressedBytes = 50 * 1024 * 1024`, `maxCompressionRatio = 100`, `maxZipEntries = 2000`, `timeout = Duration(seconds: 15)`.
- `Future<Result<StagedSpreadsheet, AppFailure>> stageAndValidate(String sourcePath, {required String tempRootDir, ExcelGateConfig config = const ExcelGateConfig()})`:
  1. Check extension `.xlsx` (case-insensitive).
  2. Copy-first via `FileStore` + compute SHA-256.
  3. Inside `Isolate.run(...)` with `.timeout(config.timeout)`:
     - Check file size (`1..config.maxFileBytes`).
     - Inspect header magic bytes (`PK\x03\x04` required; `D0 CF 11 E0` -> `passwordProtectedOrLegacy`).
     - Decode ZIP headers safely without blindly expanding huge entries into RAM (stream/check `header.size` and `compressedSize` first, abort before inflating if `totalUncompressed > maxUncompressedBytes` or ratio exceeds `maxCompressionRatio`, and verify actual inflated byte counts while reading required OOXML entries `[Content_Types].xml`, `xl/workbook.xml`).
     - Reject `vbaProject.bin` (`macroNotAllowed`), `xl/externalLinks/` (`externalLinksNotAllowed`), missing `xl/workbook.xml` (`corruptOrInvalidXlsx`), ZIP entry names with `..`, absolute paths or backslashes (`corruptOrInvalidXlsx`).
- Temp staging folder lives under the app's private data folder (`%LOCALAPPDATA%`, A-002), and stale staged files older than 24 h are removed at startup.

TESTS (`excel_file_gate_test.dart`)
Test against S17 fixtures in `test/fixtures/`:
- `finsoft_mock_basic.xlsx` passes with exact non-empty SHA-256 and private temp copy distinct from original path.
- `hostile_macro.xlsm` -> rejected (`extensionNotXlsx` or `macroNotAllowed`; also test renaming a macro file to `.xlsx`!).
- `hostile_legacy.xls` -> rejected.
- `hostile_corrupt.xlsx` -> rejected (`corruptOrInvalidXlsx`).
- `hostile_encrypted.xlsx` -> rejected (`passwordProtectedOrLegacy`).
- `hostile_zip_bomb.xlsx` -> rejected (`zipBombOrOversized`).
- `hostile_external_link.xlsx` -> rejected (`externalLinksNotAllowed`).
- `.csv` temp file -> rejected (`extensionNotXlsx`).
- Oversized file (> configured `maxFileBytes`) and timeout simulation -> rejected cleanly and temp file cleaned up.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-033`: Untrusted `.xlsx` intake enforces copy-first + SHA-256, magic-byte/OOXML/macro/external-link checks, zip-bomb caps (`10 MB` compressed / `50 MB` uncompressed / `100:1` ratio / `2,000` entries), and isolate execution with `15s` timeout. Confirmed.
- `PROGRESS.md`: tick S18 only after all acceptance checks pass; set `"Current step: S19"`.

DO NOT
Implement row parsing (`ParserProfile` / `SalesSource`) or `.xlsx` exporting yet (S19–S20). Touch `packages/rating_core` or `documents/`. Start S19.

ACCEPTANCE
- `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test` (paste all `excel_file_gate_test.dart` results), `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S18: Excel file gates and SHA-256 staging"` on `main`.

Now write your 5-line plan, do the step, write the full report (AGENTS.md format) to `handoff/S18_report.md` BEFORE committing and include it in the step commit (A-011), then reply with a brief confirmation in chat and STOP.
