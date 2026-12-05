# Step S07 Report — Ranking v1 (`rating_core`)

## 1) Done
- Implemented `buildRanking`, `rankValidatedDay`, and `computeGroupedRanking` in `packages/rating_core/lib/src/ranking/ranking_builder.dart`:
  - `buildRanking` calls `validateDay`, returns a fail-closed `RankingResult` with empty `rankedRows` and `reconciliation: null` if `validated.hasBlockingIssues` is `true`, and otherwise delegates to `rankValidatedDay`.
  - `rankValidatedDay` invokes `computeGroupedRanking` and returns `RankingResult` with `runDate: validated.effectiveDate`, `issues`, `statusExclusionCounts`, and `reconciliation: null` (leaving `canExport == false` until S08).
  - `computeGroupedRanking` sums exact integer `Money` minor units and `approvedRowCount` per `employeeId` (preserving `MoneyOverflowException` protection via `Money.+`), appends active zero-sale roster employees when `settings.allowZeroSaleActiveEmployees` is `true`, excludes inactive employees unless they have approved sales, sorts by `total` descending -> `AzerbaijaniCollation.compare` ascending -> `employeeId` ascending, and assigns competition ranks (`1, 2, 2, 4`), returning an unmodifiable list using canonical `Employee.fullName`.
- Exported `src/ranking/ranking_builder.dart` from `packages/rating_core/lib/rating_core.dart`.
- Added unit tests in `packages/rating_core/test/ranking/ranking_builder_test.dart` covering multi-row positive/negative summation, `MoneyOverflowException` overflow propagation, canonical roster display spelling on case/alias matches, `1, 2, 2, 4` competition ranking with Azerbaijani collation (`Ç`, `Ə`, `I` vs `İ`, `Ö`, `Ş`, `Ü`), zero-sale active employee bottom rank and toggle (`allowZeroSaleActiveEmployees: false`), all-zero empty file, empty roster + empty file, inactive employee inclusion/exclusion, blocking validation short-circuit, `employeeId` tie-breaker, unmodifiable output lists, and unknown `employeeId` guard in `computeGroupedRanking`.
- Measured 100.0% line coverage (`58/58` lines) and 100.0% branch coverage (`19/19` branches) on `packages/rating_core/lib/src/ranking/ranking_builder.dart`.
- Recorded `D-022` in `DECISIONS.md`, ticked `S07` and updated `Current step: S08` in `PROGRESS.md`, and committed `"S07: Ranking v1"` on `main` (`e307861`).

## 2) Files created or changed
- **Created** `packages/rating_core/lib/src/ranking/ranking_builder.dart`: Implements the pure-Dart primary ranking functions (`buildRanking`, `rankValidatedDay`, and `computeGroupedRanking`) using integer `Money` sums, canonical `Employee.fullName` spelling, Azerbaijani alphabetical tie-breaking, and `1, 2, 2, 4` competition ranks. It leaves `reconciliation` as `null` so export stays fail-closed until S08 attaches dual-path reconciliation.
- **Created** `packages/rating_core/test/ranking/ranking_builder_test.dart`: Verifies every ranking rule, tie-breaker, zero-sale and inactive-employee edge case, blocking validation behavior, overflow guard, and list immutability using mock Azerbaijani data. It achieves 100% line and 100% branch coverage on `lib/src/ranking/`.
- **Changed** `packages/rating_core/lib/rating_core.dart`: Exported `src/ranking/ranking_builder.dart` as part of the public `rating_core` API.
- **Changed** `DECISIONS.md`: Added `D-022` documenting competition ranking, tie-breakers, zero-sale and inactive-employee handling, and keeping `reconciliation` as `null` until S08.
- **Changed** `PROGRESS.md`: Marked `S07` complete and advanced `Current step: S08`.

## 3) Commands run and their results
- `Set-Location packages/rating_core; dart test --coverage=coverage --branch-coverage` + `dart run coverage:format_coverage --lcov --in=coverage --out=coverage/lcov.info --report-on=lib --check-ignore`:
  - Exit code `0`: All 106 tests passed.
  - Coverage on `packages/rating_core/lib/src/ranking/ranking_builder.dart`: `58/58` lines (`100.0%`), `19/19` branches (`19` `BRDA` entries, `0` uncovered).
- `Set-Location packages/rating_core; dart format --output=none --set-exit-if-changed .; dart analyze --fatal-infos; dart test; dart pub get --enforce-lockfile` (after final edits):
  - Exit code `0`: 31 files formatted (`0` changed), `0` analyzer issues, `106/106` tests passed, lockfile enforced cleanly.
- `flutter analyze; flutter test; dart run tool/guard_no_network.dart; dart run tool/guard_data_files.dart` (after final edits):
  - Exit code `0`: `0` analyzer issues, `14/14` root tests passed, no-network guard passed (`20` Dart files, `2` pubspecs scanned), data-file guard passed (`81` candidate paths checked, `20` ignore self-checks passed).
- Pure Dart check on `packages/rating_core/lib` (`Select-String` for `package:flutter|dart:io|dart:ui|\bDateTime\b|\bdouble\b`):
  - Zero matches in `packages/rating_core/lib/src/ranking/`, and zero matches for `package:flutter`, `dart:io`, `dart:ui`, or `DateTime` anywhere in `packages/rating_core/lib` (the only `\bdouble\b` hits remain `money_parser.dart:141` input parsing and a `unicode_nfc.dart:25` comment).
- `git add packages/rating_core DECISIONS.md PROGRESS.md; git commit -m "S07: Ranking v1"; git diff --stat HEAD~1; git status`:
  - Exit code `0`: Committed `e307861` on `main` (5 files changed under `packages/rating_core`, `DECISIONS.md`, `PROGRESS.md`), working tree clean.

## 4) Decisions made
- **D-022** (Confirmed in `DECISIONS.md`): Competition ranking (`1, 2, 2, 4`) with tie-breakers `total desc -> Azerbaijani alphabet asc -> employee ID asc`; all zero-sale active employees share the bottom rank when `allowZeroSaleActiveEmployees` is `true`; inactive employees appear only if they have approved sales (requiring confirmation); `reconciliation` stays `null` until S08 so export remains fail-closed.

## 5) Open questions
- None.

## 6) Next step
S08 Second computation path and reconciliation
