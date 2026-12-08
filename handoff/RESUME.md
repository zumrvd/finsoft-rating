# Resume — start of a new chat

Paste this into the new chat:

> Read `AGENTS.md`, `PROGRESS.md`, `DECISIONS.md`, `NOTES.md`, `documents/DESIGN.md` and `handoff/RESUME.md`, then do the current step in `PROGRESS.md` and write the report to `handoff/Sxx_report.md`.

## State (2026-12-08)

- Last done: **S30** (Tarixçə `Bütövlüyü yoxla` and corrected version from history; D-048). Report: `handoff/S30_report.md`. **M6 gate ready for review**; the M4 gate (S26) also still waits for the owner's review. S28 is cancelled (A-019).
- Next: **S31** (Settings dialog and column-mapping UI), only after the M6 gate review. Old prompts predate the design guide, so DECISIONS and DESIGN win over them.
- Baseline: 526 app tests and 204 core tests pass, analyzer clean, both guards pass.

## Working rules (from the owner, in chat)

- **Git:**
  - Commit straight to `main` and push with `git push origin main` (A-021, A-029).
  - Author: `git -c user.name=zumrvd -c user.email=zverdiyevaa9@gmail.com commit`. Use this email for this project only.
  - Commit message: `Sxx: short title`, ending with the session's `Co-Authored-By` and `Claude-Session` lines.
- **Report:**
  - Write it to `handoff/Sxx_report.md` before the commit, and include it in the commit.
  - Do not repeat the report in chat. Chat answers stay short (caveman style).
  - Format: 1) Done 2) Files 3) Commands 4) Decisions 5) Open questions 6) Next step (name only).
- **Decisions:** no typed reasons; every decision asks `Əminsiniz?` in a pop-up (A-028).
- **Method:**
  - Test-first: show the red output, then run mutation checks.
  - Never weaken, skip or delete a test.
  - Mock data only. `.xlsx` files only under `test/fixtures/`.
- **Text and look:**
  - All UI text comes from `lib/l10n/app_az.arb`, in Azerbaijani. Tests use the ARB getters.
  - DESIGN.md is binding for the look. Points it does not specify go in `NOTES.md` under "Unspecified decisions".
  - Montserrat lacks ✕ and ⚠: use icons for those.
- **Scope:**
  - No telemetry, and no new package unless the step allows it (pin the exact version).
  - Do one step only, then stop.
  - When the app can be tried, add "you can try the demo app now".
- **Environment:** every shell needs `export PATH=/opt/flutter-sdk/flutter/bin:$PATH`. Ignore the root "Woah" warning.

## Open questions waiting for the owner

1. Where should Settings open (S31)?
2. Is the guide's 11–13 px text OK?
3. Does the letter ə look right on the owner's PC?
4. On the owner's Windows PC: do Excel read-only, the file copy (paste into WhatsApp) and the mail draft work? They cannot be tried in the Linux test machine.
5. Tarixçə open button: is opening the archived file read-only in Excel enough, or is the guide's read-only replay of the comparison screen wanted (S30)?
6. Should inactive employees be listed with a grey `Deaktiv` pill (S27)?
