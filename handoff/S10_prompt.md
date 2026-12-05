STEP S10 of 36: Property-based tests and M1 coverage check (rating_core)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S09 locked the known-answer blueprint tests. This step adds property-based tests using `glados` inside `packages/rating_core` to hammer `Money`, `nameKey`, `AzerbaijaniCollation`, and `buildRanking` across hundreds of randomized valid and adversarial inputs, and verifies the M1 core coverage gate (>=95% overall line coverage, 100% branch coverage on money parsing, ranking, and reconciliation). Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md, and the blueprint sections on testing and acceptance (property-based tests with `glados` and coverage thresholds). Use section names, not numbers.

GOAL
Deterministic property-based test suites with `glados` proving core mathematical, collation, and reconciliation invariants across generated inputs, plus verified M1 coverage metrics.

HARD RULES FOR THIS STEP
- Dependency allowance: You MAY add `glados` as a **dev_dependency** in `packages/rating_core/pubspec.yaml`, pinned to an **exact version (no `^`)**, and log the exact version + reason in `DECISIONS.md`. If `glados` conflicts with pinned `test: 1.33.0`, stop and report instead of loosening `test` or skipping tests.
- No new runtime dependencies. No `dart:io`, Flutter, or network in `packages/rating_core/lib`.
- Property tests MUST use deterministic seeds (`ExploreConfig(initialSize: ..., numRuns: ..., random: Random(seed))`) so CI runs are 100% reproducible.
- Never weaken or delete any test or coverage threshold. If any line or critical branch is uncovered, add targeted tests to cover it cleanly.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S09 ticked and `"Current step: S10"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks (`flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart`, `dart analyze --fatal-infos`, `dart test`).

FILES TO CREATE OR CHANGE (under packages/rating_core and docs)
- `packages/rating_core/pubspec.yaml` & `packages/rating_core/pubspec.lock` (pinned `glados` dev dependency)
- `packages/rating_core/test/properties/money_properties_test.dart`
- `packages/rating_core/test/properties/names_properties_test.dart`
- `packages/rating_core/test/properties/ranking_properties_test.dart`

SPECIFICATION

1) `money_properties_test.dart`
- `a + b == b + a` (within safe bounds); `(a + b) - b == a`; `a + (-a) == Money.zero`.
- `MoneyParser(MoneyFormat.plain).parseText(m.toCanonicalString())` always returns `MoneyParseSuccess(m)` for all `m` in `[-10^12, 10^12]`.
- `compareTo` is antisymmetric (`a.compareTo(b).sign == -b.compareTo(a).sign`) and transitive.

2) `names_properties_test.dart`
- `buildNameKey(buildNameKey(s)) == buildNameKey(s)` (idempotence).
- `toNfc(toNfc(s)) == toNfc(s)` (idempotence).
- `AzerbaijaniCollation.compare(a, b).sign == -AzerbaijaniCollation.compare(b, a).sign` (antisymmetry) and transitivity across generated strings mixing Azerbaijani letters (`Ə, İ, ı, Ö, Ü, Ş, Ç, Ğ`), ASCII, digits, and punctuation.
- Replacing `I`/`İ`/`ı`/`i` with one another preserves `buildNameKey`, while replacing `Ə` with `E` (or `Ö` with `O`, `Ü` with `U`, `Ş` with `S`, `Ç` with `C`, `Ğ` with `G`) NEVER equals the original `buildNameKey`.

3) `ranking_properties_test.dart`
Generate arbitrary active/inactive rosters (`1..20` employees) and arbitrary valid/mixed sales rows (`0..100` rows, multiple statuses, positive/zero approved amounts, resolved aliases) with deterministic `ExploreConfig` seeds, proving ALL 4 Blueprint Section 11 properties plus accounting invariants:
- Sum conservation: sum of ranked totals equals sum of approved input amounts (`MoneyAccounting.isBalanced`).
- Permutation invariance: shuffling input rows produces the exact same `rankedRows` and totals.
- Split invariance: splitting one employee's approved sale amount across multiple rows summing to the same `Money` never changes any employee's total, rank, or order (only `approvedRowCount` and `rowsRead`/`approvedCount` increase).
- Zero-amount invariance: adding a zero-amount approved row for an employee (with `flagZeroAmounts: false`) increases only that employee's `approvedRowCount` by `1` without changing any employee's total, rank, or order (`canExport` stays `true`).
- Row accounting always balances; dual computation (grouped map vs sort-then-scan) always agrees; ranks are non-decreasing, equal totals share identical rank, zero-sale active employees all sit at the bottom sharing the last rank, and inactive employees with zero sales never appear.

4) M1 Coverage Gate Check
Run coverage across all of `packages/rating_core/lib`:
- `dart test --coverage=coverage --branch-coverage`
- `dart run coverage:format_coverage --lcov --in=coverage --out=coverage/lcov.info --report-on=lib --check-ignore`
- Parse `coverage/lcov.info` and verify:
  - Overall `packages/rating_core/lib` line coverage `>= 95%`.
  - `lib/src/money/`, `lib/src/ranking/`, `lib/src/reconcile/` line and branch coverage `100%`.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-025`: Dev dependency `glados` (state exact pinned version) added to `rating_core` for deterministic property-based testing. Confirmed.
- `PROGRESS.md`: tick S10 only after all acceptance checks and coverage thresholds pass; set `"Current step: S11"`.

DO NOT
Add `glados` to the root app `pubspec.yaml` or runtime `dependencies:`. Commit `coverage/` artifacts. Touch `lib/` (app), `tool/`, or `documents/`. Start S11.

ACCEPTANCE
- `packages/rating_core`: `dart pub get --enforce-lockfile`, `dart analyze --fatal-infos`, `dart test`, `dart format --output=none --set-exit-if-changed .` pass.
- Repo root: `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- Paste exact line and branch coverage summary for `packages/rating_core/lib` and `money/`, `ranking/`, `reconcile/`.
- `git diff --stat HEAD~1` shows changes only in `packages/rating_core`, `DECISIONS.md`, `PROGRESS.md`.
- `git status` clean after commit `"S10: Property-based tests"` on `main`.

Now write your 5-line plan, do the step, and write the full report (matching AGENTS.md's report format) to `handoff/S10_report.md` (and also reply with a brief confirmation in chat).
