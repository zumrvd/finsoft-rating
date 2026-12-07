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
