# Architecture & Product Decisions

Format per entry: ID, date, decision, reason, status.

- **D-001** (2026-12-02) Flutter on Windows desktop, local-only, no server.
  - *Reason:* Single-PC offline operation with local data privacy and native Windows packaging.
  - *Status:* Confirmed.
- **D-002** (2026-12-02) Pure Dart core package named `rating_core` (name kept from the blueprint), no Flutter or IO imports.
  - *Reason:* Keeps domain logic deterministic, testable, and reusable outside the Flutter UI layer.
  - *Status:* Confirmed.
- **D-003** (2026-12-02) Exact Flutter and Dart versions in use:
  ```text
  Flutter 3.44.8 • channel stable • https://github.com/flutter/flutter.git
  Framework • revision 058e0af2c2 (4 months ago) • 2026-07-23 10:56:21 -0700
  Engine • hash 13ffd72b2f9a5ca4db2a74ea52d5353ec2e8f939 (revision 0cd610717b) (4 months ago) • 2026-07-23 16:11:34.000Z
  Tools • Dart 3.12.2 • DevTools 2.57.0
  ```
  - *Reason:* Pin toolchain baseline and track exact environment across CI and local builds.
  - *Status:* Confirmed.
- **D-004** (2026-12-02) 100% Azerbaijani UI, error messages, `.xlsx` outputs, and user runbook from day one, via `app_az.arb`. No English-first phase. The core returns issue codes only. Supersedes the blueprint's English-first wording.
  - *Reason:* Owner requirement for direct corporate Azerbaijani usability with zero leftover English text.
  - *Status:* Confirmed.
- **D-005** (2026-12-02) Strict analyzer settings (`strict-casts`, `strict-inference`, `strict-raw-types`) and lint rules (`avoid_print`, `empty_catches`, `avoid_catches_without_on_clauses`, `only_throw_errors`, `unawaited_futures`, `avoid_dynamic_calls`, `prefer_final_locals`, `always_declare_return_types`). Also: `cupertino_icons` removed (`flutter_lints: 6.0.0`, `lints: 6.1.0`, `test: 1.33.0` pinned with exact versions).
  - *Reason:* Prevent silent type/error bugs and remove unused iOS boilerplate in a Windows-only Material 3 app; exact pins ensure reproducible builds.
  - *Status:* Confirmed.
- **D-006** (2026-12-02) Portfolio disclosure: obtain written company permission before naming FinSoft or the company publicly (`README`, LinkedIn, screenshots). Fake data only.
  - *Reason:* Protect proprietary and employee/sales confidentiality.
  - *Status:* Confirmed.
- **D-007** (2026-12-02) Product name `FinSoft Rating`; package `finsoft_rating`; root widget `FinSoftRatingApp`; window title `"FinSoft Rating"`; rules file `.cursor/rules/finsoft-rating.mdc`. Any earlier working name must not appear in code or files.
  - *Reason:* Lock consistent branding and identifier conventions across codebase and UI.
  - *Clarification (S14B):* `.cursor/rules/finsoft-rating.mdc` is only a pointer to `AGENTS.md`; it holds no rules of its own. `AGENTS.md` is the single rules file (D-008).
  - *Status:* Confirmed.
- **D-008** (2026-12-02) Canonical locations: repo = the existing workspace root (no nested repo); blueprint = `documents/BLUEPRINT.md` (the `.docx` beside it is a historical export, never edit it); rules = `AGENTS.md` (single file); progress = `PROGRESS.md`; decisions = `DECISIONS.md`. Where the blueprint conflicts with a D-entry, the D-entry wins.
  - *Reason:* Prevent duplicate documentation or drifted sources of truth.
  - *Clarification (S14B):* `.cursor/rules/finsoft-rating.mdc` (D-007) is only a pointer to `AGENTS.md` and must never carry rules itself.
  - *Status:* Confirmed.
- **D-009** (2026-12-02, updated 2026-12-05) Database encryption uses SQLCipher via `sqlite3: 3.5.2` Dart Native Assets (`hooks.user_defines.sqlite3.source: sqlcipher` in `pubspec.yaml`, bundling SHA-256-verified `sqlcipher.x64.windows.dll`). Note: `sqlcipher_flutter_libs 0.7.0+eol` is an obsolete no-op stub for `sqlite3` 2.x and is not used.
  - *Reason:* S12 Windows spike confirmed `flutter test`, `flutter build windows --debug` (`build\windows\x64\runner\Debug\sqlcipher.dll`), `STRICT` tables (`sqlite_version() >= 3.37.0`), `PRAGMA cipher_version`, and `PRAGMA key` encryption/decryption all work cleanly and reliably on Windows without CMake/ABI issues.
  - *Status:* Superseded by A-002. History kept above; the SQLCipher hook, `PRAGMA key` handling, and the spike test were removed in S14B.
- **D-010** (2026-12-02) The guards (`tool/guard_no_network.dart`, `tool/guard_data_files.dart`) are tripwires (static scans), not proof; they check direct dependencies only (transitive packages such as `http` appear legitimately through test tooling). Code review still applies.
  - *Reason:* Provide fast deterministic CI and pre-commit tripwires without breaking standard Dart/Flutter dev/test tooling.
  - *Status:* Confirmed.
- **D-011** (2026-12-02) CI = a `windows-latest` job (Flutter `3.44.8` pinned to D-003, `--enforce-lockfile`, `flutter analyze`, `dart analyze --fatal-infos`, `flutter test`, `dart test`, both guard scripts) plus a separate `ubuntu-latest` OSV job (`google/osv-scanner-action/osv-scanner-action@v2.7.1` scanning both `pubspec.lock` files with `permissions: contents: read`). Actions are pinned to version tags; SHA pinning is an optional later hardening.
  - *Reason:* Automate quality, safety-guard, and vulnerability checks on every push and PR without requiring extra repository permissions.
  - *Implementation note (S14B):* The windows job now also runs `dart format --output=none --set-exit-if-changed .` (root, which includes `tool/` and `test/`, and `packages/rating_core`); `dart run build_runner build --delete-conflicting-outputs` then `git diff --exit-code` (generated code must be fresh); the `rating_core` coverage gate (`dart test --coverage --branch-coverage`, `coverage:format_coverage`, then `tool/check_core_coverage.dart`: overall lines >= 95%, and 100% lines and branches in `money`, `validation`, `reconcile`, `ranking`); and `actions/setup-python@v5` (Python 3.12) plus `dart run tool/run_differential_check.dart` (1,000 datasets). Job timeout raised from 25 to 40 minutes for the extra steps. The tree was formatted once in this step.
  - *Status:* Confirmed.
- **D-012** (2026-12-02) `.gitignore` re-includes `.xlsx`, `.xls`, and `.xlsm` only under `test/fixtures`; the pre-commit hook (`tool/hooks/pre-commit`) is a local convenience enabled with `core.hooksPath`, and CI is the enforcement.
  - *Reason:* Allow mock and hostile test fixtures inside `test/fixtures/` while blocking accidental real spreadsheets or database/key artifacts locally and in CI.
  - *Status:* Confirmed.
- **D-013** (2026-12-02) `Money` is an `int` of minor units (2 decimal digits). Parse limit per single amount: `10^12` minor units (`10,000,000,000.00`). Arithmetic bound: `10^18` minor units; exceeding it throws `MoneyOverflowException` (enough for `10^6` maximal rows).
  - *Reason:* Guarantees exact integer sums with zero floating-point drift while catching arithmetic overflow before 64-bit integer wrap.
  - *Status:* Confirmed.
- **D-014** (2026-12-02) Parser strictness, assumed pending real FinSoft data: no `+`, no parentheses for negatives, no Unicode minus, no mixed thousands separators, no leading zeros, no fewer than one or more than two decimal digits (`"12."` and `"12.500"` fail), currency symbols only if configured and case-sensitive, `"-0.00"` equals zero. Failures return codes only (never raw input).
  - *Reason:* Fail-closed parsing prevents silent misinterpretation of ambiguous spreadsheets and keeps sensitive values out of logs.
  - *Status:* Assumed.
- **D-015** (2026-12-02) Numeric (`double`) cells are converted through Dart's shortest round-trip text (`toString()`) and must have at most 2 decimal digits. Floating-point noise (for example `0.30000000000000004`) is rejected as `tooManyDecimalDigits` instead of rounded. Revisit when real FinSoft files exist (S19, S31).
  - *Reason:* Rejecting noisy binary floats instead of silently rounding prevents disguised rounding discrepancies from entering financial totals.
  - *Status:* Assumed.
- **D-016** (2026-12-02) Dev dependency `coverage: 1.16.2` (exact pinned version) added to `packages/rating_core` only to measure test line and branch coverage.
  - *Reason:* Enables reproducible LCOV line and branch coverage verification for `rating_core` without affecting runtime dependencies.
  - *Status:* Confirmed.
- **D-017** (2026-12-02) Pure-Dart Unicode NFC in `rating_core` covers Latin-1 Supplement, Latin Extended-A, Romanian comma-below (`Ș/ș`, `Ț/ț`), and multi-mark sequences (`Ḉ/ḉ`, `U+0300`..`U+0331`) with canonical combining class ordering (`i+\u0307` stays `i\u0307` in `toNfc`). `maxEmployeeNameLength = 100` runes without silent truncation (`isDisplayNameTooLong` flags oversized names). `buildNameKey` folds `I`, `İ`, `ı`, `i` (and `i+\u0307`) to `'i'`, lowercases ASCII/Azerbaijani/supported Latin letters, and never folds `Ə/E`, `Ö/O`, `Ü/U`, `Ş/S`, `Ç/C`, `Ğ/G` automatically.
  - *Reason:* Keeps `rating_core` dependency-free (`dart:core` only) while preventing silent diacritic conflation or name truncation during matching.
  - *Status:* Confirmed.
- **D-018** (2026-12-02) `AzerbaijaniCollation` uses the 32-letter Azerbaijani alphabet order (`A B C Ç D E Ə F G Ğ H X I İ J K Q L M N O Ö P R S Ş T U Ü V Y Z`), placing dotless `I/ı` before dotted `İ/i`, assigning `1000 + codePoint` to unknown/non-alphabet characters, sorting shorter prefixes first, and applying normalized UTF-16 code-unit comparison (`normA.compareTo(normB)`) as a deterministic secondary tie-breaker.
  - *Reason:* Guarantees a strict total order matching Azerbaijani alphabet rules while preserving the distinction between collation (`I/ı` < `İ/i`) and matching (`buildNameKey` folds all four).
  - *Status:* Confirmed.
- **D-019** (2026-12-02) Calendar dates in core use strict `LocalDate` (`YYYY-MM-DD`, years `1..9999`, no `DateTime` or timezone/UTC conversion).
  - *Reason:* Prevents timezone or DST shifts from altering calendar run dates across environments and keeps core date validation deterministic.
  - *Status:* Confirmed.
- **D-020** (2026-12-02) Core validation issues carry `ValidationIssueCode`, `IssueSeverity`, `CellLocation`, `isResolved`, and typed string parameters only; all Azerbaijani wording lives in the UI ARB layer.
  - *Reason:* Keeps `rating_core` free of user-facing prose while preserving structured machine parameters for UI localization and audit logging.
  - *Status:* Confirmed.
- **D-021** (2026-12-02) Deterministic issue IDs (`code:global`, `excludedByStatus:<token>`, `ambiguousEmployeeMatch:roster:<key>`, `code:row:<rowIndex>`), `saleId` uniqueness (`repeatedSaleId`, blocking) vs `(employeeId, date, status, amount)` duplicate heuristic (`possibleDuplicateRow`, `needsConfirmation` supporting operator `excludeRow`), non-fallback when `externalId` is provided, and mandatory non-empty reason for all confirmations and row exclusions.
  - *Reason:* Keeps `IssueResolution` bindings stable across validation re-runs, enforces fail-closed identity matching when external IDs are supplied, and ensures all operator overrides are justified and auditable.
  - *Implementation note (S14A):* A manual mapping counts only when `confirmed`, `mappedEmployeeId` names a roster employee, and `reason.trim()` is non-empty; otherwise the row stays `unresolvedEmployee` (blocking). A valid mapping stays in `RankingResult.issues` under the same ID as a resolved trace (`needsConfirmation`, `isResolved = true`, params `resolution = mapped`, `mappedEmployeeId`); the reason stays in the caller's `IssueResolution` under that ID. Blocking issues are never marked resolved, so "blocking = no override" still holds. Row-level `ambiguousEmployeeMatch:row:<n>` (params `candidateEmployeeIds`) is cleared by the same resolutions (exclude with a reason, or map with a reason to one of the candidates). Roster-level ambiguity now also covers a name key colliding with another employee's alias key and an alias key shared by two employees. Repeated `rowIndex` values block as `invalidRowStructure:duplicateRowIndex:<n>` before any row is used, keeping row-scoped issue IDs unique (checked across all sheets, which is stricter than "same sheet").
  - *Status:* Confirmed.
- **D-022** (2026-12-02) Competition ranking (`1, 2, 2, 4`) with tie-breakers `total desc -> Azerbaijani alphabet asc -> employee ID asc`; all zero-sale active employees share the bottom rank (when `allowZeroSaleActiveEmployees` is true); inactive employees appear only if they have approved sales (requiring confirmation); `reconciliation` stays `null` until S08 so export remains fail-closed. Superseded by D-023 (S08).
  - *Reason:* Matches FinSoft Rating's deterministic Azerbaijani ranking rules while keeping `canExport` fail-closed until dual-path reconciliation is implemented in S08.
  - *Status:* Confirmed.
- **D-023** (2026-12-02) Dual computation uses grouped-map vs independent sort-then-scan; reconciliation enforces row accounting, money accounting (`approvedInputSum == rankingTotalSum + userExcludedSum`), file total cross-check (`fileReportedTotal == validated.approvedInputSum`), dual parity, and ranking invariants as un-overridable blocking checks wired into `buildRanking`.
  - *Reason:* Guarantees independent verification of integer money conservation, row partitioning, workbook totals, and ranking invariants so `canExport` remains fail-closed on any discrepancy.
  - *Implementation note (S14A):* The file total row is compared against `RatingSettings.fileTotalScope`: `approvedPlusUserExcluded` (default, the rule above) or `allDetailRows` (every `RowKind.data` row amount regardless of status or date; blank and total rows never count). If any data row has no parsed amount, the `allDetailRows` sum is unknown and the check fails closed. The `totalRowMismatch:reconcile` issue now carries `scope` and `expectedTotal`.
  - *Status:* Confirmed.
- **D-024** (2026-12-02) Blueprint Section 11 12-employee mock roster and 9-row known-answer fixture locked into regression tests (`8,870.50` grand total, competition rank `1, 2, 2, 4`, zero-sale order `Ç, L, O, R, Ş, T, Ü`).
  - *Reason:* Establishes a permanent, deterministic regression baseline matching the blueprint's exact reference dataset before and after resolving `"Aysel M."`, under user exclusion, and under total-row cross-checking.
  - *Status:* Confirmed.
- **D-025** (2026-12-02) Dev dependency `glados: 1.1.7` (exact pinned version) added to `packages/rating_core` for deterministic property-based testing (`ExploreConfig` with fixed `Random` seeds). Also normalized `buildNameKey` output with `toNfc` after `I/İ/ı/i` folding so dotless `ı` + combining mark inputs (e.g., `ı\u0306` -> `ĭ`) remain idempotent.
  - *Reason:* Enables reproducible property-based verification of `Money`, `nameKey`, `AzerbaijaniCollation`, and `buildRanking` invariants without affecting runtime dependencies.
  - *Status:* Confirmed.
- **D-026** (2026-12-05) Differential test oracle `tool/reference_check.py` verifies 1,000 deterministic datasets (`Random(42)`, including both exportable and blocked/issue scenarios) against `rating_core` as the mandatory M1 exit gate. `tool/reference_check.py` supports `pandas` `groupby` with exact Python `int` sums when installed and falls back to pure Python stdlib `int` + `unicodedata` (used on this machine where `pandas` is not installed).
  - *Reason:* Provides an independent second implementation free of `float` drift to cross-check validation, `nameKey`, Azerbaijani collation, grouping, competition ranking, and reconciliation across 1,000 datasets before starting M2.
  - *Status:* Confirmed.
- **D-027** (2026-12-05) Root `pubspec.yaml` pins exact database/codegen dependencies: `drift: 2.35.4` (type-safe SQLite ORM & migrations), `sqlite3: 3.5.2` (native SQLite/SQLCipher bindings via Dart Native Assets, replacing `sqlite3_flutter_libs`/`sqlcipher_flutter_libs`), `path: 1.9.1` (cross-platform path joining for temp/DB files), `drift_dev: 2.35.3` (Drift code generator), and `build_runner: 2.15.1` (Dart build runner). SQLite PRAGMA baseline: `foreign_keys = ON` (`1`), `synchronous = FULL` (`2`), `journal_mode = WAL` on file-backed DBs (`memory` on in-memory DBs), and `STRICT` tables (`sqlite_version() >= 3.37.0`). Generated `*.g.dart` passes all strict `analysis_options.yaml` rules without exclusions.
  - *Reason:* Guarantees reproducible builds, strict type/constraint enforcement, crash-safe durability (`WAL` + `FULL`), and zero lint-rule relaxation.
  - *Implementation note (S14B):* `sqlite3` now uses plain SQLite native assets (the `hooks.user_defines.sqlite3.source: sqlcipher` block was removed, A-002); `pubspec.lock` was unchanged by the removal. `AppDatabase.openFile` takes no key and runs no `PRAGMA key`. A test asserts the file DB opens without a key, `PRAGMA cipher_version` returns no row, the file starts with the plain `SQLite format 3` header, and `sqlite_version() >= 3.37.0`. `app_meta` gained `audit_tail_seq` (`CHECK >= 0`, default 0) and `audit_tail_hash` (default genesis) in schema v1 (pre-release, no installed databases exist, so no migration step).
  - *Status:* Confirmed.
- **D-028** (2026-12-05) Root `pubspec.yaml` pins `crypto: 3.0.8` (SHA-256 hashing) and `uuid: 4.6.0` (v4 UUID event/entity identifiers). `audit_log` uses genesis `prev_hash = '0' * 64` and `entry_hash = SHA-256(prev_hash + '|' + canonical_json)` where `canonical_json` is the deterministic-key JSON object `{"id", "occurred_at", "actor_id", "actor_role", "action_code", "entity_type", "entity_id", "metadata_json"}`. SQLite `BEFORE INSERT/UPDATE/DELETE` triggers (`trg_audit_log_no_update`, `trg_audit_log_no_delete`, `trg_runs_final_no_update`, `trg_runs_final_no_delete`, `trg_run_rows_final_no_insert`, `trg_run_rows_final_no_update`, `trg_run_rows_final_no_delete`) enforce immutability of finalized `runs`/`run_rows` and append-only `audit_log` at the database engine level and are verified on every open.
  - *Reason:* Ensures tamper-evident audit trails and database-enforced immutability independent of application-layer code paths.
  - *Implementation note (S14B):*
    - B1: `run_rows` triggers lock a row when its run is `final` or `quarantined`, and the update trigger checks both `OLD.run_id` and `NEW.run_id`, so a row can no longer be moved into or out of a locked run.
    - B2: the same three triggers now guard `run_issues` (`trg_run_issues_final_no_insert/_update/_delete`).
    - B3: `DbTriggers.verifyInstalled` compares each required trigger and both partial unique indexes against the expected DDL text in `sqlite_master` (whitespace, a trailing `;` and `IF NOT EXISTS` normalized), so a same-named but gutted trigger fails closed with `altered_trigger_<name>` / `altered_index_<name>`.
    - B4: every `append` also writes `app_meta.audit_tail_seq` / `audit_tail_hash` in the same transaction; `verifyChain` fails (`tailAnchorMatched = false`) when the last chained entry does not match the anchor, so truncating the newest entries is detected.
  - *Status:* Confirmed.
- **D-029** (2026-12-05, date corrected from a mistyped 2026-12-06) Roster and alias mutations (`DriftRosterRepository` implementing `RosterRepository`) reject empty/oversized names and leading formula-injection prefixes (`=`, `+`, `-`, `@` checked both after left-trimming and after `normalizeDisplayName` control-character stripping), block duplicate active `nameKey`s and colliding `aliasKey`s, enforce soft-only deactivation (`is_active = 0`), and log non-PII action codes (`employee_created`, `employee_updated`, `employee_deactivated`, `employee_reactivated`, `alias_added`, `alias_removed`) atomically in the same SQLite transaction with `Actor(id, role)`.
  - *Reason:* Prevents spreadsheet formula injection, preserves historical run integrity via soft deactivation, prevents ambiguous active roster keys, and guarantees atomic non-PII audit logging.
  - *Implementation note (S14B, B5):* `createEmployee`, `updateEmployee` and `setEmployeeActive(true)` reject a name key equal to any alias key of another employee, active or not (`nameCollidesWithAlias`); an employee may keep a name equal to its own alias. `addAlias` rejects any active employee name key (including the owner's) and any existing alias key (`duplicateAlias`). `externalId` is trimmed (blank becomes null), screened for `=`, `+`, `-`, `@` (`formulaInjectionPrefix`), and unique among active employees (`duplicateExternalId`), backed by the partial unique index `idx_employees_active_external_id` (verified on open). Uniqueness for an inactive employee is checked at reactivation.
  - *Status:* Confirmed.

## Owner amendments (2026-12-05, after the S02–S14 PM audit)

Amendments are numbered `A-xxx` so they do not consume the `D-030`…`D-051` numbers reserved by the pre-written step prompts. Where an amendment conflicts with a `D-` entry, the blueprint or AGENTS.md, the amendment wins.

- **A-001** (2026-12-05) PIN and auto-lock removed. S32 is cancelled; no `flutter_secure_storage`, no `autoLockMinutes` setting, no lock overlay.
  - *Reason:* Single manager on a single PC; a PIN adds a lockout failure mode without adding reliability.
  - *Status:* Confirmed (owner).
- **A-002** (2026-12-05) Database encryption (SQLCipher) removed; supersedes D-009. Data protection = all app data under the user's own `%LOCALAPPDATA%` profile folder (per-user Windows permissions by default) plus a BitLocker recommendation in the runbook. No `icacls` changes, no BitLocker probing.
  - *Reason:* A lost or reset Windows profile would make an encrypted database and every encrypted backup unrecoverable; restorable history is worth more than at-rest encryption on a single managed PC.
  - *Status:* Confirmed (owner). Implemented in S14B.
- **A-003** (2026-12-05) Exported `.xlsx`: all text (names, labels, dates) is written as text cells; money and counts are written as numeric cells (amount `<v>` written from `Money.toCanonicalString()`, never via `double` arithmetic) with `#,##0.00`; zero formulas anywhere. Amends AGENTS.md §4 "text cells only".
  - *Reason:* The manager must be able to edit and sum the file in Excel; numeric cells cannot carry formula injection, and all text cells remain inert.
  - *Status:* Assumed (PM default; owner may override). Implemented in S20.
- **A-004** (2026-12-05) Output file name is `Reytinq_YYYY-MM-DD.xlsx` for v1 and `Reytinq_YYYY-MM-DD_vN.xlsx` for corrected versions (N = run version). If that name already exists on disk, append `_2`, `_3`… after it; never overwrite.
  - *Reason:* No English in user-facing outputs; the file version must equal the run version so History and files never disagree.
  - *Status:* Assumed (PM default; owner may override).
- **A-005** (2026-12-05) No `url_launcher` and no email draft. Share = open file, open folder (Explorer selects the file), copy path, and a tip to drag the file into WhatsApp or an email.
  - *Reason:* `mailto:` cannot attach the file, so the draft adds little; removing `url_launcher` removes the only network-capable dependency.
  - *Status:* Assumed (PM default; owner may override).
- **A-006** (2026-12-05) The source/result archive is never auto-deleted. The `archiveRetentionMonths` setting is removed; a missing archived file is always reported by Verify.
  - *Reason:* Removes a deletion code path and makes "missing" always mean a problem.
  - *Status:* Confirmed (PM, follows the owner's "keep it simple").
- **A-007** (2026-12-05) Status words: matched through `buildStatusKey` (same folding as `nameKey`, so `TƏSDİQLƏNİB` = `təsdiqlənib`); the parser profile is the single source of `approvedStatuses` and `excludedStatuses`; any status in neither list, including blank, is BLOCKING (`unknownStatus`) until the user adds it to one list (new profile version). No default Azerbaijani status words are invented: the mock profile uses `approved` / `cancelled`; real words come from the manager's real export.
  - *Reason:* Audit found that uppercase `İ` broke matching and that unknown statuses were silently excluded as info, which could export a reconciled but wrong ranking.
  - *Status:* Confirmed (PM). Implemented in S14A: `buildStatusKey` (= `buildNameKey` folding) for rows and configured tokens; `RatingSettings.excludedStatuses` (default empty, must not overlap `approvedStatuses`); `unknownStatus:<key>` is blocking, one per distinct key (params `status`, `count`, `sheet`, `row`), counted as rejected, and no resolution clears it. Applies to rows on the run date; a missing status column keeps its confirmation path.
- **A-008** (2026-12-05) Money display at UI/export edges: Azerbaijani style `1 250,50` with a currency symbol from settings (default `₼`). The `.xlsx` uses numeric cells with `#,##0.00`, so Excel shows the manager's own locale.
  - *Reason:* Owner confirmed the currency is Azerbaijani manat (AZN, `₼`); the blueprint's "dollars" wording is superseded. Kept as a setting so the symbol is not hardcoded.
  - *Status:* Confirmed (owner, 2026-12-05).
- **A-009** (2026-12-05) File total row scope is configurable (`fileTotalScope`: approved+user-excluded [default] or all detail rows) until a real FinSoft export shows what its total row sums.
  - *Status:* Open — confirm with a real (anonymized) export. Implemented in S14A: `FileTotalScope { approvedPlusUserExcluded (default), allDetailRows }` used by the reconciler (see D-023 note).
- **A-010** (2026-12-05) An employee whose net total is negative blocks export (`negativeEmployeeTotal`) until rows are excluded with a reason, so zero-sale employees always share the last rank.
  - *Status:* Assumed (safest default). Implemented in S14A: after all confirmations/exclusions, each employee with a total below zero raises blocking `negativeEmployeeTotal:<employeeId>` (params `employeeId`); a total of exactly zero is allowed. Also in S14A (blueprint "other-date rows raise an issue"): `noRowsForSelectedDate` (blocking) when data rows exist but none is on the selected date, and `noApprovedRows` (needs confirmation with a reason) when rows exist for the date but none is approved.
- **A-011** (2026-12-05) Step prompts and reports live in tracked `handoff/`. Each step writes `handoff/Sxx_report.md` before committing and includes it in the step commit, so the tree is clean afterwards.
  - *Status:* Confirmed.
- **A-012** (2026-12-05) Known limitation: the second computation path and the Python oracle share the comparator/rank logic and were ported from the Dart code, so they catch transcription errors more than specification errors. Mitigations: S14A writes new oracle rules from prompt text; the real acceptance test is the manager's ≥10-day parallel run.
  - *Status:* Accepted.
