# FinSoft Rating — Workspace Rules & Project Baseline

These rules are **always active** for every agent, chat, and `/teamwork` session working in this repository. Every decision and line of code must align with these rules and the full blueprint in `documents/BLUEPRINT.md` (and `documents/Daily Rating App Build Blueprint.docx`).

## 1. Project Identity & Formal Amendments

- **Project Name:** **FinSoft Rating** (Flutter Windows app package: `finsoft_rating`; pure Dart core package: `rating_core`), rooted at the repository root.
- **100% Azerbaijani Interface & Outputs (Mandatory Amendment):**
  - All user-facing UI, menus, buttons, dialogs, validation/error messages, confirmation prompts, `.xlsx` sheet names/headers (e.g., `"Reytinq"`, `"Yoxlama"`), and user runbooks MUST be in clean, fluent corporate Azerbaijani (`app_az.arb`).
  - **No English** in user-facing text or exported `.xlsx` files.
  - Record exact chosen Azerbaijani sheet/column names and status labels in `DECISIONS.md` and lock them into golden `.xlsx` tests.
- **Mock Data Only:** Zero real FinSoft exports, real employee names, or real sales figures anywhere in the repository (including tests, fixtures, docs, and screenshots). A pre-commit check must block `.xlsx` files outside `test/fixtures`.
- **Portfolio Note:** Record in `DECISIONS.md` to obtain company permission before naming the company publicly in a portfolio.

## 2. Non-Negotiables (Reliability Above Everything)

1. **Fail closed:** Any validation, format, parsing, or reconciliation failure blocks export with an exact location (sheet, row, column) and clear Azerbaijani explanation. Never produce partial files.
2. **No silent guessing:** Unrecognized layouts, unresolved names, fuzzy matches, duplicate-looking rows, negative/over-ceiling amounts, hidden rows/columns/sheets, missing status columns, and multiple dates are surfaced to the user, who decides. A decision needs no typed reason: the user confirms it in a pop-up that asks whether to continue (A-028). Every decision is audit-logged.
3. **Exact integer money:** Store and sum all monetary amounts as `int` minor units (cents, e.g. `1250.50` -> `125050`). **Zero `double` arithmetic** anywhere in `rating_core`. Excel numeric doubles must convert via shortest decimal text and reject `> 2` decimal places. Formatting occurs only at UI/export edges.
4. **Everything reconciles:** Before finalizing any run, all checks must agree:
   - Row accounting (`read = approved + excluded_status + excluded_date + blank + rejected`)
   - Money accounting (`sum(approved inputs) = sum(ranking totals) + sum(user-excluded)`)
   - File's own total row cross-check (excluded from sales, must match detail sum if present)
   - Dual independent computation (grouped map vs. sort-then-scan)
   - Ranking invariants (non-decreasing ranks, equal totals = equal ranks, every active employee exactly once, inactive employee only if they have approved sales + confirmation)
   - `.xlsx` write-then-read-back verification matching in-memory results row-by-row and in grand total
5. **Human confirms:** Nothing is exported until the user reviews the control summary and presses Confirm (button disables while working to prevent double export).
6. **Reproducible & Immutable:** Store source and output SHA-256 hashes. Finished `final` runs and `run_rows` are immutable (enforced by SQLite triggers). `audit_log` is append-only and hash-chained (`SHA-256(prev_hash + canonical_entry)`). Existing files are never overwritten (`_v2`, etc.).
7. **Private (internet allowed, A-013):** No telemetry, analytics, crash reporters or update pings; no employee names or amounts sent anywhere without a dedicated decision entry. CI fails on telemetry/crash-reporting packages. Logs hold codes, counts, and IDs only—never names or amounts.

## 3. Architecture & Boundaries

Strict one-way dependencies across three layers plus adapters:

- **Presentation (`lib/features/{rating,employees,history}`, `lib/app`):** Flutter Windows UI only. Zero business logic. Each feature exposes one embeddable top-level widget driven by Riverpod providers (no hardcoded routes/singletons). Max 3 main pages; Settings and Parser Profile live in dialogs behind a gear icon.
- **Application:** Use cases (`ImportDay`, `ConfirmAndExport`, `ManageRoster`) orchestrating core + ports, accepting `Actor(id, role)`.
- **Core (`packages/rating_core`):** Pure Dart package with **zero Flutter, file-system, database, clock, or network imports**. Exposes pure `buildRanking(day, roster, settings)`.
- **Adapters (`lib/data`):** Implementations of `SalesSource`, `RosterRepository`, `RunRepository`, `ResultExporter`, `Clock`, `FileStore`.

## 4. Core Ranking, Name Matching & Security Rules

- **`nameKey`:** Unicode NFC, trimmed, inner whitespace collapsed, case-insensitive with `I / İ / ı / i` folded as one letter. Other diacritics (`Ə/E`, `Ö/O`, `Ü/U`, `Ş/S`, `Ç/C`, `Ğ/G`) are **never** folded automatically. There are no aliases (A-018): an input name that does not match a roster name exactly is blocking. Roster names are lower-case English `ad. soyad` (A-020).
- **Azerbaijani Alphabet Sort:** `A B C Ç D E Ə F G Ğ H X I İ J K Q L M N O Ö P R S Ş T U Ü V Y Z`, unknown characters after by code point. Zero-sale active employees appear at the bottom sharing the last rank, sorted in Azerbaijani alphabetical order.
- **Competition Ranking:** `1, 2, 2, 4`; tie-breakers: total desc -> Azerbaijani alphabet key -> employee ID. Exported names always use roster spelling.
- **Untrusted `.xlsx` Parsing:** `.xlsx` only (reject `.xlsm`, `.xls`, `.csv`, password-protected, corrupt, zip-bombs). Copy-first to private temp + SHA-256. Parse cached values only inside an isolate with a timeout.
- **Formula Injection Guard:** Roster blocks leading `=`, `+`, `-`, `@`. Exports contain values only and zero formulas: all text as text cells, money/counts as numeric cells (A-003), verified by round-trip test.
- **Database (`drift` SQLite):** Foreign keys on, WAL, `synchronous=FULL`, `STRICT` tables, `CHECK` constraints, `PRAGMA integrity_check` at startup, SQLite Backup API + verified restore, read-only archive (never auto-deleted, A-006). No database encryption (A-002): data lives in the user's `%LOCALAPPDATA%` profile folder; BitLocker is recommended in the runbook.

## 5. Error Handling & Milestone Gates

- Fallible operations return `Result<T, AppFailure>`. **No empty `catch` blocks** (enforced by lint). Global error boundary catches unexpected errors safely.
- **Unknowns live in config (`parser_profiles`, `settings`) and `DECISIONS.md`**, never hardcoded.
- **Strict Milestone Order (Stop & Report at Each Gate):**
  - `M0` Scaffold (`rating_core`, strict lints, GitHub Actions `windows-latest` CI, `DECISIONS.md`, no-network check)
  - `M1` Core (money, `nameKey`, Azerbaijani sort, validation, ranking, dual computation, reconciliation; >=95% line / 100% critical branch coverage + 1,000-dataset `tool/reference_check.py` match) — **NO UI work before M1 passes**
  - `M2` Database (Drift schema, triggers, migrations, audit chain, backups)
  - `M3` Excel adapter (parser profiles, gates, exporter round-trip, fixtures)
  - `M4` Rating page (8 states, safe 7-step export, crash recovery, failure injection tests)
  - `M5` Employees page
  - `M6` History page (verify integrity, corrected versions)
  - `M7` Hardening (settings, data folder check, backup/restore UI, logs, full Azerbaijani localization; PIN and encryption removed by A-001/A-002)
  - `M8` Package (Windows installer, clean-machine test, README, Azerbaijani runbook, mock screenshots)

## 6. Agent Working Rules

- Never invent business rules; choose the safest configurable default and document it in `DECISIONS.md`.
- Never weaken, skip, or delete a test to make it pass.
- Pin exact dependency versions (only from `pub.dev`, with stated justification) and commit `pubspec.lock`.
- Small commits; run analyzer and all tests before each commit.
- Explain every newly created file in 2–3 plain sentences so the owner can understand and defend it.
- A feature is complete only with code, tests, error states, Azerbaijani localization strings, audit entries, and docs.

## FinSoft Rating build rules (added in S01)

- **Sources of truth and precedence:** `DECISIONS.md` overrides `documents/BLUEPRINT.md`, which overrides everything else. The blueprint lives only at `documents/BLUEPRINT.md`. Progress lives in `PROGRESS.md`.
- **Before a step:** Read `AGENTS.md`, `PROGRESS.md`, `DECISIONS.md`, and the blueprint sections named in the step prompt. Do only the current step; never start the next one. State a plan first (max 5 lines: files to create or change).
- **While working:**
  - Do not invent business rules. If something is unclear, take the safest default from the blueprint, make it configurable, and log it in `DECISIONS.md`. If the blueprint conflicts with itself or is impossible, stop and ask.
  - Money is never `double`. Never swallow an exception. No telemetry; any network feature needs its own decision entry (A-013).
  - Mock data only: no real names, numbers, or files anywhere, including tests, fixtures, and screenshots.
  - Never weaken, skip, or delete a test to make it pass. Fix the code, or ask.
  - Add a dependency only if the step allows it. Pin the exact version (no `^`) and log the reason in `DECISIONS.md`.
  - `packages/rating_core` stays pure: no Flutter, no `dart:io`, no UI or data code, and no user-facing text (issue codes and parameters only).
  - Language policy: all user-facing text is Azerbaijani and comes only from `lib/l10n/app_az.arb` (from S21 on). Tests use the generated ARB getters, not typed strings. Code, comments, identifiers, and commit messages are English. A step is not done if it added any English user-facing text.
  - Keep code small and readable. Comments explain why, not what. Every public core function has a doc comment.
- **Git (A-029):** commit straight to `main` and push with `git push origin main`, as GitHub user `zumrvd` (`git -c user.name=zumrvd -c user.email=zverdiyevaa9@gmail.com commit`). This email is for this project only.
- **Before finishing:** Run the analyzer and all tests with zero warnings. Also run `dart run tool/guard_no_network.dart` and `dart run tool/guard_data_files.dart`; both must exit 0. Update `PROGRESS.md` (tick the step only if every acceptance check passed) and `DECISIONS.md`. Explain each new file in 2 to 3 plain sentences, because the owner must understand all code. Commit with the message `"Sxx: short title"`. Then write the report in the format below and STOP.
- **Report format:** 1) Done 2) Files created or changed 3) Commands run and their results 4) Decisions made 5) Open questions 6) Next step (name only, do not start it).
