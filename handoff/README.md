# Agent Handoff Folder

Step prompts (`Sxx_prompt.md`) and builder reports (`Sxx_report.md`). Tracked in git for traceability; never put real data here.

Workflow per step (`Sxx`):
1. **Audit prompt:** Paste or save the step draft in `handoff/Sxx_draft.md` (or paste in chat) and ask the PM chat to audit it.
2. **Execute step:** The PM writes the approved prompt to `handoff/Sxx_prompt.md`. Tell the builder chat: `Read and execute handoff/Sxx_prompt.md, and write your final report to handoff/Sxx_report.md.`
3. **Gate audit:** Tell the PM chat: `Audit Sxx.` The PM inspects the git commit, repo files, and `handoff/Sxx_report.md` directly.
