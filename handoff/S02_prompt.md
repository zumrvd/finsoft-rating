STEP S02 of 36: CI workflow and guard scripts (FinSoft Rating)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S01 created the skeleton and the rules files. This step adds the automatic safety net: two guard scripts, a git pre-commit hook, and a GitHub Actions workflow that runs analysis, tests, the guards and a dependency vulnerability scan on every push. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md, and the blueprint's security and testing sections (the parts about the no-network rule, the .xlsx pre-commit check, CI, and dependency scanning). Use section names, not numbers.

GOAL
Rules that were only written down become rules that fail the build when broken. No app features, no changes to production code.

LANGUAGE NOTE
Guard scripts and CI output are developer tooling. English messages are correct here. The Azerbaijani-only rule applies to what the app's users see.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. PROGRESS.md must show S01 ticked and "Current step: S02". The tree must be clean and the branch must be `main`. If not, stop and report.
2. Run `flutter --version`, `dart --version`, `git --version`. Note the exact Flutter version from DECISIONS.md D-003 (`3.44.8`); the CI will use it.

DO, IN THIS ORDER

1. Guard A: no network code. Create `tool/guard_no_network.dart`.
   Structure: pure functions plus a thin `main`, so tests can import it. Use only `dart:io` and `dart:convert` (no new dependencies). Report violations with `stdout.writeln`/`stderr.writeln` (never `print`) and exit with code 1 if there is any violation, 0 otherwise.
   Export these pure functions:
   - `List<GuardViolation> scanSource(String relativePath, String content)`
   - `List<GuardViolation> scanPubspec(String relativePath, String content)`
   with `class GuardViolation { final String path; final int line; final String message; }`.
   Normalize backslashes to forward slashes in `relativePath` before checking path rules (important on Windows).
   `main` scans every `.dart` file under `lib/` and `packages/*/lib/` and every `pubspec.yaml` (root and `packages/*/`). It does NOT scan `test/`, `tool/` or `integration_test/`.
   scanSource rules (ignore any line whose trimmed text starts with `//`):
   a. Forbidden package imports/exports (`import` or `export` with single or double quotes for `package:NAME/...`), where NAME is one of: http, dio, chopper, retrofit, web_socket_channel, grpc, webview_flutter, flutter_inappwebview, sentry, sentry_flutter, appcenter, bugsnag_flutter, datadog_flutter_plugin, mixpanel_flutter, posthog_flutter, amplitude_flutter, google_mobile_ads, or any name starting with `firebase_`.
   b. `package:url_launcher/` imports/exports are allowed only in files whose normalized path starts with `lib/features/rating/` (the Share menu in S26 needs it for mailto). Anywhere else it is a violation.
   c. Forbidden identifiers (whole-word match): HttpClient, HttpServer, WebSocket, Socket, RawSocket, ServerSocket, RawDatagramSocket. Plain `dart:io` imports stay allowed (files are needed).
   d. URL literals: `http://` or `https://` in a code line is a violation, unless the same line contains `guard:allow-url` followed by a non-empty reason. `mailto:` is fine. This escape hatch applies to rule d only, never to a, b or c.
   scanPubspec rules: read only the top-level `dependencies:` block (stop at the next top-level key; ignore `dev_dependencies:`; skip `#` comment lines). A direct dependency whose name is in the list from rule a is a violation. Do not parse with a YAML package; a small line-based parser is enough (dependency names are the lines indented by exactly two spaces that end in `:` or contain `: `).
   Message format: `path:line: reason`.

2. Guard B: data files. Create `tool/guard_data_files.dart`, same structure and conventions.
   Export `List<GuardViolation> classifyPaths(Iterable<String> paths)`. Normalize backslashes to forward slashes first. Rules:
   - Spreadsheet files (.xlsx, .xls, .xlsm) are allowed only if the normalized path starts with `test/fixtures/` or contains `/test/fixtures/` (segment boundary check).
   - These are never allowed anywhere: .db, .db-wal, .db-shm, .db-journal, .sqlite, .sqlite3, .key, .pem, .pfx, .p12.
   `main` behavior:
   - Default mode: candidate paths = `git ls-files` plus `git ls-files --others --exclude-standard` (tracked files, and untracked files that are not ignored).
   - With the argument `--staged`: candidate paths = `git diff --cached --name-only --diff-filter=ACMR`.
   - In both modes also run the ignore-rule self-check with `git check-ignore -q <path>` (exit code 0 means ignored, 1 means not ignored; the paths do not need to exist):
     Must be ignored: `lib/sample.xlsx`, `sample.xlsm`, `sample.xls`, `data.db`, `data.db-wal`, `data.db-shm`, `data.db-journal`, `data.sqlite`, `secret.key`, `logs/app.log`, `backups/a.db`, `archive/a.xlsx`, `quarantine/a.xlsx`.
     Must NOT be ignored: `test/fixtures/sample.xlsx`, `packages/rating_core/test/fixtures/sample.xlsx`, `test/fixtures/hostile.xlsm`, `test/fixtures/old.xls`, `lib/data/backup/backup_service.dart`, `lib/data/archive/archive_store.dart`, `lib/features/history/logs_view.dart`.
   - Exit 1 on any violation or any failed self-check, and say which path and which expectation failed.

3. .gitignore fix, needed by the self-check. Append, after the existing `!**/test/fixtures/**/*.xlsx` line:
   !**/test/fixtures/**/*.xls
   !**/test/fixtures/**/*.xlsm
   (Hostile test files in S17 include .xlsm and .xls; they must be committable inside test/fixtures only.) Then confirm the self-check from step 2 passes. If any expectation fails, fix the .gitignore patterns, not the expectation. The anchored `/backups/`, `/archive/`, `/quarantine/` and `/logs/` rules must not ignore same-named folders deeper in the tree.

4. Unit tests for the guards, in `test/tool/guard_no_network_test.dart` and `test/tool/guard_data_files_test.dart` (import the scripts with relative imports, for example `../../tool/guard_no_network.dart`). Cover at least:
   No-network: flags `import 'package:http/http.dart';`; flags a `package:firebase_core/...` import; flags `HttpClient()`; flags `Socket.connect(...)`; ignores the same words inside a `//` comment line; flags `'https://example.com'`; accepts the same line with `// guard:allow-url namespace URI`; verifies `guard:allow-url` does NOT bypass rule a/b/c; accepts `mailto:`; accepts `dart:io`; accepts url_launcher under `lib/features/rating/x.dart` (and Windows backslash variant `lib\features\rating\x.dart`) and flags it under `lib/data/x.dart`; scanPubspec flags `http:` under `dependencies:`, ignores `http:` under `dev_dependencies:`, skips `#` comments, and accepts `rating_core:` with a path.
   Data files: `lib/a.xlsx` is a violation; `test/fixtures/a.xlsx` is ok; `packages/rating_core/test/fixtures/a.xlsm` is ok; `mytest/fixtures/a.xlsx` is a violation; `test/fixtures/x.db` is a violation; `a.key` and `certs/a.pfx` are violations; `lib/main.dart` is ok; Windows-style backslash paths are handled.
   Tests must not touch the network and must not depend on the git state.

5. Pre-commit hook. Create `tool/hooks/pre-commit` (a `#!/bin/sh` script with LF line endings, stopping at the first failure via `set -e` or `&&`) that runs `dart run tool/guard_data_files.dart --staged` and then `dart run tool/guard_no_network.dart`. Run `git update-index --chmod=+x tool/hooks/pre-commit` after adding it. Run `git config core.hooksPath tool/hooks` in this clone. The hook is a convenience; CI is the enforcement. Document the one-time setup command in README.md.

6. GitHub Actions workflow `.github/workflows/ci.yml`. Use the structure below. Replace the placeholders and keep everything else unless a step cannot work:

   name: CI
   on:
     push:
       branches: [main]
     pull_request:
     workflow_dispatch:
   permissions:
     contents: read
   concurrency:
     group: ci-${{ github.ref }}
     cancel-in-progress: true
   jobs:
     checks:
       runs-on: windows-latest
       timeout-minutes: 25
       steps:
         - uses: actions/checkout@v4
         - uses: subosito/flutter-action@v2
           with:
             channel: stable
             flutter-version: "3.44.8"
             cache: true
         - run: flutter --version
         - run: flutter pub get --enforce-lockfile
         - run: dart pub get --enforce-lockfile
           working-directory: packages/rating_core
         - run: flutter analyze
         - run: dart analyze --fatal-infos
           working-directory: packages/rating_core
         - run: flutter test
         - run: dart test
           working-directory: packages/rating_core
         - run: dart run tool/guard_no_network.dart
         - run: dart run tool/guard_data_files.dart
     osv:
       runs-on: ubuntu-latest
       timeout-minutes: 10
       steps:
         - uses: actions/checkout@v4
         - uses: google/osv-scanner-action/osv-scanner-action@<current release tag>
           with:
             scan-args: |-
               --lockfile=pubspec.lock
               --lockfile=packages/rating_core/pubspec.lock

   Notes for this file:
   - For the OSV step, verify the current release tag and action path/inputs in `google/osv-scanner-action` (e.g. `google/osv-scanner-action/osv-scanner-action@vX.Y.Z` vs installing/running the `osv-scanner` CLI directly). Keep `permissions: contents: read` — do NOT add `security-events: write` or SARIF uploads to GitHub Code Scanning, so the job works cleanly on both private and public repos without extra permissions. The scan MUST fail the job if any vulnerability is found and MUST scan both `pubspec.lock` files. If you cannot verify the action config with confidence, stop and report instead of guessing.
   - If the pinned SDK does not support `--enforce-lockfile`, use plain `pub get` and say so in the report.
   - Actions are pinned to version tags for now. Do not add secrets, caches of build output, artifact uploads, or any step that sends data anywhere except the OSV scan.
   - Do not modify git remotes and do not push. The workflow cannot run locally.

7. Documentation.
   - README.md: add a "Checks" section (English, developer-facing) listing the exact local commands: analyze, test (root and core), the two guard commands, the hook setup command, and how to run OSV-Scanner locally if it is installed (optional).
   - AGENTS.md: in the "Before finishing" paragraph add: also run `dart run tool/guard_no_network.dart` and `dart run tool/guard_data_files.dart`; both must exit 0. Keep everything else unchanged.
   - DECISIONS.md: add
     D-010 The guards are tripwires (static scans), not proof; they check direct dependencies only (transitive packages such as `http` appear legitimately through test tooling). Code review still applies. Confirmed.
     D-011 CI = a windows-latest job (format of steps above) plus a separate ubuntu OSV job; Flutter version pinned to D-003; lock files enforced; actions pinned to version tags, SHA pinning is an optional later hardening. Confirmed.
     D-012 .gitignore re-includes .xlsx, .xls and .xlsm only under test/fixtures; the pre-commit hook is a local convenience enabled with `core.hooksPath`, CI is the enforcement. Confirmed.
   - PROGRESS.md: tick S02 only after all acceptance checks pass, and set "Current step: S03".

DO NOT
Add any runtime or dev dependency. Touch anything under lib/ or packages/*/lib/ permanently (the scratch probe in Acceptance must be deleted before commit). Create any .xlsx or real data. Add network code or secrets. Edit anything under documents/. Modify git remotes or push. Weaken a lint or a guard rule to make something pass. Start S03.

ACCEPTANCE (paste each command's result in the report)
- `dart run tool/guard_no_network.dart` exits 0 on the clean tree.
- Negative proof: create a scratch file `lib/zz_guard_probe.dart` containing `import 'package:http/http.dart';`. Run the guard, show that it exits non-zero and names the file and line. Delete the probe file and run the guard again to show exit 0. Make sure the probe is not committed.
- `dart run tool/guard_data_files.dart` exits 0, and its ignore-rule self-check passes (list the checks it ran).
- `flutter test` passes and includes the new tests under test/tool/ (state how many tests ran). `dart test` in packages/rating_core still passes.
- `flutter analyze` and `dart analyze --fatal-infos` in packages/rating_core report zero issues, including the new files in tool/ and test/tool/.
- `sh tool/hooks/pre-commit` exits 0 (if `sh` is unavailable on this machine, say so), and `git config core.hooksPath` prints `tool/hooks`.
- `.github/workflows/ci.yml` parses as valid YAML (for example with Python's yaml module if available) and passes `actionlint` if it is installed; say clearly which of these you could run.
- State plainly that the workflow is UNVERIFIED until its first run on GitHub, and list what to look at on that first run.
- `git diff --stat HEAD~1` (after committing) shows no change under documents/, lib/ or packages/*/lib/.
- `git status` is clean after one commit "S02: CI workflow and guards", on branch `main`.

Now write your 5-line plan, do the step, and write the full report (matching AGENTS.md's report format) to `handoff/S02_report.md` (and also reply with a brief confirmation in chat).
