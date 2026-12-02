# FinSoft Rating — Build Blueprint (Reference Copy)

> **Amendments Locked by Owner:**
> 1. Project & app name is **FinSoft Rating** (`finsoft_rating` app package, `rating_core` core package) at the repository root.
> 2. **100% Azerbaijani UI & Outputs:** All user-facing interface text, messages, confirmations, `.xlsx` sheet names/headers, and user runbooks must be in clean, fluent Azerbaijani (no English in the user-facing system).
> 3. Dedicated GitHub repository exists (`windows-latest` CI workflow required at M0).
>
> Authoritative source document: `documents/Daily Rating App Build Blueprint.docx`.

---

## 1. Mission and non-negotiables

At the end of every shift the chief of department gets an unsorted Excel export from FinSoft (the company's pawn system) listing employees and their approved sales for the day. She copies it into a fresh rating table and sorts it by sales. Employees with no sales are missing from the export but must still appear. The app does this in one controlled pass: drop the export in, let the app check it, confirm it, download an editable Excel file, send it by WhatsApp or email.

Thousands of dollars move through this business every day, so the app is judged on one thing: **it must never show a wrong number. When in doubt, it stops and says why.**

### Non-negotiables
- **Fail closed.** If any check fails, no result file is produced and the screen says what failed and where.
- **No silent guessing.** Fuzzy name matches, duplicates, odd statuses and odd dates are shown to the person, who decides. Every decision is logged.
- **Exact money.** Amounts are integers in minor units (cents). No floating point anywhere near a sum.
- **Everything reconciles.** Input total equals ranking total, exactly. Rows read equal rows counted plus rows excluded. Two independent code paths compute it and must agree.
- **A human confirms.** Nothing is exported until the chief has seen the control summary and pressed Confirm.
- **Reproducible.** The same file, roster and settings give an identical ranking every time. Each run stores the source file's SHA-256 hash.
- **Offline and private.** No network calls, no telemetry. Data stays on her PC.
- **Nothing overwritten, nothing lost.** Finished runs are immutable, exports never replace earlier files, the database is backed up.
- **Replaceable parts.** The input source and the screens can be swapped, so the same core can later live inside the main app.

Scope now: Windows desktop, one user, at most 3 pages, 100% Azerbaijani interface (per owner amendment). Not now: direct FinSoft feed, multi-user login, cloud, server, mobile.

---

## 2. What we know, assume and don't know

Every unknown below lives in configuration (a parser profile and a settings table), never in code. A correction from the chief is then a settings change, not a rewrite. Record each default picked in `DECISIONS.md`.

| Topic | Status | Default in the app |
|---|---|---|
| FinSoft export layout (sheet, header row, columns) | Unknown | Config-driven parser profile. Unrecognized layout stops with "Format tanınmadı" (Format not recognized) and lists found headers. Never guessed. |
| One row per sale or per employee | Unknown | Both work: amounts are summed per employee. Rows that look like totals or subtotals are flagged. |
| Employee ID in the export | Unknown | Match by ID if the profile maps one, otherwise by normalized full name. |
| Statuses, and exact word for "approved" | Partly known | Only configured approved words are summed. All other statuses are counted and shown, never summed. |
| Where the full employee list lives | Unknown | The app keeps its own roster, maintained by the chief. Optional import from Excel. |
| Currency and number format | Unknown | One currency, 2 decimals. Number format set in profile; ambiguous format blocks the run. |
| End-of-day time | Unknown | The app works with a date, not a time. End-of-day timer is a future feature. |
| Tie rule | Assumed | Equal totals share a rank (1, 2, 2, 4), then Azerbaijani alphabetical order. Configurable. |
| Employees with no sales | Known | Listed at the bottom of the ranking, sharing the last rank. |
| Sharing | Known | Open folder, copy file, email link. No automatic sending. |
| Output file | Known | `.xlsx` that opens and edits in Excel: clean ranking sheet plus optional check sheet (Azerbaijani titles/headers). |
| Language | Locked by owner | 100% Azerbaijani (`app_az.arb`). |

---

## 3. Architecture

Three layers with one-way dependencies:
- **Presentation (Flutter):** three page widgets (`Rating`, `Employees`, `History`), no business logic.
- **Application:** use cases (`ImportDay`, `ConfirmAndExport`, `ManageRoster`), orchestrating ports.
- **Core (`packages/rating_core`, pure Dart):** money, name matching, validation, ranking, reconciliation. Zero Flutter, file, clock, or network imports.
- **Adapters:** `SalesSource`, `RosterRepository`, `RunRepository`, `ResultExporter`, `Clock`, `FileStore`.

Stack: Flutter (stable) on Windows desktop; `riverpod`; `drift` on SQLite (encrypted build check per section 8); `excel`; `decimal` or strict hand-written parser; `crypto`; `desktop_drop`, `file_picker`, `open_filex`, `path_provider`, `url_launcher`, `window_manager`, `flutter_secure_storage`; `intl` with ARB files. Tests: `flutter_test`, `mocktail`, `integration_test`, property-based (`glados`). Pin exact versions and commit `pubspec.lock`.

Folder layout (at repo root):
- `packages/rating_core/` (`lib/src/{money,names,ranking,validation,reconcile}/`, `test/`)
- `lib/` (`app/`, `features/{rating,employees,history}/`, `data/`, `l10n/app_az.arb`)
- `test/`, `integration_test/`
- `tool/reference_check.py`
- `DECISIONS.md`, `README.md`, `AGENTS.md`

Each feature folder exposes one top-level embeddable widget taking dependencies from Riverpod providers (no routes, global singletons, or own shell).

---

## 4. Ranking rules

Pure function `buildRanking(day, roster, settings)`:
1. Take rows for selected date; rows with other dates raise an issue (never dropped silently).
2. Keep rows whose status is in the approved set; count all others per status.
3. Resolve each kept row to an employee (ID if mapped, else exact `nameKey` against active roster + confirmed aliases).
4. Unresolved rows block the run until mapped, added, or excluded with a reason (always showing unresolved amount).
5. Sum integer minor-unit amounts per employee.
6. Add active roster employees with no rows at `0`.
7. Sort: total (high to low) -> Azerbaijani alphabet key -> employee ID.
8. Assign competition ranks (`1, 2, 2, 4`); all zero totals share the last rank.
9. Run reconciliation checks (section 5) and return result.

### Names & Azerbaijani Sorting
- `nameKey`: Unicode NFC, trimmed, inner whitespace collapsed, case-insensitive folding `I`, `İ`, `ı`, `i` as one letter (so `"ILKIN"` matches `"İlkin"`). Other diacritics (`Ə` vs `E`) are NOT folded automatically; "did you mean" requires human confirmation and saves an alias.
- Ambiguous `nameKey` (>1 roster match) is treated as unresolved. Roster rejects duplicate active `nameKey`s.
- Azerbaijani alphabet order: `A B C Ç D E Ə F G Ğ H X I İ J K Q L M N O Ö P R S Ş T U Ü V Y Z`, unknown characters after by code point.
- Exported name always uses roster spelling.

---

## 5. Money safety and validation

- Minor units (`1250.50` -> `125050`), no `double` arithmetic in core.
- Strict parsing matching profile format; reject letters, extra decimal separator, `>2` decimals, unknown currency symbol (naming sheet, row, column).
- Excel binary doubles convert via shortest decimal text; reject `>2` decimals.
- Negative and zero amounts flagged; rows above per-row ceiling flagged.
- Dates are plain `YYYY-MM-DD` (no time zones/UTC). Multiple dates force user selection.
- Duplicate-looking rows (same employee, date, status, amount) are flagged, never auto-removed; repeated sale ID (if mapped) is blocking.

### Reconciliation (all hard stops on mismatch)
1. **Row accounting:** `read = approved + excluded_status + excluded_date + blank + rejected`.
2. **Money accounting:** `sum(approved inputs) = sum(ranking totals) + sum(user-excluded)`.
3. **File's own total:** If export contains a total row, must match detail sum; never counted as a sale.
4. **Dual computation:** Grouped map vs. sort-then-scan compared per employee.
5. **Ranking invariants:** Non-decreasing ranks, equal totals = equal ranks, every active employee once, inactive employee only with approved sales (raises issue).
6. **Output round-trip:** Read back `.xlsx` after writing and compare row-by-row and grand total.

### Severities
- **Blocking:** Unreadable file, missing column, unparseable amount, unresolved name, repeated sale ID, failed reconciliation. Export disabled; no override.
- **Needs confirmation:** Negative amount, over ceiling, possible duplicate, hidden rows/sheets/cols, empty file, no status column, inactive employee with sales. Checkbox + reason required; all logged.
- **Info:** Excluded by status (counted per status), blank rows ignored.

Existing finalized date allows only "Create corrected version (v2)" (in Azerbaijani) with a reason; never overwrites.

---

## 6. Reading the FinSoft export

Config-driven `parser_profile` stored in DB (sheet, header row in top 30, column aliases for required `employee name, amount, date` and optional `status, employee ID, sale ID`, approved status words, number/date formats, total row labels, limits: default 10 MB / 50,000 rows).

Steps:
1. **Copy first** to private temp folder + compute SHA-256.
2. **Gate checks:** `.xlsx` only (reject `.xlsm`, `.xls`, `.csv`, password-protected, corrupt, oversized, zip bombs). Parse in isolate with timeout.
3. **Values only:** Cached cell values only; formula without cached value is blocking. No macros, no external links.
4. **Structure:** Detect header, skip blank rows, flag hidden rows/columns/sheets, active filters, merged cells in data area.
5. **Classify rows:** data, blank, total/subtotal, invalid.
6. **Unrecognized layout:** Show found vs. expected headers and offer interactive "Map columns" (saves new profile version). Never guess.
7. **No status column:** Allowed only after explicit user confirmation.
8. **Coordinates & clean text:** Keep sheet + row coordinates; trim, NFC normalize, strip control/zero-width/NBSP chars, cap name length.

---

## 7. Database

Local SQLite via `drift`:
- Foreign keys on, `WAL`, `synchronous=FULL`, `STRICT` tables, `CHECK` constraints on money/status columns.
- `INTEGER` minor units, UUID text IDs, UTC ISO-8601 timestamps, `YYYY-MM-DD` run dates.
- Single-transaction multi-row mutations; `PRAGMA integrity_check` at startup (offer restore from backup if damaged).
- Versioned schema with migrations + tests from every past version. Release build starts empty; mock data only in debug builds.
- Tables: `app_meta`, `employees` (deactivate only, never hard-delete), `employee_aliases`, `parser_profiles` (immutable versions), `runs` (triggers block update/delete once `final`; unique `(run_date, version_no)`), `run_rows` (name snapshot, immutable once final), `run_issues`, `audit_log` (triggers block update/delete; SHA-256 hash chain `prev_hash` -> `hash`), `settings`.
- Read-only archive of source and result files (>=12 months setting). Audit entries never hold full sales rows.

---

## 8. Security

- Untrusted `.xlsx` isolate parsing + limits + values only.
- Formula injection prevention: text cells only in `.xlsx`; roster blocks leading `=`, `+`, `-`, `@`; round-trip test proves safety.
- Immutability + hash-chained `audit_log` + SHA-256 Verify action on History.
- Optional Argon2id/PBKDF2 PIN + idle auto-lock (default 10 min); SQLCipher with key in DPAPI-backed `flutter_secure_storage` (verify Drift+SQLCipher on Windows; if unreliable, use Windows file permissions + BitLocker and document in `DECISIONS.md`).
- Zero network code (CI fails on `http`/`HttpClient`/etc.).
- Exact pinned dependencies in `pubspec.lock`, OSV-Scanner/vuln check in CI, `.gitignore` + pre-commit guard blocking `.xlsx` outside `test/fixtures`.
- Rotating 14-day logs with codes, counts, IDs only.
- Every use case takes `Actor(id, role)`.

---

## 9. Interface

- Three pages in side nav (Rating, Employees, History) + Settings/Profile/PIN dialogs behind gear icon. One primary action per screen, >=14pt text, high contrast, keyboard operable, icon + text severities, min `1000 x 650`.
- Rating states: `idle`, `checking`, `blocked`, `needs confirmation`, `ready`, `exporting`, `done`, `failed`. Half-finished drafts persist across crash/close.
- Share: open folder / copy file / email draft / drag-to-WhatsApp tip (no auto-send).
- Result `.xlsx`: Azerbaijani sheet names/headers, frozen header row, `#,##0.00`, auto-fit widths, A4 print setup, values only + total row, optional Check sheet, `Rating_YYYY-MM-DD.xlsx` / `_v2.xlsx` (never overwrite).

---

## 10. Errors, recovery and backups

- `Result<T, AppFailure>`, no empty `catch` blocks (lint-enforced), global error boundary.
- **Safe 7-step export sequence:** check reconciliation & confirmations -> write temp file -> read-back verify -> compute SHA-256 -> atomic rename -> single DB transaction (rows, issues, final status, audit) -> archive source + result.
- Startup recovery repairs crash window (re-verifies verified result for draft run or quarantines orphan).
- SQLite Backup API at startup + after every final run (30 daily + monthly + optional second path), integrity-checked + archived; Restore UI tested before go-live.

---

## 11. Testing and acceptance

- Core: >=95% line coverage overall, 100% branch coverage on money parsing, reconciliation, and ranking.
- Property-based tests (`glados`), differential test (`tool/reference_check.py` pandas implementation across 1,000 random datasets), golden `.xlsx` files, widget + integration + migration + failure-injection tests.
- CI on `windows-latest`: strict lints, all tests, no-network check, vulnerability scan.
- **Mock Roster (12 fictional employees):** Nigar Əliyeva, Elçin Hüseynov, Günel Qasımova, İlkin Rzayev, Aysel Məmmədova, Tural Quliyev, Çinarə Babayeva, Ramin Əhmədov, Şəfa Nəbiyeva, Ülvi Cəfərov, Leyla Isgəndərova, Orxan Həsənli.
- **Reference CSV (`finsoft_mock_basic.xlsx`):**
  ```csv
  Date,Employee,Status,Amount
  2026-12-02,Nigar Əliyeva,Approved,1520.50
  2026-12-02,Nigar Əliyeva,Approved,1900.00
  2026-12-02,Elçin Hüseynov,Approved,1200.00
  2026-12-02,Elçin Hüseynov,Approved,900.00
  2026-12-02,GÜNEL QASIMOVA,Approved,2100.00
  2026-12-02,İlkin Rzayev,Approved,950.00
  2026-12-02,Ramin Əhmədov,Cancelled,400.00
  2026-12-02,Aysel M.,Approved,300.00
  2026-12-01,Tural Quliyev,Approved,500.00
  ```
  Expected for `2026-12-02` after mapping `"Aysel M."` -> `Aysel Məmmədova`: 9 rows read, 7 approved, 1 excluded by status, 1 excluded by date, input total & ranking total = `8,870.50`, 12 employees ranked, 7 with no sales (ordered `Ç, L, O, R, Ş, T, Ü`).
- Parallel run acceptance: >=10 real working days with zero unexplained discrepancies, signed off in writing.

---

## 12. Rollout and future FinSoft link

Mock demo -> real export profile (real file never enters repo) -> >=10-day parallel run -> go-live + fallback + one-page Azerbaijani runbook -> future `FinSoftFeedSource` & `DayClosePolicy` (design only, do not build now).

---

## 13. Build order and working rules

Milestones: `M0` Scaffold -> `M1` Core -> `M2` Database -> `M3` Excel adapter -> `M4` Rating page -> `M5` Employees page -> `M6` History page -> `M7` Hardening -> `M8` Package. Stop at every gate and report what passed before moving on.
