# JackiesForeverSuite - Handoff Document

Updated 2026-12-18, session 19. Read this fully before touching anything.

**Keep this document current [user, session 16]: whenever a new chat does more bug fixes, update this handoff before the session ends (top summary, test status, the matching section 5 entry, git and release state, next steps).**

Session 13 rebuilt the look of every window the addon draws (the user's "candy-cane cute" restyle spec, section 5l) and fixed a run of small in-game requests (5m to 5p). Session 14 fixed the cast bar text and the class icon portraits (5q) and released v0.3.1. Session 15 removed the bottom bar gap, kept the minimap sun/moon visible, fixed the fishing combat key release, renamed BetterFishing to Fishing Enhancer (5r), added and fixed dungeon entrance pins (5f), released v0.3.2, then darkened the bag windows (5j) and released **v0.3.3** (section 6). Session 16 gave the Krol'dok Stronghold pin its level (40-47, 5f). Session 17 fixed the two live BugSack errors: Seal Twister reading buffs in combat (5b) and the DoT Calculator asking for the forbidden combat log (5e). Session 18 added the Seal Reminder, Well Fed and Well-Rested reminders with a food picker, square icon pickers, and a fix so buff reminders work in combat (5s), and released **v0.4.0**: everything is committed and pushed to GitHub, the GitHub release page is up with the zip, and the zip was given for CurseForge (section 6). Then **v0.4.1**: the Well Fed reminder turns invisible during combat (5s), pushed and released on GitHub only. The user decided not to upload 0.4.1 to CurseForge. Session 19 restored the in-game copy (it had been overwritten with v0.4.0) and added "Turn Off in Cities" to the Buff Reminders page (5t), released as **v0.4.2**: committed, pushed, and the zip and changelog given for CurseForge. No GitHub release page was made for 0.4.2 (not asked).

**Test status [user, end of session 18]: everything in the addon has been tested in game and works, except Seal Twisting (5b), which waits for the user's Paladin to reach level 40. The v0.4.1 change (Well Fed hides in combat) and the session 19 "Turn Off in Cities" checkbox (5t) are [untested].**

**Next chat: new features, or Seal Twisting once the Paladin is level 40.**

**CurseForge: the v0.4.2 zip and changelog were given to the user (session 19). The changelog covers the v0.4.1 change too, since 0.4.1 was never uploaded there.**

`JackiesForeverSuite_bundle.txt` in the repo root is an untracked upload file for Gemini: never commit it. Several chats sometimes work in this folder at once, so run `git status` first and ask before committing anything you did not write.

## 0. How to trust this document

Every claim carries a tag:

- **[code]** Read in the source (session 11 full review, or written in session 13). The code is still the final word.
- **[user]** The user said it or a screenshot showed it.
- **[old]** Carried over, not re-checked recently. A lead; verify before relying on it.
- **[untested]** Written and deployed, never seen working in game.

Nothing can be run here: there is no WoW and no Lua interpreter. `tools/check-lua.js` (section 4) checks syntax, accidental global writes and locals used before declaration. All files passed after the last edit of session 13. That proves the files parse, not that they work. It does not catch misspelled global reads; in session 13 these were listed with a small luaparse script (every `Identifier` with `isLocal === false`) and checked by eye.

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
| 10 | FishingEnhancer and the `/jfs fishing` window (5h) |
| 11 | Full review and cleanup (section 3), Fishing settings page (5i), more dark panels (5j), release v0.2.0 |
| 12 | Quick Keybind button (5k) |
| 13 | Candy-cane restyle of all our windows (5l), Spells I Can Learn restyle and spec icons (5g), buff reminders hide when dead or rebuffed in combat (5m), tracker short numbers and reload-proof session (5n), other-faction flight paths hidden (5o), `/jfs` in combat opens after combat (5p), release v0.3.0 |
| 14 | Cast bar display text and Class Icon Portraits fix (5q), release v0.3.1; user confirmed the whole addon works in game |
| 15 | Bar gap removed (bars belong to Edit Mode), sun/moon stays visible, fishing combat key fix, BetterFishing renamed Fishing Enhancer (5r), all dungeon entrance pins (5f), release v0.3.2; dark bag windows (5j), release v0.3.3 |
| 16 | Dungeon pins confirmed in game, Krol'dok Stronghold level 40-47 (5f); local commit only |
| 17 | BugSack cleanup: Seal Twister reads Echoes by name (5b), DoT Calculator stops asking for the combat log (5e); local commit only |
| 18 | Seal Reminder, Well Fed and Well-Rested reminders with a food picker, icon pickers, buff reminders combat fix (5s); release v0.4.0 (pushed, GitHub release, zip for CurseForge) |
| 19 | "Turn Off in Cities" for Buff Reminders (5t); version 0.4.2 (pushed, zip for CurseForge) |

Modules, one file each in `Modules/` [code]: QoL, WorldMap, TrackerBar, DarkUI, WindowMover, BuffReminders, MacroMaker, SwingTimer, SealTwister, SealReminder, DotCalculator, FishingEnhancer, TrainingTab, CastBar. The settings window opens with `/jfs` (advertised) or `/reindeer` (hidden easter egg). In combat `/jfs` says it will open when combat ends and then opens; the window can always be closed. `/jfs fishing` opens the fishing window.

The client is a modern retail-style engine (`NineSlice`, `MainActionBar`, `C_Spell`, `C_UnitAuras`, mask textures assumed) with Classic-era content [old].

---

## 2. Locations, git, deploy

| What | Path |
|---|---|
| Working repo (edit here) | `C:\Users\braej\Documents\JackiesForeverSuiteRepo` (branch `main`, remote `origin` = `https://github.com/jackiereindeer/JackiesForeverSuite.git`, public) |
| Addon source in the repo | `...\JackiesForeverSuiteRepo\JackiesForeverSuite\` |
| In-game copy (what WoW loads) | `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\JackiesForeverSuite\` |
| Old duplicate, stale, ignore [old] | `C:\Users\braej\Documents\JackiesForeverSuite` |
| Release zip v0.4.2 (session 19, for CurseForge) | `C:\Users\braej\Documents\JackiesForeverSuite-v0.4.2.zip` |
| Older zips | `C:\Users\braej\Documents\JackiesForeverSuite-v0.4.1.zip`, `-v0.4.0.zip`, `-v0.3.3.zip`, `-v0.3.2.zip`, `-v0.3.1.zip`, `-v0.3.0.zip`, `-v0.2.0.zip`, `-v0.1.0.zip` |
| Restyle spec (session 13) | `Branding\restyle-spec\MASTER_PROMPT.md`, `Reference_Mockup.html` (original zip: the user's OneDrive Screenshots folder) |
| Old logo (not used in game) | `Branding\jfs-logo-400.png` |

Other addons live next to ours in the AddOns folder (BugSack, PallyPower, Leatrix_Plus, Polestar, WhatsTraining, ForeverDungeonJournal and more). They are readable references. Polestar is GPL-3.0: do not copy from it (this repo is MIT).

### Deploy step (after EVERY edit; WoW reads the Program Files copy)
```powershell
$src='C:\Users\braej\Documents\JackiesForeverSuiteRepo\JackiesForeverSuite'; $dst='C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\JackiesForeverSuite'; robocopy $src $dst /E /XF CLAUDE.md NOTES.md /NJH /NJS /NP
```
Robocopy exit codes 0 to 3 are success (1 = files copied, 2 = extra files in the target, 3 = both). Robocopy never deletes: a file removed from the repo must also be deleted from the AddOns folder by hand (done for `Media/Round.tga` in session 13). The user then runs `/reload`. **Since session 15 the user installs the addon from CurseForge, which unpacks into this same folder.** A deploy overwrites the CurseForge copy (fine for testing), and the CurseForge app may put its own version back on its next update; if a deployed fix does not show in game, check that first. **New or removed files in the `.toc`, new fonts and new media are only noticed after a full game restart.**

### Git
Run `git log --oneline -10` for the real list. At the end of session 18 local `main` and `origin/main` match: sessions 16, 17 and 18 and the v0.4.0 version bump are pushed (the user approved this push in session 18).

**Standing rule: commit and push only when the user says so.** "Commit" or "push locally" means a local commit; "push" or "push to GitHub" means GitHub. Each approval covers that one action.

PowerShell gotcha: `git commit -F - @'...'@` does not work. Use the Bash tool with a heredoc, or write the message to a scratchpad file and use `git commit -F <file>`.

GitHub CLI: `gh` is installed and signed in as `jackiereindeer`. In a fresh PowerShell run `$env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')` first or `gh` is not found.

### Editing tips from session 13
Large multi-line edits were done with a small Node script (`rep.js` in the scratchpad: each old text must occur exactly once; CRLF handled). In JavaScript template strings `\\` collapses to one backslash, which broke a Lua texture path once; use `String.raw` or check paths afterwards (`grep -rnE '"Interface\\[A-Za-z]'` must find nothing). Shell-quoted `node -e '...'` breaks on apostrophes in comments; put scripts in files.

### Building a release zip
Copy `JackiesForeverSuite` to a staging folder without `CLAUDE.md` and `NOTES.md`, then `Compress-Archive` the staging folder so the zip's top-level folder is `JackiesForeverSuite`. PowerShell 7 writes forward-slash zip paths (checked in session 5). A GitHub release (`gh release create`) publishes, so it needs the user's go-ahead.

---

## 3. History of reviews

**Session 11 full review [code]:** every Lua file was read. Main fixes: QoL CVars are backed up and restored (`ManageCVar`, `db.qol.cvarBackup`/`cvarSet`), tracker currency and reputation lookups are cached, WorldMap pin level is worked out once per refresh, DotCalculator and SealTwister skip work they don't need, dead code and the `FutureHooks` module removed, `.toc` notes updated, chat prefix coral `E6805E`. Left alone on purpose: auto-sell skipping the reagent bag (not a bug), Window Mover's Shift+right-click reset (possible taint, user says it works), Flat Status Bar Textures needing `/reload` to undo, Honor cap hard-coded at 25000.

**Session 11 changes:** confirmed working in game in session 14 [user].

---

## 4. Tools

- `tools/check-lua.js`: setup once with `cd tools; npm install luaparse` (Node.js is installed; `node_modules` and package files are git-ignored). Run from the repo root: `node tools/check-lua.js JackiesForeverSuite`. Prints `all files OK` or SYNTAX, GLOBAL (missing `local`) or ORDER (local used before declaration) problems. Allowed globals are the `SLASH_*` names in `ALLOWED_GLOBAL_WRITES`; add new slash command globals there.
- `tools/gen-map-overlays.js`: rebuilds `Core/MapOverlayData.lua` after a client update (section 5f).

---

## 5. Current design and behavior

### Settings window structure [code]
`Core/UI.lua`. Window 960x720, sidebar 232, page content from x 280, two columns 306 wide (`COL_W`; the right column starts at `COL2` = 334). Nine pages: 1 Quality of Life, 2 World Map, 3 Tracker Bar, 4 Dark UI, 5 Buff Reminders, 6 Macros, 7 Swing Timer (also Cast Bar and Seal Twisting), 8 DoT Calculator, 9 Fishing. **Do not add help or description text** (the user removed it on purpose). **Do not reword labels or add friendly wording** (the user said "absolutely not").

Helpers (all in `Core/UI.lua`, see 5l for how they draw): `RoundRect`, `Pill`, `Circle`, `Fill`, `AddMask`, `StripeTexture`, `FitStripes`, `StripedPill`, `AddDots`, `AddBox`, `Text`, `CreateSection`, `CreateCloseButton`, `CreateCheckbox`, `CreateButton` (`primary` flag kept but no longer changes the look), `RestyleButton`, `SetButtonEnabled`, `CreateSegmented`, `CreateSlider`, `CreateInput`, `CreateSwatch`, `CreateColorRow`, `HexOf`, `CreateDropdown`, `StyleSmallWindow`, `CreateSpellPicker`, `CreateNavButton`, `SelectTab`. Page coordinates are relative to the page panel, x right, y negative downward. Shared with modules as `ns.Style` (colors `C`, shape helpers, `CreateButton`, `RestyleButton`, dot tables, texture paths).

### 5l. Candy-cane restyle (session 13) [code, user confirmed in game]
Spec from the user's restyle zip (`Branding/restyle-spec/`: master prompt and `Reference_Mockup.html`, the approved Quality of Life page). Spec rules that stay in force:
- **Jackie's logo (`Media/Logo.tga`, 512x512, commissioned art by @slushiekins) is used exactly as provided, only sized (96x96 in the sidebar).** Never redraw, edit, recolor, upscale or extend it; no other mascots, ears, paw prints or AI art. Cuteness comes from colors, shapes, stripes and dots only. Both LICENSE files say the logo is not MIT (all rights reserved). The Spells I Can Learn panel has no logo (user's choice).
- Visual only: no change to what settings do or to saved variables.
- Every button is a candy button; all windows use the same building blocks; no per-page styles.

How it is built:
- **Colors:** table `C` built with `Hex("RRGGBB")` from the spec (chocolate `4A2A25`, outline `2E1A17`, cream page `FBF1E4`, candy red `D9262E`, dark red `B81E27`, deep red `96141B`, coral `E8836A`, peach dots, text `3A211D`, muted `7A4E43`, track `F1DCC8`, box fill `FFFDF8`, box edge `B98A73`). Old key names `accent`, `border`, `surface`, `hover` are aliases.
- **Shapes:** `RoundRect(frame, opts)` = four quarter circles of `Media/Circle.tga` plus three white strips, tinted with `SetVertexColor` (any radius, any size; `square = { tr = true }` keeps corners square). `Pill` = radius half the height (set the frame's height first). Shape objects have `SetColor`, `Show`, `Hide`; `Fill` takes shapes or plain textures. `AddBox(frame, fill, border, radius, thickness)` = outline shape plus inset fill shape.
- **Stripes:** `Media/StripeTile.tga` with `SetTexture(file, "REPEAT", "REPEAT")` and coordinates from `FitStripes` so stripes keep their size (`STRIPE_TILE_SMALL = 28`, `STRIPE_TILE_BIG = 40`). `StripedPill` makes round caps with mask textures (`AddMask`, `CreateMaskTexture`); without mask support the caps stay square.
- **Window:** 26 px corners, 3 px outline, two faint shadow layers, cream page, peach polka dots (`AddDots`, 18% page, 35% sidebar), coral top trim with `ScallopH` scallops (its right end follows the rounded corner using the top 14 rows of a quarter circle), `ScallopV` seam between sidebar and page, round red close button (cream ring, dark red outer ring, the multiplication sign).
- **Sidebar:** logo, "JACKIE'S", "Forever Suite", nine pill nav rows (37 px) with a game icon (rounded by a mask, dark outline; paths in `PAGES`), selected row = cream pill with bold dark red text and a stripe dot. Quick Keybind and Reload UI candy buttons, "/jfs" footer.
- **Page title:** stripe ribbon (16 px, dark red outline) with a cream pill (3 px dark red border) holding the page name in Fredoka Bold 28; its width follows the text in `SelectTab`.
- **Controls:** checkbox 22 px rounded, checked = red stripes clipped by a `Media/RoundRect.tga` mask, deep red border, top shine, tiny shadow. Candy buttons: deep red bottom edge, darker lower body, lighter top capsule, 1 px white shine, shadow; hover brightens; disabled = tan. Segmented toggles: pill track, glossy red pill on the selected option, widths follow the text. Slider: 12 px track, striped fill with dark red outline, 24 px cream knob with dark red ring on its own frame over an invisible thumb. Inputs, dropdowns, spell pickers and lists: cream rounded boxes, thin `B98A73` border that turns red on hover or focus.
- **Fonts:** Fredoka SemiBold/Bold (titles, buttons) and Nunito SemiBold/Bold (body) in `Fonts/` with `OFL-Fredoka.txt` and `OFL-Nunito.txt` (must ship). Fredoka from `github.com/googlefonts/Fredoka-One` (gh-pages, `fonts/ttf`); Nunito from `google/fonts` commit `57661967` (Nov 2020, the last with single-weight files; current Google files are variable fonts, which WoW can't pick a weight from). If a font fails to load, `MakeFont` falls back to Poppins (`Media/`, kept only for this) and a chat line says so at login.
- **Small windows** (`StyleSmallWindow`): Cooldown Combo (460 wide) and Fishing (300x188) use the cream box with dark outline, Fredoka title and the round close button.
- **Known gaps against the spec:** no letter spacing (WoW font strings have none); button gradient is two flat tones; no logo shadow (a tinted copy would count as recoloring the art).
- **Risks that were checked in game and turned out fine [user, session 14]:** hairline seams between shape pieces at some UI scales; `CreateMaskTexture` support (if missing: square stripe caps and icons); the nine sidebar icon paths (green question mark = wrong path); the multiplication sign glyph; long checkbox labels reaching the right column (QoL "Fast Quest Accept / Complete / Skip Gossip" next to "Hold to pause").

### Chat background (`DarkUI:ApplyChatBackground`) [code]
While Darkened Bars is on, each chat window not already black and opaque gets `FCF_SetWindowColor(frame, 0, 0, 0)` and `FCF_SetWindowAlpha(frame, 1)`. The original color and alpha are saved once in `db.darkUI.chatBackup[id]` and restored when Darkened Bars is turned off, only if the window is still the black we set.

### 5b. Seal Twister (session 6) [code]
`Modules/SealTwister.lua`. Defaults `ns.defaults.sealTwister`: `enabled = true`, `requireTalent = false` (any Paladin), `glowThreshold = 3`, `redFlash = false`. Settings at the bottom of the Swing Timer page.
- Up to 3 icons (22 px) in our own frame under `SwingTimerMainHandFrame` (screen center fallback). One icon per stack of an aura named in `ECHO_NAMES`. Glow is an engine alpha animation. Refresh is event driven, coalesced 0.1 s.
- **Reading (session 17) [user: no errors in 5 hours of play]:** each name in `ECHO_NAMES` is looked up with `C_UnitAuras.GetAuraDataBySpellName` inside `pcall`. The old loop over `GetAuraDataByIndex` errored on every aura change in combat ("Auras cannot be accessed when secret while tainted", 429 times). If `applications` is secret in combat a stack counts as 1, so 3 stacks of one aura could show 1 icon [untested]. `/jfsseal` still lists by index, in `pcall`, and prints that buffs can't be read in combat. **Session 18 finding:** in combat the name lookup returns nil even when the buff is up (section 7), so the Echo icons probably never show in combat. Once the real Echo names are known, follow them from casts like the Seal Reminder does (5s) [untested].
- Gating: Paladin; with `requireTalent`, also spec index 3 (Retribution) and a learned spell from `ECHO_NAMES`.
- `/jfsseal` lists your buffs (watched marked `*`); `/jfsseal test N` shows N fake Echoes.
- **`ECHO_NAMES = { "Unsealed Wrath", "Twist of Light" }` is an unconfirmed guess** from a Gemini spec. The talent is level 40 [old]. Check with `/jfsseal` once the talent is learned.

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
**Does nothing in this client (session 17) [code, user].** It needs `COMBAT_LOG_EVENT_UNFILTERED` to learn tick damage, and this client forbids addons from registering it (`ADDON_ACTION_FORBIDDEN` on every load, even inside `pcall`). The saved `ticks` table was empty: it never learned anything. At the user's choice `SetLogListening` now only unregisters, which stops the error; the module and page 8 stay but never draw. Whether to remove the feature is an open question (section 10).

`Modules/DotCalculator.lua`, page 8, `/jfsdot` readout. Defaults: `enabled`, `showSkull`, `opacity = 0.6`, purple `color`, learned `ticks` and `intervals` tables.
- Tick damage and interval are learned per spellID from `COMBAT_LOG_EVENT_UNFILTERED` (`SPELL_PERIODIC_DAMAGE` from the player, non-crit). The combat log frame only listens while the module is on. Estimate = sum of `tick * round(remaining / interval)` over `HARMFUL|PLAYER` auras. Unlearned DoTs are not counted (errs low).
- Drawing: our own child frame on the target health bar and on enemy nameplate bars (`ResolvePlateBar`). Skull when the estimate covers remaining health. All values through `ns:SafeValue`; each redraw in pcall; coalesced 0.1 s; no `OnUpdate`.

### 5f. World Map (sessions 9 and later) [code, user confirmed pins and reveal look right]
File: `Modules/WorldMap.lua`, plus `Core/MapOverlayData.lua` and `tools/gen-map-overlays.js`. Settings on page 2 (`revealMap`, `tintUnexplored`, `showFlightMasters`, `showTransport`, `showDungeons`).
- **Flight pins:** `C_TaxiMap.GetTaxiNodesForMap`. Known = full color, unknown (`isUndiscovered`) = dim gray. **Other-faction flight masters are not drawn at all (session 13, 5o).** Only nodes with x and y inside 0 to 1 are drawn (zone maps return the whole continent). Tooltip: "Known/Unknown Flight Path | Faction".
- **Layering:** our pins go one level above `PIN_FRAME_LEVEL_SUPER_TRACKED_QUEST` (fallback 4000), worked out once per refresh.
- **Sizes:** flight 22, instances 34, transport 14.
- **Instances:** API entrances (`GetDungeonEntrancesForMap`) plus the static `DUNGEON_PINS` table for levels and raids. Forever raids: Barrow Deeps 10p, Hyjal Summit 20p, Onyxia's Lair 40p. Mount Hyjal pins are matched by map name once (`ResolveNamedMaps`) because its map ID is unconfirmed.
- **Reveal:** the full overlay list per zone comes from the generated `ns.mapOverlays[uiMapArtID]` (build 1.60.1.70338, 84 map arts, 1,080 overlays, from wago.tools CSVs), drawn at `PIN_FRAME_LEVEL_MAP_EXPLORATION` (fallback 1900), tinted when Tint Unexplored is on. After a client update: download the CSVs (WorldMapOverlay, WorldMapOverlayTile, UiMapArtStyleLayer, UiMapArt) and run `node tools/gen-map-overlays.js <folder> <build>`.
- **Events:** `TAXIMAP_OPENED`, `TAXI_NODE_STATUS_CHANGED`, `MAP_EXPLORATION_UPDATED` (through pcall), folded by `QueueRefresh` (0.1 s), plus map `OnShow` and `OnMapChanged` hooks.
- **Dungeon coordinates (session 15):** every entrance in `ForeverDungeonJournal`'s `Data/DungeonEntrances.lua` (35) is in `DUNGEON_PINS`, positions only (map, x, y; the user confirmed they are correct and decided no credit is needed since they are in-game facts). Names are Blizzard's standard names, levels are classic ranges [old guess for Forever]. Gnomeregan moved to Dun Morogh (1426). Shared entrances are one pin (Dire Maul; Blackrock Depths and Spire on Searing Gorge 1427; SM Armory and Cathedral). Krol'dok Stronghold (2548) is level 40-47 [user, session 16]; a pin without `level` shows just its kind. **Confirmed working in game [user, session 16].**

### 5g. Spells I Can Learn (session 9, restyled in session 13) [code, user confirmed in game]
Files: `Modules/TrainingTab.lua`, `Core/TrainingData.lua` (generated trainer data from the WhatsTraining addon by Sveng, MIT, credited in `THIRD_PARTY.txt`; **keep that file shipping**). Always on, no setting. Waits for `Blizzard_PlayerSpells`.
- Data: buckets Available Now, Coming Soon (+2 levels), Later; Available Now shows the total cost. Learned check via `C_SpellBook.IsSpellInSpellBook` or `IsSpellKnown`, plus higher-rank and override-group logic. 10% discount at Honored with a class trainer faction. Refresh on show, level-up, `SPELLS_CHANGED`, `UPDATE_FACTION`, `SPELL_DATA_LOAD_RESULT`, folded 0.1 s.
- Look (session 13, from `ns.Style`): cream page with faint dots, chocolate top bar (title in Fredoka cream, discount in peach), coral scallop trim, uppercase section headers with a stripe dot, rounded cream row cards whose border turns red on hover, rounded icons, darker coin colors (`GOLD`, `SILVER`, `COPPER`).
- Our panel `JFSTrainingPanel` sits over `PlayerSpellsFrame.SpellBookFrame` at the book's frame level + 100. Our "Spells I Can Learn" candy button under the bottom right of `PlayerSpellsFrame` toggles it; while open it is a cream pill with dark red text. (A separate "Spellbook" tab was added and removed in session 13 at the user's request.)
- **Spec icons:** the spellbook's own icons are `PlayerSpellsFrame.SpellBookFrame.CategoryTabSystem` (tabs with `.Icon`, `.IconMask`, `.SquareBackground`, frame level 101-102, from the user's /fstack). `FitPanel` starts our panel just below them (measured on every show and book size change; 0 if hidden or not along the top) and `HookCategoryTabs` hooks each tab's OnClick and OnMouseUp to close our panel, so clicking a spec icon shows that page. Nothing of Blizzard's is changed.
- Dots are made once for a 1600x1100 area and hidden outside the panel's current size (the book can be half width; the user saw dots spilling past it before this fix).

### 5h. FishingEnhancer and the `/jfs fishing` window (session 10) [code, user reports it works]
Files: `Modules/FishingEnhancer.lua`, `ns.defaults.fishingEnhancer` (`key = ""`, `softInteract = true`), `BuildFishingWindow` and `ns:ToggleFishingMenu` in `Core/UI.lua`. Whether fishing is on is never saved.
- **Renamed in session 15** from BetterFishing at the user's request (file, module, `db` key). `OnInit` moves an old `db.betterFishing` table into `db.fishingEnhancer` once and deletes it [untested].
- **Window** (`JFSFishingFrame`, 300x188 since session 13): movable, Esc closes, refuses to open in combat. Key box (click, then press a key; Alt/Ctrl/Shift prefixes; Escape cancels the capture only), Start/Stop, Clear.
- **One key:** while idle the key is an override click on the secure `JFSFishingCastButton` (casts Fishing); while the Fishing channel runs it is `INTERACTTARGET` (picks the bobber).
- **Release:** bindings belong to `JFSFishingOwner`, a `SecureHandlerStateTemplate` frame whose `[combat]` state driver clears them the moment combat starts. Entering combat also stops fishing.
- **CVar:** `SoftTargetInteract` set to 3 while fishing, previous value in `db.fishingEnhancer.cvarBackup`, restored on Stop and on load if left over.

### 5i. Fishing settings page (session 11) [code, user confirmed]
Page 9 has one centered button, "Open Fishing Window", which calls `ns:ToggleFishingMenu()`.

### 5j. More dark panels (session 11, parallel chat) [code, user confirmed]
`DarkUI.lua`: `DarkenFrame` tints a `NineSlice` and a `Border` child. `PANELS` darkens `SocialUIFrame`, `CatalogShopFrame`, `GameMenuFrame` and `SettingsPanel` plus listed background textures; re-applied on each panel's `OnShow`. With Darkened Bars off the same code sets white.
- **Bag windows (session 15) [user confirmed]:** `ContainerFrameCombinedBags` and `ContainerFrame1`-`6` (6 = reagent bag; names from Blizzard's `ContainerFrame.xml`, missing ones are skipped). A `PANELS` entry may list `frames`: child frames whose texture regions all get the color (used for `.Bg` and `.MoneyFrame.Border`).

### 5k. Quick Keybind button (session 12) [code, user confirmed it works]
Sidebar button above Reload UI. Hides our window, then `QuickKeybindFrame:Show()` (what Blizzard's options button does). Refuses in combat; loads `Blizzard_QuickKeybind` if needed.

### 5m. Buff reminders while dead or rebuffed in combat (session 13) [code, user confirmed]
`Modules/BuffReminders.lua`. The icons are secure buttons (click casts the buff), so in combat they can't be shown or hidden.
- No reminders while `UnitIsDeadOrGhost("player")`; `UpdateState` re-runs on `PLAYER_DEAD`, `PLAYER_ALIVE`, `PLAYER_UNGHOST`.
- In combat `UpdateState` still builds the missing list on every (debounced) `UNIT_AURA` and `ApplyAlpha` sets alpha 0 on any icon whose buff is no longer missing (rebuffed mid-fight or dead), 1 if it falls off again. They are hidden for real after combat. A buff that first goes missing in combat can't get a new icon until combat ends. An invisible icon can still be clicked in combat (it just recasts the buff).
- **First version failed in game [user]:** the pulse was an Alpha animation on the secure button itself, which rewrites the button's alpha every frame. Now the icon and outline sit on a plain child frame (`btn.visual`) that pulses, leaving the button's alpha free.
- `IsActive` also asks `C_UnitAuras.GetAuraDataBySpellName("player", name, "HELPFUL")` and only checks whether an aura comes back, in case aura names are unreadable (secret) in combat.

### 5n. Tracker bar numbers and session (session 13) [code, user confirmed]
`Modules/TrackerBar.lua`.
- `ShortNumber`: numbers over 999 show one decimal with k or m (3150 -> 3.2k, 1250000 -> 1.3m), rounded by hand because printf rounds 3.15 down. Used for every value, remaining amount and per-hour rate in all four modes; level and PvP rank stay plain.
- Session totals survive `/reload` but not logout. `ns.session` (`Core/Init.lua`: `JackiesForeverSuiteDB._session`, rebuilt only when `PLAYER_ENTERING_WORLD` reports an initial login that is not a reload) already kept `sessionStart` (a `GetTime()` value, which keeps counting through a reload). The XP, rep, honor and rank point totals now live there too (`Totals()` = `ns.session.tracker`), so all four per-hour rates survive a reload. "Reset Session Timer" zeroes both.

### 5o. Other-faction flight paths hidden (session 13) [code, user confirmed]
User request: other-faction flight masters (previously red-tinted) are skipped in `WorldMap.lua`; a node whose faction can't be read is also skipped.

### 5p. `/jfs` in combat (session 13) [code, user confirmed]
`ns:ToggleSettings` no longer refuses in combat: it prints "Jackie's Forever Suite will open when combat ends." and sets `openAfterCombat`; a `PLAYER_REGEN_ENABLED` handler in `Core/UI.lua` opens the window. `/jfs fishing` and Quick Keybind still refuse in combat (not asked).

### 5q. Cast bar text and Class Icon Portraits (session 14, v0.3.1) [code, user confirmed]
- **Cast bar** (`Modules/CastBar.lua`, `ReadCast`): shows the display text (second return of `UnitCastingInfo`/`UnitChannelInfo`, what Blizzard's bar shows), falling back to the spell name, and strips a trailing " - No Text". Quest items used to show "Opening - No Text".
- **Class Icon Portraits** (`DarkUI:ApplyClassPortraits`, Dark UI page): label is now "Class Icon Portraits" (user's wording; was "Class-Colored / Class Icon Player Portraits"). Default `classPortraits = false`. The `UnitFramePortrait_Update` hook marks frames it changed (`jfsClassIcon`) and resets their tex coords when the setting is off; toggling redraws `PORTRAIT_FRAMES` (player, target, target-of-target, focus, focus-target, party 1-4) right away.

### 5r. Session 15 fixes (v0.3.2) [code, user confirmed]
- **Bar gap removed:** see section 7 ("Bottom action bar positions belong to Edit Mode"). `DarkUI:ApplyBarGap` and its secure handler are gone.
- **Minimap sun/moon:** the DayCycle art is tinted `f + (1 - f) * color` with `DAYCYCLE_MIN_BRIGHTNESS = 0.45` (same idea as the mail icon), so a black bar color no longer turns it into a black disc. Its ring still gets the full color.
- **Secure state values are numbers:** `SecureStateDriver.lua` runs `tonumber` on the value, so `_onstate-*` snippets get `1`, not `"1"`. Fishing Enhancer's combat snippet now accepts both (it never fired before).
- **Rename:** see 5h.
- Gotcha: Git Bash `sed -i` turns CRLF files into LF (whole-file diffs). Use a Node script that keeps the file's line endings, and check `git ls-files --eol` before committing.

### 5s. Session 18 features, v0.4.0 [code, user confirmed in game]
- **Buff Reminders in combat fix:** `GetPlayerBuffNames` walked the buff list with `GetAuraDataByIndex`, which is refused in combat; inside `pcall(GetMissingBuffs)` that silently emptied the list, so every reminder icon went invisible in combat. The walk is now in its own `pcall` and an empty set falls back to name lookups (`HasBuffNamed`). In combat the name lookup returns nil even for buffs that are up (section 7), so an icon that was showing before combat stays until combat ends, even if you rebuff (harmless).
- **Well Fed and Well-Rested [user: work in game]:** `db.buffReminders.wellFed` and `wellRested` (default false, every class), checkboxes in a "Food and sleeping bag" section on page 5. Found by buff name like `ForeverXP-BuffReminder` (installed addon) does: "Well Fed" covers every food; "Well-Rested" is the Cozy Sleeping Bag buff (spell 429959, item 211527; the user calls it the coffee buff). Icons: `Spell_Misc_Food`; spell 429959's icon, else the bag's item icon. Well-Rested has no click action (`type` attribute nil). **v0.4.1 [user request, untested]:** the Well Fed icon turns invisible (alpha 0; secure buttons can't be hidden in combat) on `PLAYER_REGEN_DISABLED` (`HIDE_IN_COMBAT` table and an `inCombat` flag in `ApplyAlpha`), and `PLAYER_REGEN_ENABLED` now always runs `UpdateState` so it comes back. Well-Rested still shows in combat (not asked).
- **Well Fed food box [user confirmed]:** square icon picker (`CreateIconPicker`, below) right of the Well Fed checkbox (`db.buffReminders.wellFedFood`, item ID, 0 = None). The grid is rebuilt each time it opens from `BuffReminders:GetWellFedFoods()`: bag items with item class 0 (consumable) whose tooltip (`C_TooltipInfo.GetBagItem`) contains "well fed". If that food is in your bags, the Well Fed icon shows the food's icon and clicking it eats it (secure `type` "item", `item` "item:<id>"); tooltip "Click to eat <name>". `BAG_UPDATE_DELAYED` re-runs `UpdateState`. Missing entries now carry `action` ("spell", "item" or nil) and `value` instead of `castable`.
- **Seal Reminder** (`Modules/SealReminder.lua`, new file in the `.toc` after SealTwister; `db.sealReminder` = `enabled` true, `seals` = { "Seal of Righteousness" }). Settings at the bottom of page 5 (Buff Reminders), "Seal Reminder" section (moved from page 7 at the user's request): checkbox and a square icon picker right of it (learned seals from `ns.paladinSeals` in `Core/BuffCatalog.lua`, read each time it opens; a chosen unlearned seal shows a question mark). Paladin only, learned seal only, in combat only (own `inCombat` flag from `PLAYER_REGEN_DISABLED/ENABLED`). Plain frame, mouse disabled, 64 px, mid-screen (`POS_Y` 40), gentle pulse on an inner frame. Seal missing: full alpha. Last 5 seconds (`WARN_SECONDS`): `FADING_ALPHA` 0.45. `Refresh` only draws from the tracked state and reads no auras.
- **`CreateIconPicker(parent, x, y, options, getter, setter)` (`Core/UI.lua`, session 18):** 36 px cream box with the chosen icon; click opens a grid under the box (the user's choice; 8 columns, 32 px icons, so 7 seals fit one row near the page bottom); red ring on the chosen icon and on hover; name tooltip on hover. `options` is a list or a function (re-read on open) of `{ value, icon, label }`; an option without an icon shows its label ("None"). The user asked for icon boxes instead of text dropdowns for food and seals. `CreateDropdown` is unchanged from before session 18.
- **How the seal is followed (rebuilt in session 18):** out of combat (`ReadSeal`, skipped while `inCombat`, `UnitAffectingCombat` or lockdown) the buff is read by name: up or not, `expirationTime` as `sealEnds`, `duration` learned per seal name (default 30 s). In combat only `UNIT_SPELLCAST_SUCCEEDED` is used (spell name via `C_Spell.GetSpellName`): the chosen seal starts it (`sealEnds` = now + learned length), another seal from `ns.paladinSeals` ends it, and two one-shot `C_Timer.NewTimer`s handle the last-5-seconds start and the end. Death ends it. **Judgement does not use up the seal in Forever [user]**, so it is ignored. Known limit: a seal that ends early in combat some other way (dispel, cancel) is not noticed until its timer runs out. The first version (`GetAuraDuration` duration objects, a step curve into `SetAlpha`) was removed because the aura lookups it depended on return nothing in combat.
- **Why the first version failed [user readout, BugSack]:** in combat, for our tainted code: `GetAuraDataBySpellName` and `GetPlayerAuraBySpellID` return nil even with the seal up (docs: `RequiresNonSecretAura`); `GetUnitAuraInstanceIDs` errors ("Auras cannot be accessed when secret while tainted"); the `UNIT_AURA` update info is secret (`addedAuras` is a secret table, `isFullUpdate` a secret boolean; reading them errored). `UNIT_SPELLCAST_SUCCEEDED` spell IDs are readable ("spell 2495 Holy Strike (combat)"). The temporary `/jfsseal debug` was removed.
- **Test commands:** `/jfsseal check` prints the chosen seal and its tracked state (up with seconds left, or missing) and its learned length. `/jfsseal show` toggles the icon outside combat.
- **Seal twisting (framework only):** `seals` is an ordered list; only `seals[1]` is used, through `WantedSeal`. A twisting order would change only `WantedSeal`. Open design point: twisting swaps seals around the swing, not at the 5 second mark, so a sequence reminder would follow the swing timer (`PLAYER_SWING` is readable), not the seal timer.

### 5t. Turn Off in Cities (session 19, v0.4.2) [code, untested]
User request: no buff reminders in cities. Checkbox "Turn Off in Cities" at the top right of page 5 (`COL2`, 0), `db.buffReminders.hideInCities`, default **true** (the user wanted them gone). `IsInCity` in `BuffReminders.lua` compares `C_Map.GetBestMapForUnit("player")` with `CITY_MAPS` (1453 Stormwind, 1454 Orgrimmar, 1455 Ironforge, 1456 Thunder Bluff, 1457 Darnassus, 1458 Undercity; IDs agree in RXPGuides and, for three of them, Leatrix_Plus). `IsResting()` is not used because it is also true in inns. While in a city `UpdateState` treats nothing as missing, which covers class buffs, Well Fed and Well-Rested. `ZONE_CHANGED_NEW_AREA`, `ZONE_CHANGED` and `ZONE_CHANGED_INDOORS` re-check after 0.5 s. An unreadable map counts as not a city. The Seal Reminder is separate and unchanged (it only shows in combat).

### Other design facts still in force [code]
Tunables in `DarkUI.lua`: `ACTION_BAR_STRENGTH 0.7`, `BORDER_THICKNESS 2`, `MICRO_SIZE_BOOST 1.2`, `BUFF_BORDER_THICKNESS 2`, `STANCE_BORDER_GROW 0`, `CHAT_MENU_ICON_CROP 0.22`, `MAIL_MIN_BRIGHTNESS 0.45`, `MAIL_OUTLINE_SIZE 1.5`, `CLASS_NAME_SHADE 0.85`, `CLASS_NAME_HEIGHT 14`, `PLAYER_OUTLINE_THICKNESS 2.5`, `TRACKER_OUTLINE_THICKNESS 2`, `DIVIDER_THICKNESS 2`, `DIVIDER_PLATE_HEIGHT 14`. `BuffReminders.lua`: `ICON_GAP 8`, `OUTLINE_THICKNESS 2`, `OUTLINE_STRENGTH 0.85`. `TrackerBar.lua`: `BOTTOM_TEXT_DROP 7`.

---

## 6. Sharing and release status

- **License:** MIT (`LICENSE` at the repo root and in `JackiesForeverSuite/LICENSE` so it ships). Copyright line "JackieReindeer" (a guess; the user can change it). Notes at the end of both: Poppins, Fredoka and Nunito are under the SIL Open Font License; `Media/Logo.tga` is commissioned art, not MIT, all rights reserved. Trainer data credit in `THIRD_PARTY.txt`.
- **Copied-code scan (session 5):** only generic WoW boilerplate matched other installed addons.
- **GitHub releases:** v0.1.0, v0.1.1, v0.2.0, v0.3.0, v0.3.1, v0.3.2, and **v0.3.3 (session 15, everything in this handoff): https://github.com/jackiereindeer/JackiesForeverSuite/releases/tag/v0.3.3** with `JackiesForeverSuite-v0.3.3.zip` attached. Friends download the zip from that page; https://github.com/jackiereindeer/JackiesForeverSuite/releases/latest always points at the newest release. If code changes after a release, the zip is stale: rebuild it and run `gh release upload v0.3.3 <zip> --clobber`, or make a new version. **v0.4.0 (session 18, the newest): https://github.com/jackiereindeer/JackiesForeverSuite/releases/tag/v0.4.0** with `JackiesForeverSuite-v0.4.0.zip` attached, tag on `17c58d9`. Gotcha: `gh release create --target` refuses a short commit ID; use `main` or the full ID. **v0.4.1 (session 18, the newest):** Well Fed hides in combat; release page `.../releases/tag/v0.4.1` with `JackiesForeverSuite-v0.4.1.zip`.

### CurseForge (the user does it by hand)
- Uploads go to moderator review (minutes to three workdays). No AI rule. No external download links in the description. The name must not contain the game name; "Forever" was not flagged.
- User choices [user]: license MIT, "Allow distribution to 3rd party".
- **Approved and live on CurseForge [user, session 15]** (v0.3.2; v0.3.3 zip given for upload; v0.4.0 zip and changelog given in session 18; **v0.4.1 deliberately not uploaded [user]: its change is in the v0.4.2 changelog**; v0.4.2 zip and changelog given in session 19). The project URL was not shared. For later versions the user uploads each new zip as a new file on the existing project, with a short changelog (no links).
- Upload API exists but needs the user's token; the user decided not to use it. Do not handle their token.

---

## 7. Key decisions (do not re-debate)

- **Names over spell IDs** for buffs; English catalog. An unlearned spell is never reminded. `classBuffs` default is `{}`.
- **Bar/art removal uses `SetAlpha(0)`, not `Hide()`** (combat-safe). Never put an Alpha animation on a frame whose alpha we set (it overrides `SetAlpha`).
- **Rounded outlines are a scaled copy of the button's own atlas** (`GetButtonBorder`); icon outlines are a bigger tinted copy of the icon texture.
- Micro menu scaling on `MicroMenuContainer`. "Darkened Bars" = `db.darkUI.enabled`; off means `GetDarkColor()` returns white. Default bar color `#2E2E38`; the user usually sets black (Blackout button).
- **Never guess frame names.** The user runs `/fstack` and sends a screenshot, or a short `/run print(...)` readout (over 255 characters is silently cut off).
- **Verify API behavior from Blizzard's real source** (Gethe mirror, branch `live`: tree `https://api.github.com/repos/Gethe/wow-ui-source/git/trees/live?recursive=1`, files at `raw.githubusercontent.com/Gethe/wow-ui-source/live/<path>`). It tracks retail; also confirm old globals with a `/run` readout.
- **Color picker rule:** helper UI shown with `ColorPickerFrame` must be its child (it cancels on outside clicks). Calling `SetupColorPickerAndShow` while open re-cancels.
- **`SetStatusBarTexture` resets a StatusBar's color to white**: set the color after the texture.
- **Edit Mode taint rule:** on Edit Mode frames (action bars, `StanceBar`, `MicroMenuContainer`, `MainStatusTrackingBarContainer`, swing timer bars) call `SetPointBase`, `SetScaleBase`, `SetShownBase` when they exist, never the overriding versions. Plain texture and color calls are safe.
- **Bottom action bar positions belong to Edit Mode (session 15).** The old 4 px "bar gap" (moving MultiBarBottomLeft/Right and StanceBar up) was removed: Blizzard re-places all bottom bars in combat (`EditModeActionBarSystemMixin:UpdateGridLayout` runs on every stance bar update, which for a Paladin is every global cooldown, plus `PLAYER_REGEN_DISABLED`), and no combat-safe code can follow it. A secure `[combat]` state handler was tried and lost every time (readouts in session 15). Users who want more space move the bars in Edit Mode; Blizzard leaves bars that are not in their default position alone.
- **Blizzard frames are read and hooked, never changed** (spellbook, its spec icons, options).
- BugGrabber errors: `C:\Program Files (x86)\World of Warcraft\_forever_\WTF\Account\54628131#1\SavedVariables\!BugGrabber.lua` (written on `/reload` or logout). **Read this file instead of asking for BugSack screenshots (session 17):** the user does `/reload`, then read it. Each entry has message, stack, locals, count and a Unix `time`; convert the times and compare them with `git log` dates to tell old errors (already fixed) from new ones. Errors blamed on us inside Blizzard code (Edit Mode, `StanceButton1:SetShown`, `SetCooldown` secret values) were the old bar gap code, all from before its removal.
- **Combat log is forbidden for addons in this client (session 17).** Registering `COMBAT_LOG_EVENT_UNFILTERED` raises `ADDON_ACTION_FORBIDDEN`; `pcall` does not hide it. Do not plan features on it.
- **Auras in combat (sessions 17 and 18):** for our code, every buff read is blocked in combat: `GetAuraDataByIndex` and `GetUnitAuraInstanceIDs` throw, `GetAuraDataBySpellName` and `GetPlayerAuraBySpellID` return nil even when the buff is up (so nil in combat means unknown, not missing), and the `UNIT_AURA` update info is secret (never read its fields). Your own casts (`UNIT_SPELLCAST_SUCCEEDED` spell IDs) stay readable: follow buffs in combat from casts plus state read before combat (Seal Reminder does this). Buff Reminders and Seal Twister still use the name lookup in combat, so in combat they see every buff as missing. Our own code that runs from `C_Timer` or a hook is not covered by the event bus `pcall`.
- **Swing timer is a reskin of Blizzard's bars**, not a custom bar. `PLAYER_SWING` is readable if a custom bar is ever wanted.
- **Cast bar replaces Blizzard's by event removal only.** `STANDARD_TEXT_FONT` for in-game bars; Fredoka and Nunito only in our windows.
- **Window Mover is always on**, no settings page.
- **Buff groups mean pick-one.** Buffs from other players count.
- **Login message on every fresh login**, not after `/reload`.
- **Palette (session 13, the user's own spec):** chocolate sidebar, cream pages, candy red, coral trim, peach polka dots, "full" cuteness from shapes and colors only. Replaces the session 5 dark chocolate/coral look.
- **`/reindeer` is a hidden easter egg.**
- **Standing "no" list from the user:** no emojis, no art or AI art, no furry theming, no friendlier label wording, no help or description text. **Exception (session 13):** Jackie's commissioned logo `Media/Logo.tga`, used unmodified, in the settings sidebar only.
- **Game settings we change are backed up and restored** (chat background, sparkle CVar, QoL CVars, fishing CVar), never forced back.
- Changes favor safety (pcall, caching, debouncing, event-driven updates) over restructuring; no `OnUpdate` where an event will do.

---

## 8. Technical context

### Stack [code]
Lua 5.1 (WoW flavor), no libraries. Files are a mix of CRLF and LF; git warns about conversion, harmless. Python is not installed; use PowerShell, Bash or Node.

### File structure (`JackiesForeverSuite/`) [code]
```
JackiesForeverSuite.toc     Interface 16001, Version 0.4.2, SavedVariables: JackiesForeverSuiteDB
THIRD_PARTY.txt             MIT notice for the copied trainer data (must ship)
LICENSE                     MIT, plus font and logo notes
CLAUDE.md, NOTES.md         not shipped (excluded from deploy and zip); NOTES.md is an unused checklist
Core/Init.lua               ns, event bus (pcall protected), module registry, DB helpers, ns.session
Core/Config.lua             ns.defaults
Core/BuffCatalog.lua        per-class buff list
Core/TrainingData.lua       generated trainer table and trainer factions
Core/MapOverlayData.lua     generated map overlay file IDs (section 5f)
Core/UI.lua                 style helpers (ns.Style), settings window, combo and fishing windows, /jfs, /reindeer, login message, Blizzard options panel button
Media/                      Logo.tga (not MIT), Circle.tga, RoundRect.tga, StripeTile.tga, ScallopH.tga, ScallopV.tga, RoundBar.tga (cast/swing bars), Poppins fallback fonts + OFL.txt
Fonts/                      Fredoka-SemiBold/Bold, Nunito-SemiBold/Bold, OFL-Fredoka.txt, OFL-Nunito.txt
Modules/                    QoL, WorldMap, TrackerBar, DarkUI, WindowMover, BuffReminders, MacroMaker, SwingTimer, SealTwister, SealReminder, DotCalculator, FishingEnhancer, TrainingTab, CastBar
```
Repo root also holds `HANDOFF.md`, `CLAUDE.md`, `LICENSE`, `Branding/`, `tools/`, `.gitignore`. Load order is the `.toc` order (Init, Config, data files, UI, then modules), so modules can use `ns.Style`.

### Architecture [code]
`local addonName, ns = ...` in every file. `ns:RegisterEvent(event, fn)` (one shared frame, several handlers per event, each in pcall); `ns:RegisterModule(key, table)` (`OnInit` once on our `ADDON_LOADED` after defaults merge; `OnEnable` on every `PLAYER_ENTERING_WORLD`, so it must be safe to repeat); `ns:GetDB()`; `ns:IsCombatLocked()`; `ns:SafeValue(v)` (nil for secret values); `ns:Print(msg)`; `ns.session` (saved, kept through `/reload`, fresh on each login). `MergeDefaults` fills missing settings without removing unknown keys.

### Saved variables
`...\_forever_\WTF\Account\54628131#1\SavedVariables\JackiesForeverSuite.lua` (rewritten only on `/reload` or logout). The user's values differ from the defaults (for example tracker width 900, height 40, cast bar style "rounded", dark UI color black) [old]. **Their "double" or "25%" is relative to what they see; check saved variables before changing a default.**

### Verified frame names [old unless marked, from the user's /fstack screenshots]
- `MainActionBar` (`.BorderArt`, `.EndCaps`), `ActionButton1-12`, `MicroMenuContainer` > `MicroMenu`, `BagsBar`, `MinimapCluster`, `PlayerSpellsFrame` (`.SpellBookFrame`, load-on-demand `Blizzard_PlayerSpells`), `CommunitiesFrame`, `LFGListingFrame`, `CollectionsJournal`, `LegacySystemFrame`, `WorldMapFrame.BorderFrame.NineSlice`, `ObjectiveTrackerFrame`, `BuffFrame.AuraContainer`.
- Session 13 [user]: `PlayerSpellsFrame.SpellBookFrame.CategoryTabSystem` (spec icon tabs with `.Icon`, `.IconMask`, `.SquareBackground`; levels 101-102), `PlayerSpellsFrame.NineSlice`, `.SpellBookFrame.BookBGLeft`, `.Bookmark`.
- Chat: `ChatFrame1Background`, `ChatFrame1EditBox`, `ChatFrame1Tab` (`.ActiveMiddle`/`.Middle`), `ChatFrameChannelButton`, `ChatFrameMenuButton`, `QuickJoinToastButton`.
- Minimap: `MinimapCluster.ZoneTextButton`, `MiniMapMailIcon`, day/night dial found by atlas `UI-HUD-Minimap-DayCycle`, `LibDBIcon10_*`.
- Player frame: `PlayerFrame.PlayerFrameContainer.FrameTexture` (198x71), `PlayerFrame.PlayerFrameContent.PlayerFrameContentMain.ManaBarArea`, `PlayerFrame_GetHealthBarContainer()` (124x15), mana bar 124x9.
- Color picker: `ColorPickerFrame.Content.ColorPicker`, `.Content.HexBox`, `.Footer.OkayButton/CancelButton`.
- `StanceButton1`, swing timer `SwingTimerMainHandFrame/OffHandFrame/RangedFrame` (`.Background`, `.Border`, `.StatusBar` with `.Pip`, `.barTexture`).
- Session 11: `SocialUIFrame`, `CatalogShopFrame`, `GameMenuFrame.Border`, `SettingsPanel.Bg`.

---

## 9. Preferences and working style

Global rules from the user's `CLAUDE.md` (loaded each session): no emojis; no praise openers; avoid "I think/I feel/I believe", "I'm excited/happy to", the "That's not X, it's Y" frame and "honestly"; no comments on the user's emotional state; no padding; take a clear position and give the strongest counter-argument; honesty first (say "I don't know", own mistakes briefly and wait for confirmation before fixing); a bad idea gets one explanation and an alternative, then done without commentary once confirmed; answer first; complex steps one at a time; tables only for 4+ items; bold only the single key takeaway; the user is new to coding, so explain terms with analogies; offer 2-3 next directions after a finished task; mention a spotted bug briefly and wait; address them as "you"; contractions and short sentences. Pronouns: they/them unless stated.

Observed:
- Visual requests are loose ("thicker", "too bright", "child like"). State the interpretation in one line, change one thing, expose one constant. After two wrong guesses, ask for a screenshot or readout.
- When a fix misses ("you're not listening", "still persists"), stop theorizing and read the real source or get a readout. In session 13 the real cause of a failed fix was found by reading the module's own code (an animation fighting the change).
- "Is this possible?" means answer and list risks before code. "Do whatever you think" means pick one and build it.
- The user often sends quick follow-up requests mid-task ("also, ..."). Finish the current step, then do each one; commit each separately.
- The user may leave and say "no approvals needed"; then work through, but still hold pushes and releases until they have looked in game, unless they say otherwise.
- Downloads: name the file, source and size before fetching (fonts in session 13 were approved this way).
- Interruptions are common, including "pause, another agent needs to change something". Then stop editing, tell the user which uncommitted files the other agent must not revert or commit, and on resume run `git status` and read the other agent's diff.
- No push, release or commit without the user saying so; each approval covers one action.
- Dev loop: edit, check, deploy, short summary with "what to check", wait for a report.
- Keep the user in the loop with a few short sentences between tool calls; name surprises and guesses as they come up.
- The user also plans features with a Gemini agent; specs may arrive Gemini-written. Treat them as the user's request but verify every API, frame and event name.
- When the user says "set questions aside", collect them and present them all at the end.
- Player: Paladin, level 36 in session 13 [user screenshot], close to 40 in session 14 [user].

---

## 10. Next steps

**State in session 19:** v0.4.2 committed and pushed; the newest GitHub release page is still v0.4.1. Everything except Seal Twisting, the Well Fed combat hide and Turn Off in Cities tested and working [user]. Do not re-check the old session 11 or 13 lists.

1. **Test v0.4.2 in game:** Well Fed disappears in combat and returns after; reminders disappear in a capital city, return outside it, and stay in an inn elsewhere; unticking "Turn Off in Cities" brings them back in the city.
2. **New features:** the user will describe them. Follow section 7 (verify every API, frame and event name; no combat log; secret values in combat) and the dev loop in section 9.
3. **Seal Twister (pending test):** the user's Paladin reaches level 40 soon. With the talent learned and an Echo up, run `/jfsseal` out of combat, read the real aura name and fix `ECHO_NAMES` in `Modules/SealTwister.lua` if it differs (5b). Then check the icons, glow, stack count in combat and `requireTalent` gating.
4. **Future versions:** bump the `.toc` version, build the zip (section 2), the user uploads it to CurseForge by hand.
5. **World Map:** confirm the Mount Hyjal map ID with `/run print(C_Map.GetBestMapForUnit("player"))` in Hyjal.
6. Open questions the user has not answered: remove the DoT Calculator (module, page 8, `.toc` entry) now that it can't work (5e); delete `NOTES.md`; keep or remove the Window Mover Shift+right-click reset; whether "JackieReindeer" is the right license name; whether `/jfs fishing` and Quick Keybind should also wait for combat to end instead of refusing.
