# S22A Report — Owner answers, design guide, re-plan

**Plan (stated before work):**
1. Fast-forward `main` to the work branch. Commit to `main` from now on (A-021).
2. Change the tests first: `Sıra` rank header and `02.12.2026` sheet date (red). Then the code, then regenerate the golden workbook.
3. Add `flutter build windows --debug` to CI.
4. Store the design guide at `documents/DESIGN.md`. Record A-017 to A-022 and D-038. Re-plan PROGRESS.
5. Run every check, write this report, commit and push `main`.

**Branch note:** from this step on, work is committed straight to `main`, with the owner's permission (A-021). `main` was fast-forwarded to `claude/ecstatic-ritchie-tnjnv4` (8 commits, S15–S22). No history was rewritten.

## 1) Done

- **Rank header `Sıra`** in the exported sheet (was `Yer`).
- **Sheet date `02.12.2026`**: shown as text `DD.MM.YYYY` in the title row and the control sheet. It is still a text cell (A-003). File names keep ISO dates (`Reytinq_2026-12-02.xlsx`, A-004).
- **Golden workbook regenerated** with `UPDATE_GOLDENS=1`. A read with Python confirms `Tarix | 02.12.2026` and `Sıra` in the file.
- **CI:** a new `Windows build (debug)` step, so the Windows runner and its plugins (drag-and-drop, file picker, window manager) are compiled on every push.
- **Design guide stored:** `documents/DESIGN.md` (Markdown made from the `.docx`), with the original `documents/Build Instructions.docx`.
- **Owner decisions recorded** (`DECISIONS.md`):
  - A-017: the guide is binding for the look and the screens, applied to the real app. The real engine stays.
  - A-018: aliases removed completely.
  - A-019: İşçilər is a read-only list from another source. Roster editing and the employee import are cancelled.
  - A-020: names are lower-case English `ad. soyad`.
  - A-021: commit to `main`.
  - A-022: a failed restore is audit-logged in S30.
  - D-038: `Sıra`, the date format, the CI build.
  - A-015 is marked as supplied; A-014 as superseded.
- **Re-plan (`PROGRESS.md`):** new steps were added:
  - S22B: remove aliases and enforce the name format.
  - S22C: design foundation.
  - S22D: Bugün stages.

  S23, S24 and S26 are marked for re-scoping to the guide. S27 becomes the read-only list, S28 is cancelled, and S29 becomes Tarixçə with filters.

**Not done in this step, on purpose:** removing aliases from the code and restyling the screens. Each is a full step (S22B, S22C, S22D), and AGENTS.md says to do one step at a time.

## 2) Files created or changed

**New files:**
- `documents/DESIGN.md`: the owner's design and build guide as Markdown, so it can be read and searched in the repo. It is the A-015 design guide.
- `documents/Build Instructions.docx`: the original guide file as the owner sent it, kept next to the blueprint.
- `handoff/S22A_report.md`: this report.

**Changed:**
- `lib/data/excel/excel_result_exporter.dart`: adds `sheetDateText` (`DD.MM.YYYY`) for the two date cells.
- `lib/l10n/app_az.arb` and the generated files: `exportColRank` is now `Sıra`.
- `test/data/excel_result_exporter_test.dart`: the two date checks now expect `02.12.2026`.
- `test/fixtures/golden_rating_2026_12_02.xlsx`: regenerated.
- `.github/workflows/ci.yml`: Windows build step.
- `DECISIONS.md`, `PROGRESS.md`.

Nothing in `packages/rating_core` changed.

## 3) Commands run and results

**Red:** `flutter test test/data/excel_result_exporter_test.dart` gave `+10 -1`: `Expected: '02.12.2026' Actual: '2026-12-02'`. After the code change, only the golden comparison failed (as expected) until the golden file was regenerated.

**Green:**

| Command | Result |
|---|---|
| `flutter pub get --enforce-lockfile` | exit 0 |
| `flutter analyze` | No issues found |
| `flutter test` | +340: All tests passed |
| `dart format --output=none --set-exit-if-changed .` | 0 changed |
| both guards | passed |
| `packages/rating_core`: analyze and test | passed (182) |

The Windows build step can only run on GitHub's Windows runner. It runs on this push.

## 4) Decisions made

A-017 to A-022 and D-038, as listed above.

## 5) Open questions

The guide meets some of the app's rules head-on. These need the owner's call before S22C and S22D:
1. **Allowed red rows.** The guide lets the chief approve a row whose total does not match the computed total. This breaks "everything reconciles / fail closed". Keep it, with a confirmation and an audit entry?
2. **Editing the final file in Excel.** The guide offers `Excel-də redaktə et`, and the review compares the edited file with the computed one. The blueprint writes the file once, verified and immutable. Is the edited file a new version, or an edit before approval?
3. **Rename and email.** The guide lets the user rename the output file and offers `E-poçt qaralaması`. A-004 fixes the file name and A-005 forbids an email draft. Which wins?
4. **Number format.** The guide shows `3,420.50`; A-008 says `1 250,50 ₼`. Which one?
5. **Input names.** The guide's sample FinSoft file has `Nigar Əliyeva`, but A-018 and A-020 mean the input must say `nigar. aliyeva` exactly. Does the real FinSoft export already use `ad. soyad`?
6. **Roster source.** Where does the read-only staff list come from (A-019)?
7. Existing step prompts `handoff/S23_prompt.md` to `S36_prompt.md` predate the guide. Should I write the revised prompts, or will you?

**Answered after commit (A-023 to A-026):** questions 1–4. Red rows are kept with a confirmation and an audit entry. Excel editing is allowed before approval. Rename and email are allowed. Money stays `1 250,50 ₼`.

## 6) Next step

S22B
