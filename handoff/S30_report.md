# S30 Report — History verify and corrected version

**Plan (stated before work):**
1. `VerifyIntegrity` use case: database check, triggers, audit chain, archived file hashes, audit entry. The database checks go behind a port.
2. Tarixçə: `Bütövlüyü yoxla` button and a report dialog.
3. Tarixçə → Bugün handoff for a corrected version (`CorrectionTarget`), with a fail-closed date and version check and a banner.
4. ARB keys, tests, mutation checks.
5. Docs, this report, commit to `main`.

**Re-scope:**
- The S30 prompt asks for a typed reason for v2. A-028 and A-030 replaced typed reasons with a pop-up, so none is asked. The existing corrected-version pop-up on Bugün confirms it.
- DESIGN §11 shows neither button. They sit on their own line above the guide's checkbox row (see `NOTES.md`).

**Branch note:** committed straight to `main` (A-021, A-029). Author `zumrvd`.

**M6 gate is ready for review.**

## 1) Done

- **`Bütövlüyü yoxla` on Tarixçə** checks everything again, from scratch, without changing anything:
  - the database itself (SQLite's own integrity check);
  - the protections that keep approved runs from being changed;
  - the whole audit chain, entry by entry. A break names the exact entry number.
  - for every approved run: the archived source file and the archived result file, each against the hash stored at approval.
- **What counts as a failure:**
  - An archived copy that is changed, missing or unreadable fails, because the archive is never deleted (A-006). The run is named by date and version.
  - The result file in the export folder is your working copy, which you may edit or move. Its state (`dəyişdirilib` / `tapılmadı`) is listed separately as "Məlumat üçün (xəta deyil)" and never fails the check.
- **The report** opens in a dialog: a green tick or red cross for each check, then each failed run with the state of both files.
- **Audit:** every check is logged as `integrity_verified`, with counts only (no names, amounts or paths). If that entry cannot be written, the dialog says so.
- **`Düzəliş edilmiş versiya yarat` on Tarixçə:**
  - **Which runs:** select a row first. The button works only for the latest approved version of a date.
  - **Open file on Bugün:** if Bugün has a file that is not approved yet, a pop-up asks first. `Ləğv et` keeps everything as it was.
  - **Correction mode:** Bugün opens with a blue line ("Düzəliş rejimi: 2026-12-02 üçün v2 hazırlanır…") and a `Düzəliş rejimindən çıx` button.
  - **Safety checks:** Bugün now takes only a file for that date, while that run is still the date's latest version. Another date, or a newer version approved meanwhile, is refused with a clear message.
  - **Normal flow:** the file then goes through the usual steps, including the existing v2 pop-up. The new draft replaces v1 as the latest version, and v1 itself never changes. Approving, or pressing `çıx`, ends correction mode.

## 2) Files created or changed

**New files:**

- `lib/application/ports/integrity_probe.dart`: the interface for the three database checks (database, protections, audit chain). The check itself then needs no database code and can be tested with stand-ins.
- `lib/data/db/drift_integrity_probe.dart`: the real version of those checks on the app's database. It reuses the existing startup checks and turns any read error into a failed check, never a silent pass.
- `lib/application/use_cases/verify_integrity.dart`: runs every check, hashes the archived files of each approved run, and returns one report. It also writes the `integrity_verified` audit entry.
- `lib/application/history/correction_target.dart`: remembers which approved run a correction is for. It decides whether a file fits (right date, run still the latest). It is plain Dart, so each rule is tested on its own.
- `lib/features/history/widgets/integrity_report_dialog.dart`: draws the report as a dialog: ticks and crosses, failed runs in red, and export-folder notes as information.
- `lib/features/rating/widgets/correction_banner.dart`: the blue correction-mode line on Bugün with its exit button.
- `test/application/verify_integrity_test.dart`: 6 tests, five of them on real files and a real database:
  - all checks pass;
  - one changed byte in the archived result fails and names 2026-12-02 v1;
  - a deleted archived source fails;
  - an edited or deleted export copy is information only;
  - a tampered audit entry is caught at its exact number;
  - a database, trigger or audit-chain problem fails on its own, as does an unreadable runs list and an audit write failure.
- `test/application/correction_target_test.dart`: 6 tests: date checks at each stage, a newer version approved meanwhile, failures passing through, and the latest-version rule.

**Changed:**

- `lib/features/history/history_page.dart`: the two buttons, row selection, the open-file question.
- `lib/features/rating/rating_controller.dart`: `hasOpenFile`, `startCorrection`, `cancelCorrection`, the correction check on every file result, and the end of correction mode at approval.
- `lib/features/rating/rating_page.dart`: shows the banner.
- `lib/application/history/history_listing.dart`: `isLatestOfDate`.
- `lib/application/use_cases/import_day.dart`: two new refusal codes.
- `lib/app/providers.dart`: the correction target and the verify providers.
- `lib/app/failure_l10n.dart`, `lib/widgets/read_only_grid.dart` (the page can now keep the row selection).
- `lib/l10n/app_az.arb` (+ generated): new keys. The file was re-indented in one standard JSON layout; no existing text changed.
- `test/features/rating/review_widget_test.dart`:
  - +3 tests on the real app: verify (pass, then a changed archive copy), the full v2 flow, and the open-file question.
  - Its in-memory file fake now also remembers archived copies' hashes, so verify has something to check.
- Docs: `DECISIONS.md` (D-048), `NOTES.md`, `PROGRESS.md`, `handoff/RESUME.md`.

## 3) Commands run and results

| Command | Result |
|---|---|
| `flutter test` | 526 passed (was 511) |
| `flutter analyze` | No issues |
| `dart format lib test tool` | clean |
| core `dart analyze --fatal-infos` / `dart test` | No issues / 204 passed (core unchanged) |
| `dart run tool/guard_no_network.dart` | passed |
| `dart run tool/guard_data_files.dart` | passed |
| no `.xlsx`/`.db` left outside `test/fixtures` | confirmed |

**Mutation checks:** each rule was broken on purpose:

| Mutation | Caught |
|---|---|
| Archive hash not compared | yes |
| Missing archive treated as fine | yes |
| Edited export copy counted as a failure | yes |
| Broken audit chain ignored | first **survived**; I added a test with only a broken chain, then caught |
| Database problem ignored | yes |
| No `integrity_verified` entry | yes |
| Unreadable runs list ignored | yes |
| File of another date accepted in correction mode | yes |
| Newer approved version accepted | yes |
| Controller ignores correction mode | yes |
| Open Bugün file closed without asking | yes |
| Any version can be corrected | first **survived**; the v2 test now approves v2 and checks that v1 cannot be corrected, then caught |
| Latest-version rule reversed | yes |
| Correction mode kept after approval | first **survived**; the same test now checks it ends, then caught |

All mutations were reverted.

## 4) Decisions made

- D-048: what Verify checks and what counts as failure, the report, the audit entry, the correction handoff and its safety checks, button placement.
- 6 unspecified look points in `NOTES.md` → "S30".

## 5) Open questions

1. **M6 gate:** please review Tarixçə (list, filters, `Bütövlüyü yoxla`, `Düzəliş edilmiş versiya yarat`) before S31 starts. The M4 gate (S26) also still waits.
2. The two Tarixçə buttons are not in the guide. Is their place (a line above the checkboxes, on the right) good?
3. Still open: the Tarixçə open button (read-only comparison, S29), the meaning of `Qeydlərlə təsdiqlənib`, Settings place (S31), 11–13 px text, the letter ə, the Windows check of Excel, copy and mail, and the `Deaktiv` pill.

## 6) Next step

S31 Settings dialog and column-mapping UI (after the M6 gate review).
