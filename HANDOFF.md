# JackiesForeverSuite - Handoff Document

Updated 2026-12-13, session 13 (sessions 2 to 12 happened on 2026-12-12). Read this fully before touching anything.

**Session 13 (2026-12-13): full visual restyle of the settings window, the Cooldown Combo window and the Fishing window to the user's "candy-cane cute" spec (section 5l). Committed locally, NOT pushed, no release zip yet. [untested] in game: the user was away while it was built.** The spec came as `JackiesForeverSuite_Restyle_Handoff.zip` (master prompt, reference mockup HTML, textures); the master prompt and mockup are kept in `Branding/restyle-spec/`, and its rules are summarized in 5l.

Session 11 was a full review and cleanup pass over every file, a new Fishing page in the settings window, and a rewrite of this document (the previous version had its second half pasted twice and two sections numbered 5f). A parallel chat in the same session darkened four more Blizzard panels (section 5j). Everything is committed and pushed to GitHub. `JackiesForeverSuite_bundle.txt` in the repo root is an untracked upload file for Gemini: never commit it. Several chats sometimes work in this folder at once, so run `git status` first and ask before committing anything you did not write.

## 0. How to trust this document

Every claim carries a tag:

- **[code]** Read in the source in session 11 (the full review). The code is still the final word.
- **[user]** The user said it or a screenshot showed it.
- **[old]** Carried over, not re-checked in session 11. A lead; verify before relying on it.
- **[untested]** Written and deployed, never seen working in game.

Nothing can be run here: there is no WoW and no Lua interpreter. `tools/check-lua.js` (section 4) checks syntax, accidental globals and locals used before declaration. All files passed after the last edit of session 11. That proves the files parse, not that they work.

**Status [user, session 11]:** before the session 11 review, the user said they had tested everything in game and all modules work. The session 11 changes (section 3) have not been seen in game yet.

---

## 1. Project summary

A modular World of Warcraft addon, **JackiesForeverSuite**, for the **"WoW: Forever"** client (`## Interface: 16001`). Lua only. The owner (Jackie, new to coding) started from a baseline addon written by another AI.

| Session | Work |
|---|---|
| 1 | Dark UI polish, rebuilt Buffs tab, tracker bar restyle |
| 2 | Settings window redesign (Poppins font), more Dark UI coverage |
| 3 | Combat taint fix (main action bar vanished in combat), stance outline, Mouseover Macros, Swing Timer, one icon per missing buff, pick-one buff groups, `/jfs` |
| 4 | Cast bar (four styles, latency slit, crafting queue), swing timer styles, player frame outline/dividers/dragon, tracker bar dark style, rounded icon outlines |
| 5 | Settings restyle (chocolate/coral), first review pass, chat background, MIT license, GitHub release v0.1.0 |
| 6 | Seal Twister Echo icon row (5b) |
| 7 | Macros page rebuild and Cooldown Combo window (5c) |
| 8 | Quest Items Sparkle (5d), DoT Calculator (5e) |
| 9 | World Map flight pins, raids, map reveal (5f), Spells I Can Learn tab (5g) |
| 10 | BetterFishing and the `/jfs fishing` window (5h) |
| 11 | Full review and cleanup (section 3), Fishing settings page (5i), more dark panels (5j), handoff rewrite, push |
| 12 | Quick Keybind button (5k) |
| 13 | Candy-cane restyle of all our windows (5l), Fredoka and Nunito fonts, version 0.3.0 |

Modules, one file each in `Modules/` [code]: QoL, WorldMap, TrackerBar, DarkUI, WindowMover, BuffReminders, MacroMaker, SwingTimer, SealTwister, DotCalculator, BetterFishing, TrainingTab, CastBar. (FutureHooks, an empty placeholder, was deleted in session 11.) The settings window opens with `/jfs` (advertised) or `/reindeer` (hidden easter egg). In combat it says it will open when combat ends and then opens; it can always be closed. `/jfs fishing` opens the fishing window.

The client is a modern retail-style engine (`NineSlice`, `MainActionBar`, `C_Spell`, `C_UnitAuras`) with Classic-era content [old].

---

## 2. Locations, git, deploy

| What | Path |
|---|---|
| Working repo (edit here) | `C:\Users\braej\Documents\JackiesForeverSuiteRepo` (branch `main`, remote `origin` = `https://github.com/jackiereindeer/JackiesForeverSuite.git`, public) |
| Addon source in the repo | `...\JackiesForeverSuiteRepo\JackiesForeverSuite\` |
| In-game copy (what WoW loads) | `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\JackiesForeverSuite\` |
| Old duplicate, stale, ignore [old] | `C:\Users\braej\Documents\JackiesForeverSuite` |
| Release zip v0.2.0 (session 11, for CurseForge) | `C:\Users\braej\Documents\JackiesForeverSuite-v0.2.0.zip` |
| Old release zip v0.1.0 (session 5 UI) | `C:\Users\braej\Documents\JackiesForeverSuite-v0.1.0.zip` |
| Logo | `Branding\jfs-logo-400.png` |

Other addons live next to ours in the AddOns folder (BugSack, PallyPower, Leatrix_Plus, Polestar, WhatsTraining, ForeverDungeonJournal and more). They are readable references. Polestar is GPL-3.0: do not copy from it (this repo is MIT).

### Deploy step (after EVERY edit; WoW reads the Program Files copy)
```powershell
$src='C:\Users\braej\Documents\JackiesForeverSuiteRepo\JackiesForeverSuite'; $dst='C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\JackiesForeverSuite'; robocopy $src $dst /E /XF CLAUDE.md NOTES.md /NJH /NJS /NP
```
Robocopy exit codes 0 to 3 are success (1 = files copied, 2 = extra files in the target, 3 = both). Robocopy never deletes: a file removed from the repo must also be deleted from the AddOns folder by hand (done for `FutureHooks.lua` in session 11). The user then runs `/reload`. **New or removed files in the `.toc` (and new media) are only noticed after a full game restart.**

### Git
Run `git log --oneline -8` for the real list. Session 11 pushed everything, so `origin/main` matches local at the end of session 11.

**Standing rule: commit and push only when the user says so.** "Commit" means local; "push" means GitHub. Each approval covers that one action.

PowerShell gotcha: `git commit -F - @'...'@` does not work. Write the message to a scratchpad file and use `git commit -F <file>`, or use the Bash tool with a heredoc.

GitHub CLI: `gh` is installed and signed in as `jackiereindeer`. In a fresh PowerShell run `$env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')` first or `gh` is not found.

### Building a release zip
Copy `JackiesForeverSuite` to a staging folder without `CLAUDE.md` and `NOTES.md`, then `Compress-Archive` the staging folder so the zip's top-level folder is `JackiesForeverSuite`. PowerShell 7 writes forward-slash zip paths (checked in session 5). A GitHub release (`gh release create`) publishes, so it needs the user's go-ahead.

---

## 3. Session 11: review and cleanup

The user asked for a full pass over the addon (bugs, leaks, inefficiency, cleanup). Every Lua file was read. All changes are syntax-checked and deployed, **[untested]** in game.

| File | Change | Why |
|---|---|---|
| `Modules/QoL.lua` | New `ManageCVar` helper for `cameraDistanceMaxZoomFactor`, `ffxGlow`, `ffxDeath`, `ffxNether`, `ffxDrunk`. While an option is on the setting is held at our value; the previous value is saved once in `db.qol.cvarBackup[name]` and our value in `db.qol.cvarSet[name]`. Turning the option (or the QoL module) off restores the backup, only if the setting still holds our value. If the setting was already at our value when first managed (set by an older version of this addon), the backup is the game default (`C_CVar.GetCVarDefault`). Changes wait for combat to end; `PLAYER_REGEN_ENABLED` now re-runs all of `ApplyCVars`. | Real bug: with an option off, the old code forced `ffxGlow` and `ffxDrunk` to 1 every login, overriding the player's own graphics settings, and `ffxDeath`/`ffxNether`/camera zoom were never restored. |
| `Modules/TrackerBar.lua` | Currency and reputation lookups are cached (`currencyCache`, `factionCache`), cleared on `CURRENCY_DISPLAY_UPDATE`, `UPDATE_FACTION`, `CycleFaction` and every `OnEnable`. | The one-second ticker walked the whole currency list (Honor and Rank modes) or reputation list (Rep mode) every second. |
| `Modules/WorldMap.lua` | Pin frame level worked out once per `Refresh` (`pinLevel`) instead of once per pin. | `PinLevel` ran a pcall closure and two manager calls for every pin. |
| `Modules/DotCalculator.lua` | `UNIT_HEALTH`/`UNIT_MAXHEALTH`/`UNIT_AURA` handler returns early when the module is off. | Those events fire constantly; with the module off they still queued redraws that only hid nothing. |
| `Modules/SealTwister.lua` | `UNIT_AURA` only queues a refresh for Paladins (or while `/jfsseal test` is on). | Every other class scanned auras for nothing. |
| `Modules/CastBar.lua` | Removed a shadowed duplicate `local now` in `StartCast`. | Cleanup. |
| `Modules/MacroMaker.lua` | Removed unused `MacroMaker.CastText` wrapper. | Cleanup. |
| `Modules/DarkUI.lua` | Removed a comment that said the chat background is not touched (it is, by `ApplyChatBackground`). | Stale. |
| `Core/UI.lua` | Bar Color uses the shared `HexOf` (duplicate `ColorToHex` removed); the empty page description line (`pageDesc`) removed; stale comments fixed; redundant `clearBtn:SetEnabled(true)` removed; new Fishing page (5i). | Cleanup. Page descriptions were removed on purpose in session 4, so the empty line had no use. |
| `Modules/FutureHooks.lua` | Deleted, with its `.toc` line and the `future` defaults table. `Init.lua` removes the old `future` key from saved variables on load. | Empty placeholder for a swing timer and seal twisting, both built long ago. |
| `JackiesForeverSuite.toc` | `## Version: 0.2.0` (was 1.0.0, which never matched the v0.1.0 release); `## Notes` lists the current modules. | The version shows on CurseForge and in the addon list. |
| `JackiesForeverSuite/CLAUDE.md` | Rewritten to match the project (module list, layout, rules). | It listed six modules and said to return only changed functions. |

Checked and left alone on purpose:
- **Auto-sell skips the reagent bag** (listed as a bug in older handoffs): not a bug, gray junk cannot go in the reagent bag.
- Window Mover's Shift+right-click reset calls Blizzard's `UpdateUIPanelPositions` from addon code, a possible taint source. The user reports it works; left as is.
- Dark UI "Flat Status Bar Textures" does not undo itself when turned off until `/reload` (the Blizzard options panel text says some changes need a reload).
- Honor cap hard-coded at 25000 in the tracker.

Late in session 11, at the user's request: the chat print prefix (`ns:Print` in `Init.lua`) changed from purple `9966ff` to the coral accent `E6805E`. [untested]

---

## 4. Tools

- `tools/check-lua.js`: setup once with `cd tools; npm install luaparse` (Node.js is installed; `node_modules` and package files are git-ignored). Run from the repo root: `node tools/check-lua.js JackiesForeverSuite`. Prints `all files OK` or SYNTAX, GLOBAL (missing `local`) or ORDER (local used before declaration) problems. Allowed globals are the `SLASH_*` names in `ALLOWED_GLOBAL_WRITES`; add new slash command globals there.
- `tools/gen-map-overlays.js`: rebuilds `Core/MapOverlayData.lua` after a client update (section 5f).

---

## 5. Current design and behavior

### Settings window look (`Core/UI.lua`) [code, session 13, untested]
Replaced in session 13; see 5l for the full description. Color table `C` near the top is built with `Hex("RRGGBB")` from the spec's hex values; older key names (`accent`, `border`, `surface`, `hover`) are kept as aliases so page code did not need rewriting. The session 5 dark chocolate/coral look and `Media/Round.tga` (nine-slice) are gone.

### Settings window structure [code]
Window 960x720, sidebar 232, page content from x 280, two columns 306 wide (`COL_W`, `COL2` = 334). Nine pages: 1 Quality of Life, 2 World Map, 3 Tracker Bar, 4 Dark UI, 5 Buff Reminders, 6 Macros, 7 Swing Timer (also Cast Bar and Seal Twisting), 8 DoT Calculator, 9 Fishing. **Do not add help or description text** (the user removed it on purpose). **Do not reword labels or add friendly wording** (the user said "absolutely not").

Helpers: `AddBox`, `Text`, `CreateSection`, `CreateCheckbox`, `CreateButton` (with a `primary` flag), `RestyleButton`, `SetButtonEnabled`, `CreateSegmented`, `CreateSlider`, `CreateInput`, `CreateColorRow`, `HexOf`, `CreateDropdown`, `CreateSpellPicker`, `CreateNavButton`, `SelectTab`. Page coordinates are relative to the page panel, x right, y negative downward.

### Chat background (`DarkUI:ApplyChatBackground`) [code]
While Darkened Bars is on, each chat window not already black and opaque gets `FCF_SetWindowColor(frame, 0, 0, 0)` and `FCF_SetWindowAlpha(frame, 1)`. The original color and alpha are saved once in `db.darkUI.chatBackup[id]` and restored when Darkened Bars is turned off, only if the window is still the black we set.

### 5b. Seal Twister (session 6) [code]
`Modules/SealTwister.lua`. Defaults `ns.defaults.sealTwister`: `enabled = true`, `requireTalent = false` (any Paladin), `glowThreshold = 3`, `redFlash = false`. Settings at the bottom of the Swing Timer page.
- Up to 3 icons (22 px) in our own frame under `SwingTimerMainHandFrame` (screen center fallback). One icon per stack of an aura named in `ECHO_NAMES`. Glow is an engine alpha animation. Refresh is event driven, coalesced 0.1 s.
- Gating: Paladin; with `requireTalent`, also spec index 3 (Retribution) and a learned spell from `ECHO_NAMES`.
- `/jfsseal` lists your buffs (watched marked `*`); `/jfsseal test N` shows N fake Echoes.
- **`ECHO_NAMES = { "Unsealed Wrath", "Twist of Light" }` is an unconfirmed guess** from a Gemini spec. The talent is level 40; the user was level 36 [old]. Check with `/jfsseal` once the talent is learned.

### 5c. Macros page and Cooldown Combo window (session 7) [code]
Files: `Modules/MacroMaker.lua`, page 6 and `BuildComboWindow` in `Core/UI.lua`, `ns.defaults.macroMaker`.
- **Types** (`MacroMaker.TYPES`): mouseover (prefix `@`), cursor `@c `, named target `@t `, player `@p `, startattack `@sa `, petattack `@pa `, targettarget `@tt `, help/harm `@fh `; combo uses `@cd `. Never `@hh`. Names are cut to 16 bytes at a letter edge; `PickMacroName` reuses a macro only if its body matches, otherwise adds a digit.
- **Spells:** `GetSpells()` lists learned non-passive spells; ranks come from the spellbook item's `subName`. A bare name casts the highest rank; a chosen rank is written `Name(Rank N)`.
- **Picker:** one shared popup list with a rank flyout (opens after 0.3 s hover), a click-catcher layer closes it.
- **Page 6:** Type dropdown, Save as (Character/Account), spell picker (two for Help/Harm), Put on cursor, Generate Macro, Highest Rank, Cooldown Combo Macro Creator. Buttons gray out until a macro can be built.
- **Combo window** (`JFSComboFrame`): ability, up to 4 off-GCD spells and 4 bag items (a spare empty row appears automatically, trash can removes), gear checkboxes for slots 10, 6, 13, 14. Body order: `#showtooltip`, off-GCD `/cast`, `/use <slot>`, `/use <item>`, `/cast <ability>`. 255-character limit checked. GCD warning via `GetSpellBaseCooldown` (may never fire if that API is missing [old]).
- Macro creation is refused in combat.

### 5d. Quest Items Sparkle (session 8) [code]
`QoL:ApplyLootSparkle` manages the CVar `outlineModeShowLootEffectWhenDisabled` (exists in this client [user]): set to 1 while checked, previous value saved in `db.qol.sparkleBackup`, restored on untick only if still 1. Waits for combat to end. `graphicsOutlineMode` is deliberately not changed.

### 5e. DoT Calculator (session 8) [code]
`Modules/DotCalculator.lua`, page 8, `/jfsdot` readout. Defaults: `enabled`, `showSkull`, `opacity = 0.6`, purple `color`, learned `ticks` and `intervals` tables.
- Tick damage and tick interval are learned per spellID from `COMBAT_LOG_EVENT_UNFILTERED` (`SPELL_PERIODIC_DAMAGE` from the player, non-crit). The combat log frame only listens while the module is on. Estimate = sum of `tick * round(remaining / interval)` over `HARMFUL|PLAYER` auras. Unlearned DoTs are not counted (errs low).
- Drawing: our own child frame on the target health bar (`TargetFrame...HealthBarsContainer.HealthBar`, fallback `TargetFrameHealthBar`) and on enemy nameplate bars (`ResolvePlateBar` tries several keys, then scans for a StatusBar). Skull when the estimate covers remaining health. All values through `ns:SafeValue`; each redraw in pcall; coalesced 0.1 s; no `OnUpdate`.

### 5f. World Map (sessions 9 and later) [code, user confirmed pins and reveal look right]
File: `Modules/WorldMap.lua`, plus `Core/MapOverlayData.lua` and `tools/gen-map-overlays.js` for the reveal. Settings on page 2 (`revealMap`, `tintUnexplored`, `showFlightMasters`, `showTransport`, `showDungeons`).
- **Flight pins:** `C_TaxiMap.GetTaxiNodesForMap`. Known = full color, unknown (`isUndiscovered`) = dim gray, other faction = red tint. Only nodes with x and y inside 0 to 1 are drawn (zone maps return the whole continent). Tooltip: "Known/Unknown Flight Path | Faction" or "Other Faction".
- **Layering:** Blizzard pins sit around frame level 2000, so our pins go one level above `PIN_FRAME_LEVEL_SUPER_TRACKED_QUEST` (fallback 4000), worked out once per refresh.
- **Sizes:** flight 22, instances 34, transport 14.
- **Instances:** API entrances (`GetDungeonEntrancesForMap`, with `description` as a third tooltip line) plus the static `DUNGEON_PINS` table for levels and raids. Forever raids: Barrow Deeps 10p, Hyjal Summit 20p, Onyxia's Lair 40p. Mount Hyjal pins are matched by map name once (`ResolveNamedMaps` scans map IDs 1 to 3000) because its map ID is unconfirmed.
- **Reveal:** `C_MapExplorationInfo.GetExploredMapTextures` only lists explored overlays, so the full list per zone comes from the generated `ns.mapOverlays[uiMapArtID]` (file IDs only, build 1.60.1.70338, 84 map arts, 1,080 overlays, from wago.tools CSVs). Unexplored overlays are drawn on one frame of ours at Blizzard's `PIN_FRAME_LEVEL_MAP_EXPLORATION` level (fallback 1900), tinted `REVEAL_TINT` when Tint Unexplored is on. After a client update: download the CSVs (WorldMapOverlay, WorldMapOverlayTile, UiMapArtStyleLayer, UiMapArt) for the new build and run `node tools/gen-map-overlays.js <folder> <build>`. Continent maps have no overlay data. `ApplyExplorationTint` also darkens the base tiles when tint is on.
- **Events:** `TAXIMAP_OPENED`, `TAXI_NODE_STATUS_CHANGED`, `MAP_EXPLORATION_UPDATED` (through pcall), folded by `QueueRefresh` (0.1 s), plus map `OnShow` and `OnMapChanged` hooks. Pins cleared on map hide.
- **Open:** several static dungeon coordinates disagree with the installed `ForeverDungeonJournal` addon's `Data/DungeonEntrances.lua` (for example Dalaran 0.20,0.84 here vs 0.085,0.593; Drowned City 0.35,0.30 vs 0.214,0.279; Alcaz 0.77,0.17 vs 0.753,0.141; Shaper's Terrace 0.62,0.32 vs 0.481,0.061). Blackmaw Hold was corrected. The rest are not fixed; ask the user.

### 5g. Spells I Can Learn tab (session 9) [code, user saw it working]
Files: `Modules/TrainingTab.lua`, `Core/TrainingData.lua` (generated trainer data copied from the WhatsTraining addon by Sveng, MIT, credited in `THIRD_PARTY.txt`; **keep that file shipping**). Always on, no setting.
- Our `JFSTrainingPanel` covers `PlayerSpellsFrame.SpellBookFrame`; our `JFSTrainingTab` button hangs under the bottom right of `PlayerSpellsFrame`. Waits for `Blizzard_PlayerSpells`. We only read and `HookScript` Blizzard frames.
- Buckets: Available Now, Coming Soon (+2 levels), Later; the Available Now header shows the total cost. Learned check via `C_SpellBook.IsSpellInSpellBook` or `IsSpellKnown`, plus higher-rank and override-group logic. 10% discount at Honored with a class trainer faction. Refresh on show, level-up, `SPELLS_CHANGED`, `UPDATE_FACTION`, `SPELL_DATA_LOAD_RESULT`, folded 0.1 s.

### 5h. BetterFishing and the `/jfs fishing` window (session 10) [code, user reports it works]
Files: `Modules/BetterFishing.lua`, `ns.defaults.betterFishing` (`key = ""`, `softInteract = true`), `BuildFishingWindow` and `ns:ToggleFishingMenu` in `Core/UI.lua`. Whether fishing is on is never saved.
- **Window** (`JFSFishingFrame`, 280x160): movable, Esc closes, refuses to open in combat. Key box (click, then press a key; Alt/Ctrl/Shift prefixes; Escape cancels the capture only), Start/Stop, Clear.
- **One key:** while idle the key is an override click on the secure `JFSFishingCastButton` (casts Fishing); while the player's Fishing channel runs it is `INTERACTTARGET` (picks the bobber). Channel read from `UNIT_SPELLCAST_CHANNEL_START/STOP` plus `UnitChannelInfo`. Each action is a real key press.
- **Release:** bindings belong to `JFSFishingOwner`, a `SecureHandlerStateTemplate` frame whose `[combat]` state driver clears them the moment combat starts. Entering combat also stops fishing and prints "Fishing stopped: combat."
- **CVar:** `SoftTargetInteract` set to 3 while fishing, previous value in `db.betterFishing.cvarBackup`, restored on Stop and on load if left over.
- Fishing spell name from IDs 131474 then 7620, fallback "Fishing".

### 5i. Fishing settings page (session 11) [code, untested]
Page 9 "Fishing" in the settings window has one centered primary button, "Open Fishing Window", which calls `ns:ToggleFishingMenu()` (the same as `/jfs fishing`). Requested by the user. No other controls on the page.

### 5j. More dark panels (session 11, parallel chat) [code, untested]
In `DarkUI.lua`: `DarkenFrame` now tints both a `NineSlice` child and a `Border` child (the escape menu uses `GameMenuFrame.Border`). New `PANELS` table darkens `SocialUIFrame` (friends list), `CatalogShopFrame` (shop), `GameMenuFrame` (escape menu) and `SettingsPanel` (options), plus their listed background textures (frame names from the user's `/fstack`). `ApplyPanels` runs in `ApplyAll` and hooks each panel's `OnShow` once to re-apply. When Darkened Bars is off the same code sets white, restoring Blizzard's look.

### 5k. Quick Keybind button (session 12) [code, user confirmed it works]
Sidebar button "Quick Keybind" in `Core/UI.lua`, above Reload UI. Does what Blizzard's options button does (`Blizzard_SettingsDefinitions_Frame/Mainline/KeybindingsOverrides.lua`): hides our window, then `QuickKeybindFrame:Show()`. Refuses in combat; loads `Blizzard_QuickKeybind` if the frame is missing. No taint errors reported. Blizzard reopens its own options panel when quick keybind mode ends.

### Tracker bar short numbers (session 13) [code, untested]
`ShortNumber` in `TrackerBar.lua`: numbers over 999 show one decimal with k or m (3150 -> 3.2k, 1250000 -> 1.3m), rounded by hand because printf rounds 3.15 down. Used for every value, remaining amount and per-hour rate in all four modes; level and PvP rank numbers are unchanged.

### /jfs in combat opens after combat (session 13) [code, untested]
User request: `ns:ToggleSettings` no longer refuses in combat. It prints "Jackie's Forever Suite will open when combat ends." and sets `openAfterCombat`; a `PLAYER_REGEN_ENABLED` handler in `Core/UI.lua` then opens the window. Closing is still always allowed. `/jfs fishing` and Quick Keybind still refuse in combat (not asked).

### Tracker session survives /reload (session 13) [code, untested]
The user asked that XP/Hour persist through /reload but not logout. `ns.session` (Core/Init.lua: `JackiesForeverSuiteDB._session`, rebuilt only when `PLAYER_ENTERING_WORLD` says initial login and not reload) already kept `sessionStart` (a `GetTime()` value, which keeps counting through a reload). The XP, rep, honor and rank point totals were plain locals reset to 0 by a reload; they now live in `ns.session.tracker` (`Totals()` in `TrackerBar.lua`). "Reset Session Timer" still zeroes both.

### Flight paths: other faction hidden (session 13) [code, untested]
The user asked that other-faction flight masters not appear at all (they were drawn with a red tint). `WorldMap.lua` now skips them; a node whose faction can't be read is also skipped. This replaces "other faction = red tint" in 5f.

### Buff reminders while dead or rebuffed in combat (session 13) [code, untested]
`BuffReminders:UpdateState` shows nothing while `UnitIsDeadOrGhost("player")`. It re-runs on `PLAYER_DEAD`, `PLAYER_ALIVE` and `PLAYER_UNGHOST`. The icons are secure buttons, so in combat they can't be shown or hidden; instead `UpdateState` still checks the missing list on every (debounced) `UNIT_AURA` in combat and `ApplyAlpha` sets alpha 0 on any icon whose buff is no longer missing (put back on mid-fight, or the player died), alpha 1 if it falls off again. They are hidden for real after combat. A buff that first goes missing during combat still can't get a new icon until combat ends.
**First version failed in game [user]:** the pulse was an Alpha animation on the secure button itself, which rewrites the button's alpha every frame, so `SetAlpha(0)` never stuck. Now the icon and outline sit on a plain child frame (`btn.visual`) and the pulse animates that; the button's own alpha is free for hiding. Also, `IsActive` now also asks `C_UnitAuras.GetAuraDataBySpellName("player", name, "HELPFUL")` and only checks whether an aura comes back, in case aura names are unreadable (secret) in combat. Second version [untested]. An invisible icon can still be clicked in combat (harmless: it recasts the buff).

### 5l. Candy-cane restyle (session 13) [code, untested]
Spec from the user's restyle zip (master prompt + `Reference_Mockup.html`, the approved Quality of Life page). Spec rules that stay in force:
- **Jackie's logo (`Media/Logo.tga`, 512x512, art by @slushiekins) is used exactly as provided, only sized (96x96).** Never redraw, edit, recolor, upscale or extend it; no other mascots, ears, paw prints or AI art. Cuteness comes from colors, shapes, stripes and dots only. The LICENSE files now say the logo is not MIT (all rights reserved).
- Visual only: no change to what settings do or to saved variables.
- Every button is a candy button; all pages use the same building blocks; no per-page styles.

What was built, all in `Core/UI.lua`:
- **Shapes:** `RoundRect(frame, opts)` builds a rounded rectangle from four quarter circles of `Media/Circle.tga` plus three white strips, tinted with `SetVertexColor` (any radius, any size; `square = { tr = true }` keeps corners square). `Pill` sets radius = half the height (the frame's height must be set before calling it). Returned shape objects have `SetColor`, `Show`, `Hide`; `Fill` accepts shapes or plain textures. `AddBox(frame, fill, border, radius, thickness)` = outline shape + inset fill shape.
- **Stripes:** `Media/StripeTile.tga` with `SetTexture(file, "REPEAT", "REPEAT")` and texture coordinates from `FitStripes` so stripes keep their size (`STRIPE_TILE_SMALL = 28`, `STRIPE_TILE_BIG = 40`). `StripedPill` makes round caps with mask textures (`AddMask`, `CreateMaskTexture`); without mask support the caps stay square.
- **Window:** 26 px corners, 3 px `#2E1A17` border, two faint shadow layers, cream page, peach polka dots (`AddDots`, 18% page, 35% sidebar), coral top trim with `ScallopH` scallops (its right end follows the rounded corner by drawing the top 14 rows of a quarter circle), `ScallopV` seam between sidebar and page, round red close button (cream ring, dark red outer ring, the multiplication sign glyph).
- **Sidebar:** logo, "JACKIE'S" and "Forever Suite", nine pill nav rows (37 px) with a game icon (rounded by a mask, dark outline), selected row = cream pill, bold dark red text, small stripe dot. Quick Keybind and Reload UI candy buttons, "/jfs" footer.
- **Page title:** stripe ribbon (16 px, dark red outline) with a cream pill (3 px dark red border) holding the page name in Fredoka Bold 28; the pill width follows the text in `SelectTab`.
- **Controls:** checkbox 22 px rounded, checked = red stripes clipped by a `RoundRect.tga` mask, dark red border, top shine, tiny shadow; candy buttons (dark red bottom edge, darker lower body, lighter top capsule, 1 px white shine, shadow; hover brightens; disabled = tan); segmented toggles = pill track with a glossy red pill on the selected option, option widths follow the text (the old `segW` argument is ignored); slider = 12 px track, striped fill with dark red outline, 24 px cream knob with dark red ring drawn on its own frame over an invisible thumb; inputs, dropdowns, spell pickers and lists = cream rounded boxes with a thin `#B98A73` border that turns red on hover/focus.
- **Fonts:** Fredoka SemiBold/Bold and Nunito SemiBold/Bold in `Fonts/` with `OFL-Fredoka.txt` and `OFL-Nunito.txt` (must ship). Fredoka static files from `github.com/googlefonts/Fredoka-One` (gh-pages, `fonts/ttf`); Nunito static files from `google/fonts` commit `57661967` (Nov 2020, the last with single-weight files; current Google files are variable fonts, which WoW can't pick a weight from). If a font fails to load, `MakeFont` falls back to Poppins and a chat line says so at login (detected by `SetFont` returning false or `GetFont` not reporting the new path). Poppins stays in `Media/` only as that fallback.
- **Spells I Can Learn panel** (`Modules/TrainingTab.lua`, user asked, no logo): cream page with faint dots, chocolate top bar with the title in Fredoka (cream) and the discount in peach, coral scallop trim under it, uppercase section headers with a stripe dot, rounded cream row cards (border turns red on hover) with rounded icons, darker coin colors so money reads on cream. Our "Spells I Can Learn" tab under the bottom right of the spellbook toggles the panel; while open it is a cream pill with dark red text. A "Spellbook" tab was tried and removed at the user's request. The spellbook's own spec icons are `PlayerSpellsFrame.SpellBookFrame.CategoryTabSystem` (tabs with `.Icon`, `.IconMask`, `.SquareBackground`, frame level 101-102, from the user's /fstack). Our panel (level book+100) used to cover them; now `FitPanel` starts the panel just below them (measured on every show and book size change, 0 if they are hidden or not along the top) and `HookCategoryTabs` hooks each tab's OnClick and OnMouseUp to close our panel, so clicking a spec icon shows that page of the book. Nothing of theirs is changed. [untested] The old global name `JFSTrainingTab` is gone. Polka dots are made once for a 1600x1100 area and hidden outside the panel's current size, because the book can be half width (user saw dots past the half-width book) [user saw the first version; the fix is untested]. The module gets everything from `ns.Style` (exported at the end of the helpers in `Core/UI.lua`), so the two always match.
- **Small windows** (`StyleSmallWindow`): Cooldown Combo (now 460 wide) and Fishing (300x188) use the cream box with dark outline, Fredoka title and the round close button.
- **Known gaps against the spec:** no letter spacing (WoW font strings have no letter-spacing setting); candy button gradient is two flat tones (top capsule + lower body), not a true gradient; "JACKIE'S" and section labels are not letter-spaced; no drop shadow on the logo (a tinted copy would count as recoloring the art).
- **Risks to check in game:** hairline seams between shape pieces at some UI scales; whether this client supports `CreateMaskTexture` (if not: square stripe caps, square icons); the nine sidebar icon paths (a green question mark means the path is wrong for this client); whether the multiplication sign shows in Fredoka; long checkbox labels running into the right column (QoL "Fast Quest Accept / Complete / Skip Gossip" sits next to "Hold to pause").

### Other design facts still in force [code]
Tunables in `DarkUI.lua`: `ACTION_BAR_STRENGTH 0.7`, `BORDER_THICKNESS 2`, `BAR_GAP_EXTRA 4`, `BAR_GAP_FRAMES` = MultiBarBottomLeft, MultiBarBottomRight, StanceBar, `MICRO_SIZE_BOOST 1.2`, `BUFF_BORDER_THICKNESS 2`, `STANCE_BORDER_GROW 0`, `CHAT_MENU_ICON_CROP 0.22`, `MAIL_MIN_BRIGHTNESS 0.45`, `MAIL_OUTLINE_SIZE 1.5`, `CLASS_NAME_SHADE 0.85`, `CLASS_NAME_HEIGHT 14`, `PLAYER_OUTLINE_THICKNESS 2.5`, `TRACKER_OUTLINE_THICKNESS 2`, `DIVIDER_THICKNESS 2`, `DIVIDER_PLATE_HEIGHT 14`. `BuffReminders.lua`: `ICON_GAP 8`, `OUTLINE_THICKNESS 2`, `OUTLINE_STRENGTH 0.85`. `TrackerBar.lua`: `BOTTOM_TEXT_DROP 7`.

---

## 6. Sharing and release status

### Done
- **License:** MIT (`LICENSE` at the repo root and in `JackiesForeverSuite/LICENSE` so it ships). Copyright line "JackieReindeer" (a guess; the user can change it). Poppins stays under its own OFL. Trainer data credit in `THIRD_PARTY.txt`.
- **Copied-code scan (session 5):** only generic WoW boilerplate matched other installed addons. Exact-match only.
- **GitHub releases:** v0.1.0 (session 5, old UI), v0.1.1 (earlier on 2026-12-12, new settings look, made by another chat) and **v0.2.0 (session 11, everything in this handoff)**: https://github.com/jackiereindeer/JackiesForeverSuite/releases/tag/v0.2.0 with `JackiesForeverSuite-v0.2.0.zip` attached. The zip is built from the repo as of the coral prefix commit. If code changes after that, the release zip is stale: rebuild it and run `gh release upload v0.2.0 <zip> --clobber`.
- **Session 11:** code pushed to GitHub; zip `C:\Users\braej\Documents\JackiesForeverSuite-v0.2.0.zip` built locally for the CurseForge update (not published anywhere by Claude).
- **Logo:** `Branding/jfs-logo-400.png`, 400x400, old rose accent.

### CurseForge (the user does it by hand)
- Uploads go to moderator review (minutes to three workdays). No AI rule. No external download links in the description. The name must not contain the game name; "Forever" might be flagged (rename if rejected).
- User choices [user]: license MIT, "Allow distribution to 3rd party".
- Session 5 upload failed with "Error uploading file", cause unknown. Session 11 gave the user steps to upload the v0.2.0 zip as a new file (game version for interface 16001, release type, changelog). Whether it worked is not reported.
- Upload API exists but needs the user's token; the user decided not to use it. Do not handle their token.

---

## 7. Key decisions (do not re-debate)

- **Names over spell IDs** for buffs; English catalog. An unlearned spell (`C_Spell.GetSpellInfo(name) == nil`) is never reminded. `classBuffs` default is `{}`.
- **Bar/art removal uses `SetAlpha(0)`, not `Hide()`** (combat-safe).
- **Rounded outlines are a scaled copy of the button's own atlas** (`GetButtonBorder`); icon outlines are a bigger tinted copy of the icon texture.
- Micro menu scaling on `MicroMenuContainer`, alignment inside it. "Darkened Bars" = `db.darkUI.enabled`; off means `GetDarkColor()` returns white. Default bar color `#2E2E38`; the user usually sets black (Blackout button).
- **Never guess frame names.** The user runs `/fstack` and sends a screenshot, or a short `/run print(...)` readout (over 255 characters is silently cut off).
- **Verify API behavior from Blizzard's real source** (Gethe mirror, branch `live`: tree `https://api.github.com/repos/Gethe/wow-ui-source/git/trees/live?recursive=1`, files at `raw.githubusercontent.com/Gethe/wow-ui-source/live/<path>`). It tracks retail; also confirm old globals with a `/run` readout.
- **Color picker rule:** helper UI shown with `ColorPickerFrame` must be its child (it cancels on outside clicks). Calling `SetupColorPickerAndShow` while open re-cancels.
- **`SetStatusBarTexture` resets a StatusBar's color to white**: set the color after the texture.
- **Edit Mode taint rule:** on Edit Mode frames (action bars, `StanceBar`, `MicroMenuContainer`, `MainStatusTrackingBarContainer`, swing timer bars) call `SetPointBase`, `SetScaleBase`, `SetShownBase` when they exist, never the overriding versions. Plain texture and color calls are safe.
- BugGrabber errors: `C:\Program Files (x86)\World of Warcraft\_forever_\WTF\Account\54628131#1\SavedVariables\!BugGrabber.lua` (written on `/reload` or logout).
- **Swing timer is a reskin of Blizzard's bars**, not a custom bar. `PLAYER_SWING` is readable if a custom bar is ever wanted.
- **Cast bar replaces Blizzard's by event removal only** (no Show/Hide/SetPoint on Blizzard's frame). `STANDARD_TEXT_FONT` for in-game bars, Poppins only in our windows.
- **Window Mover is always on**, no settings page. Its "keep panels open" feature was deleted (taint).
- **Buff groups mean pick-one.** Buffs from other players count.
- **Login message on every fresh login**, not after `/reload`.
- **Palette (changed in session 13 by the user's own spec):** chocolate sidebar `#4A2A25`, cream pages `#FBF1E4`, candy red `#D9262E`, coral trim, peach polka dots, "full" cuteness level from shapes and colors. Replaces the session 5 dark chocolate/coral look.
- **`/reindeer` is a hidden easter egg.**
- **Standing "no" list from the user:** no emojis, no art or AI art, no furry theming, no friendlier label wording, no help or description text. **Exception (session 13, user approved):** Jackie's commissioned logo `Media/Logo.tga`, used unmodified.
- **Game settings we change are backed up and restored** (chat background, sparkle CVar, QoL CVars since session 11, fishing CVar), never forced back.
- Changes favor safety (pcall, caching, debouncing, event-driven updates) over restructuring; no `OnUpdate` where an event will do.

---

## 8. Technical context

### Stack [code]
Lua 5.1 (WoW flavor), no libraries. Files are a mix of CRLF and LF; git warns about conversion, harmless. Python is not installed; use PowerShell, Bash or Node.

### File structure (`JackiesForeverSuite/`) [code]
```
JackiesForeverSuite.toc     Interface 16001, Version 0.3.0, SavedVariables: JackiesForeverSuiteDB
THIRD_PARTY.txt             MIT notice for the copied trainer data (must ship)
LICENSE                     MIT
CLAUDE.md, NOTES.md         not shipped (excluded from deploy and zip); NOTES.md is an unused checklist
Core/Init.lua               ns, event bus (pcall protected), module registry (ordered), DB helpers
Core/Config.lua             ns.defaults
Core/BuffCatalog.lua        per-class buff list
Core/TrainingData.lua       generated trainer table and trainer factions
Core/MapOverlayData.lua     generated map overlay file IDs (section 5f)
Core/UI.lua                 settings window, fishing window, /jfs, /reindeer, login message, Blizzard options panel button
Media/                      Logo.tga (not MIT), Circle.tga, RoundRect.tga, StripeTile.tga, ScallopH.tga, ScallopV.tga, RoundBar.tga (cast/swing bars), Poppins fallback fonts + OFL.txt
Fonts/                      Fredoka-SemiBold/Bold, Nunito-SemiBold/Bold, OFL-Fredoka.txt, OFL-Nunito.txt
Modules/                    QoL, WorldMap, TrackerBar, DarkUI, WindowMover, BuffReminders, MacroMaker, SwingTimer, SealTwister, DotCalculator, BetterFishing, TrainingTab, CastBar
```
Repo root also holds `HANDOFF.md`, `CLAUDE.md`, `LICENSE`, `Branding/`, `tools/`, `.gitignore`. Load order is the `.toc` order (Init, Config, data files, UI, then modules).

### Architecture [code]
`local addonName, ns = ...` in every file. `ns:RegisterEvent(event, fn)` (one shared frame, each handler in pcall); `ns:RegisterModule(key, table)` (`OnInit` once on our `ADDON_LOADED` after defaults merge; `OnEnable` on every `PLAYER_ENTERING_WORLD`, so it must be safe to repeat); `ns:GetDB()`; `ns:IsCombatLocked()`; `ns:SafeValue(v)` (nil for secret values); `ns:Print(msg)`. `MergeDefaults` fills missing settings without removing unknown keys.

### Saved variables
`...\_forever_\WTF\Account\54628131#1\SavedVariables\JackiesForeverSuite.lua` (rewritten only on `/reload` or logout). The user's values differ from the defaults (for example tracker width 900, height 40, cast bar style "rounded", dark UI color black) [old]. **Their "double" or "25%" is relative to what they see; check saved variables before changing a default.**

### Verified frame names [old, from the user's /fstack screenshots]
- `MainActionBar` (`.BorderArt`, `.EndCaps`), `ActionButton1-12`, `MicroMenuContainer` > `MicroMenu`, `BagsBar`, `MinimapCluster`, `PlayerSpellsFrame` (`.SpellBookFrame`, load-on-demand `Blizzard_PlayerSpells`), `CommunitiesFrame`, `LFGListingFrame`, `CollectionsJournal`, `LegacySystemFrame`, `WorldMapFrame.BorderFrame.NineSlice`, `ObjectiveTrackerFrame`, `BuffFrame.AuraContainer`.
- Chat: `ChatFrame1Background`, `ChatFrame1EditBox`, `ChatFrame1Tab` (`.ActiveMiddle`/`.Middle`), `ChatFrameChannelButton`, `ChatFrameMenuButton`, `QuickJoinToastButton`.
- Minimap: `MinimapCluster.ZoneTextButton`, `MiniMapMailIcon`, day/night dial found by atlas `UI-HUD-Minimap-DayCycle`, `LibDBIcon10_*`.
- Player frame: `PlayerFrame.PlayerFrameContainer.FrameTexture` (198x71), `PlayerFrame.PlayerFrameContent.PlayerFrameContentMain.ManaBarArea`, `PlayerFrame_GetHealthBarContainer()` (124x15), mana bar 124x9.
- Color picker: `ColorPickerFrame.Content.ColorPicker`, `.Content.HexBox`, `.Footer.OkayButton/CancelButton`.
- `StanceButton1`, swing timer `SwingTimerMainHandFrame/OffHandFrame/RangedFrame` (`.Background`, `.Border`, `.StatusBar` with `.Pip`, `.barTexture`).
- Session 11 (parallel chat): `SocialUIFrame`, `CatalogShopFrame`, `GameMenuFrame.Border`, `SettingsPanel.Bg`.

---

## 9. Preferences and working style

Global rules from the user's `CLAUDE.md` (loaded each session): no emojis; no praise openers; avoid "I think/I feel/I believe", "I'm excited/happy to", the "That's not X, it's Y" frame and "honestly"; no comments on the user's emotional state; no padding; take a clear position and give the strongest counter-argument; honesty first (say "I don't know", own mistakes briefly and wait for confirmation before fixing); a bad idea gets one explanation and an alternative, then done without commentary once confirmed; answer first; complex steps one at a time; tables only for 4+ items; bold only the single key takeaway; the user is new to coding, so explain terms with analogies; offer 2-3 next directions after a finished task; mention a spotted bug briefly and wait; address them as "you"; contractions and short sentences. Pronouns: they/them unless stated.

Observed:
- Visual requests are loose ("thicker", "too bright", "child like"). State the interpretation in one line, change one thing, expose one constant. After two wrong guesses, ask for a screenshot or readout.
- When a fix misses ("you're not listening"), stop theorizing and read the real source or get a readout.
- "Is this possible?" means answer and list risks before code. "Do whatever you think" means pick one and build it.
- Plain step-by-step explanations, one install command per step. Ask before downloading anything.
- Interruptions are common, including "pause, another agent needs to change something". Then stop editing, tell the user which uncommitted files the other agent must not revert or commit, and on resume run `git status` and read the other agent's diff before continuing. Advise the user to have the other agent deploy only, not commit or edit `HANDOFF.md`, and to report what it changed.
- No push, release or commit without the user saying so; each approval covers one action.
- Dev loop: edit, deploy, short summary with "what to check", wait for a report.
- Keep the user in the loop with a few short sentences between tool calls; name surprises and guesses as they come up.
- The user also plans features with a Gemini agent; specs may arrive Gemini-written. Treat them as the user's request but verify every API, frame and event name.
- When the user says "set questions aside", collect them and present them all at the end.
- Player: Paladin around level 36 [old].

---

## 10. Next steps

0. **Session 13 restyle, in this order (the user's plan):** (a) full game restart (new fonts and textures), open `/jfs`, check the Quality of Life page and the overall look against `Reference_Mockup.html`, then the other pages, the Cooldown Combo and Fishing windows, and BugSack; (b) fix what the user reports; (c) push to GitHub (the local commit is already made); (d) build `JackiesForeverSuite-v0.3.0.zip` (section 2) for CurseForge and, if the user says so, a GitHub release v0.3.0. Do not push or release before the user has seen it in game.
1. **Check the session 11 changes in game** (full restart, because a `.toc` line was removed): the QoL camera zoom and screen effect options still apply, and unticking one puts the old setting back; the tracker bar still updates Rep, Honor and Rank values; map pins still sit above quest icons; the new Fishing page button opens the fishing window; the friends list, shop, escape menu and options window are dark with Darkened Bars on and normal with it off. Then read `!BugGrabber.lua` for errors naming JackiesForeverSuite.
2. **CurseForge:** confirm the v0.2.0 upload went through. If it fails again, ask for the exact error or the Network tab response.
3. Done in session 11: GitHub release v0.2.0 (section 6). Friends download the zip from that page.
4. **Seal Twister:** at level 40 with the talent, run `/jfsseal` with an Echo up and fix `ECHO_NAMES`.
5. **World Map:** fix the dungeon coordinates that disagree with ForeverDungeonJournal if the user wants; confirm the Mount Hyjal map ID with `/run print(C_Map.GetBestMapForUnit("player"))` in Hyjal.
6. Open questions from session 11 the user has not answered yet: delete `NOTES.md`; keep or remove the Window Mover Shift+right-click reset; switch dungeon coordinates to ForeverDungeonJournal's; whether "JackieReindeer" is the right license name; version 0.2.0 (picked by Claude). Answered: chat prefix is now coral.
7. Optional ideas the user has not asked for: rounded nav buttons and segmented controls; recolor the logo to coral; class color strip on target/focus frames; a total for Coming Soon and Later in the trainer tab.
