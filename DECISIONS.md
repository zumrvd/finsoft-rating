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
  - *Status:* Confirmed.
- **D-008** (2026-12-02) Canonical locations: repo = the existing workspace root (no nested repo); blueprint = `documents/BLUEPRINT.md` (the `.docx` beside it is a historical export, never edit it); rules = `AGENTS.md` (single file); progress = `PROGRESS.md`; decisions = `DECISIONS.md`. Where the blueprint conflicts with a D-entry, the D-entry wins.
  - *Reason:* Prevent duplicate documentation or drifted sources of truth.
  - *Status:* Confirmed.
- **D-009** (2026-12-02) Database encryption feasibility (`drift` + SQLCipher on Windows) is spiked in S12. If not workable, fall back to Windows file permissions plus BitLocker.
  - *Reason:* Verify native SQLCipher stability on Windows early before building data persistence around it.
  - *Status:* Open.
