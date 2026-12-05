STEP S36 of 36: Windows release build, installer, clean-machine checklist, runbook, and docs (M8 Release)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). Milestone M7 passed all gates in S35. This final step (M8 Release) builds the Windows release executable, creates the Windows installer script (Inno Setup `.iss` or MSIX config + build instructions/output), verifies the release build starts with an empty database (zero mock employees in release!), writes the one-page Azerbaijani user runbook, updates `README.md` with portfolio/company-permission notice (`D-006`), and generates verified mock-data screenshots. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (including the Owner amendments A-001…A-012, which override older entries) (especially D-004, D-006, D-007), and the blueprint sections on database (release build starts empty), rollout and future FinSoft link, and testing and acceptance. Use section names, not numbers.

GOAL
Release-ready Windows desktop bundle + installer script, clean-machine verification checklist & empty-DB release smoke check, one-page Azerbaijani user runbook (`documents/RUNBOOK_AZ.md`), updated `README.md`, and mock-data screenshots in `documents/screenshots/` (no real company data!).

HARD RULES FOR THIS STEP
- **Mock data ONLY (`D-006`):** Every screenshot, runbook example, and README note MUST use fictional mock employees (`Nigar Əliyeva`, etc.) and mock numbers (`8,870.50`) — NEVER real FinSoft exports, real employee names, or real sales figures. Also keep `D-006` prominent: do NOT name the real company publicly without written permission.
- **Release DB starts empty:** Verify `flutter build windows --release` launches with zero seeded mock employees (`kDebugMode == false`), valid `PRAGMA integrity_check`, and clean Azerbaijani empty states.
- **100% Azerbaijani user runbook:** `documents/RUNBOOK_AZ.md` MUST be written in clean, fluent corporate Azerbaijani covering daily workflow, resolving warnings/aliases, `v2` corrections, backup/restore, where data is stored (and the BitLocker recommendation, A-002), and emergency fallback.
- **No installer binaries committed to git:** Do NOT commit `.exe` / `.msi` / `build/` outputs; commit the reproducible installer script (`packaging/finsoft_rating.iss`) and verify `.gitignore` ignores installer output folders (`packaging/output/` or `dist/`).
- No new runtime dependencies. Do not touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S35 ticked and `"Current step: S36"`. Tree clean, branch `main`.
2. Run all repo-root, core, and integration checks (`flutter analyze`, `flutter test`, `dart analyze --fatal-infos`, `dart test`, both guards).
3. Check whether Inno Setup (`iscc.exe`) is installed locally (report honestly if available or not).

FILES TO CREATE OR CHANGE
- `packaging/finsoft_rating.iss` (Inno Setup Windows installer script packaging `build/windows/x64/runner/Release/` including Visual C++ runtime note, desktop/Start Menu shortcut for `FinSoft Rating`, per-user AppData isolation, zero network permissions)
- `.gitignore` (ignore `packaging/output/` or `.exe` installer artifacts if needed)
- `documents/RUNBOOK_AZ.md` (one-page Azerbaijani user runbook for the chief of department)
- `documents/CLEAN_MACHINE_CHECKLIST.md` (step-by-step clean Windows VM/PC verification checklist + parallel-run sign-off template)
- `documents/screenshots/` (mock-data PNG screenshots of Rating, Employees, History, Settings — captured from debug mock session, verifying zero real data)
- `README.md` (final developer overview, architecture summary, build/installer instructions, checks, and `D-006` disclosure reminder)

SPECIFICATION
1. Run `flutter build windows --release` and verify the compiled executable exists and launches cleanly (test in an isolated temporary `USERPROFILE`/`LOCALAPPDATA` environment if safe/supported, confirming empty roster on release start and clean shutdown without crash).
2. Create `packaging/finsoft_rating.iss` referencing the exact `build/windows/x64/runner/Release` artifacts (`finsoft_rating.exe`, `flutter_windows.dll`, `data/`, `sqlite3.dll`; there must be NO `sqlcipher*.dll`, A-002); if `iscc.exe` is installed, compile the installer into `packaging/output/` (git-ignored) and test install/uninstall; if `iscc.exe` is not installed, state clearly that `.iss` compilation requires Inno Setup on the build machine.
3. Write `documents/RUNBOOK_AZ.md` (100% Azerbaijani, practical 1-page guide: 1. Gündəlik reytinq prosesi; 2. Xəbərdarlıqlar və naməlum əməkdaşlar; 3. Düzəliş edilmiş v2 versiya; 4. Ehtiyat nüsxə və bərpa; 5. Məlumatların yeri və təhlükəsizliyi (BitLocker tövsiyəsi); 6. Problem yaranarsa nə etməli).
4. Write `documents/CLEAN_MACHINE_CHECKLIST.md` covering clean Windows 10/11 VM test (VC++ Redistributable, empty DB, mock import -> export -> Excel open -> backup -> restore -> uninstall).
5. Capture/save mock-only screenshots under `documents/screenshots/` (e.g. `rating_ready_mock.png`, `employees_mock.png`, `history_mock.png`).

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-051`: Windows release packaged via Inno Setup (`packaging/finsoft_rating.iss`), release build verified to start with an empty database, Azerbaijani user runbook published at `documents/RUNBOOK_AZ.md`, and clean-machine / 10-day parallel run sign-off checklist prepared. Confirmed.
- `PROGRESS.md`: tick S36 only after all acceptance checks pass; set `"Current step: COMPLETE (Ready for Clean-Machine & 10-Day Parallel Run Acceptance)"`.

DO NOT
Commit `.exe`, `.msi`, `build/`, or real data. Edit `documents/BLUEPRINT.md` or `documents/Daily Rating App Build Blueprint.docx`. Touch `packages/rating_core`.

ACCEPTANCE (paste each command's result in the report)
- `flutter build windows --release` succeeds with exit 0.
- `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` all pass.
- `packages/rating_core`: `dart pub get --enforce-lockfile`, `dart analyze --fatal-infos`, `dart test`, `dart format --output=none --set-exit-if-changed .` all pass.
- State clearly whether Inno Setup (`iscc.exe`) and clean-machine VM testing were run locally or remain manual operator sign-off items.
- Confirm zero real employee names/numbers/files exist anywhere in screenshots, runbook, or repo.
- `git status` clean after commit `"S36: Windows release installer, runbook, and docs"` on `main`.

Now write your 5-line plan, do the step, write the full report (AGENTS.md format) to `handoff/S36_report.md` BEFORE committing and include it in the step commit (A-011), then reply with a brief confirmation in chat and STOP.
