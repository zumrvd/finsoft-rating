# Notes

Working notes required by `documents/DESIGN.md` rule 3. Decisions with
wider effect go to `DECISIONS.md`; this file lists the small points the
guide does not specify and the literal reading that was taken.

## Unspecified decisions

### S22C (design foundation)

1. **Work day.** The guide shows a fixed `İş günü: 06-12-2026`. The app shows today's local date from the app clock, as `DD-MM-YYYY`.
2. **Toast exit.** The guide gives only the fade-in (200 ms) and the stay (2200 ms). The toast fades out over the same 200 ms. A new toast replaces the one on screen and restarts its time.
3. **Info severity.** The guide has no colour or icon for "information". It uses the blue pill pair (chipBlue / primary) and `Icons.info_outline`.
4. **Pill icon.** 12 px (from the Step 8 "12 px check icon"), 4 px before the label.
5. **Dialog.** 8 px between the title and the body.
6. **Grid filter row.** Each input keeps rows whose cell contains its text (case-insensitive); all filled inputs must match. Changing a filter clears the selection. Inputs have 4 px inner and outer padding; the search icon sits in a 22 px box.
7. **Grid paging.** The page sizes `10 20 50 100 250` are shown with `100` on its chip, but paging is not built yet: every row is shown. `Ümumi elementlər` counts the rows after filtering.
8. **Grid footer gaps.** 4 px between the funnel and its text and between page sizes; 16 px before the total. `Filtr yaradın` shortens with an ellipsis when space runs out.
9. **Sidebar.** The group chevron is gold like the label. The exit icon is white with 8 px before `Çıxış`. The logo placeholder text `LOGO` is kept in the ARB file like every other visible text.
10. **Step chips.** A finished chip shows the 14 px check, 4 px gap, then the step name without its number. Until S22D the strip reads the real Rating state: a checked day = chip 1 finished and chip 2 active; anything else = chip 1 active.
11. **Content card.** Content sits at the top left of the card.
12. **Error banner.** The unexpected-error banner uses the err pair (errRow / errText) and the `xcircle` icon.
13. **Startup screens.** The loading and startup-error screens keep their S21 layout (theme colours, no literal colours) until S22D restyles the remaining views.

### S22D (Bugün stages on the real engine)

1. **Result label.** The guide says `Yekun fayl hazırdır` (the final file is ready). No file is written before S25, so the card says `Yekun faylın adı` and shows the name the file will get.
2. **Locked buttons.** `Excel-də aç`, `Excel-də redaktə et` and the share button are shown but disabled until S25/S26 write the file.
3. **Yeni fayl.** The result card has an extra outlined `Yeni fayl` button that drops the staged copy and goes back to the drop zone. The guide has no way back from the result.
4. **Interim review.** Until S23 builds `Sürətli yoxlama`, the review button opens a simple page with the old checked-day details (issue list and the missing-status confirmation). The header title changes and the step strip hides, as in the guide.
5. **Checking state.** Reading and the file gates happen before the preview. While they run, the drop stage shows the checking view and chip 1 stays active.
6. **Loading steps.** The three lines are tied to real work: line 1 re-hashes the staged copy, line 2 is the whole ranking build, line 3 is the version lookup and the draft save. Each line stays at least 750 ms; a slow step stays longer. A line never shows done before its work is done.
7. **Rename.** Outer spaces are trimmed after the A-025 filter. An empty result keeps the old name. The extension `.xlsx` is fixed and shown next to the field.
8. **Focus outline.** Sidebar rows show a 1 px outline when focused by keyboard (primary on white rows, white on the blue exit row). Enter and Space activate.
9. **Preview rows.** The preview grid shows every data row of the file (no paging). Total, blank and excluded rows are not shown; the row-count pill counts data rows only.
10. **Found columns.** The `Tapıldı` pill lists the found columns in the order they sit in the file (by column letter).
11. **Hidden pill.** `+N gizlədilib` counts hidden columns found in the file. It is not shown when there are none.
12. **Blocked summary.** When the ranking cannot be built (blocking issues), the summary says `Reytinq bloklayan xətalar həll olunandan sonra hesablanacaq` instead of `N işçi · Cəmi …`.
13. **Count pills.** Montserrat has no `✕` or `⚠` glyph, so the two white pills on `Sürətli yoxlama` show the `xcircle` and `warn` icons (12 px) before the number.
