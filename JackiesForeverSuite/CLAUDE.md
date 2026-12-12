# JackiesForeverSuite - project rules

## What this is
A modular WoW addon for the "WoW: Forever" client (Interface 16001, per JackiesForeverSuite.toc). Lua only.
Modules: QoL, WorldMap, TrackerBar, DarkUI, WindowMover, BuffReminders. FutureHooks is a placeholder for later work.

## Layout
- Core/Init.lua: event system (ns:RegisterEvent), module registry (ns:RegisterModule), DB access (ns:GetDB), combat check, print helper.
- Core/Config.lua: defaults (ns.defaults) and settings.
- Core/UI.lua: shared UI helpers.
- Modules/*.lua: one file per feature. Each module registers itself with ns:RegisterModule and may define OnInit / OnEnable.
- Saved variables: JackiesForeverSuiteDB (session data lives in _session).

## Rules for every change
1. Do not invent WoW API functions, events, or frame methods. If you are not sure a function exists in this client, say so and stop.
2. Change only what the task requires. Do not refactor unrelated code.
3. Return only the changed functions, not whole files, unless asked.
4. Give a 2-3 sentence explanation per change.
5. Respect combat lockdown: no protected frame changes while ns:IsCombatLocked() is true.
6. Use ns:SafeValue for values that may be secret/restricted.
7. If you spot a bug outside the task, mention it in one line. Do not fix it unasked.
8. Never use emojis in code or comments.

## Testing
- After any change: /reload, then check BugSack for Lua errors. Report the exact error text if there is one.
- Test in game before starting the next task.
