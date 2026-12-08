# Progress

Current step: S31

## M0 Scaffold
- [x] S01 Project skeleton, rules, progress files
- [x] S02 CI workflow and guard scripts: analyze, tests, no-network import check, .xlsx guard verified with `git check-ignore` (test/fixtures/sample.xlsx must NOT be ignored, any .xlsx elsewhere must be), OSV-Scanner dependency vulnerability scan

## M1 Core
- [x] S03 Money type and strict parser
- [x] S04 Name key and Azerbaijani collation
- [x] S05 Domain types
- [x] S06 Row validation and issue rules (issue codes and parameters only, no text)
- [x] S07 Ranking v1
- [x] S08 Second computation path and reconciliation
- [x] S09 Known-answer tests from the mock fixture
- [x] S10 Property-based tests
- [x] S11 Python reference and differential test

## M2 Data
- [x] S12 Database schema, engine settings, migrations scaffold, plus an early drift + SQLCipher Windows feasibility spike (record the result in D-009 now, not at S33)
- [x] S13 Immutability triggers and audit hash chain
- [x] S14 Employee and alias repositories
- [x] S14A Core correctness fixes from the PM audit (status keys, unknown status, mapping reason, ambiguous names, selected-date, row index, negative totals, file total scope) + M1 re-gate
- [x] S14B DB hardening (trigger bypass, run_issues immutability, trigger content check, audit tail anchor, roster collisions), SQLCipher removal (A-002), CI gate
- [x] S15 Run, rows, issues and profile repositories
- [x] S16 Backup service and startup integrity check

## M3 Excel
- [x] S16A M2 audit fixes (recursive_triggers, finalize decision check, backup/restore hardening, inactive externalId, telemetry guard A-013)
- [x] S17 Fixture generator (mock and hostile files)
- [x] S18 File gates, copy-first, SHA-256
- [x] S19 Parser profile and reader
- [x] S20 Exporter with round-trip check and atomic write; sheet and column names in Azerbaijani, passed in through an injected ExportLabels object

## M4 Rating page
- [x] S21 App shell, theme, ARB localization (app_az.arb, Azerbaijani only), providers, mock source. All strings are Azerbaijani from here on; move the S01 placeholder and ExportLabels values into ARB
- [x] S22 Add file and checks state
- [x] S22A Owner answers and re-plan: `Sıra` header, `DD.MM.YYYY` sheet date, CI Windows build, design guide stored (A-017…A-022, D-038)
- [x] S22B Remove aliases completely (core, database, repositories, tests, reference oracle) and enforce the `ad. soyad` lower-case English name format (A-018, A-020)
- [x] S22C Design foundation per `documents/DESIGN.md`: tokens, Montserrat, Material 2 theme, shell (sidebar `Bugün`/`Tarixçə`/`İşçilər`, header bar, step strip), shared widgets (buttons, pills, toast, dialog, read-only grid) (D-040, A-027)
- [x] S22D Bugün stages on the real engine: drop, preview (file check), loading (real steps), result card
- [x] S23 `Sürətli yoxlama` review screen: issue list with pop-up decisions (A-028), two-file comparison, F2 edit, dialogs A/B, audit (D-042)
- [x] S24 Control summary in the `Bitir` dialog and corrected-version (v2) pop-up gate (A-030, D-043)
- [x] S25 Draft file at the result, safe approval export, startup recovery (A-031, D-044)
- [x] S26 Result-stage Excel actions, share menu, edited-file re-read (A-024, A-025, D-045) — M4 gate ready for review

## M5-M6
- [x] S27 İşçilər read-only list with search (A-019, DESIGN §12, D-046)
- ~~S28 Employees Excel import~~ — cancelled (A-019; roster source pending)
- [x] S29 Tarixçə list with filters (DESIGN §11, D-047)
- [x] S30 History verify and corrected version (D-048) — M6 gate ready for review

## M7 Hardening
- [ ] S31 Settings dialog and column-mapping UI
- ~~S32 PIN and auto-lock~~ — cancelled (A-001)
- [ ] S33 Data folder layout and protection check (A-002: per-user %LOCALAPPDATA%, no encryption)
- [ ] S34 Backup and restore screens, logging
- [ ] S35 Azerbaijani language and terminology audit (consistency, diacritics, tone). Not a translation pass: nothing should be left to translate

## M8 Release
- [ ] S36 Installer, clean-machine test, Azerbaijani runbook, README, fake-data screenshots
