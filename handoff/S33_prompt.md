STEP S33 of 36: Database encryption or documented Windows ACL + BitLocker fallback (M7)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S12 completed the Windows `drift` + SQLCipher spike and recorded the outcome in `D-009`. S32 added `flutter_secure_storage` (Windows DPAPI). This step implements the production decision locked in `D-009`: EITHER full DPAPI-managed SQLCipher database + backup key integration (if `D-009` chose SQLCipher), OR strict Windows per-user NTFS ACL hardening (`icacls`) on app data/archive/backup directories + BitLocker volume status detection & security warning UI (if `D-009` chose the fallback). Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md (especially `D-009` and `D-027`), and the blueprint sections on security (SQLCipher / Windows file permissions + BitLocker fallback) and database. Use section names, not numbers.

GOAL
Production implementation of the `D-009` data-at-rest protection strategy with automated verification tests, startup protection check, and clear Azerbaijani status indicator inside `SettingsDialog` (`Təhlükəsizlik`).

HARD RULES FOR THIS STEP
- **Follow `D-009` strictly:** Do NOT silently switch paths from what `D-009` decided unless a blocking defect is discovered (and if so, update `D-009` explicitly with evidence).
- **If `D-009` = SQLCipher:**
  - Generate a 256-bit cryptographically random DB key on first run and store it in `flutter_secure_storage` (DPAPI-protected).
  - Open `AppDatabase` and backup verification handles with the key; verify encrypted DB cannot be read by plain SQLite without the key; handle missing-key recovery error cleanly in Azerbaijani.
- **If `D-009` = Windows ACL + BitLocker fallback:**
  - Implement `WindowsStorageProtectionService` that restricts NTFS permissions on the private DB/archive/backup/temp directories to the current Windows user (`icacls <dir> /inheritance:r /grant:r "<USER>:(OI)(CI)F"`) using literal argument lists (never shell string interpolation / cmd injection!).
  - Implement read-only BitLocker status check (`manage-bde -status` or PowerShell CIM `Win32_EncryptableVolume` read-only query; handle non-admin permission gracefully as `"Yoxlanıla bilmədi"` without crashing!) and show clear Azerbaijani guidance in Settings Security tab (`BitLocker aktivdir` / `BitLocker aktiv deyil — tövsiyə olunur` / `Yoxlanıla bilmədi`).
- **100% Azerbaijani via `app_az.arb`.** No network calls. Do not touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S32 ticked and `"Current step: S33"`. Tree clean, branch `main`.
2. Re-read `DECISIONS.md` `D-009` carefully to confirm which branch applies.
3. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `lib/data/security/storage_protection_service.dart` (key management for SQLCipher OR Windows ACL + BitLocker status checker, cleanly abstracted for unit testing)
- `lib/app/startup.dart` & `lib/app/providers.dart` (wire protection check / key provisioning at startup)
- `lib/features/settings/widgets/security_pin_tab.dart` (display encryption/protection & BitLocker status in Azerbaijani)
- `lib/l10n/app_az.arb`
- `test/data/storage_protection_test.dart`

TESTS (`storage_protection_test.dart`)
- Tests key generation/persistence & non-keyed rejection (SQLCipher path) OR tests `icacls` directory ACL enforcement on a temp directory + BitLocker status parser for enabled/disabled/unknown outputs (fallback path).
- Verifies startup and Settings Security tab render accurate Azerbaijani status badges using ARB getters.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-048`: Production data-at-rest protection implemented per `D-009` (state exact implementation details: DPAPI-backed SQLCipher key lifecycle OR NTFS user-only ACLs + BitLocker advisory check). Confirmed.
- `PROGRESS.md`: tick S33 only after all acceptance checks pass; set `"Current step: S34"`.

DO NOT
Use shell interpolation (`cmd /c` with concatenated user paths). Bypass `D-009` silently. Implement Backup/Restore UI or 14-day diagnostic logger yet (S34). Touch `packages/rating_core` or `documents/`. Start S34.

ACCEPTANCE
- `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S33: Data-at-rest protection"` on `main`.

Now write your 5-line plan, do the step, and write the full report (matching AGENTS.md's report format) to `handoff/S33_report.md` (and also reply with a brief confirmation in chat).
