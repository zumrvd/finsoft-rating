# Progress

Current step: S14B (only the Windows build check is left: run `flutter build windows --debug` on Windows and confirm `build\windows\x64\runner\Debug\` has no `sqlcipher*.dll`; then tick S14B and move to S15)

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
- [ ] S14B DB hardening (trigger bypass, run_issues immutability, trigger content check, audit tail anchor, roster collisions), SQLCipher removal (A-002), CI gate — all Linux acceptance checks pass; `flutter build windows --debug` + DLL check still pending (needs a Windows machine)
- [ ] S15 Run, rows, issues and profile repositories
- [ ] S16 Backup service and startup integrity check

## M3 Excel
- [ ] S17 Fixture generator (mock and hostile files)
- [ ] S18 File gates, copy-first, SHA-256
- [ ] S19 Parser profile and reader
- [ ] S20 Exporter with round-trip check and atomic write; sheet and column names in Azerbaijani, passed in through an injected ExportLabels object

## M4 Rating page
- [ ] S21 App shell, theme, ARB localization (app_az.arb, Azerbaijani only), providers, mock source. All strings are Azerbaijani from here on; move the S01 placeholder and ExportLabels values into ARB
- [ ] S22 Add file and checks state
- [ ] S23 Issues panel and resolutions
- [ ] S24 Preview and control summary
- [ ] S25 Confirm, safe export, startup recovery
- [ ] S26 Done state and Share menu

## M5-M6
- [ ] S27 Employees list, add, edit, deactivate
- [ ] S28 Employees Excel import
- [ ] S29 History list and detail
- [ ] S30 History verify and corrected version

## M7 Hardening
- [ ] S31 Settings dialog and column-mapping UI
- ~~S32 PIN and auto-lock~~ — cancelled (A-001)
- [ ] S33 Data folder layout and protection check (A-002: per-user %LOCALAPPDATA%, no encryption)
- [ ] S34 Backup and restore screens, logging
- [ ] S35 Azerbaijani language and terminology audit (consistency, diacritics, tone). Not a translation pass: nothing should be left to translate

## M8 Release
- [ ] S36 Installer, clean-machine test, Azerbaijani runbook, README, fake-data screenshots
