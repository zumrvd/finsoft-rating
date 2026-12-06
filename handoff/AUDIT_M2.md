# PM audit of M2 gate (S14A, S14B, S15, S16) — 2026-12-06

CI run 47679952169 (windows-latest) green at 53ea9ce: 146 app tests, 182 core tests, 100% critical coverage, 1000/1000 differential datasets. Verdict: S14A PASS, S14B PASS, S15 PASS with gaps, S16 PASS with gaps. GO for M3 after S16A.

| # | Gap | Fix |
|---|---|---|
| 1 | `INSERT OR REPLACE` bypasses immutability (recursive_triggers off) — verified | S16A G1 |
| 2 | `finalizeRun` doesn't require stored reasons for resolved issues | S16A G2 |
| 3 | Integrity check runs after migrations | S16A G3 |
| 4 | Restore rollback unguarded | S16A G4 |
| 5 | Retention can prune the new backup; stale .tmp | S16A G5 |
| 6 | Uncaught errors in prune / verify cleanup | S16A G5, G6 |
| 7 | externalId unique only among active, core matches inactive too | S16A G7 |
| 8 | Blank status can never be cleared in-app (fails closed) | Owner aware; no change |
| 9 | Network guard stale after A-013 | S16A G8 |
| 10 | Audit tail anchor lives in mutable app_meta | Accepted (threat model) |
