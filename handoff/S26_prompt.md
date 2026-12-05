STEP S26 of 36: Rating page done state and Share menu (M4 Gate)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S25 built `ConfirmAndExport`, `exporting`, `failed`, and crash recovery. This final step of Milestone M4 builds the `done` state and Share menu (`open_filex`, folder reveal, clipboard copy, email draft via `url_launcher` `mailto:`, and WhatsApp drag-and-drop tip — zero automatic sending). Passing S26 closes the M4 Rating Page gate. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (including the Owner amendments A-001…A-012, which override older entries) (especially D-010 and S02's `url_launcher` path rule in `tool/guard_no_network.dart`), and the blueprint sections on what we know, assume and don't know (Sharing) and interface (Rating states & Share). Use section names, not numbers.

GOAL
Complete `done` state UI and `ShareActions` service inside `lib/features/rating/`: showing export confirmation, output file path + SHA-256, and 3 user-driven share actions (Open file, Open folder, Copy path) + a WhatsApp/e-mail drag tip (A-005: no email draft, no `url_launcher`) + `"Yeni gün başlat"` reset to `idle`.

HARD RULES FOR THIS STEP
- **No `url_launcher` anywhere (A-005).** Add `url_launcher` to the forbidden-import list in `tool/guard_no_network.dart` and test the guard rejects it.
- Dependency allowance: Add `open_filex` only, pinned to an **exact version (no `^`)**. Log in `DECISIONS.md`. Explorer folder reveal uses `Process.run('explorer.exe', ['/select,', path])` with a literal argument list (no shell string).
- **No automatic sending:** a tip card explains (in Azerbaijani) how to drag the exported file from the opened folder into WhatsApp Desktop/Web or an e-mail. Zero network calls or automation.
- **100% Azerbaijani via `app_az.arb`.** Do not touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S25 ticked and `"Current step: S26"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `pubspec.yaml` & `pubspec.lock` (exact pinned `open_filex`)
- `tool/guard_no_network.dart` (+ its test): forbid `url_launcher`
- `lib/features/rating/services/share_actions.dart` (wraps `OpenFilex.open`, Explorer folder reveal, and `Clipboard.setData` behind a testable interface)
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
   - Info card: `"Paylaşmaq üçün"` explaining in Azerbaijani to open the folder and drag the `.xlsx` file into WhatsApp Desktop/Web or an e-mail.
   - If the post-run backup failed (S25), a clear warning banner with the retry hint.
   - `"Yeni reytinq hesabla"` button returning Rating state cleanly to `idle`.

TESTS
- `done_share_widget_test.dart`: verifies all 3 share actions invoke mocked `ShareActions`, the tip card and backup-warning banner use ARB strings, and reset to `idle` works.
- `rating_e2e_flow_test.dart`: full end-to-end widget/provider flow from mock `.xlsx` intake through `"Aysel M."` resolution, preview `8,870.50`, 7-step export into temp dir, to `done` state.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-041`: Pinned `open_filex` exact version; share = open file / open folder / copy path + drag tip; `url_launcher` forbidden by `guard_no_network.dart` (A-005). Confirmed.
- `PROGRESS.md`: tick S26 only after all acceptance checks pass; set `"Current step: S27"`.

DO NOT
Add `url_launcher`, `mailto:`, `http://` or `https://` anywhere. Build Employees or History pages yet (S27–S30). Touch `packages/rating_core` or `documents/`. Start S27 (M4 Gate review first).

ACCEPTANCE
- `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart` (MUST pass, and MUST fail on a test file importing `url_launcher`), `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- State clearly in the report that **M4 Gate is ready for review**.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S26: Rating page done state and Share menu"` on `main`.

Now write your 5-line plan, do the step, write the full report (AGENTS.md format) to `handoff/S26_report.md` BEFORE committing and include it in the step commit (A-011), then reply with a brief confirmation in chat and STOP.
