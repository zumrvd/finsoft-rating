# S04 Report: Name Key and Azerbaijani Collation

## 1) Done
Implemented pure-Dart Unicode NFC normalization, control/invisible character stripping, display-name cleaning (`normalizeDisplayName` / `isDisplayNameTooLong`), deterministic matching key (`buildNameKey`), and 32-letter Azerbaijani alphabet collation (`AzerbaijaniCollation`) inside `packages/rating_core` in commit `492be12` (`"S04: Name key and Azerbaijani collation"`), with zero new dependencies, zero Flutter/IO/network imports, and zero user-facing text:

- **Unicode NFC & Control Stripping (`packages/rating_core/lib/src/names/unicode_nfc.dart`):** Implemented pure-Dart `toNfc` (canonical decomposition, canonical combining class ordering, and UAX #15 canonical composition for Azerbaijani, Turkish, Latin-1 Supplement, Latin Extended-A, Romanian comma-below `Ș/ș`/`Ț/ț`, and multi-mark `Ḉ/ḉ` sequences, keeping `i\u0307` uncomposed per Unicode NFC) and `stripInvisibleAndControl` (removing `\u200B`, `\u200C`, `\u200D`, `\uFEFF`, `< 0x20`, `0x7F`, and converting `\u00A0` / `\u202F` to `' '`).
- **Name Normalizer & Key (`packages/rating_core/lib/src/names/name_normalizer.dart`):** Defined `maxEmployeeNameLength = 100`, `normalizeDisplayName` (strip -> NFC -> trim -> collapse `\s+` without silent truncation), `isDisplayNameTooLong` (`normalized.runes.length > 100`), and `buildNameKey` (folding `I`, `İ`, `ı`, `i`, and `i\u0307` to `'i'` while never folding `Ə/E`, `Ö/O`, `Ü/U`, `Ş/S`, `Ç/C`, `Ğ/G`).
- **Azerbaijani Collation (`packages/rating_core/lib/src/names/azerbaijani_collation.dart`):** Implemented `abstract final class AzerbaijaniCollation` with `static int compare(String a, String b)` using the exact 32-letter Azerbaijani order (`A B C Ç D E Ə F G Ğ H X I İ J K Q L M N O Ö P R S Ş T U Ü V Y Z`, with dotless `I/ı` before dotted `İ/i`), `1000 + codePoint` weights for non-alphabet characters, shorter-prefix-first ordering, and normalized code-unit tie-breaker `normA.compareTo(normB)` for a strict total order.
- **Exports, Tests & Coverage:** Exported all new public APIs from `packages/rating_core/lib/rating_core.dart`. Added 22 new unit tests across 3 test files under `packages/rating_core/test/names/` (58 total tests passing in `packages/rating_core`), achieving 100.0% line coverage (`89/89`) and 100.0% recorded branch hit rate (`36/36` `BRDA` entries) on `lib/src/names/`.
- **Docs:** Added `D-017` and `D-018` to `DECISIONS.md`, ticked `S04` in `PROGRESS.md`, and set `Current step: S05`.

### Plain-language explanations of new files
- `packages/rating_core/lib/src/names/unicode_nfc.dart`: Converts decomposed Latin and Azerbaijani character sequences into standard Unicode NFC form and removes hidden control or zero-width characters so visually identical names from Excel match consistently. It implements canonical decomposition, combining-mark reordering, and recomposition in pure Dart with zero external dependencies.
- `packages/rating_core/lib/src/names/name_normalizer.dart`: Cleans raw employee names for display, checks whether a normalized name exceeds the 100-rune limit without silently cutting text off, and builds deterministic matching keys. It treats all `I`/`İ`/`ı`/`i` forms as one letter for matching while strictly keeping Azerbaijani letters like `Ə`, `Ö`, `Ü`, `Ş`, `Ç`, and `Ğ` distinct from ASCII letters.
- `packages/rating_core/lib/src/names/azerbaijani_collation.dart`: Sorts employee names according to the 32-letter Azerbaijani alphabet, placing dotless `I/ı` before dotted `İ/i` and non-alphabet characters after `Z` by Unicode code point. It falls back to normalized code-unit order on primary-weight ties so sorting is always deterministic.
- `packages/rating_core/test/names/unicode_nfc_test.dart`: Verifies NFD-to-NFC composition for Azerbaijani and Latin letters, combining-mark reordering, keeping `i\u0307` uncomposed in NFC, idempotence, and control/zero-width/NBSP stripping.
- `packages/rating_core/test/names/name_normalizer_test.dart`: Verifies whitespace/control normalization, the 100-rune length check (including astral runes) with zero silent truncation, `I/İ/ı/i` key folding, and non-folding of `Ə/Ö/Ü/Ş/Ç/Ğ`.
- `packages/rating_core/test/names/azerbaijani_collation_test.dart`: Verifies the exact 32-letter uppercase and lowercase sort order, prefix and case tie-breakers, unknown-character ordering after `Z`, strict total-order axioms, and the 7 zero-sale mock employees from BLUEPRINT Section 11.

## 2) Files created or changed
- Created:
  - `packages/rating_core/lib/src/names/unicode_nfc.dart`
  - `packages/rating_core/lib/src/names/name_normalizer.dart`
  - `packages/rating_core/lib/src/names/azerbaijani_collation.dart`
  - `packages/rating_core/test/names/unicode_nfc_test.dart`
  - `packages/rating_core/test/names/name_normalizer_test.dart`
  - `packages/rating_core/test/names/azerbaijani_collation_test.dart`
- Modified:
  - `packages/rating_core/lib/rating_core.dart`
  - `DECISIONS.md`
  - `PROGRESS.md`

## 3) Commands run and their results
1. **Pre-flight checks:**
   - `git status` & `git log --oneline -5`: branch `main`, clean working tree, latest commit `ce172f8 S03: Money type and strict parser`.
   - `flutter analyze`: exit `0` (`No issues found! (ran in 2.4s)`).
   - `flutter test`: exit `0` (`00:01 +14: All tests passed!`).
   - `dart run tool/guard_no_network.dart`: exit `0` (`No-network guard passed (7 Dart file(s), 2 pubspec(s) scanned).`).
   - `dart run tool/guard_data_files.dart`: exit `0` (`Data-file guard passed (61 candidate path(s) checked, 20 ignore self-check(s) passed).`).
   - `dart analyze --fatal-infos packages/rating_core`: exit `0` (`No issues found!`).
   - `Push-Location "packages/rating_core"; dart test`: exit `0` (`00:00 +36: All tests passed!`).
2. **Coverage measurement (in `packages/rating_core`):**
   - `dart test --coverage=coverage --branch-coverage`: exit `0` (`00:04 +58: All tests passed!`).
   - `dart run coverage:format_coverage --lcov --in=coverage --out=coverage/lcov.info --report-on=lib --packages=.dart_tool/package_config.json`: exit `0`.
   - LCOV summary (`lib/src/names/`):
     - `lib/src/names/unicode_nfc.dart`: `LF:51`, `LH:51` (100.0% lines); `22/22` `BRDA` branches hit (100.0%).
     - `lib/src/names/name_normalizer.dart`: `LF:20`, `LH:20` (100.0% lines); `9/9` `BRDA` branches hit (100.0%).
     - `lib/src/names/azerbaijani_collation.dart`: `LF:18`, `LH:18` (100.0% lines); `5/5` `BRDA` branches hit (100.0%).
     - **Total (`lib/src/names/`):** `89/89` lines (100.0%) and `36/36` recorded `BRDA` entries hit (100.0%).
3. **Final verification after last edit (`DECISIONS.md` / `PROGRESS.md`):**
   - `Get-ChildItem -Path "packages/rating_core/lib" -Filter "*.dart" -Recurse | Select-String -Pattern "package:flutter|dart:io|dart:ui"`: exit `0`, no matches.
   - In `packages/rating_core`:
     - `dart pub get --enforce-lockfile`: exit `0` (`Got dependencies!`).
     - `dart analyze --fatal-infos`: exit `0` (`No issues found!`).
     - `dart format --output=none --set-exit-if-changed .`: exit `0` (`Formatted 17 files (0 changed) in 0.07 seconds.`).
     - `dart test`: exit `0` (`00:00 +58: All tests passed!`, 58 tests).
   - In repo root:
     - `flutter analyze`: exit `0` (`No issues found! (ran in 2.3s)`).
     - `flutter test`: exit `0` (`00:01 +14: All tests passed!`, 14 tests).
     - `dart run tool/guard_no_network.dart`: exit `0` (`No-network guard passed (10 Dart file(s), 2 pubspec(s) scanned).`).
     - `dart run tool/guard_data_files.dart`: exit `0` (`Data-file guard passed (67 candidate path(s) checked, 20 ignore self-check(s) passed).`).
4. **Post-commit git verification:**
   - `git commit -m "S04: Name key and Azerbaijani collation"`: pre-commit hook passed (`Data-file guard passed (9 candidate path(s) checked, 20 ignore self-check(s) passed).`, `No-network guard passed (10 Dart file(s), 2 pubspec(s) scanned).`); committed `[main 492be12] S04: Name key and Azerbaijani collation`.
   - `git diff --stat HEAD~1`: 9 files changed (`DECISIONS.md`, `PROGRESS.md`, `packages/rating_core/lib/rating_core.dart`, `packages/rating_core/lib/src/names/*`, `packages/rating_core/test/names/*`; nothing under `lib/`, `tool/`, or `documents/`).
   - `git status`: `On branch main`, `nothing to commit, working tree clean`.

## 4) Decisions made
- **D-017:** Pure-Dart Unicode NFC scope (Latin-1 Supplement, Latin Extended-A, Romanian comma-below `Ș/ș`/`Ț/ț`, and multi-mark `Ḉ/ḉ` with `U+0300`..`U+0331` CCC ordering; `i+\u0307` stays `i\u0307` in `toNfc`), `maxEmployeeNameLength = 100` runes without silent truncation, and `buildNameKey` folding (`I/İ/ı/i` and `i+\u0307` to `'i'`; `Ə/Ö/Ü/Ş/Ç/Ğ` never auto-folded). Confirmed.
- **D-018:** Azerbaijani 32-letter collation order (`I/ı` before `İ/i`) with `1000 + codePoint` weights for unknown/non-alphabet characters, shorter-prefix-first tie-breaking, and normalized UTF-16 code-unit comparison (`normA.compareTo(normB)`) as a deterministic secondary tie-breaker. Confirmed.

## 5) Open questions
None.

## 6) Next step
S05 Domain types
