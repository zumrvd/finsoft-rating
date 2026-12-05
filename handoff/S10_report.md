# S10 Report — Property-based tests and M1 coverage check

## 1) Done

- Added pinned dev dependency `glados: 1.1.7` (with updated `pubspec.lock`) to `packages/rating_core` without altering runtime dependencies or root `pubspec.yaml`.
- Implemented deterministic `glados` property-based tests (with fixed `ExploreConfig` seeds) for:
  - `Money` arithmetic (`a + b == b + a`, `(a + b) - b == a`, `a + (-a) == Money.zero`), `MoneyParser(MoneyFormat.plain).parseText(m.toCanonicalString())` round-trip across `[-10^12, 10^12]`, and `compareTo` antisymmetry/transitivity (`test/properties/money_properties_test.dart`).
  - `toNfc`, `normalizeDisplayName`, and `buildNameKey` idempotence, `I`/`İ`/`ı`/`i` substitution preservation, non-folding of `Ə/E`, `Ö/O`, `Ü/U`, `Ş/S`, `Ç/C`, `Ğ/G`, and `AzerbaijaniCollation.compare` antisymmetry/transitivity (`test/properties/names_properties_test.dart`).
  - `buildRanking` sum conservation, permutation invariance, split invariance, zero-amount invariance (`flagZeroAmounts: false`, `canExport` staying `true`), row accounting, dual-path parity, competition ranks, bottom zero-sale active employee ordering, and exclusion of zero-sale inactive employees across generated `1..20` employee rosters and `0..100` mixed rows (`test/properties/ranking_properties_test.dart`).
- Fixed a real idempotence edge case uncovered by `glados` in `buildNameKey` (`lib/src/names/name_normalizer.dart`): dotless `ı` followed by a combining mark (e.g., `ı\u0306`) now re-normalizes through `toNfc` at the end of `buildNameKey` (`ı\u0306` -> `ĭ`) so `buildNameKey(buildNameKey(s)) == buildNameKey(s)` holds across all inputs, and added a regression test in `test/names/name_normalizer_test.dart`.
- Verified M1 LCOV line and branch coverage (`100%` overall lines and branches across `packages/rating_core/lib`, including `100%` lines and branches on `money/`, `ranking/`, and `reconcile/`), removed temporary `coverage/` output before committing, updated `DECISIONS.md` (`D-025`) and `PROGRESS.md` (`Current step: S11`), and committed `"S10: Property-based tests"` (`4e41316`) on `main`.

## 2) Files created or changed

### New files (with plain-English explanations)
- `packages/rating_core/test/properties/money_properties_test.dart` — Uses `glados` with deterministic seeds to generate hundreds of `Money` values across `[-10^12, 10^12]` (and safe arithmetic bounds up to `±10^18 / 2`) using `bigIntInRange` to avoid a 64-bit integer-range bug in `glados`'s `intInRange`. It verifies commutative and invertible addition, additive inverses, exact canonical string round-trips through `MoneyParser`, and strict total-order laws (`compareTo` and comparison operators).
- `packages/rating_core/test/properties/names_properties_test.dart` — Generates deterministic randomized strings mixing Azerbaijani letters, combining diacritical marks, ASCII, digits, punctuation, and invisible characters. It verifies NFC and `buildNameKey` idempotence, `AzerbaijaniCollation` antisymmetry and transitivity, equivalence of `I`/`İ`/`ı`/`i` substitutions in `buildNameKey`, and strict non-equivalence when replacing `Ə`, `Ö`, `Ü`, `Ş`, `Ç`, or `Ğ` with ASCII letters.
- `packages/rating_core/test/properties/ranking_properties_test.dart` — Generates deterministic `1..20` active/inactive employee rosters with aliases and `0..100` mixed sales rows (multiple approved/excluded statuses, alternate dates, blank rows, positive and zero amounts). It verifies all four Blueprint Section 11 properties (sum conservation, permutation invariance, split invariance, and zero-amount invariance with `canExport` staying `true`) alongside row accounting, dual-path parity, competition ranking, zero-sale bottom ordering, and inactive zero-sale exclusion.

### Modified files
- `packages/rating_core/pubspec.yaml` — Added pinned `glados: 1.1.7` under `dev_dependencies`.
- `packages/rating_core/pubspec.lock` — Updated lockfile for `glados: 1.1.7` (`characters: 1.4.1`, `web: 1.1.1`).
- `packages/rating_core/lib/src/names/name_normalizer.dart` — Applied `toNfc` to `buildNameKey`'s output buffer so folded `ı` + combining marks compose into canonical NFC on the first pass.
- `packages/rating_core/test/names/name_normalizer_test.dart` — Added regression test for `buildNameKey('\u0131\u0306')` -> `'\u012D'` and idempotence.
- `DECISIONS.md` — Recorded `D-025` (`glados: 1.1.7` dev dependency and `buildNameKey` NFC normalization fix).
- `PROGRESS.md` — Checked off `S10` and updated `Current step: S11`.

## 3) Commands run and their results

- `Set-Location packages/rating_core; dart test --coverage=coverage --branch-coverage; dart run coverage:format_coverage --lcov --in=coverage --out=coverage/lcov.info --report-on=lib --check-ignore`: **Exited 0** (`+143: All tests passed!`).
  - LCOV coverage summary parsed from `packages/rating_core/coverage/lcov.info`:
    - `OVERALL (lib)`: lines `1142/1142 (100%)`, branches `435/435 (100%)` (threshold `>= 95%` lines)
    - `lib/src/money/`: lines `162/162 (100%)`, branches `102/102 (100%)` (threshold `100%`)
    - `lib/src/ranking/`: lines `64/64 (100%)`, branches `19/19 (100%)` (threshold `100%`)
    - `lib/src/reconcile/`: lines `140/140 (100%)`, branches `54/54 (100%)` (threshold `100%`)
    - Remaining modules: `domain/` `250/250` lines (`100%`) & `102/102` branches (`100%`); `names/` `89/89` lines (`100%`) & `36/36` branches (`100%`); `validation/` `437/437` lines (`100%`) & `122/122` branches (`100%`).
  - Temporary `packages/rating_core/coverage/` folder was deleted after reading metrics.
- `Set-Location packages/rating_core; dart pub get --enforce-lockfile; dart analyze --fatal-infos; dart format --output=none --set-exit-if-changed .; dart test`: **Exited 0** (`No issues found!`, `Formatted 39 files (0 changed)`, `+143: All tests passed!`).
- `flutter pub get --enforce-lockfile; flutter analyze; flutter test; dart run tool/guard_no_network.dart; dart run tool/guard_data_files.dart`: **Exited 0** (`No issues found!`, `+14: All tests passed!`, `No-network guard passed (22 Dart file(s), 2 pubspec(s) scanned).`, `Data-file guard passed (89 candidate path(s) checked, 20 ignore self-check(s) passed).`).
- `git commit -m "S10: Property-based tests"; git diff --stat HEAD~1; git status`: **Exited 0** (committed `[main 4e41316] S10: Property-based tests`; `9 files changed, 951 insertions(+), 3 deletions(-)` solely within `packages/rating_core`, `DECISIONS.md`, and `PROGRESS.md`; `nothing to commit, working tree clean`).

## 4) Decisions made

- **`D-025`**: Pinned `glados: 1.1.7` as a `dev_dependency` in `packages/rating_core/pubspec.yaml` for deterministic property-based testing (`ExploreConfig` with fixed seeds), and normalized `buildNameKey`'s output with `toNfc` after folding `I/İ/ı/i` so `ı` + combining marks (such as `ı\u0306` -> `ĭ`) compose consistently on the first pass and preserve idempotence.

## 5) Open questions

- None.

## 6) Next step

S11 Python reference and differential test
