# S21 Report — App shell, ARB localization and providers

**Plan (stated before work):**
1. Pin the four packages plus `flutter_localizations`. Add `l10n.yaml` and `lib/l10n/app_az.arb` (shell, actions, severities, startup and failure messages, export labels).
2. Write the tests first: money formatter, failure messages, startup and seed, shell and theme, and a guard against hardcoded text.
3. `lib/app/`: theme, money formatter, failure mapper, startup, error boundary, providers, app shell. `lib/features/*`: three placeholder pages. Update `main.dart`.
4. Move the S20 `ExportLabels` values (and the file name prefix) into the ARB, and switch the exporter test to ARB getters.
5. D-036, PROGRESS, this report, commit, push.

**Branch note:** the prompt says `main`. As in every earlier step, the work is committed and pushed to `claude/ecstatic-ritchie-tnjnv4`, the branch this session may push to.

**Pre-flight:** the tree was clean. PROGRESS showed S20 ticked and "Current step: S21" (M3 gate passed in S20). Baseline: app tests +282, core tests +182, analyzer clean, both guards passed.

## 1) Done

- **Localization.**
  - `lib/l10n/app_az.arb` holds 119 Azerbaijani strings: shell and navigation, common actions, severities, startup and unexpected-error texts, a message for every failure code, and all 27 export labels.
  - `flutter gen-l10n` generates `AppLocalizations` with zero warnings (only locale: `az`).
  - The S01 placeholder text is gone.
  - `ExportLabels.azerbaijaniDefaults()` is removed. Labels now come only from `exportLabelsFrom(AppLocalizations)`.
  - The A-004 file prefix `Reytinq` moved into the ARB as well (`exportFileNamePrefix`). The exporter refuses an unsafe prefix.
  - The golden export file is unchanged byte for byte.
- **Guard against hardcoded text.** A test fails on any string literal with Azerbaijani letters in `lib/` outside the ARB and generated files. Two data files are allowed: the parser-profile match tokens and the mock roster. It also fails on literal `Text('…')`, `tooltip:` or `label:` style arguments in `lib/app` and `lib/features`.
- **Theme.**
  - Material 3 at maximum contrast. Every text style is 14 points or more (tested).
  - Contrast is at least 7:1 for on-surface text and at least 4.5:1 for primary, error and the severity badges (tested).
  - Each severity has its own icon, colour pair and ARB label (`SeverityTokens`, `severityLabel`).
- **Money formatter.** Output looks like `1 250,50 ₼`: no-break spaces, comma decimal, `-` before negatives, and the symbol from settings. It uses integer string work only, and is exact up to `Money.maxMinorUnits` (10^18).
- **Failure messages.** `failureMessage(l10n, failure)` uses exhaustive switches over every roster, run, profile, settings, backup, export, gate, file store, sales, layout and startup code. Unknown failure types get the generic message.
- **Startup** (`AppStartup`, fail-closed), in this order:
  1. data folder;
  2. open the database (Drift's `beforeOpen` runs the integrity, pragma and trigger checks);
  3. run `DbIntegrityChecker` explicitly;
  4. verify the full audit chain and its tail anchor;
  5. load settings;
  6. ensure the default parser profile;
  7. debug only, and only when there are no employees: seed the 12 mock employees in one transaction, with audit entries.

  Any failure closes the database and shows only the Azerbaijani error screen with a code. There is no automatic retry. The data folder is `%LOCALAPPDATA%\FinSoftRating`, set through path_provider plus the Windows runner's ProductName (D-036). A different folder name fails closed.
- **Providers** (Riverpod, no singletons):
  - environment, clock, startup and the started app;
  - database, settings and actor;
  - audit log, the roster, run, profile and settings repositories, backup service, file store, `ExcelSalesSource`, `ExcelResultExporter`;
  - localizations, `ExportLabels` (from the ARB), money formatter, selected page, and roster count.
- **Shell.**
  - `NavigationRail` with `Reytinq`, `Əməkdaşlar` and `Tarixçə`, plus a gear (`Ayarlar`) that opens a placeholder dialog.
  - Each feature exposes one embeddable `ConsumerWidget`. The Employees page already reads the roster size through providers.
  - Unexpected-error banner, startup loading view and startup error view.
- **Error boundary.** `FlutterError.onError`, `PlatformDispatcher.onError` and `ErrorWidget.builder` (a localized panel) all report only the error's type name, never its message.
- **Window.** `window_manager` sets the minimum size to 1000 × 650, the starting size to 1280 × 800, and the ARB title.

## 2) Files created or changed

**New files:**
- `l10n.yaml`: tells Flutter where the ARB file is and where to write the generated `AppLocalizations` class. Running `flutter pub get` or `flutter gen-l10n` regenerates it.
- `lib/l10n/app_az.arb`: every Azerbaijani text the app shows, in one file. Widgets and the exporter read these strings through generated getters and never type their own.
- `lib/l10n/app_localizations.dart`, `lib/l10n/app_localizations_az.dart`: generated from the ARB file; do not edit by hand. They provide the `l10n.navRating`-style getters and the Flutter localization delegates for Azerbaijani.
- `lib/app/app_locale.dart`: the app's single locale, `az`, in one constant. Everything that needs a locale uses it, so there is one place to look.
- `lib/app/theme.dart`: the look of the app: large, high-contrast Material 3 text and colours. It also defines the icon and colour for each issue severity, so "blocking" and "needs confirmation" are recognisable without relying on colour.
- `lib/app/money_formatter.dart`: turns an exact amount into the Azerbaijani screen form `1 250,50 ₼`. It works on whole numbers only, so it never rounds.
- `lib/app/failure_l10n.dart`: translates every machine error code into a clear Azerbaijani sentence from the ARB. If a new error code is added later, the code will not compile until it has a message.
- `lib/app/export_labels_l10n.dart`: builds the Excel sheet and column names from the ARB, so the exported file contains only approved Azerbaijani text.
- `lib/app/startup.dart`: everything that happens before the window shows the app. It finds the private data folder, opens and checks the database (integrity, triggers, audit chain), prepares the default file profile, and in debug builds only adds 12 fictional employees. If anything fails, the app shows an error screen instead of working with bad data.
- `lib/app/error_boundary.dart`: catches unexpected errors anywhere in the app and shows a short Azerbaijani banner with an error code. It never shows or stores the error text, which could contain names or amounts.
- `lib/app/providers.dart`: the wiring diagram. It decides which real database, repositories, Excel reader, exporter and labels each page gets. Tests swap parts of it.
- `lib/data/seed/mock_roster_seed.dart`: the 12 fictional employee names from the blueprint's mock dataset. Only debug builds use them; a release build starts with an empty list.
- `lib/features/page_frame.dart`: the common heading-plus-content layout of the three pages. It scrolls, so big text never overflows a small window.
- `lib/features/rating/rating_page.dart`, `lib/features/employees/employees_page.dart`, `lib/features/history/history_page.dart`: one embeddable widget per page. Rating and History are placeholders for S22 and later; Employees already shows how many employees the database holds.
- Tests: `test/app/money_formatter_test.dart` (7), `test/app/failure_l10n_test.dart` (5), `test/app/startup_test.dart` (11), `test/app/app_shell_test.dart` (15), `test/app/no_hardcoded_text_test.dart` (2).

**Changed:**
- `pubspec.yaml`, `pubspec.lock`: the pinned packages and `generate: true`.
- `lib/app/app.dart`: the S01 placeholder is replaced by the real shell.
- `lib/main.dart`: error handlers, window size and title, `ProviderScope`.
- `lib/application/ports/result_exporter.dart`: no Azerbaijani literals; `labels` is required; `fileNamePrefix` added.
- `lib/data/excel/excel_result_exporter.dart`: the prefix comes from the labels and is validated.
- `test/data/excel_result_exporter_test.dart`: all label and file-name strings now use ARB getters, plus 5 new bad-prefix cases. All 11 tests still pass, and the golden file is unchanged.
- `test/widget_test.dart`: it checked the S01 placeholder text, which this step had to remove. It now checks that the app renders ARB text (the startup error screen).
- `windows/runner/Runner.rc`: ProductName `FinSoftRating`, no `com.example` company, FileDescription `FinSoft Rating`.
- `windows/flutter/generated_plugin_registrant.cc`, `generated_plugins.cmake`: regenerated by Flutter for `window_manager` and `screen_retriever`.
- `DECISIONS.md` (D-036), `PROGRESS.md` (S21 ticked; current step S22), this report.

Nothing in `packages/rating_core` or `documents/` changed.

## 3) Commands run and results

**Red (tests first):** `flutter test test/app test/widget_test.dart` failed with `+0 -6`: compilation failed because `providers.dart`, `startup.dart` and the other new files did not exist yet. The hardcoded-text guard ran on its own and failed, listing `lib/application/ports/result_exporter.dart:43`, `:46` through `:66`: the S20 label literals.

**Mutation checks** (break the code; the tests must fail; then restore):

| Mutation | Result |
|---|---|
| Seed ignores the debug flag | startup tests: 2 fail |
| Audit chain check skipped | 1 fails |
| `bodySmall` left at 12 pt | shell tests: 1 fails |
| A roster code mapped to the generic message | failure test: 1 fails |
| Decimal separator `.` | money tests: 6 fail |
| Shell shown for a failed start | shell and widget tests: 2 fail |

After restoring the code: 41/41 pass.

**Tests added (40, plus `widget_test` rewritten):**
- **Startup:**
  - mock roster is the 12 fictional employees;
  - debug seed inserts 12 plus the profile, with audit entries;
  - release leaves the roster empty but creates the profile;
  - the seed runs once;
  - debug seeds an empty roster but never a non-empty one;
  - settings load with defaults;
  - an uncreatable folder fails closed;
  - a non-database file fails as corrupt;
  - a removed trigger fails closed;
  - a truncated audit chain fails closed even with the trigger restored;
  - the data folder must be `FinSoftRating`.
- **Failure messages:**
  - every roster, run, profile and settings code has its own message;
  - every backup, export, file, sales and startup code has its own message;
  - messages are the ARB values;
  - the kept safety copy names its file;
  - an unknown type gets the generic message.
- **Money formatter:**
  - locked separators;
  - positive amounts;
  - small amounts;
  - negative amounts;
  - the largest values (2^53+1 and 10^18) are exact;
  - the symbol comes from settings;
  - `formatMinor` matches `format`.
- **Shell:**
  - three destinations and the gear come from the ARB;
  - destinations switch, and the employees page shows the seeded count;
  - a release-style start shows an empty roster;
  - the gear opens the dialog and closes it;
  - Material 3 with all text at 14 pt or more;
  - contrast and severity tokens;
  - `ExportLabels` come from the ARB (all 27);
  - the providers are wired;
  - a startup `Err` shows the error screen, never the shell;
  - an exception thrown by startup shows the error screen;
  - a loading view while starting;
  - the unexpected-error banner shows the code only and can be dismissed;
  - a failed build shows the localized panel;
  - the global handlers route errors to the reporter;
  - the minimum window size is 1000 × 650.
- **Guard:**
  - no Azerbaijani literals in `lib/`;
  - no literal UI strings in widgets.

**Green:**

| Command | Result |
|---|---|
| `flutter pub get --enforce-lockfile` | exit 0 |
| `flutter gen-l10n` | no warnings |
| `flutter analyze` | No issues found |
| `flutter test` | **+322: All tests passed** (282 before, plus 40) |
| `dart format --output=none --set-exit-if-changed .` | 0 changed |
| `packages/rating_core`: `dart analyze --fatal-infos` | No issues found |
| `packages/rating_core`: `dart test` | +182: All tests passed |
| `dart run tool/guard_no_network.dart` | passed (75 Dart files, 2 lockfiles) |
| `dart run tool/guard_data_files.dart` | passed |
| `git status test/fixtures` | golden file unchanged |
| leftover temp folders | 0 |

I could not run the Windows window (minimum size, title, data folder) in this Linux container. Those parts are covered by unit tests, but need a manual check on the Windows PC (`flutter run -d windows`). CI on `windows-latest` runs the analyzer and tests, but does not build the `.exe`.

## 4) Decisions made

**D-036** records the following:
- **Package pins.** `intl` stays at 0.20.2 because Flutter 3.44.8 pins exactly that version. `window_manager` stays at 0.5.2 because newer versions need a newer SDK. No `mocktail`.
- **Localization.** The ARB file is the single source of text, the failure mapper's switches are exhaustive, and the guard test enforces both.
- **Export labels.** The S20 default labels are removed, and the file prefix now comes from the ARB.
- **Money format.** No-break spaces (U+00A0) and a comma decimal.
- **Theme.** The contrast levels and the severity tokens.
- **Startup.** The order of steps and the failure codes. The default profile is always ensured; the mock seed runs in debug builds only, only on an empty roster, in one transaction.
- **Data folder.** `%LOCALAPPDATA%\FinSoftRating`, set through Runner.rc's ProductName; any other folder name fails closed.
- **Error boundary.** It keeps type names only.
- **Actors.** `local-manager` / `manager` for the user and `system` for startup work.

## 5) Open questions

1. Is committing on `claude/ecstatic-ritchie-tnjnv4` instead of `main` still fine?
2. **Design guide (A-015).** `documents/DESIGN.md` does not exist yet, so the visuals follow the blueprint's Interface section. Should S22 wait for the guide?
3. **Data folder.** The path is `%LOCALAPPDATA%\FinSoftRating`, reached through path_provider's local-folder API plus the runner's ProductName. Please confirm this on the Windows PC in the first real run. S33 adds the folder layout and protection check.
4. **Wording.** The ARB uses "alternativ ad" for alias and "hesablama" for run. S35 is the terminology audit, so please flag any word you prefer.
5. **Untested in this container.** Nothing on the Windows side was run here: window size and title, the generated plugin registration, and the Runner.rc change. CI does not build the `.exe`, so please run `flutter run -d windows` once. Should CI add `flutter build windows`?

## 6) Next step

S22
