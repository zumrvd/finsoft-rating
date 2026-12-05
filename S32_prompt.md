STEP S32 of 36: Optional PIN and idle auto-lock (M7)

CONTEXT
You are the build agent for "FinSoft Rating", a local Windows desktop app (Flutter). S31 built the Settings dialog. This step adds optional PIN protection and idle auto-lock (`default 10 min`, configurable) inside `lib/features/settings/` & `lib/app/`: storing salted PBKDF2-HMAC-SHA256 (or Argon2id) PIN hashes safely in `flutter_secure_storage` (Windows DPAPI), lock screen overlay preserving active draft state, and failed-attempt backoff. Do only this step.

READ FIRST
AGENTS.md, PROGRESS.md, DECISIONS.md, and the blueprint sections on security (optional Argon2id/PBKDF2 PIN + idle auto-lock + `flutter_secure_storage`) and interface (Settings/Profile/PIN dialogs behind gear icon). Use section names, not numbers.

GOAL
Optional PIN setup/change/disable in Settings, secure DPAPI-backed PIN storage (`flutter_secure_storage`), PBKDF2-HMAC-SHA256 verification with constant-time comparison and retry cooldown, and idle-timer auto-lock overlay that locks the UI without discarding in-progress Rating state.

HARD RULES FOR THIS STEP
- Dependency allowance: Add `flutter_secure_storage` to root `pubspec.yaml` pinned to an **exact version (no `^`)**. Log in `DECISIONS.md`.
- **Never store plaintext PIN:** Hash with random 16-byte salt (`Random.secure()`) + PBKDF2-HMAC-SHA256 (`>= 100,000` iterations using `crypto` `Hmac(sha256, ...)`). Compare digests in constant time.
- **No PII/PIN in logs or DB:** Store hash/salt in `flutter_secure_storage` (DPAPI on Windows) behind a clean `SecurePinStore` port so tests can inject an in-memory fake store. Audit log records only `pin_enabled`, `pin_changed`, `pin_disabled`, `app_unlocked`, `pin_failed_attempt`.
- **Preserve draft state on lock:** Auto-lock covers the UI with an opaque lock screen overlay (`Stack` / gate above navigator) without resetting `RatingController` state.
- **100% Azerbaijani via `app_az.arb`.** Do not touch `packages/rating_core`.

PRE-FLIGHT (change nothing yet)
1. Run `git status` and `git log --oneline -5`. `PROGRESS.md` must show S31 ticked and `"Current step: S32"`. Tree clean, branch `main`.
2. Run all repo-root and `packages/rating_core` baseline checks.

FILES TO CREATE OR CHANGE
- `pubspec.yaml` & `pubspec.lock` (exact pinned `flutter_secure_storage`)
- `lib/application/ports/pin_service.dart`
- `lib/data/security/pbkdf2_pin_service.dart`
- `lib/app/lock_controller.dart` (idle timer tracking pointer/keyboard events via `Listener` + `Focus` + manual `"Kilidlə"` button)
- `lib/app/widgets/pin_lock_overlay.dart`
- `lib/features/settings/widgets/security_pin_tab.dart` & `settings_dialog.dart`
- `lib/app/app.dart`
- `lib/l10n/app_az.arb`
- `test/data/pbkdf2_pin_service_test.dart`
- `test/app/pin_auto_lock_widget_test.dart`

SPECIFICATION
1) `Pbkdf2PinService`:
   - Enforces PIN format (e.g. 4–8 ASCII digits).
   - `setPin`, `verifyPin`, `changePin`, `disablePin` (requires current PIN verification before changing/disabling!).
   - Tracks consecutive failed attempts and enforces temporary cooldown (e.g. 30s after 5 wrong tries).
2) `LockController` & `PinLockOverlay`:
   - If PIN is configured on startup, starts locked (`PinLockOverlay` blocks access until unlocked).
   - While unlocked and PIN is enabled, any user pointer/key activity resets the idle countdown (`autoLockMinutes`, default `10`). Expiry locks the screen immediately without discarding `RatingController` state.
   - Manual lock button in app rail/header when PIN is enabled.

TESTS
- `pbkdf2_pin_service_test.dart`: verifies PBKDF2 hashing produces distinct hashes per salt, verifies correct PIN, rejects wrong PIN, requires current PIN to change/disable, triggers cooldown after repeated failures.
- `pin_auto_lock_widget_test.dart`:
  - With PIN enabled, app starts locked; entering wrong PIN shows Azerbaijani error; entering valid PIN unlocks.
  - Simulating idle timeout (`fakeAsync` or short test duration) locks screen and unlocking restores the exact same active page/state.
  - Enabling/disabling PIN in Settings works using ARB getters.

DOCUMENTATION
- `DECISIONS.md`, add:
  - `D-047`: Pinned `flutter_secure_storage` exact version; optional 4–8 digit PIN uses salted PBKDF2-HMAC-SHA256 (`100,000` iterations) stored via Windows DPAPI, with `10`-minute default idle auto-lock overlay preserving active draft state. Confirmed.
- `PROGRESS.md`: tick S32 only after all acceptance checks pass; set `"Current step: S33"`.

DO NOT
Store plaintext PINs anywhere. Reset `RatingController` on auto-lock. Implement SQLCipher/ACL encryption (S33) or Backup/Restore UI (S34). Touch `packages/rating_core` or `documents/`. Start S33.

ACCEPTANCE
- `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test`, `dart run tool/guard_no_network.dart`, `dart run tool/guard_data_files.dart` pass.
- `packages/rating_core` analyzer & tests pass.
- `git diff --stat HEAD~1` shows no edits to `packages/rating_core` or `documents/`.
- `git status` clean after commit `"S32: Optional PIN and idle auto-lock"` on `main`.

Now write your 5-line plan, do the step, and write the full report (matching AGENTS.md's report format) to `handoff/S32_report.md` (and also reply with a brief confirmation in chat).
