# S02 Report: CI Workflow and Guard Scripts

## 1) Done
Implemented the automated safety net for FinSoft Rating in commit `c5b740e` (`"S02: CI workflow and guards"`), without adding any dependencies or modifying `lib/`, `packages/*/lib/`, or `documents/`:

- **No-network guard (`tool/guard_no_network.dart`):** Pure scanning functions (`scanSource`, `scanPubspec`) plus a thin CLI entrypoint that scans `.dart` files under `lib/` and `packages/*/lib/` as well as root and package `pubspec.yaml` files. Flags forbidden network/telemetry packages (`http`, `dio`, `chopper`, `retrofit`, `web_socket_channel`, `grpc`, `webview_flutter`, `flutter_inappwebview`, `sentry`, `sentry_flutter`, `appcenter`, `bugsnag_flutter`, `datadog_flutter_plugin`, `mixpanel_flutter`, `posthog_flutter`, `amplitude_flutter`, `google_mobile_ads`, `firebase_*`), restricts `url_launcher` to `lib/features/rating/`, flags raw socket/HTTP identifiers (`HttpClient`, `HttpServer`, `WebSocket`, `Socket`, `RawSocket`, `ServerSocket`, `RawDatagramSocket`), and flags `http://`/`https://` literals unless accompanied by `guard:allow-url <reason>` (which does not bypass package or identifier rules).
- **Data-file guard (`tool/guard_data_files.dart`):** Pure path classifier (`classifyPaths`) plus a CLI entrypoint supporting default (`git ls-files` + untracked non-ignored) and `--staged` (`git diff --cached --name-only --diff-filter=ACMR`) modes, along with a 20-path `git check-ignore -q` self-check. Blocks `.xlsx`/`.xls`/`.xlsm` outside `test/fixtures/` (segment-boundary checked) and blocks `.db`, `.db-wal`, `.db-shm`, `.db-journal`, `.sqlite`, `.sqlite3`, `.key`, `.pem`, `.pfx`, `.p12` everywhere.
- **`.gitignore` update:** Re-included `!**/test/fixtures/**/*.xls` and `!**/test/fixtures/**/*.xlsm` right after `!**/test/fixtures/**/*.xlsx` so mock and hostile test fixtures can live under `test/fixtures/` while remaining blocked everywhere else.
- **Guard unit tests:** Added comprehensive unit tests in `test/tool/guard_no_network_test.dart` (10 tests) and `test/tool/guard_data_files_test.dart` (3 tests), using no network or git state.
- **Pre-commit hook:** Added LF-only executable `tool/hooks/pre-commit`, marked `+x` in the git index (`100755`), and configured `git config core.hooksPath tool/hooks` locally.
- **GitHub Actions workflow (`.github/workflows/ci.yml`):** Added the `checks` job (`windows-latest`, Flutter `3.44.8`, `--enforce-lockfile`, analyzers, tests, and both guards) and the `osv` job (`ubuntu-latest`, `google/osv-scanner-action/osv-scanner-action@v2.7.1` scanning `pubspec.lock` and `packages/rating_core/pubspec.lock` with `permissions: contents: read`).
- **Docs & tracking:** Updated `README.md`, `AGENTS.md`, `DECISIONS.md` (D-010, D-011, D-012), and `PROGRESS.md` (ticked S02, set `Current step: S03`).

### Plain-language explanations of new files
- `tool/guard_no_network.dart`: Reads Dart source files under `lib/` and `packages/*/lib/` and `pubspec.yaml` dependencies to catch any accidental network libraries, raw socket/HTTP classes, or web URLs before they enter the app. It exposes pure `scanSource` and `scanPubspec` functions so its rules can be tested directly without running git or touching files.
- `tool/guard_data_files.dart`: Checks staged or repository file paths to block real spreadsheets outside `test/fixtures/` and database/key files anywhere, and verifies that `.gitignore` still ignores dangerous file locations. Like the network guard, it exposes a pure `classifyPaths` function for fast, isolated unit testing.
- `test/tool/guard_no_network_test.dart`: Unit tests verifying every rule of the no-network guard, including package imports, `url_launcher` path restriction, `HttpClient`/`Socket` detection, comment ignoring, `guard:allow-url` limits, Windows backslash normalization, and `pubspec.yaml` dependency parsing.
- `test/tool/guard_data_files_test.dart`: Unit tests verifying that spreadsheets are allowed only inside `test/fixtures/`, database/key files are always rejected, non-matching prefixes like `mytest/fixtures/` are caught, and Windows backslash paths are normalized properly.
- `tool/hooks/pre-commit`: A small shell script that runs `guard_data_files.dart --staged` and `guard_no_network.dart` whenever a local commit is made, stopping immediately if either guard fails.
- `.github/workflows/ci.yml`: The GitHub Actions pipeline that automatically runs Flutter/Dart analysis, tests, both guard scripts on Windows, and the OSV-Scanner dependency vulnerability check on Ubuntu on every push to `main` and every pull request.

## 2) Files created or changed
- Created:
  - `.github/workflows/ci.yml`
  - `tool/guard_no_network.dart`
  - `tool/guard_data_files.dart`
  - `tool/hooks/pre-commit`
  - `test/tool/guard_no_network_test.dart`
  - `test/tool/guard_data_files_test.dart`
- Modified:
  - `.gitignore`
  - `README.md`
  - `AGENTS.md`
  - `DECISIONS.md`
  - `PROGRESS.md`

## 3) Commands run and their results
1. **Pre-flight (`git status`, `git log --oneline -5`, `flutter --version`, `dart --version`, `git --version`):**
   - Branch `main`, clean tree, latest commit `19f60a8 S01: project skeleton and rules`.
   - `Flutter 3.44.8 • channel stable`, `Dart SDK version: 3.12.2`, `git version 2.53.0.windows.2`.
2. **CLI flag check (`flutter pub get --help` / `dart pub get --help`):**
   - Verified `--enforce-lockfile` is supported by both Flutter `3.44.8` and Dart `3.12.2`.
3. **Hook setup (`git update-index --chmod=+x tool/hooks/pre-commit`, `git config core.hooksPath tool/hooks`):**
   - Verified `tool/hooks/pre-commit` has LF line endings (`CRLF: False`), mode `100755`, and `git config core.hooksPath` outputs `tool/hooks`.
4. **Negative proof for `tool/guard_no_network.dart`:**
   - Created temporary `lib/zz_guard_probe.dart` containing `import 'package:http/http.dart';`.
   - `dart run tool/guard_no_network.dart` exited `1` with:
     ```text
     lib/zz_guard_probe.dart:1: Forbidden network/telemetry package "http".
     No-network guard failed with 1 violation(s).
     ```
   - Deleted `lib/zz_guard_probe.dart` and re-ran `dart run tool/guard_no_network.dart`: exited `0` (`No-network guard passed (3 Dart file(s), 2 pubspec(s) scanned).`).
5. **Final verification after last edit (`PROGRESS.md`):**
   - `flutter analyze`: exit `0` (`No issues found! (ran in 1.6s)`).
   - `dart analyze --fatal-infos` (in `packages/rating_core`): exit `0` (`No issues found!`).
   - `dart test` (in `packages/rating_core`): exit `0` (`00:00 +1: All tests passed!`, 1 test).
   - `flutter test`: exit `0` (`00:01 +14: All tests passed!`, 14 tests total: 10 in `test/tool/guard_no_network_test.dart`, 3 in `test/tool/guard_data_files_test.dart`, 1 in `test/widget_test.dart`).
   - `dart run tool/guard_no_network.dart`: exit `0` (`No-network guard passed (3 Dart file(s), 2 pubspec(s) scanned).`).
   - `dart run tool/guard_data_files.dart`: exit `0` (`Data-file guard passed (52 candidate path(s) checked, 20 ignore self-check(s) passed).`).
     Ignore self-checks verified via `git check-ignore -q`:
     - Must be ignored (exit `0`): `lib/sample.xlsx`, `sample.xlsm`, `sample.xls`, `data.db`, `data.db-wal`, `data.db-shm`, `data.db-journal`, `data.sqlite`, `secret.key`, `logs/app.log`, `backups/a.db`, `archive/a.xlsx`, `quarantine/a.xlsx`.
     - Must NOT be ignored (exit `1`): `test/fixtures/sample.xlsx`, `packages/rating_core/test/fixtures/sample.xlsx`, `test/fixtures/hostile.xlsm`, `test/fixtures/old.xls`, `lib/data/backup/backup_service.dart`, `lib/data/archive/archive_store.dart`, `lib/features/history/logs_view.dart`.
6. **Pre-commit hook test:**
   - `sh` is not on the default Windows PATH (`where.exe sh` exited `1`), so ran `"C:\Program Files\Git\bin\sh.exe" tool/hooks/pre-commit`: exited `0` (`HOOK_EXIT=0`), and also executed automatically during `git commit`.
7. **Workflow YAML & lint check:**
   - `py -c "import yaml; ..."` failed with `ModuleNotFoundError: No module named 'yaml'` (PyYAML not installed).
   - `where.exe actionlint` exited `1` (`actionlint` not installed).
   - `.github/workflows/ci.yml` could not be machine-validated locally for YAML or GitHub Actions schema beyond visual inspection.
   - **CI Workflow Status: UNVERIFIED until its first run on GitHub.** On the first GitHub Actions run, verify:
     1. `subosito/flutter-action@v2` resolves and caches Flutter `3.44.8` cleanly on `windows-latest`.
     2. `flutter pub get --enforce-lockfile` and `dart pub get --enforce-lockfile` succeed against the committed `pubspec.lock` files.
     3. Both `checks` steps (`analyze`, `test`, `guard_no_network.dart`, `guard_data_files.dart`) run and pass on `windows-latest`.
     4. `google/osv-scanner-action/osv-scanner-action@v2.7.1` pulls/runs cleanly on `ubuntu-latest`, reads both `--lockfile=pubspec.lock` and `--lockfile=packages/rating_core/pubspec.lock` without requiring `security-events: write`, and passes with 0 vulnerabilities.
8. **Post-commit git verification (`git diff --stat HEAD~1`, `git status`, `git log --oneline -2`):**
   - Commit `c5b740e S02: CI workflow and guards`: 11 files changed, 793 insertions(+), 3 deletions(-). Zero changes under `documents/`, `lib/`, or `packages/*/lib/`.
   - `git status`: `On branch main`, `nothing to commit, working tree clean` (local `main` is ahead of `origin/main` by 1 commit, not pushed per instructions).

## 4) Decisions made
- **D-010:** Guards (`tool/guard_no_network.dart`, `tool/guard_data_files.dart`) are static tripwires checking direct dependencies only (transitive tooling dependencies like `http` remain permitted); code review still applies. Confirmed.
- **D-011:** CI uses a `windows-latest` `checks` job (Flutter `3.44.8`, lockfile enforcement, strict analysis, tests, and both guards) and a separate `ubuntu-latest` `osv` job using `google/osv-scanner-action/osv-scanner-action@v2.7.1` (verified against `v2.7.1` `osv-scanner-action/action.yml` and `.github/workflows/osv-scanner-reusable.yml`) with `permissions: contents: read` and no SARIF upload. Confirmed.
- **D-012:** `.gitignore` re-includes `.xlsx`, `.xls`, and `.xlsm` only inside `test/fixtures/`; `tool/hooks/pre-commit` is a local convenience configured via `core.hooksPath`, while CI is the enforcement. Confirmed.

## 5) Open questions
None. (Note: `.github/workflows/ci.yml` remains unverified locally due to missing PyYAML/`actionlint` and will be verified on its first GitHub Actions run.)

## 6) Next step
S03 Money type and strict parser
