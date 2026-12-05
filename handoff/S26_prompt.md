STEP S26 of 36: Rating page done state and Share menu (M4 Gate)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S25 built `ConfirmAndExport`, `exporting`, `failed`, and crash recovery. This final step of Milestone M4 builds the `done` state and Share menu (`open_filex`, folder reveal, clipboard copy, email draft via `url_launcher` `mailto:`, and WhatsApp drag-and-drop tip — zero automatic sending). Passing S26 closes the M4 Rating Page gate. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (especially D-010 and S02's `url_launcher` path rule in `tool/guard_no_network.dart`), and the blueprint sections on what we know, assume and don't know (Sharing) and interface (Rating states & Share). Use section names, not numbers.

GOAL
Complete `done` state UI and `ShareActions` service inside `lib/features/rating/`: showing export confirmation, output file path + SHA-256, and 4 user-driven share actions (Open file, Open folder, Copy path/summary, Email draft `mailto:`) + WhatsApp drag tip + `"Yeni gün başlat"` reset to `idle`.

HARD RULES FOR THIS STEP
- **CRITICAL GUARD RULE (`tool/guard_no_network.dart`):** `package:url_launcher/...` imports are permitted **ONLY** in files under `lib/features/rating/`. Never import `url_launcher` anywhere else, and only construct `mailto:` URIs (never `http://` or `https://`).
- Dependency allowance: Add `open_filex` and `url_launcher` to root `pubspec.yaml` pinned to **exact versions (no `^`)**. Log in `DECISIONS.md`.
- **No automatic sending:** Email opens the user's default mail client via `mailto:` with Azerbaijani subject/body summary; WhatsApp displays a clear drag-and-drop tip card telling the user how to drag the exported file from the open folder. Zero network calls or bot automation.
- **100% Azerbaijani via `app_az.arb`.** Do not touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S25 ticked and `"Current step: S26"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `pubspec.yaml` & `pubspec.lock` (exact pinned `open_filex` and `url_launcher`)
- `lib/features/rating/services/share_actions.dart` (wraps `OpenFilex.open`, Windows folder reveal / `explorer /select,<path>`, `Clipboard.setData`, and `launchUrl(Uri(scheme: 'mailto', ...))` behind testable interface)
- `lib/features/rating/widgets/done_share_view.dart`
- `lib/features/rating/rating_page.dart` & `rating_controller.dart`
- `lib/l10n/app_az.arb`
- `test/features/rating/done_share_widget_test.dart`
- `test/features/rating/rating_e2e_flow_test.dart` (full Rating page state flow: `idle` -> `checking` -> `blocked` -> resolve `"Aysel M."` -> `ready` -> `exporting` -> `done` using mock fixture)

SPECIFICATION
1) `DoneShareView`:
   - Success banner with exported filename, output path, run version (`v1`/`v2`), grand total (`MoneyFormatter`), and SHA-256 verification badge.
   - Action buttons (all `>=14pt`, keyboard accessible):
     - `"Faylı aç"` -> opens exported `.xlsx` via `ShareActions.openFile`
     - `"Qovluğu aç"` -> opens Windows Explorer selecting the exported `.xlsx`
     - `"Yolu kopyala"` -> copies output path / Azerbaijani summary to clipboard with snackbar feedback
     - `"E-poçt qaralaması"` -> launches `mailto:` with localized Azerbaijani subject (`FinSoft Rating - YYYY-MM-DD`) and summary body
   - Info card: `"WhatsApp ilə paylaşmaq üçün"` explaining in Azerbaijani to open the folder and drag the `.xlsx` file into WhatsApp Desktop/Web.
   - `"Yeni reytinq hesabla"` button returning Rating state cleanly to `idle`.

TESTS
- `done_share_widget_test.dart`: verifies all 4 share actions invoke mocked `ShareActions`, verifies `mailto:` URI contains no `http://`/`https://` and uses Azerbaijani ARB strings, verifies reset to `idle`.
- `rating_e2e_flow_test.dart`: full end-to-end widget/provider flow from mock `.xlsx` intake through `"Aysel M."` resolution, preview `8,870.50`, 7-step export into temp dir, to `done` state.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-041`: Pinned `open_filex` and `url_launcher` exact versions; `url_launcher` is strictly confined to `lib/features/rating/` for `mailto:` email drafts only (enforced by `guard_no_network.dart`), with no automatic sending. Confirmed.
- `PROGRESS.md`: tick S26 only after all acceptance checks pass; set `"Current step: S27"`.

DO NOT
Import `url_launcher` outside `lib/features/rating/`. Add `http://` or `https://` URLs. Build Employees or History pages yet (S27–S30). Touch `packages/rating_core` or `documents/`. Start S27 (M4 Gate review first).

ACCEPTANCE
- `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart` (MUST pass with `url_launcher` inside `lib/features/rating/`!), `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- State clearly in the report that **M4 Gate is ready for review**.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S26: Rating page done state and Share menu"` on `main`.

Now write your 5-line plan, do the step, and write the full report (matching AGENTS.md's report format) to `handoff/S26_report.md` (and also reply with a brief confirmation in chat).
