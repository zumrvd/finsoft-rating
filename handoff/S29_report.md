# S29 Report — Tarixçə list with filters

**Plan (stated before work):**
1. Store the review result (orange, fixed red, allowed red, decisions, shown total) on the final run.
2. Pure `HistoryListing`: final runs, order, status, filters.
3. `HistoryPage` per DESIGN §11: two checkboxes, grid with a date and status filter row, pills, open button.
4. ARB keys, tests, mutation checks.
5. Docs, this report, commit to `main`.

**Re-scope:** the old S29 prompt wanted a card list with `Yekun` / `Karantin` badges, a detail panel (frozen rows, issues, hashes) and open-file / open-folder buttons. It was written before the design guide (A-017). DESIGN §11 is binding, so this step builds the guide's Tarixçə screen instead:
- There is no detail panel. The guide's open button promises a read-only replay of the comparison screen, which is not built yet (open question 1).
- Quarantined runs are not listed. They stay in the database as evidence.

S28 is cancelled (A-019). The owner chose to do S29 instead.

**Branch note:** committed straight to `main` (A-021, A-029). Author `zumrvd`.

## 1) Done

- **Tarixçə page** in the guide's layout:
  - Two checkboxes: `Yalnız fərqi olanlar` (with the ⚠ / ✕ icons) and `Yalnız icazəli qırmızı`.
  - Grid columns: `Tarix`, `Fayl`, `Cəmi`, `⚠ Fərq`, `✕ Düzəldilib`, `✕ İcazəli`, `Status`, and the open button.
  - Filter row: a date input (`məs. 2026-11`) and a status dropdown (`Hamısı`, `Təsdiqlənib`, `Qeydlərlə təsdiqlənib`, `İcazəli qırmızı ilə`, `Düzəliş (v2)`).
- **Pills:**
  - `✕ İcazəli` above 0 shows a red pill with the number.
  - Status pills: green for `Təsdiqlənib`, red for `İcazəli qırmızı ilə`, orange for the rest. A corrected run shows `Düzəliş (v2)`, `(v3)` and so on.
- **Filters:**
  - All filters act at once and combine.
  - `Yalnız fərqi olanlar` keeps runs with ⚠ + ✕ fixed + ✕ allowed above 0.
  - No match shows `Nəticə tapılmadı`, and no approved run yet shows `Hələ təsdiqlənmiş reytinq yoxdur.`
  - The footer counts the rows left after filtering.
- **Order:** the run approved last comes first, even for an older date. Only approved (final) runs are listed.
- **Open button:** opens the archived copy of the result read-only in Excel and shows a toast. A failure (for example, Excel missing) says why.
- **New data on each approved run.** Tarixçə needs counts that were not saved before. Approval now saves them with the run, in the same database step, and they can never change afterwards. They are:
  - the number of orange rows;
  - red rows corrected back to the computed total;
  - red rows allowed;
  - issue decisions;
  - the total the file shows.

  The database refuses a negative count. Without allowed red rows, it also refuses a shown total that differs from the computed total. No names or amounts go to the audit log.
- **Older runs** approved before this step have no counts. They show `—` and are kept out of the difference filters.
- **⚠ and ✕** are icons, not letters, because the app font does not have them (as on `Sürətli yoxlama`).

## 2) Files created or changed

**New files:**

- `lib/application/history/history_listing.dart`: turns the stored runs into the Tarixçə rows. It keeps final runs, sorts them, works out each status and applies the filters. It is plain Dart with no screen code, so every rule is tested without the UI.
- `test/application/history_listing_test.dart`: 8 tests: order, status priority, file name and total, and each filter alone and combined.
- `test/features/history/history_page_widget_test.dart`: 4 widget tests with fictional runs:
  - the columns, icons, pills and count;
  - live filters, including no match;
  - the open button, and its failure;
  - an empty history, an old run with no counts, and a database failure.

**Changed:**

- Data:
  - `lib/data/db/schema_tables.dart` (+ generated `app_database.g.dart`): five new run columns with checks. Added in place to schema v1, because no released database exists yet (A-016).
  - `lib/application/ports/run_repository.dart`: `RunReviewSummary`, and the summary on `StoredRun` and `finalizeRun`.
  - `lib/data/repositories/drift_run_repository.dart`: saves, checks and reads the summary.
- Review and approval:
  - `lib/application/review/review_session.dart`: remembers rows that were ever red, and counts the orange rows and corrected red rows.
  - `lib/application/use_cases/confirm_and_export.dart`: passes the summary to `finalizeRun`.
  - `lib/features/rating/rating_controller.dart`: builds the summary at approval.
- Screen:
  - `lib/features/history/history_page.dart`: the page.
  - `lib/widgets/read_only_grid.dart`: custom filter cells and a header icon. The row selection now clears when the rows change.
  - `lib/theme/tokens.dart`.
  - `lib/l10n/app_az.arb` (+ generated): new keys. The old placeholder sentence was removed.
- Tests:
  - `run_repository_test.dart` (+5), `review_session_test.dart` (+4), `review_widget_test.dart` (+2, the counts saved by a real approval), `read_only_grid_test.dart` (+1), `failing_ports.dart`.
  - `app_shell_test.dart` now expects the empty-history text instead of the placeholder sentence, because the placeholder is gone.
- Docs: `DECISIONS.md` (D-047), `NOTES.md`, `PROGRESS.md`, `handoff/RESUME.md`.

## 3) Commands run and results

| Command | Result |
|---|---|
| `flutter test` | 511 passed (was 487) |
| `flutter analyze` | No issues |
| `dart format lib test tool` | clean |
| core `dart analyze --fatal-infos` / `dart test` | No issues / 204 passed (core unchanged) |
| `dart run tool/guard_no_network.dart` | passed |
| `dart run tool/guard_data_files.dart` | passed |
| no `.xlsx`/`.db` left outside `test/fixtures` | confirmed |

**Mutation checks:** the code and its tests were written together, so each rule was broken on purpose:

| Mutation | Caught |
|---|---|
| Correction status ranked above allowed red | yes |
| Decisions counted as differences | yes |
| Sorted by date, not by approval time | yes |
| Draft runs listed | yes |
| Ever-red rows not remembered | yes |
| Shown-total check skipped | yes |
| Counts not saved | yes |
| Controller does not pass the counts | yes |
| Use case drops the counts | yes |
| No red pill for allowed rows | yes |
| Open button uses the output path instead of the archive copy | yes |
| Status filter ignored | yes |

All mutations were reverted. Two test expectations were wrong at first (two runs carry `Qeydlərlə təsdiqlənib`, and `2` also appears as a plain count). I fixed the tests' lookups, not the code.

## 4) Decisions made

- D-047: S29 scope, the saved counts and their checks, count and status rules, order, filters, open button, older runs, grid additions.
- 7 unspecified look points in `NOTES.md` → "S29".

## 5) Open questions

1. The guide's open button says `Eyni müqayisə, yalnız oxu rejimində açılır`: the same comparison screen, read-only. That needs the old run's source rows. For now the button opens the archived result file read-only in Excel. Should the read-only comparison be built (with S30)?
2. `Qeydlərlə təsdiqlənib` is used when a run had orange rows, corrected red rows or issue decisions. Is that the meaning you want?
3. Still open: the M4 gate review (S26), Settings place (S31), 11–13 px text, the letter ə, the Windows check of Excel, copy and mail, and the `Deaktiv` pill (S27).

## 6) Next step

S30 History verify and corrected version.
