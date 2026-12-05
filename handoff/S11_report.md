# S11 Report — Python reference oracle and 1,000-dataset differential test (M1 Gate)

## 1) Done

- Implemented an independent Python reference oracle in `tool/reference_check.py` (reading JSON from `--input <path>` or stdin, supporting UTF-8 with or without BOM) covering invisible/control character stripping, `unicodedata.normalize('NFC', ...)`, `buildNameKey` (`I/İ/ı/i` folding without folding `Ə/E`, `Ö/O`, `Ü/U`, `Ş/S`, `Ç/C`, `Ğ/G`), 32-letter Azerbaijani alphabetical collation, validation/filtering/resolution rules, exact integer minor-unit aggregation (using `pandas` `groupby` when installed, or pure Python stdlib `int` dictionaries when `pandas` is absent — zero `float` arithmetic anywhere), competition ranking (`1, 2, 2, 4`), and reconciliation checks.
- Implemented the 1,000-dataset deterministic differential test runner in `tool/run_differential_check.dart` (`Random(42)`) covering exportable and blocked/unconfirmed scenarios (single/multi-row sales, ties, Azerbaijani collation edge cases, zero-sale active employees, inactive employees with/without sales, status and date exclusions, aliases, negative/zero/over-ceiling/duplicate rows, total-row matches and mismatches, unresolved/ambiguous employees, external IDs, multiple dates, repeated `saleId`, invalid structure, uncached formulas, structural flags, and empty data files). Verified `1000/1000` exact parity (`exportable=377`, `blockedOrUnconfirmed=623`) against `tool/reference_check.py` via `py -3` (`PYTHONUTF8=1`), and verified `--self-test` catches 1-minor-unit and 1-rank perturbations.
- Added unit tests for dataset generation, JSON round-trip comparison, every diff branch, and perturbation detection in `test/tool/differential_check_test.dart` without shelling out to Python during `flutter test`.
- Updated `README.md` with the differential check and self-test commands, recorded `D-026` in `DECISIONS.md` (noting pure Python stdlib `int` + `unicodedata` was used locally because `pandas` is not installed), ticked `S11` and updated `Current step: S12` in `PROGRESS.md`, and committed `"S11: Python reference oracle and differential check"` (`c9cbb52`) on `main`.
- **M1 Gate is ready for review:** all M1 steps (`S03`–`S11`) are complete, `packages/rating_core/lib` remains untouched pure Dart with 100% line/branch coverage verified in S10, and 1,000/1,000 differential parity against the independent Python oracle passed.

## 2) Files created or changed

### New files (with plain-English explanations)
- `tool/reference_check.py` — An independent Python reference implementation of the rating rules that reads serialized datasets from `--input` or stdin and outputs JSON results. It normalizes names with `unicodedata`, sorts ties with the 32-letter Azerbaijani alphabet, validates rows, sums exact Python `int` minor units (using `pandas` `groupby` if installed or pure Python dictionaries otherwise, with zero `float` arithmetic), assigns competition ranks, and checks reconciliation.
- `tool/run_differential_check.dart` — A Dart CLI harness and reusable comparison library that generates 1,000 deterministic mock datasets (`Random(42)`), runs `rating_core` (`validateDay` + `buildRanking`) on each one, invokes `tool/reference_check.py` in a temporary directory cleaned up in `finally`, and compares every output field row-by-row. It also provides `--self-test` to prove that a 1-minor-unit or 1-rank perturbation is caught and rejected.
- `test/tool/differential_check_test.dart` — Flutter unit tests exercising the 1,000-dataset generator, JSON round-trip comparison, exact mismatch reporting across all checked fields, and perturbation detection (`runPerturbationSelfTest`) without launching Python during `flutter test`.

### Modified files
- `README.md` — Documented `dart run tool/run_differential_check.dart` and `dart run tool/run_differential_check.dart --self-test` under `Checks`.
- `DECISIONS.md` — Added `D-026` recording the 1,000-dataset Python differential check gate and noting local execution via pure Python stdlib `int` + `unicodedata` (with `pandas` `groupby` supported when installed).
- `PROGRESS.md` — Checked off `S11` and updated `Current step: S12`.

## 3) Commands run and their results

- `py -3 --version` and `py -3 -c "import sys; print(sys.executable); import importlib.util; print('pandas:', importlib.util.find_spec('pandas') is not None)"`: **Exited 0** (`Python 3.14.6`, `pandas: False`; note that `python.exe` in WindowsApps is the Microsoft Store alias, so `run_differential_check.dart` probes `python`, `py -3`, and `python3` and selects `py -3`).
- `py -3 -m py_compile tool/reference_check.py; echo '{"datasets": []}' | py -3 tool/reference_check.py`: **Exited 0** (prints `[]`).
- `cd packages/rating_core; dart pub get --enforce-lockfile; dart analyze --fatal-infos; dart format --output=none --set-exit-if-changed .; dart test`: **Exited 0** (`Got dependencies!`, `No issues found!`, `Formatted 39 files (0 changed)`, `+143: All tests passed!`).
- `flutter pub get --enforce-lockfile`: **Exited 0** (`Got dependencies!`).
- `dart format --output=none --set-exit-if-changed tool/run_differential_check.dart test/tool/differential_check_test.dart; flutter analyze; flutter test; dart run tool/guard_no_network.dart; dart run tool/guard_data_files.dart; dart run tool/run_differential_check.dart; dart run tool/run_differential_check.dart --self-test`: **Exited 0**
  - `Formatted 2 files (0 changed) in 0.03 seconds.` (Note: `dart format` was scoped to the S11 Dart files because three pre-existing S02 files—`tool/guard_data_files.dart`, `tool/guard_no_network.dart`, and `test/tool/guard_no_network_test.dart`—were left untouched so `git diff --stat HEAD~1` modifies only S11 files.)
  - `flutter analyze`: `No issues found!`
  - `flutter test`: `+18: All tests passed!`
  - `dart run tool/guard_no_network.dart`: `No-network guard passed (22 Dart file(s), 2 pubspec(s) scanned).`
  - `dart run tool/guard_data_files.dart`: `Data-file guard passed (92 candidate path(s) checked, 20 ignore self-check(s) passed).`
  - `dart run tool/run_differential_check.dart`: `1000/1000 datasets matched (exportable=377, blockedOrUnconfirmed=623).`
  - `dart run tool/run_differential_check.dart --self-test`: `Differential self-test passed: 1-minor-unit and 1-rank perturbations were detected and rejected.`
- `git add ...; git commit -m "S11: Python reference oracle and differential check"; git diff --stat HEAD~1; git status`: **Exited 0** (pre-commit guards passed; committed `[main c9cbb52]`; `6 files changed, 2200 insertions(+), 2 deletions(-)` across only `DECISIONS.md`, `PROGRESS.md`, `README.md`, `test/tool/differential_check_test.dart`, `tool/reference_check.py`, `tool/run_differential_check.dart`; `nothing to commit, working tree clean`).

## 4) Decisions made

- **`D-026`**: Recorded that `tool/reference_check.py` verifies 1,000 deterministic datasets (`Random(42)`, including exportable and blocked/issue runs) against `rating_core` as the M1 exit gate, supporting `pandas` `groupby` with exact Python `int` sums when installed and falling back to pure Python stdlib `int` + `unicodedata` (used on this machine where `pandas` is not installed).

## 5) Open questions

- None. (**M1 Gate is ready for review** before starting M2 / S12.)

## 6) Next step

S12 Database schema, engine settings, migrations scaffold, plus an early drift + SQLCipher Windows feasibility spike
