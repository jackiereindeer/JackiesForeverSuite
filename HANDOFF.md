# JackiesForeverSuite - Handoff Document

Updated 2026-12-12 (end of second session). Read this fully before touching anything. Nothing here has been run by the tooling: there is no way to run WoW from here, so everything marked "untested" is exactly that.

---

## 1. Project / Goal Summary

A modular World of Warcraft addon, **JackiesForeverSuite**, for the **"WoW: Forever"** client (`## Interface: 16001`). Lua only. The owner (Jackie, new to coding) started with a baseline addon from another AI that needed a lot of debugging and polish. Work so far: Dark UI polish, a rebuilt Buffs tab, a tracker bar restyle, and (this session) a full redesign of the `/reindeer` settings window plus more Dark UI coverage.

Modules (one file each in `Modules/`): QoL, WorldMap, TrackerBar, DarkUI, WindowMover, BuffReminders, FutureHooks (placeholder only). Settings window opens with `/reindeer`.

The client is a **modern retail-style engine** (`NineSlice`, `MainActionBar`, `MicroMenu`, `C_Spell`, `C_UnitAuras`, `ColorPickerFrame:SetupColorPickerAndShow`) with **Classic-era content** (Blessing of Might, PvP "Rank Points"). Expect modern frame names with older spells.

---

## 2. Current Status

### Locations
| What | Path |
|---|---|
| **Working repo (edit here)** | `C:\Users\braej\Documents\JackiesForeverSuiteRepo` (branch `main`, remote = `jackiereindeer/JackiesForeverSuite` on GitHub) |
| Addon source in the repo | `C:\Users\braej\Documents\JackiesForeverSuiteRepo\JackiesForeverSuite\` |
| **In-game copy (what WoW loads)** | `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\JackiesForeverSuite\` |
| Old duplicate (stale, ignore) | `C:\Users\braej\Documents\JackiesForeverSuite` |

Other addons are installed next to it in the AddOns folder (for example `EasyExperienceBar`). They are readable and useful as references (copy a color, see how another addon does something).

### Git state
Four local commits on `main`, **none pushed** (the user has not asked for a push):
```
704397f Redesign settings window, add Poppins font, expand Dark UI
33c901b Add session handoff notes
d6637d7 Dark UI polish, Buffs tab rebuild, tracker bar restyle
ac92444 Add files via upload
```
This `HANDOFF.md` rewrite is uncommitted (the file was committed once in 33c901b; this version is newer). Do not commit or push unless the user says so. When they ask to commit, commit locally only; push only when they say push.

### Deploy step (do after EVERY edit; WoW reads the Program Files copy)
```powershell
$src='C:\Users\braej\Documents\JackiesForeverSuiteRepo\JackiesForeverSuite'; $dst='C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\JackiesForeverSuite'; robocopy $src $dst /E /XF CLAUDE.md NOTES.md /NJH /NJS /NP
```
Robocopy exit code 1 means "files copied", not an error. The user then runs `/reload`. **Exception: new files (like the fonts in `Media/`) are only noticed when the game fully restarts.** If the settings window text is blank, that is the first thing to check.

### Done and CONFIRMED working by the user
- (From session 1) Dark UI on panels, action bars, micro menu, bags, gryphon toggle, buff reminder glow size, micro menu size.
- Class color strip behind the player name: user saw it, asked for brighter, and said "it looks good" before that (shade now 0.85, brightness change not yet re-confirmed).
- Quest XP layer on the tracker bar is no longer gray (confirmed gray was the bug; the new amber color has not been confirmed visually).

### Done but UNTESTED in game (written, deployed, never confirmed)
Session 1 leftovers (still unconfirmed):
- Buffs tab logic (checkbox list, groups, alt names, learned filtering, custom buffs, reminder icon).
- "Darkened Bars" toggle and Bar Color restore behavior.
- Micro menu vertical alignment (`ApplyMicroAlign`).
- Buff icon dark outlines, quest tracker header darkening.
- Tracker bar 22pt font at 640x30 and text collisions.
- Escape closes `/reindeer`.

Session 2 (all deployed, none confirmed unless stated):
- **Settings window redesign** (`Core/UI.lua`, rewritten): see section 5. The user saw the first version and said the font was "too stiff and official"; fix was bundling Poppins. The Poppins version has not been seen. Needs a **full game restart**, not `/reload`.
- **Spell icons in the Buffs tab** (icon next to each checkbox, desaturated and faded when not learned, icons inline for custom buffs).
- **"Coming Soon" page removed** (7 pages became 6).
- **Tracker bar**: quest/rested layers recolored every refresh (bug: `SetStatusBarTexture` resets color to white, and only mainBar was being recolored). Quest color is now amber `1.0, 0.589, 0.0` (EasyExperienceBar's default), and the "Completed" text uses `|cffFF9600`.
- **Dark UI additions** (`Modules/DarkUI.lua`): chat tabs (`ChatFrameNTab` Left/Middle/Right/Active*), chat typing box (`ChatFrameNEditBox*`), chat side buttons (`ChatFrameChannelButton`, `ChatFrameMenuButton`, `QuickJoinToastButton` normal/pushed textures), minimap zone header (`MinimapCluster.ZoneTextButton.StateTexture/AddTexture`), mail icon, day/night dial (found by atlas `UI-HUD-Minimap-DayCycle` among `MinimapCluster.MinimapContainer` children, plus ring atlas `UI-HUD-Minimap-Frame-Cycle`), LibDBIcon minimap button rings (`LibDBIcon10_*` children of `Minimap`, `.border`). A 3-second delayed re-apply in `OnEnable` catches late addon buttons.
- **Mail icon**: first version tinted fully dark and became a black blob (user's bar color was black). Now: dimmed tint with floor `MAIL_MIN_BRIGHTNESS = 0.45` plus a dark outline copy behind it (`MAIL_OUTLINE_SIZE = 1.5`). My reading of "darkened outlined"; not yet confirmed. Ask if it is not what they meant.
- **Class Color Frames** toggle (`db.darkUI.classColorFrames`, default true, checkbox on the Dark UI page, right column, works whether Darkened Bars is on or off). Draws a solid class-colored strip (`CLASS_NAME_SHADE = 0.85`, `CLASS_NAME_HEIGHT = 14`) on `PlayerFrame.PlayerFrameContainer`, layer BACKGROUND sublevel -8, anchored above `PlayerFrame.healthbar` (fallback `PlayerFrameHealthBar`), so the gold frame art draws over its edges.
- **Bar Color wheel extras** (`Core/UI.lua`, Dark UI page): a "CLASS COLORS" panel (one button per class) beside the Blizzard color wheel, plus a **Blackout** button just above the wheel's OK button (same width, height 18, 2px gap). The wheel window is made taller by `PICKER_EXTRA_HEIGHT = 28` while open and restored on hide. See section 3 for the click bug history. **The class buttons were fixed twice; the latest fix (panel is a child of `ColorPickerFrame`) has not been confirmed by the user.** The taller-window layout and blackout placement are also unconfirmed (the user's last screenshot showed the button covering the wheel bottom before the height change).

### Removed / abandoned
- **Chat window background darkening** was removed at the user's request (Blizzard's own chat settings control color and opacity). Blizzard fades chat opacity and the lock caused a solid-then-fading look.
- **Black square behind bag icons**: dropped by the user ("honestly its fine"). Harmless leftover code in `ApplyBagButtons`.

### Not touched at all
QoL, WorldMap, WindowMover, FutureHooks modules have not been reviewed or debugged in either session. The user's original complaint was "things not working"; ask what is still broken there. (Their settings pages were restyled but the modules behind them were not changed.)

---

## 3. Key Decisions & Rationale (do not re-debate)

From session 1 (still in force):
- **Names over spell IDs** for buffs; catalog is English names. Unlearned spells are never reminded (`C_Spell.GetSpellInfo(name) ~= nil` is the learned test). Buff groups and `alt` names as described in `Core/BuffCatalog.lua`. Only out-of-combat maintenance buffs in the catalog.
- **`classBuffs` default is `{}`** (MergeDefaults would resurrect unchecked buffs otherwise).
- **Bar/art removal uses `SetAlpha(0)`, not `Hide()`** (combat-safe).
- **Rounded outlines are a scaled copy of the button's own frame atlas** (`GetButtonBorder`).
- **Micro menu scaling on `MicroMenuContainer`; alignment moves `MicroMenu` inside it.**
- **Default bar color `#2E2E38`**, not pure black. The user has since been setting black (the Blackout button exists for that); their saved color was reading as pure black during testing.
- **"Darkened Bars" = `db.darkUI.enabled`**; when off, `GetDarkColor()` returns white so art is restored.
- **Never edit by guessing frame names.** Workflow: user runs `/fstack` over the frame and sends a screenshot; `/run print(...)` readouts for values.

New in session 2:
- **Settings window style**: dark flat UI, left sidebar navigation, single **rose accent** (`C.accent = 0.95, 0.50, 0.60`; the old lavender is `0.70, 0.53, 1.00`), flat checkboxes/segmented buttons/sliders/inputs, section headers in small accent caps. Goal from the user: modern and sleek with personality, not obviously AI/fake, not default-Blizzard. Cycle buttons became segmented pickers.
- **Font: Poppins** (Regular + SemiBold) bundled in `Media/` with `OFL.txt`, downloaded from Google's font repo. SIL OFL permits bundling and redistribution; the license file must stay with the font. The user was told fonts ship with the addon and need one full game restart to load. WoW's built-in fonts were rejected as too stiff.
- **Verify API behavior by reading Blizzard's real source instead of guessing.** The public mirror is `https://github.com/Gethe/wow-ui-source` (branch `live`). File listing: `https://api.github.com/repos/Gethe/wow-ui-source/git/trees/live?recursive=1`; raw files at `raw.githubusercontent.com/Gethe/wow-ui-source/live/<path>`. It tracks the newest retail client, so the Forever client could differ slightly. This is how the color picker bug was solved.
- **Color picker rule (cost three attempts)**: Blizzard's `ColorPickerFrame` registers `GLOBAL_MOUSE_DOWN` and, on any mouse press outside the wheel's own frames (checked with `DoesAncestryIncludeAny`), runs `cancelFunc` and hides itself. Any helper UI shown while the wheel is open **must be a child of `ColorPickerFrame`**. Also, calling `SetupColorPickerAndShow` again while open re-cancels. Class buttons now call `ApplyPresetColor` (applies the color via `SetBarColor` and calls `Content.ColorPicker:SetColorRGB` on the open wheel) and never reopen the wheel. `pickerOriginal` stores the starting color so Cancel restores it.
- **`SetStatusBarTexture` resets a StatusBar's color to white.** Any code that sets a texture each refresh must re-set the color each refresh.
- **Shared dark-tint helpers in `DarkUI.lua`**: `SetLockedColor(tex, r, g, b)` (re-applies if Blizzard recolors, always forces alpha 1, which is why it was wrong for the chat background) and `ApplyTint(tex, on, r, g, b, nr, ng, nb)` (locked dark when on; when off, removes the lock and restores white or the given normal color).
- **Class color strip goes under the frame art, not on top**, matte (solid, shade-scaled), sized to the health bar. The first version (alpha 0.75, sized to `ManaBarArea`, drawn over the art) overshot the frame and looked glossy.
- **Camera zoom cap**: from memory, `cameraDistanceMaxZoomFactor` is capped at 2.6 in retail (default slider max 1.9); addons only set the CVar. Not verified in this client. A test was given to the user (`/console cameraDistanceMaxZoomFactor 4` then print the CVar); the result was not reported. Settings slider max is 2.6.
- **Commit trailer**: end commit messages with the `Co-Authored-By` line given by the harness at the time. Commits so far used `Claude Opus 5.5` / `Claude Sonnet 5.5` per the then-current harness instruction.

---

## 4. Technical Context

### Stack
- Lua 5.1 (WoW flavor), no libraries, no Ace3. Plain frames and events. No Lua interpreter available locally: **nothing can be syntax-checked outside the game.** Python is not installed (use PowerShell for scripted edits). `gh` CLI is not installed (use `Invoke-RestMethod` against the GitHub API).
- Files are mostly CRLF; `BuffCatalog.lua` is LF. `Core/UI.lua` was rewritten this session and converted to CRLF.

### File structure (`JackiesForeverSuite/`)
```
JackiesForeverSuite.toc     Interface 16001, SavedVariables: JackiesForeverSuiteDB
CLAUDE.md                   project rules (also loaded by Claude Code)
NOTES.md                    status checklist, mostly never filled in
Core/Init.lua               ns, event bus, module registry, DB helpers
Core/Config.lua             ns.defaults (all default settings)
Core/BuffCatalog.lua        ns.buffCatalog (per-class buff list)
Core/UI.lua                 /reindeer settings window (6 pages)
Media/                      Poppins-Regular.ttf, Poppins-SemiBold.ttf, OFL.txt
Modules/QoL.lua WorldMap.lua TrackerBar.lua DarkUI.lua
        WindowMover.lua BuffReminders.lua FutureHooks.lua
```
TOC load order: Init, Config, BuffCatalog, UI, then modules. (Check the `.toc` if adding files; `Media/` files are not listed there, fonts are referenced by path.)

### Architecture
- `local addonName, ns = ...` in every file. `ns:RegisterEvent(event, fn)`; `ns:RegisterModule(key, table)` (calls `OnInit` on `ADDON_LOADED` after defaults merge, `OnEnable` on `PLAYER_ENTERING_WORLD`); `ns:GetDB()` returns `JackiesForeverSuiteDB`; `ns:IsCombatLocked()`, `ns:SafeValue(v)`, `ns:Print(msg)`.

### Settings window (`Core/UI.lua`, rewritten this session)
- Constants at top: `WINDOW_W, WINDOW_H = 860, 540`, `SIDEBAR_W = 180`, `CONTENT_X`, `PAGE_W`, `COL2 = 320` (x of the right-hand column on a page). Color table `C` (bg, sidebar, border, surface, hover, text, muted, dim, onAccent, accent). Fonts created with `CreateFont`: `JFS_FontBody` (12), `JFS_FontSmall` (11), `JFS_FontSection` (SemiBold 10, accent), `JFS_FontClose`, `JFS_FontTitle` (SemiBold 19), `JFS_FontBrand` (SemiBold 16). `MEDIA = "Interface\\AddOns\\" .. addonName .. "\\Media\\"`.
- `PAGES` table (nav label + description) drives the sidebar and page header: 1 Quality of Life, 2 World Map, 3 Tracker Bar, 4 Dark UI, 5 Windows, 6 Buff Reminders. `panels[1..6]`.
- Helpers (page content coordinates are relative to the page panel, x/y from top-left, y negative): `AddBox(frame, fill, border)`, `Text(parent, font, x, y, str)`, `CreateSection(parent, label, y)`, `CreateCheckbox(parent, label, x, y, getter, setter)`, `CreateButton(parent, text, x, y, w, h, onClick)`, `CreateSegmented(parent, label, x, y, options, getter, setter, segW)`, `CreateSlider(parent, label, x, y, min, max, step, getter, setter, width)`, `CreateInput(parent, x, y, w, placeholder)`, `CreateNavButton`, `SelectTab`.
- Frame name `JackiesForeverSuiteFrame` is in `UISpecialFrames` (Escape closes it). Reload UI button is at the bottom of the sidebar.
- Dark UI page: "Darkened Bars" checkbox, swatch + "Bar Color" button + hex input, then Unit Frames (flat bars, class portraits, **Class Color Frames** in the right column) and Action Bars sections. The class color panel and Blackout button live inside the Bar Color click handler's setup (`BuildPresets`, `ApplyPresetColor`, `OpenBarColorPicker`, `PICKER_EXTRA_HEIGHT`).
- Buffs page: 3-column grid, each row = checkbox, 18px spell icon (`C_Spell.GetSpellInfo(name).iconID`, question-mark fallback, `SetTexCoord(0.08, 0.92, ...)`, black 1px edge), name; custom buffs listed with inline `|T...|t` icons; Enter in the input adds a buff.

### Constraints (from `CLAUDE.md`, must be respected)
1. Do not invent WoW API functions, events, or frame methods; if unsure, say so and verify (fstack/`/run` readout, or read Blizzard's source from the mirror above).
2. Change only what the task requires; no unrequested refactors.
3. Return only changed functions unless asked (in practice this project edits files directly and summarizes).
4. 2-3 sentence explanation per change.
5. Respect combat lockdown (protected frames: action bars, MultiBars; check `ns:IsCombatLocked()`, defer to `PLAYER_REGEN_ENABLED`).
6. Use `ns:SafeValue` for possibly-secret values.
7. Mention (don't fix) bugs outside the task in one line.
8. No emojis in code or comments.

### Verified frame names (from the user's `/fstack` screenshots; trust these)
Session 1: `MainActionBar` (`.BorderArt`, `.EndCaps`), `ActionButton1-12` etc. (`.IconMask`, `.SlotBackground`, `NormalTexture`), `MicroMenuContainer` > `MicroMenu`, `BagsBar` and bag buttons, `MinimapCluster`, panels (`PlayerSpellsFrame`, `CommunitiesFrame`, `LFGListingFrame`, `CollectionsJournal`, `LegacySystemFrame`, `WorldMapFrame.BorderFrame.NineSlice`), `ObjectiveTrackerFrame`, `BuffFrame.AuraContainer`.

Session 2 additions:
- Chat: `ChatFrame1Background` (global texture, now untouched), `ChatFrame1EditBox` (`.ChatFrame1EditBoxMid`, `ChatFrame1EditBoxFocusMid`; textures UV-tiled), `ChatFrame1Tab` (`.ActiveMiddle`, `.HighlightMiddle`, `.Middle`), `GeneralDockManager`, `ChatFrameChannelButton` (atlases `chatframe-button-up/down/highlight`, `chatframe-button-icon-voicechat`), `ChatFrameMenuButton`, `QuickJoinToastButton` (`.FriendsButton`, `.QueueButton`, `.Toast`, `.Toast2`), `ChatFrame1ButtonFrame` (`.ChatFrame1ButtonFrameBackground`).
- Minimap: `MinimapCluster.ZoneTextButton` (`.StateTexture`, `.AddTexture`, `MinimapZoneText`; atlas `ui-hud-minimap-header-button`), `MinimapCluster.IndicatorFrame.MailFrame` > `MiniMapMailIcon` (atlas `ui-hud-minimap-mail-icon`), `MinimapCluster.MinimapContainer.<unnamed>` with `.Background` (atlas `UI-HUD-Minimap-DayCycle`) and a region with atlas `UI-HUD-Minimap-Frame-Cycle`, `LibDBIcon10_BugSack` (`.border`, `.background`, `.icon`; child of `Minimap`).
- Player frame: `PlayerFrame.PlayerFrameContent.PlayerFrameContentMain` (children `ManaBarArea`, `HitIndicator`, `PlayerName`, contextual), `PlayerFrame.PlayerFrameContainer.FrameTexture`. `PlayerName` is the clear box the class strip sits behind. (`ManaBarArea` is wider than the visible bar: do not size to it.)
- Color picker structure (from Blizzard source): `ColorPickerFrame.Content.ColorPicker` (wheel, has `SetColorRGB`), `.Content.HexBox`, `.Content.ColorSwatchCurrent/Original`, `ColorPickerFrame.Footer.OkayButton/CancelButton`.

---

## 5. Critical Code & Artifacts

### Defaults (`Core/Config.lua`, relevant parts)
```lua
tracker = { enabled = true, mode = "XP", locked = false, layoutVersion = 2,
    width = 640, height = 30, fontSize = 22, fontOutline = "OUTLINE", texture = "Flat",
    hideBlizzardXP = true, autoHideMaxXP = false, autoSwitchMaxLevel = false,
    selectedFaction = "", point = "BOTTOM", relPoint = "BOTTOM", x = 0, y = 45 },
darkUI = { enabled = true, color = { r = 0.18, g = 0.18, b = 0.22 },
    flatBars = true, classPortraits = true, hideHotkeys = false, hideMacroText = false,
    hideGryphons = false, classColorFrames = true },
buffReminders = { enabled = true, iconSize = 44, point = "CENTER", relPoint = "CENTER",
    x = 0, y = 120, classBuffs = {} },
```

### `Modules/DarkUI.lua` key tunables
`ACTION_BAR_STRENGTH 0.7`, `BORDER_THICKNESS 2`, `BAR_GAP_EXTRA 4`, `MICRO_SIZE_BOOST 1.2`, `MAIL_MIN_BRIGHTNESS 0.45`, `MAIL_OUTLINE_SIZE 1.5`, `CLASS_NAME_SHADE 0.85`, `CLASS_NAME_HEIGHT 14`. Public methods: `ApplyAll`, `ApplyNamedTextures`, `ApplyMicroButtons/Scale/Align`, `ApplyBarGap`, `ApplyBagButtons`, `ApplyBuffBorders`, `ApplyGryphons`, `ApplyChat` (tabs, edit box, side buttons only), `ApplyMinimapExtras` (header, mail icon, day/night dial, LibDBIcon rings), `ApplyClassColorFrame`, `ApplyFlatBars`, `ApplyClassPortraits`, `ApplyActionBarText`. `ApplyAll` runs even when Darkened Bars is off (to restore). `OnEnable` also calls `ApplyClassColorFrame` immediately and after 1s, and re-applies chat/minimap extras after 3s.

### `Modules/TrackerBar.lua`
```lua
local XP_COLORS = {
    gained = { 0.10, 0.27, 0.80, 0.95 },   -- dark blue
    rested = { 0.45, 0.75, 1.00, 0.85 },   -- light blue
    quest  = { 1.00, 0.589, 0.00, 1 },     -- amber, EasyExperienceBar default #FF9600
}
```
Layers back to front: restedBar, questBar, mainBar. In XP mode `Refresh` re-sets quest and rested colors every refresh (see decision about `SetStatusBarTexture`). Bottom-right text: `"|cffFF9600Completed: %.1f%%|r - |cff73BFFFRested: %.1f%%|r"`. The tracker bar's own text still uses `STANDARD_TEXT_FONT`, not Poppins.

---

## 6. Open Issues / Bugs / TODOs

### Verify first (all untested)
1. Full game **restart** (new font files), then `/reindeer`: text visible in Poppins, long labels fit, buff names do not truncate badly, all 6 pages render, no BugSack errors. Compare to the user's earlier screenshot (Arial Narrow version) which looked right structurally.
2. Class color buttons in the Bar Color wheel: clicking Hunter must turn bars green and keep the wheel open; Cancel restores the starting color; OK keeps it.
3. Blackout button position and the wheel window growth (`PICKER_EXTRA_HEIGHT`): does the button clear the wheel, does the window grow the way assumed (wheel pinned top, footer pinned bottom)? If not, ask for a screenshot.
4. Mail icon look, day/night dial, chat tabs, chat edit box, chat side buttons, zone header, LibDBIcon rings (user may find some pieces still bright; needs `/fstack` for those).
5. Class color strip brightness at 0.85; later maybe 0.95 if still too dark.
6. All session 1 untested items (Buffs logic, Darkened Bars toggle, micro alignment, buff outlines, tracker 22pt font, quest header).

### Known / suspected problems
- Settings window dimensions assumed to fit text at the new Poppins sizes; untested.
- Day/night dial, mail icon (`MiniMapMailIcon` global), chat edit box end pieces, chat tab pieces other than Middle/ActiveMiddle are by Blizzard naming convention; the code skips missing ones.
- Reagent bag outline (once reported missing), bag black squares (dropped), other Objective Tracker section headers likely still bright, debuff borders not darkened.
- Default bar color `#2E2E38` vs true black: the user keeps choosing black; unresolved whether the default should change.
- Buff reminder shows only the first missing buff (idea: one icon per missing buff).
- Catalog spell names are English guesses; "learned" test relies on `C_Spell.GetSpellInfo(name)` returning nil when unknown (unverified in this client).
- Rogue has no catalog (poisons are weapon enchants).
- Ideas offered, not done: class color strip on target/focus frames; one icon per missing buff; push to GitHub.
- `ApplyAll` on every `ADDON_LOADED` is wasteful but harmless.
- QoL, WorldMap, WindowMover never reviewed.
- Tracker bar text uses Blizzard's standard font, not Poppins (not requested).

### Next concrete steps
1. Ask the user to fully restart WoW, `/reindeer`, and report BugSack errors and screenshots.
2. Fix reported issues one at a time (see workflow in section 8).
3. Ask which broken things remain in QoL / WorldMap / WindowMover / tracker modes (REP, HONOR, RANK).
4. Commit locally when asked; push to GitHub only when told to.

---

## 7. Conversation Notes / Preferences

From the user's global `CLAUDE.md` and both sessions:
- **Never use emojis.** No praise openers. Avoid "I think / I feel / I believe", "I'm excited/happy to". Avoid the "That's not X, it's Y" frame and "honestly".
- No commenting on the user's emotional state. No padding; a one-sentence answer stays one sentence.
- Take a clear position when asked; give the strongest counter-argument once; push back on gaps in their reasoning, measured.
- Honesty first: say "I don't know", say what can't be done and why, flag uncertainty, own mistakes briefly and **wait for confirmation before fixing a mistake**. Never pretend a failed action worked.
- Bad idea: first time say why and suggest an alternative; if they insist, state the specific risk once and ask to confirm; after confirmation do it with no further commentary.
- Structure: answer first, then explanation. Headers for long answers. Complex instructions one step at a time (2-3 simple steps may go together). Tables only for 4+ items. **Bold only the single key takeaway.**
- Code: the user is new to coding; explain terms (function, API, variable, library, loop, setting) with analogies when useful. Edits go directly to files; summarize in plain language and explain the key lines.
- After finishing a task offer 2-3 next directions. Do not suggest tangential improvements mid-task. If the user is clearly done, stop.
- If you spot a bug they didn't ask about, mention it briefly, then wait.
- Address them as "you". Contractions, short sentences. No slang or forced humor. Pronouns: they/them if unknown.

Session-specific:
- The user dictates visual requests loosely ("thicker", "goofy", "weird rectangle", "piss yellow", "matte"), and sends `/fstack` screenshots. Interpret, state the interpretation, and expose a one-line constant they can ask to nudge ("brighter", "taller", "more").
- **They get frustrated when a fix does not address what they actually saw** ("you're not listening"): when a repeated report says something still fails, stop theorizing, read the real source or ask for a readout, then state the actual cause. Do not guess at Blizzard behavior twice.
- Ask before downloading things (the Poppins download was explained and approved first, including the legal question). Explain legality plainly.
- **No pushing to GitHub until they say so.** Local commits only when asked. They asked to commit everything locally at the end of session 2 (done, `704397f`).
- Always deploy to the in-game folder after edits so the user only has to `/reload` (and fully restart after new files).
- WoW: Forever client facts the user supplied: addons load from `...\World of Warcraft\_forever_\Interface\AddOns`; they play a Paladin (level 36 in screenshots), BugSack and EasyExperienceBar are installed.
- Model guidance already given: Sonnet 5.5 at Medium effort for coding; Opus only for a bug Sonnet fails twice; Haiku for prompt drafting. Fresh chat per bug, send exact error text, keep `CLAUDE.md` short.

---

## 8. What the new Claude should do first

1. Read `CLAUDE.md` in `JackiesForeverSuiteRepo\JackiesForeverSuite\` and this file. Do not re-debate the decisions in section 3.
2. Run the robocopy deploy (section 2) to confirm the in-game copy matches the repo; it is safe to repeat.
3. Tell the user, in a few lines, what is written but untested (section 2 and section 6 "Verify first") and ask them to **fully restart WoW**, open `/reindeer`, and report BugSack errors, plus whether the class color buttons in the Bar Color wheel now work.
4. Work only from `/fstack` screenshots, `/run print(...)` readouts, or Blizzard's real source (Gethe mirror) for any new frame or API behavior. Never guess frame names or API behavior.
5. Fix one reported issue at a time: edit in the repo, deploy, give a short summary with "what to check" and assumptions, then wait.
6. Do not commit or push until the user asks. Commit locally only unless they say push.
7. End the turn by offering 2-3 next directions.
