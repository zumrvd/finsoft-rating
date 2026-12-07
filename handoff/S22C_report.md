# S22C Report — Design foundation (tokens, font, theme, shell, shared widgets)

**Plan (stated before work):**
1. Bundle Montserrat Regular and its licence; register it in `pubspec.yaml`.
2. Tests first (red): tokens, theme, font, shell, buttons, pills, toast, dialog, grid, literal-colour guard.
3. `lib/theme/tokens.dart` and `lib/theme/app_theme.dart`; widgets in `lib/widgets/`; shell in `lib/app/shell/`; window 1440 × 900.
4. ARB texts; update the S21 shell tests; AGENTS.md alias wording; DECISIONS D-040 and A-027; NOTES.md.
5. Run every check, write this report, commit to `main` and push.

**Branch note:** committed straight to `main` (A-021). From this step the commit author is `zumrvd <zverdiyevaa9@gmail.com>`, as the owner asked (the GitHub username was not typed; `zumrvd`, the repository owner, was assumed).

## 1) Done

- **Tokens:** every colour, text style, radius, spacing value, size, duration, shadow and icon from DESIGN.md Steps 1–3, 6–7 is in one file. A guard test now fails if a literal colour, numeric font size or a `w500`-style weight appears outside `lib/theme`.
- **Font:** Montserrat Regular only (bold is drawn by Flutter, as the guide says), with the SIL OFL 1.1 licence next to it. Arial is the fallback.
- **Theme:** Material 2, page background `#E1E1E1`, body 15 px in primary2, no ripple or hover colour, an 8 px scrollbar that is always visible, only normal and bold weights. Severity colours now use the guide's red, orange and blue pairs.
- **Shell:**
  - 230 px blue sidebar: logo slot, user card with `İş günü: DD-MM-YYYY` (today), gold `Gündəlik reytinq` group, then `Bugün`, `Tarixçə`, `İşçilər`. The active page is chip blue and bold. `Çıxış` only shows the toast `Çıxış bu mərhələdə bağlıdır`.
  - Header bar `Gündəlik reytinq · Bugün` (or the other page name).
  - Step strip `1. Fayl`, `2. Yoxlama`, `3. Nəticə` on Bugün only. Until S22D it follows the real Rating state: a checked day shows chip 1 finished (check icon) and chip 2 active.
  - White content card with padding 14 that scrolls.
- **Shared widgets:** buttons (primary, outlined, outlined strong, danger, disabled; normal and large), pills (blue, ok, warn, err), toast (200 ms fade, 2200 ms stay), dialog (460 px, 40% barrier) and the read-only grid (header, optional filter row, zebra rows, single selection, footer).
- **Window:** opens at 1440 × 900, minimum 1000 × 650, title `FinSoft Reytinq`.
- **Owner answers recorded:** AGENTS.md no longer mentions aliases; A-027 records the S22B answers (Azerbaijani sort stays, reasoned exclusion stays, compound names refused).

**Removed on the owner's order (guide wins over the S21 look):**
- The gear button and the settings placeholder dialog, with its test. Where Settings will open is an open question (S31).
- The S21 tests "theme is Material 3" and "all text at least 14 points". The guide uses Material 2 and 11–13 px styles. Replaced by guide-value tests. The contrast check stays: every text/background token pair the widgets use must reach 4.5:1.
- The page headings inside the content (`Günlük reytinq` etc.): the header bar now names the page.

Existing Rating views (drop zone, checks) keep their S22 layout inside the new card. S22D restyles them.

## 2) Files created or changed

**New files:**
- `assets/fonts/Montserrat-Regular.ttf` and `assets/fonts/OFL.txt`: the only font file the app uses, and its free licence. The licence allows bundling the font in an app as long as the licence text travels with it.
- `lib/theme/tokens.dart`: the one place that holds every colour, size, text style and icon of the design. Other code refers to names like `AppColors.primary`, so the look can change in one place (and move to a web page later).
- `lib/theme/app_theme.dart`: builds the Flutter theme from the tokens (font, background, no ripple, scrollbar) and the colour and icon for each issue severity. It replaces `lib/app/theme.dart`.
- `lib/widgets/app_button.dart`: the guide's button in its five looks and two sizes. Without an action it is grey and cannot be pressed.
- `lib/widgets/app_pill.dart`: the small rounded label in blue, green, orange or red, used for file facts and statuses.
- `lib/widgets/app_toast.dart`: a short message at the bottom of the window. Any screen asks for one through a provider; the host fades it in, keeps it 2.2 s and removes it.
- `lib/widgets/app_dialog.dart`: the guide's confirmation box with a title, text and buttons on the right. It returns what the pressed button chooses.
- `lib/widgets/read_only_grid.dart`: the table used later for the preview, Tarixçə and İşçilər. It only shows text; a click selects one row, and the optional filter row narrows the rows.
- `lib/app/shell/app_sidebar.dart`: the blue left panel with the logo slot, user card, the three page links and `Çıxış`. It also formats the work day.
- `lib/app/shell/header_bar.dart`: the white bar at the top that names the page.
- `lib/app/shell/step_strip.dart`: the three step chips above Bugün and the rule that picks which chip is active from the Rating state.
- `NOTES.md`: the guide asks for a list of small points it does not specify; each line says what was chosen.
- Tests: `test/theme/tokens_test.dart`, `test/theme/app_theme_test.dart`, `test/widgets/app_button_test.dart`, `app_pill_test.dart`, `app_toast_test.dart`, `app_dialog_test.dart`, `read_only_grid_test.dart`, and the helper `test/widgets/widget_harness.dart` (pumps a widget inside the app theme and locale).

**Changed:**
- `lib/app/app.dart`: the new shell, `initialWindowSize`. `lib/main.dart`: opens at 1440 × 900.
- `lib/app/error_boundary.dart`: banner in the guide's red pair.
- `lib/features/*`: pages no longer draw their own heading (`page_frame.dart` deleted); `rating_status_views.dart` imports the new theme.
- `lib/l10n/app_az.arb` and generated files: new shell, strip and grid texts; `appTitle` = `FinSoft Reytinq`; nav = `Bugün` / `İşçilər`; removed `settingsTitle`, `settingsPlaceholder`, the three page titles and `ratingPagePlaceholder`.
- `pubspec.yaml`: font registration (no new package; `pubspec.lock` unchanged).
- Tests: `test/app/app_shell_test.dart`, `test/app/no_hardcoded_text_test.dart` (now also covers `lib/widgets` and `lib/theme`, plus the literal-colour guard), `test/features/rating/rating_intake_widget_test.dart` (strip check on a checked day).
- `AGENTS.md`, `DECISIONS.md` (D-040, A-027), `PROGRESS.md`, this report.

Nothing in `packages/rating_core` changed.

## 3) Commands run and results

**Red run** (`flutter test test/theme test/widgets test/app/app_shell_test.dart test/app/no_hardcoded_text_test.dart`):
- `Error when reading 'lib/theme/tokens.dart': No such file or directory` (all theme and widget tests);
- `Error when reading 'lib/app/shell/app_sidebar.dart'`, `Undefined name 'SidebarItem'`, `The method 'headerTitle' isn't defined`;
- guard: `Expected: empty, Actual: [... 'lib/app/error_boundary.dart:108']` (an old `FontWeight.w700`), plus `lib/app/theme.dart` literal colours.

**First green attempt** found three real problems, fixed in the code:
- the grid footer overflowed at 600 px (now the `Filtr yaradın` text can shorten);
- the dialog size was measured on the full screen (the card is now its own widget);
- the toast animation was created lazily during dispose (now created in `initState`).

**Mutation checks** (break on purpose, a test must fail, then restore):

| Mutation | Result |
|---|---|
| Toast stays twice as long | toast test fails |
| Disabled button keeps its colours | button test fails |
| Zebra rows swapped | grid test fails |
| Filter row ignored | grid filter test fails |
| Checked day keeps chip 1 active | rating intake test fails |
| Step strip on every page | shell test fails |
| Theme back to Material 3 | theme test fails (exit 1) |
| Sidebar order Bugün, İşçilər, Tarixçə | shell test fails |
| A literal `Color(` in a view | guard test fails |

**Green:**

| Command | Result |
|---|---|
| `flutter pub get --enforce-lockfile` | exit 0 |
| `flutter gen-l10n`, `dart run build_runner build` | generated files current |
| `flutter analyze` | No issues found |
| `flutter test` | +372: All tests passed (342 before) |
| `dart format --output=none --set-exit-if-changed .` (root and core) | 0 changed |
| `dart run tool/guard_no_network.dart` | passed |
| `dart run tool/guard_data_files.dart` | passed |
| `packages/rating_core`: `dart analyze --fatal-infos` | No issues found |
| `packages/rating_core`: `dart test` | +204: All tests passed |
| core coverage gate | passed (ranking 64/64, 19/19; reconcile 146/146, 57/57; validation 507/507, 140/140) |
| leftover `/tmp/finsoft_*` folders | 0 |

The differential check was not re-run: no core, oracle or fixture file changed.

## 4) Decisions made

- **D-040:** file layout, font source, theme rules, severity colours, shell, interim strip mapping, removals.
- **A-027:** the owner's S22B answers.
- `NOTES.md` lists 13 unspecified points (work day = today, toast fade-out, info colour, gaps, grid paging not built yet, and others).

## 5) Open questions

1. **Settings.** The gear is gone and the guide has no Settings entry. Where should Settings open in S31 (for example a sidebar row or a header icon)?
2. **Keyboard.** Sidebar links and `Çıxış` work with the mouse only for now. I plan to make them reachable with Tab and Enter in S22D. Fine?
3. **Small text.** The guide uses 11–13 px text in grids, chips and the user card. The blueprint asked for at least 14 points. The guide is followed (A-017). Please confirm this is acceptable for the chief's screen.
4. **The letter ə.** The guide says ə falls back to Arial. I could not check here whether this Montserrat file already has ə. Please look at the sidebar text on your PC in S22D.
5. Still open: does the real FinSoft export write names as `ad. soyad`, and where does the read-only roster come from?

## 6) Next step

S22D
