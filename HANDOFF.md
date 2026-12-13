# JackiesForeverSuite - Handoff Document

Updated 2026-12-12, end of session 10 (sessions 2 to 10 all happened on 2026-12-12). Read this fully before touching anything. Session 10 added the BetterFishing module and the `/jfs fishing` window (section 5h). Session 9 added the World Map flight path pins (section 5f) and the Spells I Can Learn spellbook tab (section 5g). Everything is committed locally and nothing is pushed. `JackiesForeverSuite_bundle.txt` in the repo root is an untracked upload file for Gemini, never commit it. **Uncommitted work from another chat session may still be in the tree**: edits to `Modules/WorldMap.lua` and `tools/check-lua.js` (it adds `SLASH_JFSMAP1`) are not described here and were deliberately left out of the session 10 commit. Run `git status` first and ask the user before committing anything you did not write.

## 0. How to trust this document

Earlier handoffs were rewritten by several different AI sessions in a row, and some details drifted (example found in session 5: one section said the buff reminder icon gap is 6 px, the code says 8). To stop that, every claim here carries one of these tags:

- **[code]** I read it in the source this session (session 5). Trust it, but the code is the final word.
- **[user]** The user said it or a screenshot showed it. The note says which.
- **[old]** Carried over from earlier handoffs. Not re-checked in session 5. Treat as a lead, verify before relying on it.
- **[untested]** Written and deployed, never seen working in the game.

Nothing can be run here: there is no WoW and no Lua interpreter. What does exist (session 5): a **syntax and typo checker**, `tools/check-lua.js` (section 4). It parses every Lua file, reports accidental globals and locals used before they are declared. All files passed after the last edit (session 10). That proves the files parse. It does not prove they work.

---

## 1. Project summary [old, confirmed by the repo layout]

A modular World of Warcraft addon, **JackiesForeverSuite**, for the **"WoW: Forever"** client (`## Interface: 16001`). Lua only. The owner (Jackie, new to coding) started with a baseline addon from another AI that needed a lot of debugging.

- Session 1: Dark UI polish, rebuilt Buffs tab, tracker bar restyle.
- Session 2: settings window redesign (Poppins font), more Dark UI coverage.
- Session 3: combat taint fix (main action bar vanished in combat), stance outline, Mouseover Macros and Swing Timer modules, one icon per missing buff, pick-one buff groups, `/jfs`.
- Session 4: cast bar module (four styles, latency slit, crafting queue), swing timer styles and color, settings cleanup, Window Mover taint source removed, player frame outline/dividers/dragon, tracker bar dark style, rounded icon outlines.
- Session 5: see section 3.
- Session 6: the Seal Twister Echo icon row, written from a spec the user planned with a Gemini agent. See section 5b.
- Session 7: Macros page rebuilt (8 macro types, rank flyout, Highest Rank button) and a Cooldown Combo pop-out window, from two Gemini-written specs. See section 5c.
- Session 8: Quest Items Sparkle option on the QoL page (section 5d) and the DoT Calculator module (section 5e), both from Gemini-written specs.
- Session 9: World Map known/unknown flight paths (section 5f) and the Spells I Can Learn spellbook tab (section 5g). The tab was written, tested by the user in game, then restyled twice from their screenshots.
- Session 10 (this one): BetterFishing, one key that casts Fishing and then interacts with the bobber, with a small `/jfs fishing` window (section 5h). Written from a user-supplied spec; nothing about it has run in game yet.

Modules, one file each in `Modules/` [code]: QoL, WorldMap, TrackerBar, DarkUI, WindowMover, BuffReminders, MacroMaker, SwingTimer, SealTwister, DotCalculator, BetterFishing, TrainingTab, CastBar, FutureHooks (placeholder). The settings window opens with `/jfs` (advertised) or `/reindeer` (still works, deliberately no longer mentioned anywhere, see section 5). It refuses to open in combat but can always be closed.

The client is a modern retail-style engine (`NineSlice`, `MainActionBar`, `C_Spell`, `C_UnitAuras`) with Classic-era content [old]. `PlayerFrame` etc. use modern frame names with older spells.

---

## 2. Locations, git, deploy

| What | Path |
|---|---|
| Working repo (edit here) [code] | `C:\Users\braej\Documents\JackiesForeverSuiteRepo` (branch `main`, remote `origin` = `https://github.com/jackiereindeer/JackiesForeverSuite.git`) |
| Addon source in the repo | `...\JackiesForeverSuiteRepo\JackiesForeverSuite\` |
| In-game copy (what WoW loads) [old] | `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\JackiesForeverSuite\` |
| Old duplicate, stale, ignore [old] | `C:\Users\braej\Documents\JackiesForeverSuite` |
| Release zip made in session 5 (old UI, see section 6) | `C:\Users\braej\Documents\JackiesForeverSuite-v0.1.0.zip` |
| Logo | `Branding\jfs-logo-400.png` in the repo |

Other addons live next to ours in the AddOns folder (EasyExperienceBar, BugSack, PallyPower, Leatrix_Plus and many more). They are readable references.

### Deploy step (do after EVERY edit; WoW reads the Program Files copy)
```powershell
$src='C:\Users\braej\Documents\JackiesForeverSuiteRepo\JackiesForeverSuite'; $dst='C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\JackiesForeverSuite'; robocopy $src $dst /E /XF CLAUDE.md NOTES.md /NJH /NJS /NP
```
Robocopy exit code 1 means "files copied", not an error. The user then runs `/reload`. **New files (fonts, textures such as `Media/Round.tga`, new `.lua` files in the `.toc`) are only noticed after a full game restart.** If the settings window has square corners or missing text, check that first.

### Git state [code]
Run `git log --oneline -8` for the real list; this handoff does not repeat hashes. Each session ends with a local commit when the user asks. Nothing has been pushed since the session 5 push, so `origin/main` is behind. Check `git status` at the start of every session, because a parallel chat can leave files that are not yours.

**Standing rule: commit and push only when the user says so.** "Commit" means a local commit; "push" means GitHub.

PowerShell gotcha [old]: `git commit -F - @'...'@` does not work. Write the message to a file in the scratchpad and use `git commit -F <file>`. In the Bash tool this works with a heredoc.

GitHub CLI [user + code]: `gh` is installed and signed in as `jackiereindeer` (user did the login; scopes gist, read:org, repo, workflow). In a fresh shell run `$env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')` first or `gh` is not found.

---

## 3. What happened in session 5

In order:

1. **Sharing questions answered** (section 7b of the old handoff). Copied-code scan, MIT license, GitHub release, CurseForge research. Details in section 6.
2. **XP bar text.** The bottom text sat too close to the dark outline. `BOTTOM_TEXT_DROP = 7` in `TrackerBar.lua` (was 3). [code] User has not confirmed it looks right. [untested]
3. **Settings window restyle** (`Core/UI.lua`). The user wanted it "cuter and more colorful", gave their fursona's palette (cream, coral-orange, tan brown, candy red, chocolate) as mood only. Hard limits from the user: **no art, no AI art, not furry themed, cute but not cartoony ("fantasy WoW cute")**. Iterations the user saw: bright cream (too bright, "like looking at the sun"), dark wine/cocoa (read as purple and red), then chocolate brown + coral (user: "better, probably as good as we're gonna get"), then candy-cane stripe + details (user: "ok yeah this is cute"). Details in section 5.
4. **Footer** now says only `/jfs`, bold (Poppins SemiBold 13) and centered. `/reindeer` is an easter egg. The Blizzard AddOns options panel text was changed from `/reindeer` to `/jfs` too.
5. **Full review pass** (the user asked for a thorough scan for bugs, leaks and inefficiency). Findings and fixes in section 7. Not tested in game.
6. **Chat background** (last request). With Darkened Bars on, every chat window is set to black and fully opaque through Blizzard's own functions. Section 5.

---

## 4. Tools

`tools/check-lua.js` [code]. Setup once (needs Node.js, which this machine has): `cd tools; npm install luaparse`. Run from the repo root: `node tools/check-lua.js JackiesForeverSuite`. Prints `all files OK` or lists SYNTAX, GLOBAL (a missing `local`) or ORDER (local used before declaration) problems. `tools/node_modules` and the package files are git-ignored. luaparse was downloaded with the user's permission in session 5.

---

## 5. Current design and behavior

### Settings window look (`Core/UI.lua`) [code]
Color table `C` near the top; everything draws from it, so a palette change is one edit.

| Key | Value (r, g, b) | Used for |
|---|---|---|
| bg | 0.135, 0.098, 0.078 | page, dark chocolate |
| sidebar | 0.215, 0.140, 0.105 | sidebar, milk chocolate |
| border | 0.380, 0.255, 0.190 | outlines, track of sliders |
| surface | 0.205, 0.150, 0.118 | button and box fill |
| hover | 0.310, 0.210, 0.155 | hover fill |
| text | 0.980, 0.940, 0.880 | cream |
| muted / dim | 0.800, 0.650, 0.520 / 0.560, 0.430, 0.350 | secondary text |
| accent | 0.900, 0.500, 0.370 | orange coral: section titles, slider fill, hover borders, selected segmented button |
| red | 0.870, 0.150, 0.200 | candy-cane red: checkmarks, selected page bar, stripe, close button hover |
| brand / navText / navDim | peach and tans | sidebar text |

- **Rounded corners:** `Media/Round.tga` (32x32 white, radius 6, generated with a PowerShell byte script, uncompressed 32-bit TGA) drawn as a nine-slice with `Texture:SetTextureSliceMargins` (`ROUND_MARGIN = 8`; lower = less round). `MakeRound(tex)` does nothing if this client lacks the method, so boxes stay square instead of erroring. The method is listed in Blizzard's API docs (Gethe mirror) but was not checked in this client's runtime other than the user seeing rounded corners in session 5 [user]. `Fill()` uses `SetVertexColor` for rounded textures and `SetColorTexture` for plain ones (marker `tex.isRound`).
- **Candy-cane stripe:** `PAGE_W / 8` alternating red and cream 8x3 px textures under the page title, in `BuildSettingsWindow`.
- **Hover glow:** buttons get a slightly bigger rounded copy tinted accent at 0.28 alpha, shown on hover.
- Fonts: Poppins Regular and SemiBold in `Media/` with `OFL.txt` (SIL Open Font License; the license file must stay with the fonts). `JFS_FontFooter` is new. Text shadow alpha is `TEXT_SHADOW_ALPHA = 0.5`.
- Sidebar top stripe was removed (did not fit the rounded corners). The sidebar is a rounded texture plus a square strip on its right edge.
- Nav buttons are still plain squares, and the segmented controls are still square-cornered [code].

### Settings window structure [code]
Window 860x540, sidebar 180. Seven pages, built in `BuildSettingsWindow`: 1 Quality of Life, 2 World Map, 3 Tracker Bar, 4 Dark UI, 5 Buff Reminders, 6 Macros (renamed from Mouseover Macros in session 7, description line removed), 7 Swing Timer (which also holds the Cast Bar). No page has a description line now. **Do not add help or description text back**: the user removed it on purpose ("flavor text", session 4). **Do not reword labels or add friendly wording**: the user said "absolutely not" to that in session 5.

Helpers: `AddBox`, `Text`, `CreateSection`, `CreateCheckbox`, `CreateButton`, `CreateSegmented`, `CreateSlider`, `CreateInput`, `CreateColorRow`, `CreateDropdown`, `CreateNavButton`, `SelectTab`. Page content coordinates are relative to the page panel, x right, y negative downward.

### Chat background (new, `DarkUI:ApplyChatBackground`) [code, untested]
While Darkened Bars is on: for each chat window 1 to `NUM_CHAT_WINDOWS`, if it is not already black and opaque, call Blizzard's `FCF_SetWindowColor(frame, 0, 0, 0)` and `FCF_SetWindowAlpha(frame, 1)` (`CHAT_BG_ALPHA`). The original color and alpha are saved once in `JackiesForeverSuiteDB.darkUI.chatBackup[id]`. When Darkened Bars is turned off, the saved values are restored, but only if the window is still the black we set (so a hand-made change is never overwritten). Called from `DarkUI:ApplyChat`, so it runs with `ApplyAll`. Verified by reading Blizzard's source (Gethe mirror): `FCF_SetWindowColor(frame, r, g, b, doNotSave)`, `FCF_SetWindowAlpha(frame, alpha, doNotSave)` (also saves and sets `frame.oldAlpha`, which the chat fade uses), `FCF_GetChatWindowInfo(id)` returns name, size, r, g, b, a. The user's screenshots showed the target look: solid black chat with Blizzard's Color Picker at `000000`. History: an earlier addon-side approach (locking the texture color) was removed in session 2 because it made the chat fade look wrong; this version uses Blizzard's own setting so it should not.

### 5b. Seal Twister module (session 6) [code]
`Modules/SealTwister.lua`, listed in the `.toc` after SwingTimer. Defaults in `ns.defaults.sealTwister`: `enabled = true`, `requireTalent = false` (test mode: any Paladin), `glowThreshold = 3`, `redFlash = false`. Settings: a "Seal Twisting" section at the bottom of the Swing Timer page (Echo Tracker, Require Talent, Red Flash checkboxes, "Glow at stacks" slider 1 to 3).
- A row of up to 3 icons (22 px) in our own frame, anchored `TOPLEFT` of `SwingTimerMainHandFrame` `BOTTOMLEFT`, 4 px down. Falls back to screen center (0, -150) if that frame is missing. It only anchors to Blizzard's frame, never moves it. Because the row is our own unprotected frame, `Show/Hide` is used and no combat deferral exists.
- Echoes: auras whose name is in `ECHO_NAMES` (top of the file), one icon per stack, capped at 3. Glow = a bigger solid square behind the icon with an engine alpha animation (no `OnUpdate`); red flash = red and a faster pulse. Refresh is event driven: `UNIT_AURA` (player), `SPELLS_CHANGED`, `PLAYER_TALENT_UPDATE` and `PLAYER_SPECIALIZATION_CHANGED` (registered through `pcall` in case the client lacks them), `Blizzard_SwingTimer` loading, coalesced with a 0.1 s timer.
- Gating: class must be PALADIN. With `requireTalent` on it also needs Retribution (spec index 3 through `C_SpecializationInfo.GetSpecialization` or `GetSpecialization`) and a learned spell from `ECHO_NAMES` (`C_Spell.GetSpellInfo(name) ~= nil`).
- Helper slash command `/jfsseal` (not advertised): no argument lists the player's buffs and marks watched names with `*`; `/jfsseal test N` (0 to 3) shows N fake Echoes using the Seal of Righteousness icon (not saved).
- **`ECHO_NAMES = { "Unsealed Wrath", "Twist of Light" }` is an UNCONFIRMED GUESS** copied from the Gemini spec. The Retribution spec index and spec API in this client are also unchecked. The talent is a level 40 thing and the user is level 36, so real Echoes cannot be seen yet.
- `tools/check-lua.js` now allows the global `SLASH_JFSSEAL1`.
- User feedback [user]: after `/jfsseal test`, "the icons look good". Whether it works on real auras is unknown.

### 5c. Macros page and Cooldown Combo window (session 7) [code, untested in game]
Files: `Modules/MacroMaker.lua`, page 6 and the combo window in `Core/UI.lua`, `ns.defaults.macroMaker` in `Config.lua`.
- **Defaults:** `perCharacter`, `putOnCursor = true`, `macroType = "mouseover"`, `combo = { hands, waist, trinket1, trinket2 }` (booleans for /use slots 10, 6, 13, 14). The old keys `afterCreate`, `keepInJournal` and `combo.potion` are gone (stale saved values are ignored).
- **Types** (`MacroMaker.TYPES`): mouseover (name prefix `@`, no space, so older macros are reused), cursor `@c `, target `@t `, player `@p `, startattack `@sa `, petattack `@pa `, targettarget `@tt `, helpharm `@fh `; combo uses `@cd `. Never `@hh`. Names cut to 16 letters at a letter edge. A macro is reused only if its body matches exactly; otherwise a digit is added (`PickMacroName`). Brackets are plain ASCII (checked: no non-ASCII in the file). StartAttack and PetAttack bodies start with `#showtooltip` so the icon is not a question mark.
- **Spells:** `GetSpells()` lists every learned non-passive spell. Ranks are read from the spellbook item's `subName` (documented field); the highest rank is the default and a bare name is written, so WoW casts max rank. A chosen rank is written as `Name(Rank N)` using the client's own rank text. **[untested]** Whether this client lists lower ranks as separate spellbook entries is unknown; if not, the flyout never shows.
- **Picker** (`CreateSpellPicker` in `UI.lua`): one shared popup list and rank flyout (built on first use), a click-catcher layer closes it, a one-shot `C_Timer.After(0.3)` opens the flyout. No `OnUpdate`. Entries can be spells or bag items (`itemID`).
- **Page 6:** Type dropdown, Save as (Character/Account), spell picker (a second one appears for Help/Harm: helpful first, harmful second), Put on cursor checkbox, buttons Generate Macro, Highest Rank (same macro with rank text stripped), Cooldown Combo Macro Creator, status line, preview. Generate and Highest Rank are grayed until the macro can be built (needs both spells for Help/Harm, a targeted player for Named Target; `PLAYER_TARGET_CHANGED` is registered only while the page is shown).
- **Buttons:** `CreateButton` takes a `primary` flag (solid coral, dark Poppins SemiBold 13, `JFS_FontButton`); `RestyleButton` handles normal, hover and disabled; `SetButtonEnabled` grays out.
- **Combo window** (`JFSComboFrame`, `OpenComboWindow`): movable, clamped, Esc closes, refuses to open in combat. Ability picker, Off-GCD spell rows and Item rows (up to 4 each, trash-can button per row, a new empty row appears automatically when the last one is filled, no Add buttons), gear checkboxes. Body order: `#showtooltip <Ability>`, off-GCD `/cast`, `/use <slotID>`, `/use <item name>`, `/cast <Ability>`. 255-character limit is checked. Items come from `GetBagItems()` (bags 0 to `NUM_TOTAL_EQUIPPED_BAG_SLOTS`, items with a use effect via `GetItemSpell`).
- **GCD check** (`IsOnGCD`, `CheckGCD`): uses `C_Spell.GetSpellBaseCooldown` or global `GetSpellBaseCooldown` (pcall, second return = GCD ms), else the live cooldown duration; warns but does not block Generate. **[untested]** Neither base-cooldown function is in the API docs mirror, so the warning may never fire.
- Macro creation is refused in combat (`MakeMacro`).

### 5d. Quest Items Sparkle (session 8) [code]
Files: `Modules/QoL.lua` (`QoL:ApplyLootSparkle`), `ns.defaults.qol.lootSparkles = false` in `Config.lua`, checkbox "Quest Items Sparkle" under Questing on page 1 of `UI.lua`.
- Manages the CVar `outlineModeShowLootEffectWhenDisabled` (name came from a Gemini-written spec). Checked: set it to 1, saving the previous value in `db.qol.sparkleBackup` only if we changed it. Unchecked (or QoL module off): restore the saved value, but only if the CVar is still the 1 we set. If `GetCVar` returns nil (no such setting in this client) it does nothing.
- Nothing changes in combat; `PLAYER_REGEN_ENABLED` re-applies. Also re-applies on `DISPLAY_SIZE_CHANGED`, `UI_SCALE_CHANGED`, `CVAR_UPDATE` (sparkle CVar, `graphicsOutlineMode`, `outlineMode`), and through `ApplyCVars` on login and zone-in. No `OnUpdate`.
- `graphicsOutlineMode` is deliberately not changed (it would override the player's graphics choice). If sparkles do not show, that is the first thing to try.
- [user] After ticking the box, `/run print(GetCVar("outlineModeShowLootEffectWhenDisabled"))` printed `1`, so the CVar exists in this client. Whether sparkles actually appear on quest objects, and whether the restore on untick works, is not reported. Sparkles may need a full game restart, not just `/reload`.

### 5e. DoT Calculator (session 8) [code, untested in game]
Files: `Modules/DotCalculator.lua` (toc, after SealTwister), `ns.defaults.dotCalculator` in `Config.lua`, page 8 "DoT Calculator" in `UI.lua`. Spec came from Gemini. Helper command `/jfsdot` (not advertised; allowed in `tools/check-lua.js` as `SLASH_JFSDOT1`).
- **Defaults:** `enabled = true`, `showSkull = true`, `opacity = 0.6`, `color = {r,g,b}` purple, `ticks = {}` and `intervals = {}` (learned, saved between sessions). Settings page: Enable, Kill Skull Icon, Overlay opacity slider, Overlay Color.
- **Estimate:** aura data gives time left but not tick damage, so it is learned from the combat log. A separate frame listens to `COMBAT_LOG_EVENT_UNFILTERED` only while the module is enabled; it keeps `SPELL_PERIODIC_DAMAGE` from the player, saves non-crit tick damage per spellID, and the gap between ticks (0.9 to 6 s, rounded to 0.5) per spellID. Estimate = sum over `HARMFUL|PLAYER` auras of `tick * floor(remaining / interval + 0.5)` (default interval 3 s). A DoT that never ticked yet is not counted (estimate errs low). Stack count, haste and crits are not modeled.
- **Drawing:** our own child frame on the health bar (Blizzard's bar is not edited). Shaded block ends at the current-health edge and reaches left by `min(dot, health)`, clamped to the bar. Skull = `Interface\Icons\INV_Misc_Bone_HumanSkull_01` texture shown when `dot >= health`, top right of the bar; never a raid marker. Target frame and enemy nameplates (`NAME_PLATE_UNIT_ADDED/REMOVED`, plates tracked by unit token).
- **Safety:** every health, aura and combat log value goes through `ns:SafeValue`; each redraw is in `pcall`; anything unreadable hides the overlay. Redraws are event driven (`UNIT_HEALTH`, `UNIT_MAXHEALTH`, `UNIT_AURA`, `PLAYER_TARGET_CHANGED`, nameplate events, `PLAYER_REGEN_ENABLED`) folded into one 0.1 s timer. No `OnUpdate`. Overlay creation is deliberately not deferred in combat (it is an unprotected frame; deferring would leave pulled mobs bare).
- **Frame names:** target bar path `TargetFrame.TargetFrameContent.TargetFrameContentMain.HealthBarsContainer.HealthBar` is from Blizzard's `TargetFrame.xml` (Gethe mirror), with global `TargetFrameHealthBar` as fallback (DarkUI uses that global). **The nameplate health bar key is NOT confirmed for this client**: the code tries `UnitFrame.healthBar`, `UnitFrame.HealthBarsContainer.healthBar/HealthBar`, then scans for a StatusBar child. `/jfsdot` reports whether bars were found.

### 5f. World Map pins (session 9) [code, untested in game]
Files: `Modules/WorldMap.lua` only. Config and UI were not changed: `showFlightMasters` and `showDungeons` already existed as independent defaults with checkboxes on page 2.
- Flight pins use `MapTaxiNodeInfo.isUndiscovered` (checked in Blizzard API docs and its FlightPointDataProvider). Unknown paths are dimmed gray (`dim` flag in `PlacePin`); tooltip subtext is "Known/Unknown Flight Path | Faction". Node fields go through `ns:SafeValue`.
- API dungeon entrances show their `description` as a third tooltip line (`extra`). The entrance API has no level range, so levels still come only from the static `DUNGEON_PINS` table.
- `WorldMap:OnInit` registers `TAXIMAP_OPENED` and `TAXI_NODE_STATUS_CHANGED` through pcall; `QueueRefresh` folds triggers into one refresh after 0.1 s. Pins are cleared on map `OnHide` and at the start of every `Refresh`.
- Not done: `WORLD_MAP_OPEN` (not found in retail source; existing `OnMapChanged` and `OnShow` hooks cover it). No combat check, since pins are our own unprotected frames.
- Open risk: if this client already draws flight points and entrances natively, pins may be doubled. Unchecked.

### 5g. Spells I Can Learn tab (session 9) [code, user saw it working]
Files: `Modules/TrainingTab.lua`, `Core/TrainingData.lua` (generated, 9 classes, about 1400 spells), `THIRD_PARTY.txt` (MIT notice), toc entries for both Lua files. No setting, no defaults, always on. The user asked for it knowing the installed WhatsTraining addon (by Sveng, MIT) already does this; they chose "copy the data and add credit". Only the data tables were taken (spell ID, level, cost, prerequisite IDs, race/faction, required talent, trainer faction lists). All code is new. **Keep `THIRD_PARTY.txt` shipping with the addon.** Quest spells, weapon skills, pet abilities and tomes were not copied.
- **Attach point:** `PlayerSpellsFrame.SpellBookFrame` (not a global `SpellBookFrame`; the global is unverified in this client). Waits for `Blizzard_PlayerSpells` via `EventUtil.ContinueOnAddOnLoaded` plus an `ADDON_LOADED` fallback. Our `JFSTrainingPanel` covers the book (child of `PlayerSpellsFrame`, level +100); our `JFSTrainingTab` button hangs below the bottom-right corner of `PlayerSpellsFrame`. The tab is labeled "Spells I Can Learn" (renamed from What's Training by the user; the title is inset 84 px to clear the round spellbook portrait that overlaps the top left of the panel). The tab's position and whether the panel hides the native book tabs are guesses. We only read Blizzard frames and `HookScript` OnShow/OnHide on the book, so no combat deferral exists.
- **Buckets:** Available Now (`level <= player`), Coming Soon (up to `+2`), Later. Spells needing a talent not yet known are left out. A spell whose prerequisite rank is unlearned still shows under its level bucket.
- **Learned check:** `C_SpellBook.IsSpellInSpellBook(id, Enum.SpellBookSpellBank.Player, false)` or `C_SpellBook.IsSpellKnown` (both seen used by WhatsTraining in this client). A rank also counts as learned when a higher rank that requires it (or a later spell in its override group) is known.
- **Discount:** 10% when reaction >= 6 (Honored) with any of the class trainer factions (`ns.TrainerFactions`), via `C_Reputation.GetFactionDataByID(id).reaction`. Price = `floor((cost*(100-pct)+50)/100)`. Taken from WhatsTraining's comment that this client gives Friendly 0% and Honored 10%. Revered and Exalted are unverified. Pvp rank discount not modeled.
- **Layout:** tab and panel title read "Spells I Can Learn" (the name the user chose). Title is inset 84 px (`TITLE_INSET`) to clear the portrait. Rows are 40 px with a 6 px gap, fixed-width level (60) and cost (120) columns, section headers have an underline. The Available Now header shows `Total`, the sum of the discounted costs in that bucket. Spacing constants are at the top of `TrainingTab.lua`.
- **Updates:** `QueueRefresh` (0.1 s fold) on panel show, `PLAYER_LEVEL_UP` (level taken from the event arg, since `UnitLevel` lags), `SPELLS_CHANGED`, `UPDATE_FACTION`, `SPELL_DATA_LOAD_RESULT` (these three through pcall), and `OnEnable`. Rows rebuild only while the panel is shown. No `OnUpdate`.
- **Unverified:** the panel and tab placement, whether `UPDATE_FACTION` and `SPELL_DATA_LOAD_RESULT` exist here, rank text from `C_Spell.GetSpellSubtext`, tooltips via `GameTooltip:SetSpellByID`, whether both tabs (ours and WhatsTraining's) coexist cleanly. Spells whose info is not loaded are skipped until `SPELL_DATA_LOAD_RESULT`.

### 5h. BetterFishing and the `/jfs fishing` window (session 10) [code, untested in game]
Files: `Modules/BetterFishing.lua` (toc, after DotCalculator), `ns.defaults.betterFishing` in `Config.lua`, and the window code (`BuildFishingWindow`, `ns:ToggleFishingMenu`) just above the slash command in `Core/UI.lua`. The slash handler now takes the message: `/jfs fishing` opens the window, anything else opens the settings as before. There is no page in the main settings window and no on/off setting; fishing is only active between Start and Stop.
- **Defaults:** `key = ""` (saved key string such as `SPACE` or `CTRL-F`, empty means none) and `softInteract = true`. Whether fishing is active is never saved, so a `/reload` always starts with it off.
- **Window** (`JFSFishingFrame`, 280x160): movable, clamped, Esc closes (`UISpecialFrames`), refuses to open in combat, closing is always allowed. A "Fishing bind" label, a key box below it, then Start/Stop (primary button) and Clear. Labels are terse on purpose.
- **Key capture:** click the box, the next key press is recorded (`EnableKeyboard`, `SetPropagateKeyboardInput(false)` for the duration). Modifier-only presses are ignored, Alt/Ctrl/Shift prefixes are added in the order `ALT-CTRL-SHIFT-`. Escape cancels the capture only: the press is consumed, keyboard is switched back off, and Esc then closes the window as normal on the next press. Capture also ends when the window hides or combat starts. Keyboard only, no mouse buttons.
- **One key, two actions:** with fishing on and out of combat, the saved key is an override binding with priority. While idle it is `SetOverrideBindingClick` to `JFSFishingCastButton` (a `SecureActionButtonTemplate`, `type=spell`, spell = the Fishing name). While the player's Fishing channel runs it is `SetOverrideBinding(..., "INTERACTTARGET")`. The channel is read from `UNIT_SPELLCAST_CHANNEL_START/STOP` (player only, registered only while fishing is on) plus `UnitChannelInfo`. Stop events set bobber-out to false directly because `UnitChannelInfo` may still report the old channel inside the stop event. Nothing clicks or reels in automatically: each action needs a real key press.
- **Owner frame and release:** all bindings belong to `JFSFishingOwner`, a `SecureHandlerStateTemplate` frame. A state driver `[combat] 1; 0` runs `self:ClearBindings()` the moment combat starts (insecure code cannot change bindings in combat, so a `PLAYER_REGEN_DISABLED` handler alone might be too late). Stop, Clear and entering combat all release the key so Spacebar jumps again. Entering combat also stops fishing (`Stop("combat")`, prints "Fishing stopped: combat."): the user starts it again after combat so a key never silently turns back into a cast. Any release that had to wait for combat finishes on `PLAYER_REGEN_ENABLED`.
- **Soft interact CVar:** `SoftTargetInteract` is set to `"3"` while fishing (so the bobber can be picked), only if `GetCVar` returns a readable value. The previous value is saved in `db.betterFishing.cvarBackup` before the first change and restored on Stop, only out of combat. `OnInit` and `OnEnable` also restore it when fishing is not active, which repairs a crash or a `/reload` while fishing. `softInteract = false` leaves the CVar alone.
- **Fishing name:** looked up with `C_Spell.GetSpellInfo` on spell IDs 131474 then 7620 (retail and classic-era), falling back to the English "Fishing". The channel check compares by this name. "Learned" is `C_Spell.GetSpellInfo(name) ~= nil` (same pattern as Seal Twister).
- **Public API** on the module (used by the window): `IsActive`, `GetKey`, `GetKeyText` (maps `SPACE` to "Spacebar"), `SetKey`, `Start`, `Stop(reason)`, `ClearKey`, and the callback `BetterFishing.onChange` that the window sets.
- **Checked in this client's files [code]:** `INTERACTTARGET` is used as an override binding by the installed Polestar addon, and `BINDING_NAME_INTERACTTARGET` exists. The `SoftTargetInteract` CVar name appears in Leatrix_Plus (value 3 noted there).
- **Unverified [untested]:** that `INTERACTTARGET` actually picks the bobber with the CVar at 3 (the user was told the CVar might also need the interact range or arc CVars); that the secure state-driver clear works here; that `UnitChannelInfo("player")` returns the Fishing channel by that name; that the secure cast button fires once on key down or up (`RegisterForClicks("AnyUp", "AnyDown")`, as Blizzard's buttons do); the exact `GetFishingName` result; window look and Esc handling during capture.

### 5f. Map reveal (session 9) [code, user confirmed it looks right]
Files: `Modules/WorldMap.lua` (`WorldMap:ApplyReveal`), `Core/MapOverlayData.lua` (generated, in the `.toc` before the modules), `tools/gen-map-overlays.js`.
- Before this, the "Reveal Unexplored Areas & Map Art" checkbox did nothing (the code only tinted Blizzard's base tiles). It now draws the unexplored overlays of the zone map you are viewing. `revealMap` turns it on; `tintUnexplored` makes them dark (`REVEAL_TINT` 0.5, 0.5, 0.58) or full color when off. No new labels.
- **Why a data file:** `C_MapExplorationInfo.GetExploredMapTextures` lists only explored overlays. The full list per zone is in `ns.mapOverlays[uiMapArtID] = { { w, h, offsetX, offsetY, fileDataID, ... row-major }, ... }`, generated from wago.tools CSVs (WorldMapOverlay, WorldMapOverlayTile, UiMapArtStyleLayer, UiMapArt) for build 1.60.1.70338: 84 map arts, 1,080 overlays, file IDs only. Rebuild after a client update: download those CSVs for the new build into a folder, then `node tools/gen-map-overlays.js <folder> <build>`. All zone arts use 256 px tiles; others are skipped.
- **How it draws:** one frame of ours on the canvas at Blizzard's `PIN_FRAME_LEVEL_MAP_EXPLORATION` level (fallback 1900), textures tiled like Blizzard's `MapExplorationDataProvider`. An overlay is skipped when the client reports it explored (matched on offset and size). Refresh runs on map change and `MAP_EXPLORATION_UPDATED` (through the same `QueueRefresh`). No `OnUpdate`.
- **Licensing:** Polestar (installed) has a similar feature but is GPL-3.0 and this repo is MIT, so its code and data file were NOT copied; only used to learn how the tables fit. Do not copy from it.
- **Not changed:** `ApplyExplorationTint` still darkens the base map tiles when tint is on. If the map looks too dark, try removing that first. Continent maps have no overlay data and are unchanged. Hover-only overlays: not distinguishable in the data, all unexplored overlays are drawn (flag 4 is common and is not hover-only).
- New files need a full game restart (new `.lua` in the `.toc`).

### Other design facts still in force
See section 8 (decisions). Tunables in `DarkUI.lua` [code]: `ACTION_BAR_STRENGTH 0.7`, `BORDER_THICKNESS 2`, `BAR_GAP_EXTRA 4`, `BAR_GAP_FRAMES` = MultiBarBottomLeft, MultiBarBottomRight, StanceBar, `MICRO_SIZE_BOOST 1.2`, `BUFF_BORDER_THICKNESS 2`, `STANCE_BORDER_GROW 0`, `CHAT_MENU_ICON_CROP 0.22`, `MAIL_MIN_BRIGHTNESS 0.45`, `MAIL_OUTLINE_SIZE 1.5`, `CLASS_NAME_SHADE 0.85`, `CLASS_NAME_HEIGHT 14`, `PLAYER_OUTLINE_THICKNESS 2.5`, `TRACKER_OUTLINE_THICKNESS 2`, `DIVIDER_THICKNESS 2`, `DIVIDER_PLATE_HEIGHT 14`. `BuffReminders.lua`: `ICON_GAP 8`, `OUTLINE_THICKNESS 2`, `OUTLINE_STRENGTH 0.85`.

---

## 6. Sharing and release status

### Done [user + code]
- **License:** MIT, file `LICENSE` at the repo root and a copy in `JackiesForeverSuite/LICENSE` (so it ships in the zip). Copyright line says "JackieReindeer" (a guess; the user was told and can change it). Poppins stays under its own OFL (`Media/OFL.txt`); the MIT file says so.
- **Copied-code scan:** every 3-line run of our 14 Lua files compared against 3,894 Lua/XML files in the other installed addons. Six matches, all generic WoW boilerplate (`SetMovable/EnableMouse/RegisterForDrag`, a `m:ss` formatter, a tooltip `OnEnter`). Limits: exact-match only (renamed or reworded copies are missed), and only addons installed on this machine. The origin of the session 1 baseline code is unknown.
- **GitHub release v0.1.0:** https://github.com/jackiereindeer/JackiesForeverSuite/releases/tag/v0.1.0 with the zip attached. **The zip was built before the settings restyle and the review fixes**, so friends who download it get the older dark rose settings window and the unreviewed code. A new release (v0.1.1 or similar) is needed to share the new look. Build it like this: copy `JackiesForeverSuite` to a staging folder excluding `CLAUDE.md` and `NOTES.md`, `Compress-Archive` it so the top-level folder is `JackiesForeverSuite`, then `gh release create` (needs the user's go-ahead: it publishes). The repo is public.
- **Logo:** `Branding/jfs-logo-400.png`, 400x400, rose "J" in Poppins SemiBold on charcoal with a thin rounded frame, drawn in code. It still uses the old rose accent, not the new coral; the user did not complain.

### CurseForge (in progress, user is doing it by hand)
Research summary [from CurseForge's own pages, read in session 5; summaries, not legal advice]:
- Anyone adult can make an author account (authors.curseforge.com); no application. Uploads go to moderator review (minutes to three workdays).
- No rule against AI-made addons and no AI disclosure rule, except a visible note on AI-edited showcase images that could mislead. Terms forbid copying code or design from other CurseForge mods, require that you own or have the rights to the work, and give Overwolf a hosting/distribution license.
- No external download links; donation/personal links only at the bottom of the description. Name must not contain the game name or version numbers (our name has "Forever" in it; unknown whether that counts as a game name, rename if rejected). Common rejections: generic description, bad logo (must be 400x400, not webp, not a solid color).
- Other addons for the Forever client (interface 16001) are already on CurseForge (Thicc UI, FlareUI, XE QoL Forever), so the client is supported.
- Upload API exists (token in the `X-Api-Token` header, `POST /api/projects/{id}/upload-file`), but the project must be created by hand first and a token must come from the user. Not used. Do not handle the user's token; they decided to skip it.
- User choices on the project form [user]: license **MIT**, distribution **Allow distribution to 3rd party**.
- **Unresolved:** the file upload failed with "Error uploading file". Cause unknown. Suggestions given: pick a game version first, make sure the project was created, retry/refresh, other browser, check the Network tab. The user did not report back before the session moved on. File to upload: `C:\Users\braej\Documents\JackiesForeverSuite-v0.1.0.zip` (old UI; rebuild from the repo before a real CurseForge upload).

---

## 7. Review pass (session 5): what changed and what was NOT changed

### Changed [code; untested in game, syntax-checked only]
| File | Change | Why |
|---|---|---|
| `Core/Init.lua` | Event handlers and module `OnInit`/`OnEnable` run through `pcall` and report to the normal error handler; modules start in registration order (`ipairs` over an ordered list instead of `pairs`). | One error used to stop every handler and module after it. `pairs` order was arbitrary. |
| `Modules/MacroMaker.lua` | `PickMacroName` finds a free name or the macro that already casts this spell, adding a digit if two spells share their first 16 letters. Names are cut at a letter edge (`CutAtLetterEdge`). | Real bug: "Greater Blessing of Kings" and "...of Might" both became `@Greater Blessin`, so the second click reused the first macro and cast the wrong spell. Byte cuts could split a multi-byte letter on non-English clients. |
| `Modules/TrackerBar.lua` | Completed-quest XP cached (recalculated on `QUEST_LOG_UPDATE`, `PLAYER_XP_UPDATE`, level-up, or after 10 s). Fonts and textures set only when settings change. `RequestTimePlayed` asked once per game session. `PLAYER_LEVEL_UP` resets the level timer. Reputation mode with no faction clears stale text. | The one-second ticker re-walked the quest log, reset 7 fonts and 3 textures every second. `OnEnable` runs after every loading screen, so `/played` could print to chat on every zone. |
| `Modules/CastBar.lua` | Bar range set once per cast (`SyncRange`), cast text updated every 0.05 s (`TEXT_INTERVAL`). | `string.format` ran every frame (garbage). |
| `Modules/DarkUI.lua` | `QueueApplyAll`: `ADDON_LOADED` and later loading screens fold into one run 0.5 s after the last request (first `OnEnable` still applies immediately). | `ApplyAll` ran once per loaded addon (about 60 times at login). |
| `Modules/BuffReminders.lua` | Catalog lookup indexed by name (`entryIndex`); `UNIT_AURA` coalesced with a 0.15 s timer. | Linear searches repeated per aura event. Side effect: the reminder appears up to 0.15 s later. |
| `Core/UI.lua` | Sliders no longer call their setter when they are moved to show the saved value on open (`syncing` flag). Dragging the Bar Color wheel saves immediately but restyles once (50 ms debounce). | Opening a page re-saved and re-applied every slider setting. The wheel fired a full restyle dozens of times a second. |
| `Modules/WorldMap.lua` | Hook on `WorldMapFrame.OnMapChanged` only if that method exists. | A missing method would error on every load. |

### Noticed, NOT changed (mention to the user if relevant)
- ~~World Map "Reveal" checkbox did nothing~~: fixed in session 9 (section 5f).
- **QoL forces game settings back:** `QoL:ApplyCVars` sets `ffxGlow` and `ffxDrunk` to 1 every login when those options are off, overriding what the player set elsewhere; `ffxDeath` and `ffxNether` are set to 0 when on but never restored. [code]
- **Auto-sell skips the reagent bag** (`for bag = 0, NUM_BAG_SLOTS or 4`). [code]
- **Window Mover Shift+right-click reset** calls Blizzard's `UpdateUIPanelPositions` from addon code, a possible taint source (flagged since session 4). [code]
- Honor cap is hard-coded 25000 in the tracker. `Config.lua` has an unused `future` table. The chat print prefix color is still purple (`9966ff`) and does not match the new palette. The `.toc` says Version 1.0.0 while the release is v0.1.0.
- `JackiesForeverSuite/CLAUDE.md` is stale: it lists only six modules and says to "return only changed functions" while this project edits files directly.
- QoL, WorldMap and WindowMover were read in session 5 but never run or debugged. The user's original complaint, "things not working", was never narrowed to specific modules. Ask.

---

## 8. Key decisions (do not re-debate)

Carried from earlier sessions [old]:
- **Names over spell IDs** for buffs; English catalog. A spell not learned (`C_Spell.GetSpellInfo(name) == nil`) is never reminded. `classBuffs` default is `{}` (merging defaults would resurrect unchecked buffs).
- **Bar/art removal uses `SetAlpha(0)`, not `Hide()`** (combat-safe).
- **Rounded outlines are a scaled copy of the button's own atlas** (`GetButtonBorder`); icon outlines are a bigger tinted copy of the icon texture.
- Micro menu scaling on `MicroMenuContainer`, alignment inside it. "Darkened Bars" = `db.darkUI.enabled`; when off, `GetDarkColor()` returns white so the art is restored. Default bar color `#2E2E38`; the user keeps setting black (there is a Blackout button).
- **Never guess frame names.** The user runs `/fstack` and sends a screenshot, or a short `/run print(...)` readout. A `/run` over 255 characters is silently cut off.
- **Verify API behavior from Blizzard's real source** (Gethe mirror, branch `live`): tree `https://api.github.com/repos/Gethe/wow-ui-source/git/trees/live?recursive=1`, files at `raw.githubusercontent.com/Gethe/wow-ui-source/live/<path>`. It tracks retail; this client may differ slightly. Old global functions are not in the generated API docs, so also check with a `/run print(FunctionName)` readout.
- **Color picker rule:** Blizzard's `ColorPickerFrame` cancels on any mouse press outside its own frames, so helper UI shown with it must be a child of `ColorPickerFrame`. Calling `SetupColorPickerAndShow` again while open re-cancels.
- **`SetStatusBarTexture` resets a StatusBar's color to white**: always set the color after the texture.
- **Edit Mode taint rule:** on Edit Mode frames (action bars, `StanceBar`, `MicroMenuContainer`, `MainStatusTrackingBarContainer`, swing timer bars) call `SetPointBase`, `SetScaleBase`, `SetShownBase` when they exist, never the overriding `SetPoint/SetScale/SetShown`. Plain texture and color calls are safe. Broke the main action bar in session 3 (`ADDON_ACTION_BLOCKED ... MainActionBar:SetPointBase()`).
- BugGrabber errors can be read from `C:\Program Files (x86)\World of Warcraft\_forever_\WTF\Account\54628131#1\SavedVariables\!BugGrabber.lua` (written on `/reload` or logout). `Logs\taint.log` was empty in this client.
- **Swing timer is a reskin of Blizzard's bars**, not a custom bar. Blizzard owns position, size and visibility (Edit Mode). `PLAYER_SWING` is readable if a custom bar is ever wanted.
- **Cast bar replaces Blizzard's by event removal only** (`SetBlizzardBarHidden` unregisters the events; no Show/Hide/SetPoint on Blizzard's frame). Blizzard's `STANDARD_TEXT_FONT` for in-game bars, Poppins only in the settings window.
- **Window Mover is always on** (forced in `OnInit`), no settings page. Its "keep panels open" feature was deleted because it wrote into `UIPanelWindows` (taint).
- **Mouseover macro design:** body `#showtooltip` + `/cast [@mouseover,help,nodead][] <Spell>`, name `"@" .. spell` cut to 16, icon `INV_MISC_QUESTIONMARK`; spell list = learned, non-passive, helpful, and has a range. Out of combat only.
- **Buff groups mean pick-one** (`group` in `BuffCatalog.lua`). Buffs from other players count.
- **Login message on every fresh login** ("Thanks for using Jackie's Forever Suite! Type /jfs to open the settings."), not after `/reload`.
- Tracker bar font 15 (migration via `layoutVersion` 4). Class color strip, player frame outline, dividers, dragon: see `DarkUI.lua`.

New in session 5:
- **Palette:** warm chocolate and coral with candy-red accents, dark theme. Not light (too bright), not wine (read as purple). Moderate rounded corners, not cartoony.
- **`/reindeer` is a hidden easter egg**: still registered, not shown in the footer, the Blizzard options panel, or any message.
- **Standing "no" list from the user:** no emojis, no art or AI art, no furry theming, no friendlier wording on labels, no help text.
- **Chat background uses Blizzard's own functions** and restores the original on turning Darkened Bars off.
- Review changes favor safety (pcall, caching, debouncing) over restructuring; nothing was rewritten wholesale.

---

## 9. Technical context

### Stack [code]
Lua 5.1 (WoW flavor), no libraries, no Ace3. Files are mostly CRLF; some (git warned about `CastBar.lua` and `MacroMaker.lua` in session 5; earlier notes also list `BuffCatalog.lua`, `SwingTimer.lua`, `HANDOFF.md`) are LF in the working copy. Git warns about conversion; harmless. Python is not installed; use PowerShell, Bash or Node. `Compress-Archive` in PowerShell 7 writes forward-slash zip paths (checked in session 5).

### File structure (`JackiesForeverSuite/`) [code]
```
JackiesForeverSuite.toc     Interface 16001, SavedVariables: JackiesForeverSuiteDB
THIRD_PARTY.txt             MIT notice for the copied trainer data (must ship, see 5g)
CLAUDE.md                   project rules (stale, see section 7)
NOTES.md                    mostly unused checklist
LICENSE                     MIT
Core/Init.lua               ns, event bus (pcall protected), module registry (ordered), DB helpers
Core/Config.lua             ns.defaults
Core/BuffCatalog.lua        per-class buff list (44 entries use a group)
Core/TrainingData.lua       generated class trainer table (spell ID, level, cost, prerequisites) and trainer factions
Core/UI.lua                 settings window, /jfs, /reindeer, login message, Blizzard options panel button
Media/                      Poppins-Regular.ttf, Poppins-SemiBold.ttf, OFL.txt, RoundBar.tga (cast/swing bars), Round.tga (settings window corners)
Modules/                    QoL, WorldMap, TrackerBar, DarkUI, WindowMover, BuffReminders, MacroMaker, SwingTimer, SealTwister, DotCalculator, BetterFishing, TrainingTab, CastBar, FutureHooks
```
Repo root also holds `HANDOFF.md`, `LICENSE`, `Branding/`, `tools/`, `.gitignore`. Load order is the `.toc` order (Init, Config, BuffCatalog, TrainingData, UI, then modules; `TrainingData` must load before `TrainingTab`).

### Architecture [code]
`local addonName, ns = ...` in every file. `ns:RegisterEvent(event, fn)`; `ns:RegisterModule(key, table)` (calls `OnInit` on our `ADDON_LOADED` after defaults merge, `OnEnable` on every `PLAYER_ENTERING_WORLD`, which fires after every loading screen, so `OnEnable` must be safe to repeat); `ns:GetDB()`; `ns:IsCombatLocked()`; `ns:SafeValue(v)` (nil if a secret value); `ns:Print(msg)`. `MergeDefaults` fills missing settings from `ns.defaults` without removing unknown keys.

### Defaults (`Core/Config.lua`) [code]
```lua
tracker = { enabled = true, mode = "XP", locked = false, layoutVersion = 4, width = 640, height = 30,
    fontSize = 15, fontOutline = "OUTLINE", texture = "Flat", hideBlizzardXP = true, autoHideMaxXP = false,
    autoSwitchMaxLevel = false, selectedFaction = "", point = "BOTTOM", relPoint = "BOTTOM", x = 0, y = 45 },
darkUI = { enabled = true, color = {0.18, 0.18, 0.22}, flatBars = true, classPortraits = true, hideHotkeys = false,
    hideMacroText = false, hideGryphons = false, classColorFrames = true, eliteDragon = "none" },
buffReminders = { enabled = true, iconSize = 44, point = "CENTER", relPoint = "CENTER", x = 0, y = 120, classBuffs = {} },
swingTimer = { darkStyle = true, style = "dark", color = {0.68, 0.16, 0.16} },
sealTwister = { enabled = true, requireTalent = false, glowThreshold = 3, redFlash = false },
betterFishing = { key = "", softInteract = true },
castBar = { enabled = true, unlocked = false, style = "classic", showLatency = true,
    color = {0.95, 0.75, 0.15}, point = "CENTER", relPoint = "CENTER", x = 0, y = -180 },
windowMover = { enabled = true }, macroMaker = { perCharacter = true, afterCreate = "cursor" },
qol = {...}, worldMap = {...}, future = {...unused}
```
The user's saved values differ (for example tracker width 900, height 40, cast bar style "rounded", dark UI color often black) [old]. Saved variables file: `...\_forever_\WTF\Account\54628131#1\SavedVariables\JackiesForeverSuite.lua` (rewritten only on `/reload` or logout). **Their "double the default" or "25%" words are relative to what they see on screen; check saved variables before changing a default.**

### Verified frame names (from the user's `/fstack` screenshots) [old]
Session 1: `MainActionBar` (`.BorderArt`, `.EndCaps`), `ActionButton1-12` (`.IconMask`, `.SlotBackground`, `NormalTexture`), `MicroMenuContainer` > `MicroMenu`, `BagsBar` and bag buttons, `MinimapCluster`, `PlayerSpellsFrame`, `CommunitiesFrame`, `LFGListingFrame`, `CollectionsJournal`, `LegacySystemFrame`, `WorldMapFrame.BorderFrame.NineSlice`, `ObjectiveTrackerFrame`, `BuffFrame.AuraContainer`.
Session 2: chat (`ChatFrame1Background`, `ChatFrame1EditBox`, `ChatFrame1Tab` with `.ActiveMiddle`/`.Middle`, `ChatFrameChannelButton`, `ChatFrameMenuButton`, `QuickJoinToastButton`), minimap (`MinimapCluster.ZoneTextButton`, `MiniMapMailIcon`, the unnamed day/night child found by atlas `UI-HUD-Minimap-DayCycle`, `LibDBIcon10_*`), player frame (`PlayerFrame.PlayerFrameContainer.FrameTexture`, `PlayerFrame.PlayerFrameContent.PlayerFrameContentMain` with `ManaBarArea`), color picker (`ColorPickerFrame.Content.ColorPicker`, `.Content.HexBox`, `.Footer.OkayButton/CancelButton`).
Session 3: `StanceButton1` regions (30x30, `NormalTexture` atlas `UI-HUD-ActionBar-IconFrame-AddRow` 35x35 on OVERLAY), swing timer frames `SwingTimerMainHandFrame/OffHandFrame/RangedFrame` (`.Background`, `.Border`, `.StatusBar` with `.Pip`, `.TypeLabel`, `.TimeLabel`, `.barTexture`), `PLAYER_SWING` event (values not secret), macro APIs present (`CreateMacro`, `PickupMacro`, `GetNumMacros`, `C_Spell.IsSpellHelpful`).
Session 9 (read from the installed WhatsTraining addon, not a screenshot): the spellbook is `PlayerSpellsFrame.SpellBookFrame`, load-on-demand with `Blizzard_PlayerSpells`; the round portrait on the top left of `PlayerSpellsFrame` draws over anything placed there. Native tab system is on the book (`PagedSpellsFrame`, `SearchBox`, `SettingsDropdown`).
Session 4 player frame geometry from `/run` readouts: `PlayerFrame_GetHealthBarContainer()` 124x15, `ManaBarArea.ManaBar` 124x9 directly under, `FrameTexture` 198x71.

---

## 10. Status: what is confirmed and what is not

### Confirmed by the user [user]
- Settings window: rounded corners seen, chocolate/coral palette "better", candy-cane stripe and details "cute" (session 5). Footer change, XP text move, chat background: not yet seen.
- Poppins renders in the settings window (session 3 screenshot).
- Cast bar works (the Rounded style was the one seen); latency slit shows (30 ms world latency made it a thin sliver).
- Stance outline "looks much better and persists". Swing timer dark reskin applied ("looks good", textured crimson version since requested, not confirmed). Mouseover Macros page loads and the spell dropdown lists spells.
- Class color strip behind the player name was seen and liked (shade later raised to 0.85, unconfirmed). Quest XP layer amber on the tracker bar (screenshot).
- Implied only: the action bar combat fix (user never reported the bars vanishing again).

### Untested in game (written, deployed, never confirmed) [untested]
Session 10: all of section 5h (the window and key capture, the cast on the saved key, the switch to `INTERACTTARGET` while the bobber is out, release on Stop, Clear and combat, the CVar backup and restore). The user said "ok cool" after the summary but had not run it yet.
Session 9: section 5f (flight path pins, taxi refresh, possible doubled pins) and the remaining unverified parts of 5g (Honored discount, rank text, level-up refresh, Revered/Exalted discount). The user did see the tab open, list Available Now, and the Total line, and called it good.
Session 8: all of section 5e (the module has never run: nameplate bar lookup, tick learning from the combat log, whether `COMBAT_LOG_EVENT_UNFILTERED` is readable or secret in this client, `HARMFUL|PLAYER` aura filter, block placement and clamping, skull, settings page). Also section 5d beyond the CVar reading 1 (sparkles visible on quest objects, restore on untick, combat deferral, whether a full restart is needed).
Session 7: all of section 5c (rank flyout and whether ranks exist, Highest Rank button, Help/Harm and Named Target gating, Put on cursor, combo window rows and trash buttons, bag item list, GCD warning, button look).
Session 6: Seal Twister on real Echo auras (the icon row itself was seen with `/jfsseal test`; the Settings page controls, glow threshold, red flash and the talent/spec gating were not reported on); `/jfsseal` buff list.
Session 5: everything in section 7's "Changed" table; the chat background; footer text and bold font; XP bottom text drop; button hover glow; the last palette values exactly as listed (the user saw earlier iterations and the final one only through the stripe/detail request).
Session 4 visuals (unconfirmed): Classic, Dark Blizzard and Slim cast bar styles; crafting queue timer (depends on `C_TradeSkillUI.GetRemainingRecasts` existing in this client); interrupt look; latency ms text placement; swing timer fill color wheel and styles; player frame outline (8 offset copies), dividers (5 lines), dragon (flip and offsets are guesses); buff icon and reminder outlines (tinted rounded copy); tracker bar dark outline; Window Mover taint fix (needs a clean `!BugGrabber.lua` after play).
Session 3 and older (unconfirmed): one icon per missing buff, Shift+drag moves the row; pick-one groups on the Buffs tab; `/jfs` combat lock; Mouseover Macros create/cursor/window/duplicate/cast; Bar Color wheel class buttons and Blackout button (fixed three times, last fix unconfirmed); micro menu alignment; mail icon, day/night dial, chat tabs/edit box/side buttons, zone header, LibDBIcon rings; Buffs tab spell icons; escape closes `/reindeer`.

### Removed or abandoned [old]
Chat background locking via our own texture lock (session 2; replaced in session 5 by Blizzard's own setter). Black square behind bag icons ("honestly its fine"). Stance icon trim and the flat square stance outline. Swing timer as a fully custom bar. The "Windows" settings page and `noAutoClose`. "Cycle Watched Faction" button and two max-level tracker checkboxes (their code and defaults remain).

---

## 11. Preferences and working style

Global rules from the user's `CLAUDE.md` [code, loaded each session]: no emojis; no praise openers; avoid "I think/I feel/I believe", "I'm excited/happy to", the "That's not X, it's Y" frame and "honestly"; no comments on the user's emotional state; no padding; take a clear position when asked and give the strongest counter-argument; honesty first (say "I don't know", own mistakes briefly and wait for confirmation before fixing); a bad idea gets one explanation and an alternative, and after the user insists and confirms it is done with no more commentary; answer first, then explanation; complex steps one at a time; tables only for 4+ items; bold only the single key takeaway; the user is new to coding, so explain terms with analogies; after a finished task offer 2-3 next directions, no tangents mid-task; mention a spotted bug briefly and wait; address them as "you"; contractions and short sentences. Pronouns: use they/them when unknown.

Observed in sessions [old unless marked]:
- Dictates visual requests loosely ("thicker", "weird rectangle", "like Fortnite", "child like", "too bright"). Interpret, state the interpretation in one line, change one thing, expose one constant to nudge. After two wrong guesses in a row stop and ask for a readout or screenshot.
- Gets frustrated when a fix does not match what they saw ("you're not listening"). Then stop theorizing, read the real source or get a readout, and name the actual cause.
- "Is this possible?" means answer and list risks before any code.
- When unsure ("idk, do whatever you think") pick one, say why in a sentence, and build it. They are fine with that.
- Session 5: wants plain, step-by-step explanations with no assumed knowledge (they said so bluntly when asking about the license and the installs). One install command per step, in its own code block. Explained legal and licensing topics in everyday words and said they are not legal advice.
- Ask before downloading anything (the Poppins download in session 2, luaparse in session 5, both explained first). Explain the legality plainly.
- Interruptions: do the interruption, say you are returning to the original task, finish it. They also message mid-task; read the new message before continuing.
- Session 5: they asked to be told about permissions ("do you need me to approve anything else"). Answer directly whether they can leave.
- No pushing to GitHub, no publishing a release, and no commits unless they say so. In session 5 they said "go" to the release, and "commit locally and push it to github" for the final batch. Each of those approvals covered only that action.
- Dev loop: edit in the repo, deploy with robocopy, give a short summary with "what to check", wait for a screenshot or report. Fresh user language: "cute", "bright", "too modern". Their fursona palette exists as mood context only.
- Model advice already given: Sonnet 5.5 at Medium effort for coding, Opus only for a bug Sonnet fails twice, fresh chat per bug, send exact error text.
- Session 5 end [user]: the user also uses a Gemini agent (desktop app) to scope and plan features before bringing them here. Some requests may arrive as Gemini-written prompts or specs. Treat them as the user's request, but check any API, frame or event name in them against the source or a `/run` readout (decision: never guess frame names). A bundle of the addon for Gemini was made as `JackiesForeverSuite_bundle.txt` in the repo root; it is a throwaway upload file, not part of the addon, and must not be committed.
- Session 5 end [user]: the user wants to be kept in the loop while work happens. Say what you are about to do and what you found in a few short plain sentences between tool calls (no line before every file, no long narration). Name surprises and unverified guesses as they come up, not only in the final summary. Do not burn tokens on filler.
- Player facts: Paladin around level 36 [old]. Installed addons include BugSack/BugGrabber, EasyExperienceBar, PallyPower, Leatrix_Plus, Auctioneer suite, Polestar, RXPGuides, TomTom, WhatsTraining.

---

## 12. Next steps

0d. **BetterFishing:** the user does a full game restart (new `.lua` file), runs `/jfs fishing`, binds Spacebar, starts fishing at water, casts and loots on the same key, then clicks Stop and confirms Spacebar jumps; also pulls a mob while fishing and confirms Space jumps and the button reads Start. If the bobber is not interacted with, try the `SoftTargetInteractRange` and `SoftTargetInteractArc` CVars, or read `UnitChannelInfo("player")` during a cast with `/run print(UnitChannelInfo("player"))`. If the key casts twice, change the `RegisterForClicks` line in `EnsureFrames`. Check BugSack and the `ADDON_ACTION_BLOCKED` popup for `JFSFishingOwner`.
0c. **Spells I Can Learn tab:** user-confirmed working. Still to check: the cost with and without Honored, a level-up while the panel is open, and BugSack. Ideas the user has not asked for: a total for Coming Soon and Later, rounded corners to match the settings window, a Collapse button per section.
0b. **DoT Calculator:** the user restarts the game, lets a DoT tick, runs `/jfsdot` and reports the output (bars found, learned spells, estimate). If the nameplate bar is not found, get the real path with `/fstack` on a nameplate and fix `ResolvePlateBar`. If nothing is learned, check whether the combat log returns secret values (`/run print(issecretvalue and issecretvalue(select(2, CombatLogGetCurrentEventInfo())))` after a combat event).
0a. **Macros:** the user /reloads and checks section 5c. If the rank flyout never shows, run a readout of `C_SpellBook.GetSpellBookItemInfo(...).subName` for a spell with ranks. If the GCD warning never fires, check `/run print(GetSpellBaseCooldown(<spellID>))`. If the item list is empty, check `C_Item.GetItemSpell`.
0. **Seal Twister:** when the user reaches level 40 with the talent, run `/jfsseal` while an Echo is saved, send the real aura names, fix `ECHO_NAMES`, then check Require Talent on and off. Also check the spec index and spec API (`/run print(GetSpecialization and GetSpecialization())`). Commit when the user says so.
1. User runs a full game restart if they have not since `Round.tga` was added, then `/reload`, then checks: the chat background goes black when Darkened Bars is on and returns when it is off; the settings footer; the XP text distance; the buttons' hover glow. They send screenshots.
2. Read `!BugGrabber.lua` for errors naming JackiesForeverSuite (especially anything from the new `Init.lua` error wrapper, `PickMacroName`, the tracker caching, and `FCF_SetWindowColor`).
3. Work through the "Untested" list in section 10 in small batches, one fix at a time.
4. Ask the user which modules are still "not working" (QoL, WorldMap, WindowMover were never debugged), and whether to fix or remove the World Map "Reveal" checkbox, which does nothing.
5. Finish CurseForge: find out why the upload failed (ask for the Network tab response), rebuild the zip from the current repo, and make a v0.1.1 GitHub release so friends get the new look. Both need the user's go-ahead.
6. Optional ideas the user has not asked for: class color strip on target/focus frames; a custom swing timer; making the nav buttons and segmented controls rounded; recoloring the logo to the new coral.
7. End each turn by offering 2-3 directions.### 5e. World Map pins (session 9) [code, user confirmed pins show; sizes seen not confirmed]
Files: `Modules/WorldMap.lua` only (config and UI unchanged: `showFlightMasters`, `showDungeons`, `showTransport` already existed with checkboxes on page 2).
- **Flight pins:** `C_TaxiMap.GetTaxiNodesForMap`. `isUndiscovered` gives known/unknown (unknown = dim gray). Other-faction nodes are drawn too, tinted red, tooltip "Other Faction | Horde". A zone map also returns nodes from the whole continent, so only nodes with x and y inside 0 to 1 are drawn. Tooltip subtext: "Known/Unknown Flight Path | Faction".
- **Layering (the real cause of "missing" Booty Bay, Grom'gol, Sepulcher):** Blizzard pins start near frame level 2000 and town icons and quest icons sit there, so our level-4 pins were covered. `PinLevel()` asks `WorldMapFrame:GetPinFrameLevelsManager()` for the first level above `PIN_FRAME_LEVEL_SUPER_TRACKED_QUEST` (fallback 4000), so our pins draw over quest icons. Unknown layer names silently fall back to level 2000 in Blizzard code, so the code checks `mgr.definitions[layer]` first.
- **Sizes:** `FLIGHT_PIN_SIZE = 22`, `INSTANCE_PIN_SIZE = 34`, transport 14.
- **Instances:** API entrances (`GetDungeonEntrancesForMap`) list only dungeons here; they show the `description` as a third tooltip line. Raids come from the static `DUNGEON_PINS` table (no level range exists in the API). Live Forever raids (from Warcraft Tavern guides, December 2026): Barrow Deeps 10p (Mount Hyjal 70,62; Winterspring 51,47; third entrance is a portal inside Blackmaw Hold, no overworld pin), Hyjal Summit 20p (Mount Hyjal 89,32), Onyxia's Lair 40p (Dustwallow 52,77). Classic raids not in Forever (Zul'Gurub, Molten Core) were removed. Raid pins show "Raid | 10-player" through the `size` field.
- **Mount Hyjal map ID is unconfirmed:** `NAMED_MAP_PINS` matches it by name once (`ResolveNamedMaps` scans `C_Map.GetMapInfo` ids 1 to 3000) and merges into `DUNGEON_PINS`. If its pins do not show, find the real ID with `/run print(C_Map.GetBestMapForUnit("player"))` while standing in Hyjal. [untested]
- **Events:** `TAXIMAP_OPENED` and `TAXI_NODE_STATUS_CHANGED` through pcall, coalesced by `QueueRefresh` (0.1 s). Pins are cleared on map `OnHide` and at the start of each `Refresh`. No combat check (own unprotected frames). `WORLD_MAP_OPEN` is not a retail event and was not used.
- **Other installed addon with Forever data:** `ForeverDungeonJournal` (`Data/DungeonEntrances.lua` has dungeon entrance mapID, x, y; `Systems/Raids.lua` has raid names, sizes, bosses). **Several of our static dungeon coordinates disagree with it** (for example Dalaran 0.20,0.84 here vs 0.085,0.593; Drowned City 0.35,0.30 vs 0.214,0.279; Alcaz 0.77,0.17 vs 0.753,0.141; Shaper's Terrace 0.62,0.32 vs 0.481,0.061). Blackmaw Hold was corrected to 0.386,0.332. The rest are not fixed yet.

### Other design facts still in force
See section 8 (decisions). Tunables in `DarkUI.lua` [code]: `ACTION_BAR_STRENGTH 0.7`, `BORDER_THICKNESS 2`, `BAR_GAP_EXTRA 4`, `BAR_GAP_FRAMES` = MultiBarBottomLeft, MultiBarBottomRight, StanceBar, `MICRO_SIZE_BOOST 1.2`, `BUFF_BORDER_THICKNESS 2`, `STANCE_BORDER_GROW 0`, `CHAT_MENU_ICON_CROP 0.22`, `MAIL_MIN_BRIGHTNESS 0.45`, `MAIL_OUTLINE_SIZE 1.5`, `CLASS_NAME_SHADE 0.85`, `CLASS_NAME_HEIGHT 14`, `PLAYER_OUTLINE_THICKNESS 2.5`, `TRACKER_OUTLINE_THICKNESS 2`, `DIVIDER_THICKNESS 2`, `DIVIDER_PLATE_HEIGHT 14`. `BuffReminders.lua`: `ICON_GAP 8`, `OUTLINE_THICKNESS 2`, `OUTLINE_STRENGTH 0.85`.

---

## 6. Sharing and release status

### Done [user + code]
- **License:** MIT, file `LICENSE` at the repo root and a copy in `JackiesForeverSuite/LICENSE` (so it ships in the zip). Copyright line says "JackieReindeer" (a guess; the user was told and can change it). Poppins stays under its own OFL (`Media/OFL.txt`); the MIT file says so.
- **Copied-code scan:** every 3-line run of our 14 Lua files compared against 3,894 Lua/XML files in the other installed addons. Six matches, all generic WoW boilerplate (`SetMovable/EnableMouse/RegisterForDrag`, a `m:ss` formatter, a tooltip `OnEnter`). Limits: exact-match only (renamed or reworded copies are missed), and only addons installed on this machine. The origin of the session 1 baseline code is unknown.
- **GitHub release v0.1.0:** https://github.com/jackiereindeer/JackiesForeverSuite/releases/tag/v0.1.0 with the zip attached. **The zip was built before the settings restyle and the review fixes**, so friends who download it get the older dark rose settings window and the unreviewed code. A new release (v0.1.1 or similar) is needed to share the new look. Build it like this: copy `JackiesForeverSuite` to a staging folder excluding `CLAUDE.md` and `NOTES.md`, `Compress-Archive` it so the top-level folder is `JackiesForeverSuite`, then `gh release create` (needs the user's go-ahead: it publishes). The repo is public.
- **Logo:** `Branding/jfs-logo-400.png`, 400x400, rose "J" in Poppins SemiBold on charcoal with a thin rounded frame, drawn in code. It still uses the old rose accent, not the new coral; the user did not complain.

### CurseForge (in progress, user is doing it by hand)
Research summary [from CurseForge's own pages, read in session 5; summaries, not legal advice]:
- Anyone adult can make an author account (authors.curseforge.com); no application. Uploads go to moderator review (minutes to three workdays).
- No rule against AI-made addons and no AI disclosure rule, except a visible note on AI-edited showcase images that could mislead. Terms forbid copying code or design from other CurseForge mods, require that you own or have the rights to the work, and give Overwolf a hosting/distribution license.
- No external download links; donation/personal links only at the bottom of the description. Name must not contain the game name or version numbers (our name has "Forever" in it; unknown whether that counts as a game name, rename if rejected). Common rejections: generic description, bad logo (must be 400x400, not webp, not a solid color).
- Other addons for the Forever client (interface 16001) are already on CurseForge (Thicc UI, FlareUI, XE QoL Forever), so the client is supported.
- Upload API exists (token in the `X-Api-Token` header, `POST /api/projects/{id}/upload-file`), but the project must be created by hand first and a token must come from the user. Not used. Do not handle the user's token; they decided to skip it.
- User choices on the project form [user]: license **MIT**, distribution **Allow distribution to 3rd party**.
- **Unresolved:** the file upload failed with "Error uploading file". Cause unknown. Suggestions given: pick a game version first, make sure the project was created, retry/refresh, other browser, check the Network tab. The user did not report back before the session moved on. File to upload: `C:\Users\braej\Documents\JackiesForeverSuite-v0.1.0.zip` (old UI; rebuild from the repo before a real CurseForge upload).

---

## 7. Review pass (session 5): what changed and what was NOT changed

### Changed [code; untested in game, syntax-checked only]
| File | Change | Why |
|---|---|---|
| `Core/Init.lua` | Event handlers and module `OnInit`/`OnEnable` run through `pcall` and report to the normal error handler; modules start in registration order (`ipairs` over an ordered list instead of `pairs`). | One error used to stop every handler and module after it. `pairs` order was arbitrary. |
| `Modules/MacroMaker.lua` | `PickMacroName` finds a free name or the macro that already casts this spell, adding a digit if two spells share their first 16 letters. Names are cut at a letter edge (`CutAtLetterEdge`). | Real bug: "Greater Blessing of Kings" and "...of Might" both became `@Greater Blessin`, so the second click reused the first macro and cast the wrong spell. Byte cuts could split a multi-byte letter on non-English clients. |
| `Modules/TrackerBar.lua` | Completed-quest XP cached (recalculated on `QUEST_LOG_UPDATE`, `PLAYER_XP_UPDATE`, level-up, or after 10 s). Fonts and textures set only when settings change. `RequestTimePlayed` asked once per game session. `PLAYER_LEVEL_UP` resets the level timer. Reputation mode with no faction clears stale text. | The one-second ticker re-walked the quest log, reset 7 fonts and 3 textures every second. `OnEnable` runs after every loading screen, so `/played` could print to chat on every zone. |
| `Modules/CastBar.lua` | Bar range set once per cast (`SyncRange`), cast text updated every 0.05 s (`TEXT_INTERVAL`). | `string.format` ran every frame (garbage). |
| `Modules/DarkUI.lua` | `QueueApplyAll`: `ADDON_LOADED` and later loading screens fold into one run 0.5 s after the last request (first `OnEnable` still applies immediately). | `ApplyAll` ran once per loaded addon (about 60 times at login). |
| `Modules/BuffReminders.lua` | Catalog lookup indexed by name (`entryIndex`); `UNIT_AURA` coalesced with a 0.15 s timer. | Linear searches repeated per aura event. Side effect: the reminder appears up to 0.15 s later. |
| `Core/UI.lua` | Sliders no longer call their setter when they are moved to show the saved value on open (`syncing` flag). Dragging the Bar Color wheel saves immediately but restyles once (50 ms debounce). | Opening a page re-saved and re-applied every slider setting. The wheel fired a full restyle dozens of times a second. |
| `Modules/WorldMap.lua` | Hook on `WorldMapFrame.OnMapChanged` only if that method exists. | A missing method would error on every load. |

### Noticed, NOT changed (mention to the user if relevant)
- **World Map "Reveal Unexplored Areas & Map Art" does nothing:** `revealMap` is only read as a condition for tinting (`WorldMap.lua` line ~101). No reveal code exists. The checkbox is misleading. [code]
- **QoL forces game settings back:** `QoL:ApplyCVars` sets `ffxGlow` and `ffxDrunk` to 1 every login when those options are off, overriding what the player set elsewhere; `ffxDeath` and `ffxNether` are set to 0 when on but never restored. [code]
- **Auto-sell skips the reagent bag** (`for bag = 0, NUM_BAG_SLOTS or 4`). [code]
- **Window Mover Shift+right-click reset** calls Blizzard's `UpdateUIPanelPositions` from addon code, a possible taint source (flagged since session 4). [code]
- Honor cap is hard-coded 25000 in the tracker. `Config.lua` has an unused `future` table. The chat print prefix color is still purple (`9966ff`) and does not match the new palette. The `.toc` says Version 1.0.0 while the release is v0.1.0.
- `JackiesForeverSuite/CLAUDE.md` is stale: it lists only six modules and says to "return only changed functions" while this project edits files directly.
- QoL, WorldMap and WindowMover were read in session 5 but never run or debugged. The user's original complaint, "things not working", was never narrowed to specific modules. Ask.

---

## 8. Key decisions (do not re-debate)

Carried from earlier sessions [old]:
- **Names over spell IDs** for buffs; English catalog. A spell not learned (`C_Spell.GetSpellInfo(name) == nil`) is never reminded. `classBuffs` default is `{}` (merging defaults would resurrect unchecked buffs).
- **Bar/art removal uses `SetAlpha(0)`, not `Hide()`** (combat-safe).
- **Rounded outlines are a scaled copy of the button's own atlas** (`GetButtonBorder`); icon outlines are a bigger tinted copy of the icon texture.
- Micro menu scaling on `MicroMenuContainer`, alignment inside it. "Darkened Bars" = `db.darkUI.enabled`; when off, `GetDarkColor()` returns white so the art is restored. Default bar color `#2E2E38`; the user keeps setting black (there is a Blackout button).
- **Never guess frame names.** The user runs `/fstack` and sends a screenshot, or a short `/run print(...)` readout. A `/run` over 255 characters is silently cut off.
- **Verify API behavior from Blizzard's real source** (Gethe mirror, branch `live`): tree `https://api.github.com/repos/Gethe/wow-ui-source/git/trees/live?recursive=1`, files at `raw.githubusercontent.com/Gethe/wow-ui-source/live/<path>`. It tracks retail; this client may differ slightly. Old global functions are not in the generated API docs, so also check with a `/run print(FunctionName)` readout.
- **Color picker rule:** Blizzard's `ColorPickerFrame` cancels on any mouse press outside its own frames, so helper UI shown with it must be a child of `ColorPickerFrame`. Calling `SetupColorPickerAndShow` again while open re-cancels.
- **`SetStatusBarTexture` resets a StatusBar's color to white**: always set the color after the texture.
- **Edit Mode taint rule:** on Edit Mode frames (action bars, `StanceBar`, `MicroMenuContainer`, `MainStatusTrackingBarContainer`, swing timer bars) call `SetPointBase`, `SetScaleBase`, `SetShownBase` when they exist, never the overriding `SetPoint/SetScale/SetShown`. Plain texture and color calls are safe. Broke the main action bar in session 3 (`ADDON_ACTION_BLOCKED ... MainActionBar:SetPointBase()`).
- BugGrabber errors can be read from `C:\Program Files (x86)\World of Warcraft\_forever_\WTF\Account\54628131#1\SavedVariables\!BugGrabber.lua` (written on `/reload` or logout). `Logs\taint.log` was empty in this client.
- **Swing timer is a reskin of Blizzard's bars**, not a custom bar. Blizzard owns position, size and visibility (Edit Mode). `PLAYER_SWING` is readable if a custom bar is ever wanted.
- **Cast bar replaces Blizzard's by event removal only** (`SetBlizzardBarHidden` unregisters the events; no Show/Hide/SetPoint on Blizzard's frame). Blizzard's `STANDARD_TEXT_FONT` for in-game bars, Poppins only in the settings window.
- **Window Mover is always on** (forced in `OnInit`), no settings page. Its "keep panels open" feature was deleted because it wrote into `UIPanelWindows` (taint).
- **Mouseover macro design:** body `#showtooltip` + `/cast [@mouseover,help,nodead][] <Spell>`, name `"@" .. spell` cut to 16, icon `INV_MISC_QUESTIONMARK`; spell list = learned, non-passive, helpful, and has a range. Out of combat only.
- **Buff groups mean pick-one** (`group` in `BuffCatalog.lua`). Buffs from other players count.
- **Login message on every fresh login** ("Thanks for using Jackie's Forever Suite! Type /jfs to open the settings."), not after `/reload`.
- Tracker bar font 15 (migration via `layoutVersion` 4). Class color strip, player frame outline, dividers, dragon: see `DarkUI.lua`.

New in session 5:
- **Palette:** warm chocolate and coral with candy-red accents, dark theme. Not light (too bright), not wine (read as purple). Moderate rounded corners, not cartoony.
- **`/reindeer` is a hidden easter egg**: still registered, not shown in the footer, the Blizzard options panel, or any message.
- **Standing "no" list from the user:** no emojis, no art or AI art, no furry theming, no friendlier wording on labels, no help text.
- **Chat background uses Blizzard's own functions** and restores the original on turning Darkened Bars off.
- Review changes favor safety (pcall, caching, debouncing) over restructuring; nothing was rewritten wholesale.

---

## 9. Technical context

### Stack [code]
Lua 5.1 (WoW flavor), no libraries, no Ace3. Files are mostly CRLF; some (git warned about `CastBar.lua` and `MacroMaker.lua` in session 5; earlier notes also list `BuffCatalog.lua`, `SwingTimer.lua`, `HANDOFF.md`) are LF in the working copy. Git warns about conversion; harmless. Python is not installed; use PowerShell, Bash or Node. `Compress-Archive` in PowerShell 7 writes forward-slash zip paths (checked in session 5).

### File structure (`JackiesForeverSuite/`) [code]
```
JackiesForeverSuite.toc     Interface 16001, SavedVariables: JackiesForeverSuiteDB
THIRD_PARTY.txt             MIT notice for the copied trainer data (must ship, see 5g)
CLAUDE.md                   project rules (stale, see section 7)
NOTES.md                    mostly unused checklist
LICENSE                     MIT
Core/Init.lua               ns, event bus (pcall protected), module registry (ordered), DB helpers
Core/Config.lua             ns.defaults
Core/BuffCatalog.lua        per-class buff list (44 entries use a group)
Core/TrainingData.lua       generated class trainer table (spell ID, level, cost, prerequisites) and trainer factions
Core/UI.lua                 settings window, /jfs, /reindeer, login message, Blizzard options panel button
Media/                      Poppins-Regular.ttf, Poppins-SemiBold.ttf, OFL.txt, RoundBar.tga (cast/swing bars), Round.tga (settings window corners)
Modules/                    QoL, WorldMap, TrackerBar, DarkUI, WindowMover, BuffReminders, MacroMaker, SwingTimer, SealTwister, DotCalculator, BetterFishing, TrainingTab, CastBar, FutureHooks
```
Repo root also holds `HANDOFF.md`, `LICENSE`, `Branding/`, `tools/`, `.gitignore`. Load order is the `.toc` order (Init, Config, BuffCatalog, TrainingData, UI, then modules; `TrainingData` must load before `TrainingTab`).

### Architecture [code]
`local addonName, ns = ...` in every file. `ns:RegisterEvent(event, fn)`; `ns:RegisterModule(key, table)` (calls `OnInit` on our `ADDON_LOADED` after defaults merge, `OnEnable` on every `PLAYER_ENTERING_WORLD`, which fires after every loading screen, so `OnEnable` must be safe to repeat); `ns:GetDB()`; `ns:IsCombatLocked()`; `ns:SafeValue(v)` (nil if a secret value); `ns:Print(msg)`. `MergeDefaults` fills missing settings from `ns.defaults` without removing unknown keys.

### Defaults (`Core/Config.lua`) [code]
```lua
tracker = { enabled = true, mode = "XP", locked = false, layoutVersion = 4, width = 640, height = 30,
    fontSize = 15, fontOutline = "OUTLINE", texture = "Flat", hideBlizzardXP = true, autoHideMaxXP = false,
    autoSwitchMaxLevel = false, selectedFaction = "", point = "BOTTOM", relPoint = "BOTTOM", x = 0, y = 45 },
darkUI = { enabled = true, color = {0.18, 0.18, 0.22}, flatBars = true, classPortraits = true, hideHotkeys = false,
    hideMacroText = false, hideGryphons = false, classColorFrames = true, eliteDragon = "none" },
buffReminders = { enabled = true, iconSize = 44, point = "CENTER", relPoint = "CENTER", x = 0, y = 120, classBuffs = {} },
swingTimer = { darkStyle = true, style = "dark", color = {0.68, 0.16, 0.16} },
sealTwister = { enabled = true, requireTalent = false, glowThreshold = 3, redFlash = false },
betterFishing = { key = "", softInteract = true },
castBar = { enabled = true, unlocked = false, style = "classic", showLatency = true,
    color = {0.95, 0.75, 0.15}, point = "CENTER", relPoint = "CENTER", x = 0, y = -180 },
windowMover = { enabled = true }, macroMaker = { perCharacter = true, afterCreate = "cursor" },
qol = {...}, worldMap = {...}, future = {...unused}
```
The user's saved values differ (for example tracker width 900, height 40, cast bar style "rounded", dark UI color often black) [old]. Saved variables file: `...\_forever_\WTF\Account\54628131#1\SavedVariables\JackiesForeverSuite.lua` (rewritten only on `/reload` or logout). **Their "double the default" or "25%" words are relative to what they see on screen; check saved variables before changing a default.**

### Verified frame names (from the user's `/fstack` screenshots) [old]
Session 1: `MainActionBar` (`.BorderArt`, `.EndCaps`), `ActionButton1-12` (`.IconMask`, `.SlotBackground`, `NormalTexture`), `MicroMenuContainer` > `MicroMenu`, `BagsBar` and bag buttons, `MinimapCluster`, `PlayerSpellsFrame`, `CommunitiesFrame`, `LFGListingFrame`, `CollectionsJournal`, `LegacySystemFrame`, `WorldMapFrame.BorderFrame.NineSlice`, `ObjectiveTrackerFrame`, `BuffFrame.AuraContainer`.
Session 2: chat (`ChatFrame1Background`, `ChatFrame1EditBox`, `ChatFrame1Tab` with `.ActiveMiddle`/`.Middle`, `ChatFrameChannelButton`, `ChatFrameMenuButton`, `QuickJoinToastButton`), minimap (`MinimapCluster.ZoneTextButton`, `MiniMapMailIcon`, the unnamed day/night child found by atlas `UI-HUD-Minimap-DayCycle`, `LibDBIcon10_*`), player frame (`PlayerFrame.PlayerFrameContainer.FrameTexture`, `PlayerFrame.PlayerFrameContent.PlayerFrameContentMain` with `ManaBarArea`), color picker (`ColorPickerFrame.Content.ColorPicker`, `.Content.HexBox`, `.Footer.OkayButton/CancelButton`).
Session 3: `StanceButton1` regions (30x30, `NormalTexture` atlas `UI-HUD-ActionBar-IconFrame-AddRow` 35x35 on OVERLAY), swing timer frames `SwingTimerMainHandFrame/OffHandFrame/RangedFrame` (`.Background`, `.Border`, `.StatusBar` with `.Pip`, `.TypeLabel`, `.TimeLabel`, `.barTexture`), `PLAYER_SWING` event (values not secret), macro APIs present (`CreateMacro`, `PickupMacro`, `GetNumMacros`, `C_Spell.IsSpellHelpful`).
Session 9 (read from the installed WhatsTraining addon, not a screenshot): the spellbook is `PlayerSpellsFrame.SpellBookFrame`, load-on-demand with `Blizzard_PlayerSpells`; the round portrait on the top left of `PlayerSpellsFrame` draws over anything placed there. Native tab system is on the book (`PagedSpellsFrame`, `SearchBox`, `SettingsDropdown`).
Session 4 player frame geometry from `/run` readouts: `PlayerFrame_GetHealthBarContainer()` 124x15, `ManaBarArea.ManaBar` 124x9 directly under, `FrameTexture` 198x71.

---

## 10. Status: what is confirmed and what is not

### Confirmed by the user [user]
- Settings window: rounded corners seen, chocolate/coral palette "better", candy-cane stripe and details "cute" (session 5). Footer change, XP text move, chat background: not yet seen.
- Poppins renders in the settings window (session 3 screenshot).
- Cast bar works (the Rounded style was the one seen); latency slit shows (30 ms world latency made it a thin sliver).
- Stance outline "looks much better and persists". Swing timer dark reskin applied ("looks good", textured crimson version since requested, not confirmed). Mouseover Macros page loads and the spell dropdown lists spells.
- Class color strip behind the player name was seen and liked (shade later raised to 0.85, unconfirmed). Quest XP layer amber on the tracker bar (screenshot).
- Implied only: the action bar combat fix (user never reported the bars vanishing again).

### Untested in game (written, deployed, never confirmed) [untested]
Session 10: all of section 5h (the window and key capture, the cast on the saved key, the switch to `INTERACTTARGET` while the bobber is out, release on Stop, Clear and combat, the CVar backup and restore). The user said "ok cool" after the summary but had not run it yet.
Session 9: section 5f (flight path pins, taxi refresh, possible doubled pins) and the remaining unverified parts of 5g (Honored discount, rank text, level-up refresh, Revered/Exalted discount). The user did see the tab open, list Available Now, and the Total line, and called it good.
Session 8: all of section 5e (the module has never run: nameplate bar lookup, tick learning from the combat log, whether `COMBAT_LOG_EVENT_UNFILTERED` is readable or secret in this client, `HARMFUL|PLAYER` aura filter, block placement and clamping, skull, settings page). Also section 5d beyond the CVar reading 1 (sparkles visible on quest objects, restore on untick, combat deferral, whether a full restart is needed).
Session 7: all of section 5c (rank flyout and whether ranks exist, Highest Rank button, Help/Harm and Named Target gating, Put on cursor, combo window rows and trash buttons, bag item list, GCD warning, button look).
Session 6: Seal Twister on real Echo auras (the icon row itself was seen with `/jfsseal test`; the Settings page controls, glow threshold, red flash and the talent/spec gating were not reported on); `/jfsseal` buff list.
Session 5: everything in section 7's "Changed" table; the chat background; footer text and bold font; XP bottom text drop; button hover glow; the last palette values exactly as listed (the user saw earlier iterations and the final one only through the stripe/detail request).
Session 4 visuals (unconfirmed): Classic, Dark Blizzard and Slim cast bar styles; crafting queue timer (depends on `C_TradeSkillUI.GetRemainingRecasts` existing in this client); interrupt look; latency ms text placement; swing timer fill color wheel and styles; player frame outline (8 offset copies), dividers (5 lines), dragon (flip and offsets are guesses); buff icon and reminder outlines (tinted rounded copy); tracker bar dark outline; Window Mover taint fix (needs a clean `!BugGrabber.lua` after play).
Session 3 and older (unconfirmed): one icon per missing buff, Shift+drag moves the row; pick-one groups on the Buffs tab; `/jfs` combat lock; Mouseover Macros create/cursor/window/duplicate/cast; Bar Color wheel class buttons and Blackout button (fixed three times, last fix unconfirmed); micro menu alignment; mail icon, day/night dial, chat tabs/edit box/side buttons, zone header, LibDBIcon rings; Buffs tab spell icons; escape closes `/reindeer`.

### Removed or abandoned [old]
Chat background locking via our own texture lock (session 2; replaced in session 5 by Blizzard's own setter). Black square behind bag icons ("honestly its fine"). Stance icon trim and the flat square stance outline. Swing timer as a fully custom bar. The "Windows" settings page and `noAutoClose`. "Cycle Watched Faction" button and two max-level tracker checkboxes (their code and defaults remain).

---

## 11. Preferences and working style

Global rules from the user's `CLAUDE.md` [code, loaded each session]: no emojis; no praise openers; avoid "I think/I feel/I believe", "I'm excited/happy to", the "That's not X, it's Y" frame and "honestly"; no comments on the user's emotional state; no padding; take a clear position when asked and give the strongest counter-argument; honesty first (say "I don't know", own mistakes briefly and wait for confirmation before fixing); a bad idea gets one explanation and an alternative, and after the user insists and confirms it is done with no more commentary; answer first, then explanation; complex steps one at a time; tables only for 4+ items; bold only the single key takeaway; the user is new to coding, so explain terms with analogies; after a finished task offer 2-3 next directions, no tangents mid-task; mention a spotted bug briefly and wait; address them as "you"; contractions and short sentences. Pronouns: use they/them when unknown.

Observed in sessions [old unless marked]:
- Dictates visual requests loosely ("thicker", "weird rectangle", "like Fortnite", "child like", "too bright"). Interpret, state the interpretation in one line, change one thing, expose one constant to nudge. After two wrong guesses in a row stop and ask for a readout or screenshot.
- Gets frustrated when a fix does not match what they saw ("you're not listening"). Then stop theorizing, read the real source or get a readout, and name the actual cause.
- "Is this possible?" means answer and list risks before any code.
- When unsure ("idk, do whatever you think") pick one, say why in a sentence, and build it. They are fine with that.
- Session 5: wants plain, step-by-step explanations with no assumed knowledge (they said so bluntly when asking about the license and the installs). One install command per step, in its own code block. Explained legal and licensing topics in everyday words and said they are not legal advice.
- Ask before downloading anything (the Poppins download in session 2, luaparse in session 5, both explained first). Explain the legality plainly.
- Interruptions: do the interruption, say you are returning to the original task, finish it. They also message mid-task; read the new message before continuing.
- Session 5: they asked to be told about permissions ("do you need me to approve anything else"). Answer directly whether they can leave.
- No pushing to GitHub, no publishing a release, and no commits unless they say so. In session 5 they said "go" to the release, and "commit locally and push it to github" for the final batch. Each of those approvals covered only that action.
- Dev loop: edit in the repo, deploy with robocopy, give a short summary with "what to check", wait for a screenshot or report. Fresh user language: "cute", "bright", "too modern". Their fursona palette exists as mood context only.
- Model advice already given: Sonnet 5.5 at Medium effort for coding, Opus only for a bug Sonnet fails twice, fresh chat per bug, send exact error text.
- Session 5 end [user]: the user also uses a Gemini agent (desktop app) to scope and plan features before bringing them here. Some requests may arrive as Gemini-written prompts or specs. Treat them as the user's request, but check any API, frame or event name in them against the source or a `/run` readout (decision: never guess frame names). A bundle of the addon for Gemini was made as `JackiesForeverSuite_bundle.txt` in the repo root; it is a throwaway upload file, not part of the addon, and must not be committed.
- Session 5 end [user]: the user wants to be kept in the loop while work happens. Say what you are about to do and what you found in a few short plain sentences between tool calls (no line before every file, no long narration). Name surprises and unverified guesses as they come up, not only in the final summary. Do not burn tokens on filler.
- Player facts: Paladin around level 36 [old]. Installed addons include BugSack/BugGrabber, EasyExperienceBar, PallyPower, Leatrix_Plus, Auctioneer suite, Polestar, RXPGuides, TomTom, WhatsTraining.

---

## 12. Next steps

0d. **BetterFishing:** the user does a full game restart (new `.lua` file), runs `/jfs fishing`, binds Spacebar, starts fishing at water, casts and loots on the same key, then clicks Stop and confirms Spacebar jumps; also pulls a mob while fishing and confirms Space jumps and the button reads Start. If the bobber is not interacted with, try the `SoftTargetInteractRange` and `SoftTargetInteractArc` CVars, or read `UnitChannelInfo("player")` during a cast with `/run print(UnitChannelInfo("player"))`. If the key casts twice, change the `RegisterForClicks` line in `EnsureFrames`. Check BugSack and the `ADDON_ACTION_BLOCKED` popup for `JFSFishingOwner`.
0c. **Spells I Can Learn tab:** user-confirmed working. Still to check: the cost with and without Honored, a level-up while the panel is open, and BugSack. Ideas the user has not asked for: a total for Coming Soon and Later, rounded corners to match the settings window, a Collapse button per section.
0b. **DoT Calculator:** the user restarts the game, lets a DoT tick, runs `/jfsdot` and reports the output (bars found, learned spells, estimate). If the nameplate bar is not found, get the real path with `/fstack` on a nameplate and fix `ResolvePlateBar`. If nothing is learned, check whether the combat log returns secret values (`/run print(issecretvalue and issecretvalue(select(2, CombatLogGetCurrentEventInfo())))` after a combat event).
0a. **Macros:** the user /reloads and checks section 5c. If the rank flyout never shows, run a readout of `C_SpellBook.GetSpellBookItemInfo(...).subName` for a spell with ranks. If the GCD warning never fires, check `/run print(GetSpellBaseCooldown(<spellID>))`. If the item list is empty, check `C_Item.GetItemSpell`.
0. **Seal Twister:** when the user reaches level 40 with the talent, run `/jfsseal` while an Echo is saved, send the real aura names, fix `ECHO_NAMES`, then check Require Talent on and off. Also check the spec index and spec API (`/run print(GetSpecialization and GetSpecialization())`). Commit when the user says so.
1. User runs a full game restart if they have not since `Round.tga` was added, then `/reload`, then checks: the chat background goes black when Darkened Bars is on and returns when it is off; the settings footer; the XP text distance; the buttons' hover glow. They send screenshots.
2. Read `!BugGrabber.lua` for errors naming JackiesForeverSuite (especially anything from the new `Init.lua` error wrapper, `PickMacroName`, the tracker caching, and `FCF_SetWindowColor`).
3. Work through the "Untested" list in section 10 in small batches, one fix at a time.
4. Ask the user which modules are still "not working" (QoL, WorldMap, WindowMover were never debugged), and whether to fix or remove the World Map "Reveal" checkbox, which does nothing.
5. Finish CurseForge: find out why the upload failed (ask for the Network tab response), rebuild the zip from the current repo, and make a v0.1.1 GitHub release so friends get the new look. Both need the user's go-ahead.
6. Optional ideas the user has not asked for: class color strip on target/focus frames; a custom swing timer; making the nav buttons and segmented controls rounded; recoloring the logo to the new coral.
7. End each turn by offering 2-3 directions.
