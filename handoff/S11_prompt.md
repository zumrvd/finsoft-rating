STEP S11 of 36: Python reference oracle and 1,000-dataset differential test (M1 Gate)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S03–S10 built and tested `packages/rating_core`. This final step of Milestone M1 builds an independent Python reference implementation (`tool/reference_check.py`) and runs a 1,000-dataset differential test comparing `rating_core` against the Python oracle row-by-row. Passing S11 closes the M1 Core gate before any database or UI work begins in M2. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md, and the blueprint sections on ranking rules, money safety and validation, testing and acceptance (`tool/reference_check.py` across 1,000 random datasets), and build order and working rules. Use section names, not numbers.

GOAL
Independent `tool/reference_check.py` (using exact integer minor units / `Decimal`, `unicodedata.normalize('NFC', ...)`, and `pandas` if installed or pure Python stdlib) plus a reproducible Dart-to-Python 1,000-dataset differential harness proving 1,000/1,000 exact parity with `rating_core`, plus a negative perturbation self-test (`--self-test` + unit test).

HARD RULES FOR THIS STEP
- `tool/reference_check.py` MUST NOT depend on any network calls at runtime.
- `tool/reference_check.py` MUST implement the validation, `nameKey`, Azerbaijani collation, grouping, ranking, and reconciliation logic independently from the Dart source (never calling Dart from Python).
- **Zero float drift in Python:** Never use Python `float` or `pandas` `float64` on monetary amounts (be careful: `pandas` can coerce empty/NA numeric columns to `float64`; keep sums as Python `int` / `int64` and verify no `float` arithmetic anywhere).
- All 1,000 generated datasets use mock/synthetic employee names and amounts with a fixed seed (`42`).
- Keep `packages/rating_core/lib` pure Dart (`dart:io` stays in `tool/`, NEVER in `packages/rating_core/lib`).
- `tool/run_differential_check.dart` must obey all root `analysis_options.yaml` strict lints (`stdout.writeln`/`stderr.writeln`, never `print`, explicit return types, `prefer_final_locals`).

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S10 ticked and `"Current step: S11"`. Tree clean, branch `main`.
2. Check local Python environment (`python --version` or `py -3 --version`, and whether `pandas` is installed) and run all Dart/Flutter baseline checks (`flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart`, `dart analyze --fatal-infos`, `dart test`).

FILES TO CREATE OR CHANGE
- `tool/reference_check.py` (independent Python oracle reading JSON from `--input <path>` or stdin and outputting JSON results; uses `pandas` `groupby` with exact integer sums if installed, or pure Python `int`/`Decimal` + `unicodedata` with explicit note in `D-026` and the report)
- `tool/run_differential_check.dart` (generates 1,000 deterministic datasets with `Random(42)` covering single/multi-row sales, ties, zero-sale active employees, inactive employees with/without sales, status exclusions, date exclusions, aliases, negative/zero/over-ceiling/duplicate confirmed rows, total row matches/mismatches, unresolved employees, multiple dates, and repeated `saleId` blocking cases; runs `buildRanking` in Dart AND invokes Python (`python` or `py -3` with `PYTHONUTF8=1`) on the exact same 1,000 datasets; compares `canExport`, `grandTotalMinor`, `rowAccounting`, `statusExclusionCounts`, `blockingIssueCodes`, and every `(rank, employeeId, displayName, totalMinor, approvedRowCount, isActive)`; also supports `--self-test` proving a 1-minor-unit / 1-rank perturbation fails exit 1)
- `test/tool/differential_check_test.dart` (unit tests for the differential comparator and perturbation detection without shelling out to Python during `flutter test`)
- `README.md` (document the differential check command in `Checks`)

SPECIFICATION

1) `tool/reference_check.py`
- Accepts `--input <path>` (or stdin) JSON containing `datasets: [...]` (each with `datasetId`, `roster`, `settings`, `dayInput`).
- Normalizes names (`stripInvisibleAndControl`, `unicodedata.normalize('NFC', ...)`, trim/collapse whitespace) and implements `buildNameKey` identically (`I/İ/ı/i` and `i+\u0307` -> `'i'`, re-normalized to NFC, without folding `Ə/Ö/Ü/Ş/Ç/Ğ`).
- Uses integer minor units (`int`, never `float`) for all sums.
- Implements validation (date/status filtering, employee/alias resolution, confirmation checks, blocking rules), grouping (`pandas` if available, else stdlib), competition ranking (`1, 2, 2, 4`) + Azerbaijani 32-letter collation + employee ID tie-breaker, and reconciliation checks.
- Outputs JSON array of `{ datasetId, canExport, grandTotalMinor, rowAccounting, statusExclusionCounts, blockingIssueCodes, rankedRows }`.

2) `tool/run_differential_check.dart`
- Exports reusable comparison & perturbation helpers so `test/tool/differential_check_test.dart` can test them directly.
- Generates 1,000 deterministic datasets (`Random(42)`), writes temporary JSON in `.dart_tool/` or system temp, and cleans it up in a `finally` block (never leaving temp or `.xlsx`/`.db` files in repo).
- Runs `buildRanking` for each dataset in Dart.
- Locates Python (`python` or `py -3`) and runs `tool/reference_check.py` (with `PYTHONUTF8=1`) on the exact same 1,000 datasets.
- Compares every field of all 1,000 results; fails immediately with dataset ID and exact diff on any discrepancy.
- With `--self-test`, intentionally perturbs one expected minor-unit total (or rank) and asserts the comparator catches and rejects it cleanly (exiting 0 only when the negative self-check catches the perturbation, or exiting non-zero if a deliberate corruption went undetected).

3) M1 Gate Verification
- Confirm all `M1` steps (`S03`–`S11`) are complete and all coverage + 1,000-dataset differential checks pass.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-026`: Differential test oracle `tool/reference_check.py` verifies 1,000 deterministic datasets (including both exportable and blocked/issue scenarios) against `rating_core` as the mandatory M1 exit gate (state whether `pandas` or Python stdlib was used). Confirmed.
- `PROGRESS.md`: tick S11 only after all acceptance checks pass; set `"Current step: S12"`.

DO NOT
Modify `packages/rating_core/lib` unless the 1,000-dataset test exposes a real bug (if so, fix it, re-run all S03–S10 tests & coverage, and document it clearly). Add dependencies. Add network calls. Leave temp files in the repo. Start S12 (M2 requires gate sign-off).

ACCEPTANCE
- `dart run tool/run_differential_check.dart` prints `1000/1000 datasets matched` and exits 0.
- `dart run tool/run_differential_check.dart --self-test` verifies perturbation detection and exits 0.
- `packages/rating_core`: `dart analyze --fatal-infos`, `dart test`, `dart format --output=none --set-exit-if-changed .`, `dart pub get --enforce-lockfile` pass.
- Repo root: `dart format --output=none --set-exit-if-changed tool test/tool`, `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- State clearly in the report that **M1 Gate is ready for review**.
- `git diff --stat HEAD~1` touches only `tool/reference_check.py`, `tool/run_differential_check.dart`, `test/tool/differential_check_test.dart`, `README.md`, `DECISIONS.md`, `PROGRESS.md` (and any documented bugfix).
- `git status` clean after commit `"S11: Python reference oracle and differential check"` on `main`.

Now write your 5-line plan, do the step, and write the full report (matching AGENTS.md's report format) to `handoff/S11_report.md` (and also reply with a brief confirmation in chat).
