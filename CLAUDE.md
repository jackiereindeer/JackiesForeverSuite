# JackiesForeverSuite - repo rules

## Trigger phrase: "educate and confirm"
When the user says "educate and confirm" (or close to it), do this before anything else:
1. Read `HANDOFF.md` fully, then `JackiesForeverSuite/CLAUDE.md`.
2. Follow the working-style preferences in handoff section 11.
3. Do not re-debate the decisions in handoff section 8.
4. Reply in a few lines: what is untested, and what you will check first.
5. Wait for the user's go-ahead before changing anything.

Without the trigger phrase, do not read the handoff up front. Read it when the task needs it.

## Standing rules
- Do not commit or push unless the user says so. A commit approval covers that commit only.
- Edit in this repo, then deploy with the robocopy step in handoff section 2.
- Run `node tools/check-lua.js JackiesForeverSuite` after Lua edits.
- Keep the user in the loop with a few short plain sentences between tool calls. No filler.
- Never commit `JackiesForeverSuite_bundle.txt`.
- At the end of a session, update `HANDOFF.md`.
