STEP S04 of 36: Name key and Azerbaijani collation (rating_core)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S03 built `Money` and `MoneyParser` inside `packages/rating_core`. This step builds the Azerbaijani name normalization (`nameKey`) and Azerbaijani alphabet collation (`AzerbaijaniCollation`) inside `packages/rating_core`. Employee matching, duplicate detection, and ranking tie-breakers all depend on this. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md, and the blueprint sections on ranking rules (the subsection on names and Azerbaijani sorting), interface (employee name length rule), and testing (coverage targets). Use section names, not numbers.

GOAL
Deterministic `nameKey`, Azerbaijani alphabet comparator (`AzerbaijaniCollation`), and clean-name helper (`normalizeDisplayName`), fully unit-tested in `packages/rating_core`. No UI, no files, no database, no user-facing text.

HARD RULES FOR THIS STEP
- Pure Dart in `packages/rating_core/lib`: no Flutter, no `dart:io`, no network. Only `dart:core`.
- No new runtime or dev dependencies. Implement Unicode NFC normalization for Latin combining sequences and Azerbaijani characters in pure Dart (explicit canonical decomposition/composition tables for Latin/combining marks used in Azerbaijani/Turkish/European names). Log the exact scope in DECISIONS.md.
- `nameKey` MUST fold ONLY `I`, `İ`, `ı`, `i` as one letter (and standard ASCII/Latin case). It MUST NEVER fold `Ə/E`, `Ö/O`, `Ü/U`, `Ş/S`, `Ç/C`, `Ğ/G` automatically.
- Never silently truncate a name; expose `isDisplayNameTooLong` so callers can reject/flag oversized names explicitly.
- No user-facing text anywhere in `packages/rating_core/lib`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S03 ticked and `"Current step: S04"`. Tree must be clean and branch must be `main`. If not, stop and report.
2. In repo root run `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart`. In `packages/rating_core` run `dart analyze --fatal-infos` and `dart test`. All must pass before starting.

FILES TO CREATE OR CHANGE (all under packages/rating_core except docs)
- `packages/rating_core/lib/src/names/unicode_nfc.dart`
- `packages/rating_core/lib/src/names/name_normalizer.dart`
- `packages/rating_core/lib/src/names/azerbaijani_collation.dart`
- `packages/rating_core/lib/rating_core.dart` (export new public types/functions)
- `packages/rating_core/test/names/unicode_nfc_test.dart`
- `packages/rating_core/test/names/name_normalizer_test.dart`
- `packages/rating_core/test/names/azerbaijani_collation_test.dart`

SPECIFICATION

1) Unicode NFC & control stripping (`unicode_nfc.dart`)
- `String toNfc(String input)`: converts decomposed sequences (NFD/combining marks such as `I`+`\u0307` -> `İ`, `A`+`\u0308` -> `Ä`, `O`+`\u0308` -> `Ö`, `U`+`\u0308` -> `Ü`, `C`+`\u0327` -> `Ç`, `S`+`\u0327` -> `Ş`, `G`+`\u0306` -> `Ğ`, and lowercase `o`+`\u0308` -> `ö`, `u`+`\u0308` -> `ü`, `c`+`\u0327` -> `ç`, `s`+`\u0327` -> `ş`, `g`+`\u0306` -> `ğ`, `a`+`\u0308` -> `ä`, etc., with canonical combining class ordering and canonical recomposition) into NFC. Note: per standard Unicode NFC, lowercase `i` + `\u0307` has no single precomposed code point and stays `i\u0307` in `toNfc` (handled in `buildNameKey` below).
- `String stripInvisibleAndControl(String input)`: removes zero-width characters (`\u200B`, `\u200C`, `\u200D`, `\uFEFF`), converts NBSP (`\u00A0`) and NNBSP (`\u202F`) to regular space `' '`, and strips ASCII control chars (`< 0x20`, `0x7F`).

2) Name normalizer (`name_normalizer.dart`)
- `const int maxEmployeeNameLength = 100;` (aligned with the Employees validation rule in the blueprint).
- `String normalizeDisplayName(String raw)`: runs `stripInvisibleAndControl` -> `toNfc` -> `.trim()` -> collapses inner whitespace (`\s+` -> single `' '`). Never silently truncates.
- `bool isDisplayNameTooLong(String normalized)`: returns `normalized.runes.length > maxEmployeeNameLength`.
- `String buildNameKey(String raw)`:
  1. Run `normalizeDisplayName(raw)`.
  2. Fold case per character:
     - `I` (`U+0049`), `İ` (`U+0130`), `ı` (`U+0131`), `i` (`U+0069`) all map to `'i'`.
     - If `'i'` (or folded `I`) is immediately followed by combining dot above (`\u0307`), drop that combining `\u0307` so `"i\u0307lkin"` and `"I\u0307lkin"` both produce `"ilkin"`.
     - Explicit Azerbaijani uppercase -> lowercase (`Ə`->`ə`, `Ç`->`ç`, `Ş`->`ş`, `Ğ`->`ğ`, `Ö`->`ö`, `Ü`->`ü`), plus standard ASCII `A-Z` -> `a-z`.
  3. Never fold `ə` to `e`, `ö` to `o`, `ü` to `u`, `ş` to `s`, `ç` to `c`, `ğ` to `g`.

3) Azerbaijani alphabet collation (`azerbaijani_collation.dart`)
- Exact uppercase alphabet order (32 letters):
  `A B C Ç D E Ə F G Ğ H X I İ J K Q L M N O Ö P R S Ş T U Ü V Y Z`
- `final class AzerbaijaniCollation`:
  - `static int compare(String a, String b)`:
    1. Normalize both with `normalizeDisplayName` (which includes `toNfc`).
    2. Compare rune by rune using primary weight:
       - Case-folded Azerbaijani alphabet position `0..31` (`A/a` = 0, `B/b` = 1, `C/c` = 2, `Ç/ç` = 3, `D/d` = 4, `E/e` = 5, `Ə/ə` = 6, `F/f` = 7, `G/g` = 8, `Ğ/ğ` = 9, `H/h` = 10, `X/x` = 11, `I/ı` = 12, `İ/i` = 13, `J/j` = 14, `K/k` = 15, `Q/q` = 16, `L/l` = 17, `M/m` = 18, `N/n` = 19, `O/o` = 20, `Ö/ö` = 21, `P/p` = 22, `R/r` = 23, `S/s` = 24, `Ş/ş` = 25, `T/t` = 26, `U/u` = 27, `Ü/ü` = 28, `V/v` = 29, `Y/y` = 30, `Z/z` = 31). Note carefully: in collation order, `I/ı` (dotless) precedes `İ/i` (dotted), whereas in `buildNameKey` all four fold to `'i'` for matching. Document this distinction explicitly.
       - Non-Azerbaijani characters (spaces, digits, punctuation, unknown Unicode) get weight `1000 + codePoint` so known letters sort deterministically and unknown characters sort after by code point.
       - If all shared runes have equal primary weights and one normalized string is shorter, the shorter string sorts first.
    3. If primary weights are equal across the whole normalized string, apply deterministic secondary tie-breaker `normA.compareTo(normB)` (code-unit order on normalized strings) so `compare` is a strict total order (`compare(a, b) == 0` iff normalized strings are identical).
  - Omit unused optional helpers unless directly tested (every public function must have unit tests and 100% line coverage).

TESTS (package:test, English descriptions, use \u escapes for non-ASCII combining marks and NBSP)
- `unicode_nfc_test.dart`: NFD->NFC for `İ`, `Ö`, `Ü`, `Ç`, `Ş`, `Ğ` (upper and lower where applicable), `i\u0307` staying `i\u0307`, multiple combining marks (canonical combining class reordering), already-NFC idempotence, control/zero-width/NBSP/NNBSP stripping.
- `name_normalizer_test.dart`: `"ILKIN"` == `"İlkin"` == `"ilkin"` == `"I\u0307lkin"` == `"i\u0307lkin"` == `"ılkın"` via `buildNameKey`; `"  Nigar   \u00A0 Əliyeva\u200B  "` -> `"Nigar Əliyeva"`; `isDisplayNameTooLong` false at 100 runes and true at 101 runes (no silent truncation); proves `Ə` != `E`, `Ö` != `O`, `Ü` != `U`, `Ş` != `S`, `Ç` != `C`, `Ğ` != `G` in `buildNameKey`.
- `azerbaijani_collation_test.dart`: verifies exact 32-letter sort order (`Ç` after `C`, `Ə` after `E`, `Ğ` after `G`, `X` after `H`, `I` before `İ`, `Q` after `K`, `Ö` after `O`, `Ş` after `S`, `Ü` after `U`), case-insensitivity on primary order with deterministic secondary tie-breaker (`"A"` vs `"a"`), shorter-prefix-first (`"Əli"` before `"Əli Məmmədov"`), unknown characters after `Z` by code point, strict total-order reflexivity/antisymmetry/transitivity, and specifically sorts the 7 zero-sale mock employees from BLUEPRINT Section 11 (`Çinarə`, `Leyla`, `Orxan`, `Ramin`, `Şəfa`, `Tural`, `Ülvi`).

COVERAGE
Measure line and branch coverage on `lib/src/names/` with `dart test --coverage=coverage --branch-coverage` and `dart run coverage:format_coverage --lcov --in=coverage --out=coverage/lcov.info --report-on=lib --packages=.dart_tool/package_config.json`; report percentages (target 100% line coverage on `lib/src/names/`).

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-017`: Pure-Dart Unicode NFC scope, `maxEmployeeNameLength = 100` (no silent truncation), and `nameKey` folding rule (`I/İ/ı/i` and `i+\u0307` folded together; `Ə/Ö/Ü/Ş/Ç/Ğ` never auto-folded). Confirmed.
  - `D-018`: Azerbaijani 32-letter collation order (`I/ı` before `İ/i`) with deterministic code-point tie-breaker for unknown characters and normalized code-unit secondary tie-breaker. Confirmed.
- `PROGRESS.md`: tick S04 only after all acceptance checks pass; set `"Current step: S05"`.
- Doc comments (English) on every public class, constant, and function.

DO NOT
Add any runtime or dev dependencies. Touch anything under `lib/` (app), `tool/`, or `documents/`. Start S05.

ACCEPTANCE (paste each command's result in the report)
- In `packages/rating_core`: `dart analyze --fatal-infos`, `dart test` (state test count), `dart format --output=none --set-exit-if-changed .`, `dart pub get --enforce-lockfile` all pass.
- In repo root: `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` all pass.
- Search for `package:flutter|dart:io|dart:ui` in `packages/rating_core/lib` returns nothing.
- Coverage of `lib/src/names/` reported.
- `git diff --stat HEAD~1` shows changes only under `packages/rating_core`, `DECISIONS.md`, `PROGRESS.md`.
- `git status` is clean after one commit `"S04: Name key and Azerbaijani collation"` on branch `main`.

Now write your 5-line plan, do the step, and write the full report (matching AGENTS.md's report format) to `handoff/S04_report.md` (and also reply with a brief confirmation in chat).
