# JackiesForeverSuite - addon rules

The full project state lives in `HANDOFF.md` at the repo root. Repo-wide rules (deploy, commits, the Lua checker) are in the repo root `CLAUDE.md`.

## What this is
A modular WoW addon for the "WoW: Forever" client (Interface 16001, see `JackiesForeverSuite.toc`). Lua 5.1, no libraries.
Modules (one file each in `Modules/`): QoL, WorldMap, TrackerBar, DarkUI, WindowMover, BuffReminders, MacroMaker, SwingTimer, SealTwister, SealReminder, DotCalculator, FishingEnhancer, TrainingTab, CastBar.

## Layout
- `Core/Init.lua`: event bus (`ns:RegisterEvent`, errors contained), module registry (`ns:RegisterModule`, `OnInit` once, `OnEnable` after every loading screen), `ns:GetDB`, `ns:IsCombatLocked`, `ns:SafeValue`, `ns:Print`.
- `Core/Config.lua`: defaults (`ns.defaults`).
- `Core/BuffCatalog.lua`, `Core/TrainingData.lua`, `Core/MapOverlayData.lua`: data tables (the last two are generated, do not edit by hand).
- `Core/UI.lua`: settings window (`/jfs`), fishing window (`/jfs fishing`), shared UI helpers.
- Saved variables: `JackiesForeverSuiteDB`.

## Rules for every change
1. Do not invent WoW API functions, events, or frame names. If unsure a function exists in this client, say so; check Blizzard's source or ask for a `/run print(...)` readout.
2. Change only what the task requires.
3. Respect combat lockdown: no protected frame or binding changes while `ns:IsCombatLocked()` is true.
4. Use `ns:SafeValue` for values that may be secret.
5. No `OnUpdate` loops where an event will do.
6. No emojis in code or comments.

## Testing
After a change: deploy, `/reload` (a full game restart for new files), then check BugSack for errors and report the exact text.
