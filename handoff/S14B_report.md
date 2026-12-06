# S14B Report — Database hardening, encryption removal, CI gate

## 1) Done

Every item B1–B8 is implemented. B1–B6 were done test-first: I wrote each test, ran it against the old code and saw it fail, then wrote the fix (red output is in §3). Every check that can run on Linux passes. **One acceptance check is still open:** `flutter build windows --debug` and the `sqlcipher*.dll` file check need a Windows machine, and this session runs on Linux. That is why S14B is **not ticked** in `PROGRESS.md` (see §5).

- **B1 run_rows bypass:** the `run_rows` triggers now lock rows whose run is `final` **or `quarantined`**. The update trigger checks both `OLD.run_id` and `NEW.run_id`, so the "move a draft row into a locked run" exploit fails. So does moving a locked row out. Rows of draft runs can still be edited. The abort messages keep the wording `... finalized run`, so the existing tests still match.
- **B2 run_issues immutability:** the same three triggers now guard `run_issues` (`trg_run_issues_final_no_insert/_update/_delete`). They are added to `requiredTriggerNames`.
- **B3 trigger content check:** `DbTriggers.verifyInstalled` reads `type, name, sql` from `sqlite_master`. It compares every required trigger and both partial unique indexes with the expected DDL. Before comparing, it collapses whitespace and drops a trailing `;` and `IF NOT EXISTS`, because SQLite drops both when it stores DDL; I checked this against a real database. Detail codes are `missing_trigger_<n>`, `altered_trigger_<n>`, `missing_index_<n>` and `altered_index_<n>`, all `DbFailureCode.openFailed`. A tampered file database fails closed when it is reopened.
- **B4 audit tail anchor:** `app_meta` gains `audit_tail_seq` (`CHECK >= 0`, default 0) and `audit_tail_hash` (default genesis `'0'*64`).
  - `AuditLogService.append` updates both in the **same transaction** as the insert. If the `app_meta` row is missing, it throws `DbFailure(corruptDatabase, detailCode: app_meta_missing)` and rolls back.
  - `verifyChain` returns `tailAnchorMatched`; `isValid` is false when the anchor does not match. Truncating the newest 1, 2 or 5 entries is now detected.
- **B5 roster collisions:**
  - `createEmployee`, `updateEmployee` and `setEmployeeActive(true)` reject a name key equal to an alias key of **another** employee, active or not. The new code is `RosterFailureCode.nameCollidesWithAlias`. An employee may keep a name equal to its own alias.
  - `addAlias` already rejected an active name key (including the owner's) or an existing alias key. Tests now lock in all three paths.
  - `externalId` is trimmed (blank becomes null) and screened for `=`, `+`, `-`, `@` (`formulaInjectionPrefix`). It must be unique among active employees (`duplicateExternalId`). The repository checks this, and the partial unique index `idx_employees_active_external_id` (verified on open) backs it up. An inactive employee is checked again when it is reactivated.
  - All checks run in one helper, `_findCollision`, inside the write transaction.
- **B6 SQLCipher removed (A-002):**
  - Removed the `hooks.user_defines.sqlite3.source: sqlcipher` block; `pubspec.lock` did not change.
  - Removed `encryptionKey` and `PRAGMA key` from `AppDatabase.openFile`.
  - Replaced the spike test with one that checks four things: the DB opens and reopens without a key, `PRAGMA cipher_version` returns no row, the file header is `SQLite format 3`, and `sqlite_version() >= 3.37.0`.
  - D-009 status is now `Superseded by A-002`, with its history kept.
- **B7 CI gate (D-011):** the windows job now also runs:
  - the formatter check (root `.`, which covers `tool/` and `test/`, plus `packages/rating_core`);
  - `build_runner build`, then `git diff --exit-code`;
  - the core coverage gate (`dart test --coverage --branch-coverage`, then `coverage:format_coverage`, then the new `tool/check_core_coverage.dart`). It needs overall lines ≥ 95% and 100% lines and branches in `money`, `validation`, `reconcile` and `ranking`;
  - `actions/setup-python@v5` (Python 3.12), then `dart run tool/run_differential_check.dart`.

  The job timeout went from 25 to 40 minutes. I formatted the root tree once (4 files changed in `tool/`/`test/`, plus `lib`/`test` files already formatted earlier in this step). `packages/rating_core` was already formatted (0 changed).
- **B8 stale decisions:**
  - D-022 now ends "Superseded by D-023 (S08)".
  - D-007 and D-008 now say `.cursor/rules/finsoft-rating.mdc` is only a pointer to `AGENTS.md`.
  - A-002 now says "Implemented in S14B".
  - D-011, D-027, D-028 and D-029 each gained an implementation note. No new `D-` numbers were added.

## 2) Files created or changed

**New files (each in 2–3 plain sentences):**
- `test/data/run_immutability_triggers_test.dart`: proves rows and issues of a `final` or `quarantined` run cannot be inserted, edited, deleted, or moved in or out. It also proves that draft rows and issues stay editable, so the lock is not too wide.
- `test/data/trigger_content_verification_test.dart`: proves the open-time check catches a trigger that keeps its name but has its body emptied, and a missing or altered index. It also checks that whitespace differences alone are not reported, and that a tampered database file is refused when it is reopened.
- `test/data/audit_tail_anchor_test.dart`: proves the tail anchor in `app_meta` follows each audit append, and that deleting the newest audit entries is detected. It also proves an append fails and rolls back when `app_meta` is missing.
- `test/data/roster_collision_test.dart`: covers every B5 collision path, including name vs another employee's alias (create, update, update of an inactive employee, reactivation), the three `addAlias` paths, and external-ID trimming, formula screening and active uniqueness. It also proves the database index blocks a duplicate even when the repository is bypassed.
- `tool/check_core_coverage.dart`: a small script that reads the LCOV coverage file of `rating_core` and fails the build if coverage drops below the M1 thresholds. Overall lines must be at least 95%, and the four critical folders must have every line and branch covered.
- `test/tool/check_core_coverage_test.dart`: tests the coverage script with small handmade LCOV inputs. It checks pass, one missed line, one untaken branch, low overall lines, Windows paths, empty input and a missing critical folder.
- `handoff/S14B_report.md`: this report.

**Changed:**
- `lib/data/db/triggers.dart`: B1/B2 triggers, the external-ID index, and content-based verification.
- `lib/data/db/schema_tables.dart` and the regenerated `lib/data/db/app_database.g.dart`: `app_meta` tail-anchor columns.
- `lib/data/db/app_database.dart`: the key parameter and `PRAGMA key` are removed.
- `lib/data/audit/audit_log_service.dart`: the anchor write and the anchor check.
- `lib/data/repositories/drift_roster_repository.dart`: B5.
- `lib/application/ports/app_failure.dart`: two new codes, `nameCollidesWithAlias` and `duplicateExternalId`.
- `pubspec.yaml`: the sqlcipher hook is removed. `pubspec.lock` is unchanged.
- `.github/workflows/ci.yml`: B7.
- `test/data/db_engine_test.dart`: the spike test is replaced as B6 requires.
- `DECISIONS.md` and `PROGRESS.md`.
- Format-only changes (B7 one-time format): `test/data/audit_chain_test.dart`, `roster_repository_test.dart`, `schema_immutability_test.dart`, `test/tool/guard_no_network_test.dart`, `tool/guard_data_files.dart` and `tool/guard_no_network.dart`. None of them has a logic change.
- Not touched: `packages/rating_core/**`, `documents/**`.

`db_pragmas.dart` was listed in the prompt but needed no change; it never held key handling.

## 3) Commands run and their results

### Red (before each fix)

B1/B2: `flutter test test/data/run_immutability_triggers_test.dart`
```
+0 -1: locked run status "final" B1 run_rows exploit: moving a draft row INTO the locked run fails [E]
+3 -2: locked run status "final" B2 run_issues insert into the locked run fails [E]
+3 -3: locked run status "final" B2 run_issues update, move-in, move-out and delete fail [E]
+4 -4: locked run status "quarantined" B1 run_rows exploit: moving a draft row INTO the locked run fails [E]
+4 -5: locked run status "quarantined" B1 run_rows moving a locked row OUT of the run fails [E]
+4 -6: locked run status "quarantined" B1 run_rows insert, update and delete on locked rows fail [E]
+5 -7: locked run status "quarantined" B2 run_issues insert into the locked run fails [E]
+5 -8: locked run status "quarantined" B2 run_issues update, move-in, move-out and delete fail [E]
+6 -8: Some tests failed.
```
B3: `flutter test test/data/trigger_content_verification_test.dart`
```
+1 -1: a renamed-but-gutted trigger fails verification [E]
 Expected: throws <Instance of 'DbFailure'> with `detailCode`: 'altered_trigger_trg_run_rows_final_no_update'
   Actual: <Instance of 'Future<void>'>
+1 -2: a missing or altered partial unique index fails verification [E]
 Expected: throws <Instance of 'DbFailure'> with `detailCode`: 'missing_index_idx_employees_active_name_key'
+1 -3: whitespace differences alone do not fail verification [E]
+1 -4: reopening a tampered file database fails closed [E]
 Expected: throws <Instance of 'DbFailure'> with `detailCode`: 'altered_trigger_trg_audit_log_no_delete'
+1 -4: Some tests failed.
```
B3 (external-ID index; verification loop temporarily limited to the name-key index):
```
00:00 +3 -1: a missing or altered external-ID index fails verification [E]
00:00 +5 -1: Some tests failed.
```
B4: `flutter test test/data/audit_tail_anchor_test.dart`
```
+1 -1: every append moves the anchor to the new tail [E]
 Expected: <3>
   Actual: <0>
+1 -2: truncating the last 1 entries is detected [E]
 Expected: false
   Actual: <true>
+1 -3: truncating the last 2 entries is detected [E]
+1 -4: truncating the last 5 entries is detected [E]
+1 -4: Some tests failed.
```
B4 (missing `app_meta`; the guard was temporarily disabled):
```
00:00 +5 -1: append fails closed and rolls back when app_meta is missing [E]
```
B5: `flutter test test/data/roster_collision_test.dart`. The two new enum values were added first, so the test failed on behaviour, not on compilation. 14 tests failed, abridged:
```
createEmployee rejects a name equal to an existing alias [E]
  Expected: ... RosterFailureCode.nameCollidesWithAlias
    Actual: Ok<Employee, AppFailure>:<Ok(Employee(id: id-5, fullName: ləqəb nümunə, ...))>
createEmployee rejects alias of an inactive employee too [E]
updateEmployee rejects renaming onto another employee alias [E]
updateEmployee rejects it even for an inactive employee [E]
setEmployeeActive(true) rejects a name that became an alias [E]
createEmployee rejects formula prefix "=" / "+" / "-" / "@" [E]   (4 tests)
  Actual: Ok(Employee(... externalId: =M1 ...))
updateEmployee rejects formula prefix [E]
createEmployee rejects duplicate active externalId [E]
updateEmployee rejects duplicate active externalId [E]
inactive holder does not block; reactivation then does [E]
partial unique index blocks a raw duplicate active externalId [E]
  Expected: throws <Instance of 'SqliteException'>
00:00 +5 -14: Some tests failed.
```
The 3 `addAlias` tests and "may keep a name equal to its own alias" passed straight away. They lock in behaviour that already existed, which the prompt calls "already partly done".

B6: `flutter test test/data/db_engine_test.dart` (the new test run against the SQLCipher build):
```
file-backed temp DB opens without a key, uses WAL, and is plain SQLite (A-002: no SQLCipher) [E]
  Expected: empty
    Actual: [Instance of 'QueryRow']
```
B7 coverage script: I drafted the script before its test, so to get an honest red I moved it aside and ran the test (it fails to load), then ran a mutation check (branch check disabled):
```
Error: Error when reading 'tool/check_core_coverage.dart': No such file or directory
...
00:00 +3 -1: fails on one untaken branch in a critical group [E]
00:00 +6 -1: Some tests failed.
```

### Green (final run, fresh, after all changes)

| Command | Result |
|---|---|
| `flutter pub get --enforce-lockfile` | exit 0 |
| `dart pub get --enforce-lockfile` (core) | exit 0 |
| `flutter analyze` | `No issues found!` exit 0 |
| `dart analyze --fatal-infos` (core) | `No issues found!` exit 0 |
| `flutter test` | `00:05 +86: All tests passed!` exit 0 |
| `dart test` (core) | `00:03 +182: All tests passed!` exit 0 |
| `dart format --output=none --set-exit-if-changed .` (root) | `Formatted 80 files (0 changed)` exit 0 |
| same in `packages/rating_core` | `Formatted 48 files (0 changed)` exit 0 |
| `dart run tool/guard_no_network.dart` | `No-network guard passed (36 Dart file(s), 2 pubspec(s) scanned).` exit 0 |
| `dart run tool/guard_data_files.dart` | `Data-file guard passed (177 candidate path(s) checked, 20 ignore self-check(s) passed).` exit 0 |
| `dart run build_runner build --delete-conflicting-outputs` | working tree hash identical before/after (generated code fresh) |
| core coverage + `dart run tool/check_core_coverage.dart coverage/lcov.info` | domain 262/262 L, 106/106 B; money 162/162, 102/102; names 90/90, 37/37; ranking 64/64, 19/19; reconcile 146/146, 57/57; validation 522/522, 148/148; `Coverage gate passed.` exit 0 |
| `dart run tool/run_differential_check.dart` | `1000/1000 datasets matched (exportable=291, blockedOrUnconfirmed=709).` exit 0 |
| `git grep -n "sqlcipher\|PRAGMA key" -- lib pubspec.yaml` | no output, exit 1 (nothing found) |
| `python3 -c "yaml.safe_load(ci.yml)"` | `yaml ok` |
| `git status --short packages documents` | empty (core and docs untouched) |

**Not run:** `flutter build windows --debug` and the `build\windows\x64\runner\Debug\` DLL listing. Flutter cannot build Windows desktop apps on Linux. I do not claim these pass.

## 4) Decisions made

All are recorded as notes under existing entries; there are no new `D-` numbers.
- **The `quarantined` status also locks rows and issues.** B1 says "locked run", and quarantine exists to freeze evidence. Runs themselves stay as they were (the `runs` triggers still lock only `final`).
- **An alias collision counts even when the alias owner is inactive.** The prompt says "ANY existing alias key". An employee's own alias does not count as a collision, because it does not make matching ambiguous.
- **External-ID formula screening reuses `formulaInjectionPrefix`.** It is the same risk, so the UI can show the same message.
- **The tail-anchor columns were added to schema v1 in place, without a migration.** The app is pre-release, so no installed databases exist.
- **The coverage gate is a small Dart script in root `tool/`, not a Python one.** That keeps `packages/rating_core` untouched and needs no new dependency. Its thresholds are named constants at the top of the file.
- **CI coverage output goes to `coverage/`,** which is already git-ignored.

## 5) Open questions

1. **Windows build check (blocks the S14B tick).** Please run these on Windows:
   ```
   flutter build windows --debug
   dir build\windows\x64\runner\Debug\
   ```
   and confirm no `sqlcipher*.dll` is listed. I left S14B unticked and "Current step" at S14B, because AGENTS.md says to tick only when every acceptance check passed. If you confirm, tick S14B and set "Current step: S15".
2. **Branch.** The prompt says to commit on `main`. This session may only push to `claude/ecstatic-ritchie-tnjnv4`, so the commit is there. Merge it when ready.
3. **The new CI steps have not run on GitHub yet.** One risk to watch: with Windows `core.autocrlf`, `build_runner` followed by `git diff --exit-code` could show line-ending noise. If it does, a `.gitattributes` with `*.g.dart text eol=lf` would fix it.
4. **New failure codes need Azerbaijani text later.** `nameCollidesWithAlias` and `duplicateExternalId` are codes only. Their messages will be added when the ARB file arrives in S21.

## 6) Next step

S15 Run, rows, issues and profile repositories (not started).
