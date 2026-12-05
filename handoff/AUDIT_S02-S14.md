# PM audit of S02–S14 (2026-12-05)

Method: code read of every S-commit against its prompt; Python oracle and SQLite trigger probes. Dart/Flutter were NOT available, so builder-reported test counts and coverage are unverified (re-verified by S14A/S14B acceptance on Windows).

Verdicts: S02 OK · S03 OK · S04 OK · S05 OK · S06 issues · S07 OK (open question) · S08 OK as specified (weak independence) · S09 OK · S10 OK · S11 issues · S12 issues · S13 issues · S14 issues.

| # | Finding | Evidence | Fix |
|---|---|---|---|
| 1 | `run_rows` update trigger checks only OLD.run_id: rows can be moved INTO a final run; `run_issues` has no immutability triggers | Ran exploit in sqlite3 | S14B B1, B2 |
| 2 | Uppercase `İ` breaks status matching (`toLowerCase`), unknown/blank statuses silently excluded as info | Code + Unicode check | S14A F1, F2 (A-007) |
| 3 | Manual employee mapping accepted with empty reason, leaves no trace | Code + oracle | S14A F3 |
| 4 | Name/alias collisions and duplicate external IDs can create a permanently blocking ambiguous match | Code | S14A F4, S14B B5 |
| 5 | Selected date with zero matching rows exports an all-zero ranking | Oracle | S14A F5 |
| 6 | Duplicate row indices not rejected | Code | S14A F6 |
| 7 | Negative net total ranks below zero-sale employees | Code | S14A F7 (A-010) |
| 8 | File-total scope may not match real FinSoft total row | Suspicion | S14A F8 (A-009, open) |
| 9 | Dual path and oracle share logic; M1 gate not in CI | Code | S14B B7, A-012 |
| 10 | SQLCipher key never verified in prod path | Code | Moot: encryption removed (A-002, S14B B6) |
| 11 | Trigger check by name only; audit tail truncation undetectable; external IDs not formula-screened | Code | S14B B3, B4, B5 |
| 12 | Stale text in D-022, D-007/D-008; D-029 future date | Docs | S14B B8; date fixed |
