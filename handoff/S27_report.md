# S27 Report — İşçilər read-only list

**Plan (stated before work):**
1. Pure `RosterListing`: active employees only, Azerbaijani order, search, numbering.
2. `ReadOnlyGrid`: bold column, optional widget cell (pill), empty-row text.
3. `EmployeesPage` per DESIGN §12, read through a provider.
4. ARB keys, tests, mutation checks.
5. Docs, this report, commit to `main`.

**Re-scope:** the S27 prompt asked for ManageRoster with edit, aliases, deactivate/reactivate and an import button. A-018 removed aliases and A-019 made İşçilər read-only, and DESIGN §12 forbids any add, edit or deactivate control. So this step builds the guide's read-only list only. The guide's `Alternativ yazılış (FinSoft)` column is also not built (A-018).

**Branch note:** committed straight to `main` (A-021, A-029). Author `zumrvd`.

## 1) Done

- The İşçilər page now shows the guide's layout:
  - A search field (`Ada görə axtar`) and an active count (`11 aktiv`).
  - The blue info line: the list comes from another source, and names are `ad. soyad` in lower-case English.
  - The grid: `№`, `Ad (yekun faylda görünən)` in bold, and `Status` with a green `Aktiv` pill.
- **Order:** the Azerbaijani alphabet from the core (for example `x` before `i`). Equal names are ordered by ID, so the order is the same on every start.
- **Search:** case-insensitive and contains-match. `I`, `İ`, `ı` and `i` count as one letter. Rows are numbered again from 1, and a search that finds nothing shows `Nəticə tapılmadı`.
- **Inactive employees** are not listed, because the status column only knows `Aktiv`. An empty roster shows `Siyahıda hələ aktiv işçi yoxdur.`
- **Read-only:** no add, edit, deactivate or import control. The only input is the search field, and clicking a row only selects it.

## 2) Files created or changed

**New files:**

- `lib/application/roster/roster_listing.dart`: builds the list the page shows: active employees in Azerbaijani alphabet order, numbered, plus the search. It is plain Dart with no screen code, so the order and search rules are tested without the UI.
- `test/application/roster_listing_test.dart`: 4 tests: order (including a case where the Azerbaijani alphabet differs from computer order), fixed order for equal names, search rules with renumbering, and an empty roster.
- `test/features/employees/employees_page_widget_test.dart`: 3 widget tests on the real app with the 12 fictional employees, one of them deactivated. They check the layout, bold names, pills, the search (`HASANOV`, `İLKİN`, no match) and that no edit-type control exists.

**Changed:**

- `lib/features/employees/employees_page.dart`: the page.
- `lib/widgets/read_only_grid.dart`: bold column, widget cell, empty-row text.
- `lib/theme/tokens.dart`: sizes and the info-line style.
- `lib/l10n/app_az.arb` (+ generated): new keys; `employeesCount` replaced by `employeesActiveCount`.
- `test/app/app_shell_test.dart`: now expects the `{n} aktiv` text instead of the old placeholder sentence.
- Docs: `DECISIONS.md` (D-046), `NOTES.md`, `PROGRESS.md`, `handoff/RESUME.md`.

## 3) Commands run and results

| Command | Result |
|---|---|
| `flutter test` | 487 passed (was 480) |
| `flutter analyze` | No issues |
| `dart format lib test tool` | clean |
| core `dart analyze --fatal-infos` / `dart test` | No issues / 204 passed (core unchanged) |
| `dart run tool/guard_no_network.dart` | passed |
| `dart run tool/guard_data_files.dart` | passed |
| no `.xlsx`/`.db` left outside `test/fixtures` | confirmed |

**Test order:** the listing and its tests were written together, so they were checked with mutations:

| Mutation | Caught by |
|---|---|
| Inactive employees listed | listing + widget tests |
| Plain computer sort instead of the Azerbaijani alphabet | first **survived**; I added `xalid. orucov` (x before i), and then it was caught |
| Search hits keep their old numbers | listing + widget tests |
| Case-sensitive search | listing + widget tests |
| Name not bold | widget test |
| No "Nəticə tapılmadı" row | widget test |

All mutations were reverted. One test expectation was wrong at first (`babayeva` also contains `yev`); I fixed the expectation, not the code.

## 4) Decisions made

- D-046: S27 scope, list rules, inactive employees hidden, empty states, grid additions.
- 5 unspecified look points in `NOTES.md` → "S27".

## 5) Open questions

1. Which source feeds the roster (A-019)? Until then the debug mock roster is used.
2. Should inactive employees be listed with a grey `Deaktiv` pill? The guide only shows `Aktiv`, so they are hidden for now.
3. Still open: the M4 gate review (S26), Settings place (S31), 11–13 px text, the letter ə, and the Windows check of Excel, copy and mail.

## 6) Next step

S29 Tarixçə list with filters (S28 is cancelled).
