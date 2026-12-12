# JackiesForeverSuite - Handoff Document

Written 2026-12-12. Read this fully before touching anything. Everything below is from the previous session; nothing in it has been re-verified by running the game (there is no way to run WoW from the tooling).

---

## 1. Project / Goal Summary

A modular World of Warcraft addon, **JackiesForeverSuite**, for the **"WoW: Forever"** client (addon `## Interface: 16001`). Lua only. The owner (Jackie, new to coding) had a baseline addon from another AI with most features present but needing a lot of debugging and polish. Work so far has been mostly UI polish (the "Dark UI" module), a rebuilt Buff Reminders tab, and a tracker bar restyle.

Modules (one file each in `Modules/`): QoL, WorldMap, TrackerBar, DarkUI, WindowMover, BuffReminders, FutureHooks (placeholder only). Settings window opens with `/reindeer`.

The client is a **modern retail-style engine** (Dragonflight-and-later UI: `NineSlice`, `MainActionBar`, `MicroMenu`, `BagsBar`, `PlayerSpellsFrame`, `C_Spell`, `C_UnitAuras`, `ColorPickerFrame:SetupColorPickerAndShow`) but the **content looks Classic-era** (Blessing of Might, Divine Spirit, Ice Armor, PvP "Rank Points", "Seal twisting" in notes). So expect modern frame names with older spells.

---

## 2. Current Status

### Locations
| What | Path |
|---|---|
| **Working repo (edit here)** | `C:\Users\braej\Documents\JackiesForeverSuiteRepo` (git clone, branch `main`, remote = user's GitHub repo `jackiereindeer/JackiesForeverSuite`) |
| Addon source inside the repo | `C:\Users\braej\Documents\JackiesForeverSuiteRepo\JackiesForeverSuite\` |
| **In-game copy (what WoW loads)** | `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\JackiesForeverSuite\` |
| Old duplicate (stale backup, ignore) | `C:\Users\braej\Documents\JackiesForeverSuite` |
| GitHub | https://github.com/jackiereindeer/JackiesForeverSuite (addon lives in subfolder `JackiesForeverSuite/` of the repo) |

### Git state
Only one commit exists (`ac92444 Add files via upload`). **Everything done this session is uncommitted and NOT pushed.** The user explicitly said "no pushing yet." Do not commit or push unless they say so.

Modified: `Core/Config.lua`, `Core/UI.lua`, `JackiesForeverSuite.toc`, `Modules/BuffReminders.lua`, `Modules/DarkUI.lua`, `Modules/TrackerBar.lua`.
New/untracked: `Core/BuffCatalog.lua`, `CLAUDE.md`, `NOTES.md`, and this `HANDOFF.md` (repo root).

### Deploy step (do after EVERY edit; WoW reads the Program Files copy, not the repo)
```powershell
$src='C:\Users\braej\Documents\JackiesForeverSuiteRepo\JackiesForeverSuite'; $dst='C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\JackiesForeverSuite'; robocopy $src $dst /E /XF CLAUDE.md NOTES.md /NJH /NJS /NP
```
Robocopy exit code 1 means "files copied", not an error. Then the user runs `/reload` in game.

### Done and CONFIRMED working by the user (they said so)
- Dark UI: panels (LFG, character, spellbook `PlayerSpellsFrame`, objective tracker, Communities, LFG listing, Collections Journal, `LegacySystemFrame`, world map border) darkened.
- Action bar art darkened; gryphons (end caps) can be hidden via option; bar spacing; per-button rounded outline; big rectangle around main bar removed.
- Micro menu button frames darkened; rectangle behind micro menu removed.
- Bag buttons (backpack, 4 bags, reagent bag, keyring) darkened with outline; rectangle behind bag bar removed; gold bag outlines fixed (via locked color hook).
- Buff reminder glow size fixed.
- Micro menu **size** "is good" (after the 1.2 boost).

### Done but UNTESTED in game (written, deployed, never confirmed)
- **Buffs tab rebuild** (per-class checkbox list, groups, alt names, learned-spell filtering, custom buffs). First thing to verify: no BugSack errors on `/reload`, tab renders, Paladin's two old buffs pre-checked.
- **Dark UI tab rework**: "Darkened Bars" toggle (replaces Enable + Blackout), single "Bar Color" button + swatch + Hex box. Toggle-off now restores originals.
- **Micro menu vertical alignment** (`ApplyMicroAlign`): user said it was out of space / needed to move down; the fix was deployed afterwards and the user has not reported back on it.
- **Escape closes `/reindeer`** (`UISpecialFrames`).
- **Tracker bar**: font default 22 (2x), width 640, height 30, one-time migration for saved settings, new XP colors (dark blue gained, light blue rested, yellow quest XP `#FFD100`), colored "Completed / Rested" text.
- **Quest tracker header** darkening (`QuestObjectiveTracker.Header.Background`).
- **Buff icon dark outlines** (`BuffFrame.AuraContainer` children, refreshed on `UNIT_AURA`).
- Empty action-slot art hidden together with gryphons (uses `SlotBackground` / `SlotArt`; `SlotBackground` confirmed to exist via fstack, effect not confirmed).

### Abandoned / not working
- **Black square behind bag icons**: two attempts, neither worked. The user said "honestly its fine" and dropped it. Do not spend more time unless asked. (Code still in `ApplyBagButtons` that hides an unnamed same-atlas region; harmless.)

### Not touched at all
QoL, WorldMap, WindowMover, FutureHooks modules have not been reviewed or debugged this session. The user's original complaint was "things not working"; only Dark UI, Buffs, and Tracker were addressed.

---

## 3. Key Decisions & Rationale

- **Names over spell IDs** for buffs: the existing system matched aura names, and the client's spell IDs are unknown. Catalog is English names.
- **Unlearned spells are never reminded**: `C_Spell.GetSpellInfo(name) ~= nil` is the "learned" test. The catalog is deliberately broad (all eras); the filter keeps it safe. Unlearned spells show gray in the UI.
- **Buff groups** (`group = "aura"` etc.): if any watched member of a group is active, none nag. Needed so picking two auras doesn't cause a permanent reminder.
- **`alt` names** treat Greater/Prayer/Gift versions as the same buff (e.g. "Greater Blessing of Might" satisfies "Blessing of Might").
- **Only out-of-combat maintenance buffs in the catalog.** User explicitly removed Paladin seals and anything reapplied in combat (Shield Block style). Also removed: Slice and Dice, Fear Ward, Ice Barrier, Mana Shield, Earth Shield. Kept Shaman Lightning/Water Shield (flagged to user; they didn't object).
- **`classBuffs` default is `{}`**: `MergeDefaults` (in `Init.lua`) re-adds missing array indices on every load, so a non-empty default list would resurrect buffs the user unchecked. Do not put per-class defaults back.
- **Bar/art removal uses `SetAlpha(0)`, not `Hide()`**: combat-safe and Blizzard's show/hide calls don't undo it.
- **Rounded outlines are a scaled copy of the button's own frame atlas drawn behind it** (`GetButtonBorder`). The first attempt (four rectangular strips) was rejected: "rigid squares around curved edges."
- **Micro menu scaling is done on `MicroMenuContainer`** (the main action bar is anchored to it, so neighbors follow). Alignment is done by moving `MicroMenu` inside the container, NOT the container (moving the container would drag the main bar).
- **Matching micro size**: first matched frame height (40) -> too small; then art height (41) -> scale 1.0976, still looked small because the art has empty margin; `MICRO_SIZE_BOOST = 1.2` added by eye.
- **Default bar color stayed `#2E2E38` (0.18, 0.18, 0.22)**, not pure black, because it matches the look the user approved. The user said "pitch black like we have it rn" (they think it's black). Told them `#000000` is one hex entry away. Unresolved whether they want the default changed.
- **"Darkened Bars" = `db.darkUI.enabled`**. When off, `GetDarkColor()` returns white (1,1,1) and strength 1, borders/rectangles return to alpha 1, outlines hidden, gap and micro scale restored. Flat bars / class portraits / hotkey options still gate on it.
- **Tracker migration** uses `layoutVersion` (default 2). Fresh installs get the new defaults and skip migration; old saves (no key) get fontSize doubled (cap 32), height >= 30, width >= 640 once.
- **Never edit by guessing frame names.** The workflow that works: user runs `/fstack` over the frame, sends a screenshot, then code targets the exact names. `/run` one-liners with `print()` are used to read scales/anchors. The user is happy to send screenshots.

---

## 4. Technical Context

### Stack
- Lua 5.1 (WoW flavor), no external libraries, no Ace3. Plain frames and events.
- Retail-style Blizzard UI API. No Lua interpreter available locally; **nothing can be syntax-checked outside the game.** Python is not installed (use PowerShell for scripted edits).
- Files are mostly **CRLF** (`UI.lua`, `DarkUI.lua`, `BuffReminders.lua`); `BuffCatalog.lua` is LF. The Edit tool handles this fine; for scripted splices use PowerShell `[System.IO.File]` and preserve line endings (see how it was done: read text, detect `` `r`n ``, convert replacement text, `WriteAllText` with UTF-8 no BOM).

### File structure (`JackiesForeverSuite/`)
```
JackiesForeverSuite.toc     Interface 16001, SavedVariables: JackiesForeverSuiteDB
CLAUDE.md                   project rules (also loaded by Claude Code)
NOTES.md                    status checklist, mostly never filled in
Core/Init.lua               ns, event bus, module registry, DB helpers
Core/Config.lua             ns.defaults (all default settings)
Core/BuffCatalog.lua        ns.buffCatalog (per-class buff list)   [NEW]
Core/UI.lua                 /reindeer settings window, 7 tabs
Modules/QoL.lua WorldMap.lua TrackerBar.lua DarkUI.lua
        WindowMover.lua BuffReminders.lua FutureHooks.lua
```
TOC load order: Init, Config, BuffCatalog, UI, then modules.

### Architecture
- `local addonName, ns = ...` in every file; `ns` is the shared table.
- `ns:RegisterEvent(event, fn)` multiplexes one event frame; `fn(event, ...)`.
- `ns:RegisterModule(key, table)`; Init calls `mod:OnInit()` on `ADDON_LOADED` (after defaults merge) and `mod:OnEnable()` on `PLAYER_ENTERING_WORLD`.
- `ns:GetDB()` returns `JackiesForeverSuiteDB`; defaults merged by `MergeDefaults` (recurses tables, fills only nil keys; array defaults get re-filled by index, hence the `classBuffs = {}` decision).
- `ns:IsCombatLocked()`, `ns:SafeValue(v)` (returns nil if `issecretvalue`), `ns:Print(msg)`.
- Settings window: `UI.lua` helpers `CreateCheckbox(parent,label,x,y,getter,setter)`, `CreateSlider`, `CreateButton(parent,text,x,y,w,h,onClick)`, `CreateCycleButton`. Panels `panels[1..7]`: 1 QoL, 2 World Map, 3 Tracker Bar, 4 Dark UI, 5 Windows, 6 Buffs, 7 Future. Window is 640x480, panels are 612x392 inner area. Frame name `JackiesForeverSuiteFrame` is in `UISpecialFrames`.

### Constraints (from `CLAUDE.md`, must be respected)
1. Do not invent WoW API functions, events, or frame methods; if unsure, say so and stop (ask for an fstack/`/run` readout instead).
2. Change only what the task requires; no unrequested refactors.
3. Return only changed functions unless asked.
4. 2-3 sentence explanation per change.
5. Respect combat lockdown (protected frames: action bars, MultiBars; every such function checks `ns:IsCombatLocked()` and defers to `PLAYER_REGEN_ENABLED`).
6. Use `ns:SafeValue` for possibly-secret values.
7. Mention (don't fix) bugs outside the task in one line.
8. No emojis in code or comments.

### Verified frame names (from the user's `/fstack` screenshots; trust these)
- Action bar: `MainActionBar` (`.BorderArt`, `.EndCaps`, `.EndCaps.LeftEndCap/.RightEndCap`), buttons `ActionButton1-12`, `MultiBarBottomLeftButtonN`, etc. Button parts: `.IconMask`, `.SlotBackground`, `NormalTexture`. `MultiBarBottomLeft` and `MultiBarBottomRight` are anchored `BOTTOMLEFT` of `MainActionBar` at y offset 49 (height 45).
- `MainActionBar` anchored `BOTTOMRIGHT` to `MicroMenuContainer` `BOTTOMLEFT` (-4.5, -4).
- Micro menu: `MicroMenuContainer` > `MicroMenu` (`.BackgroundArt`, `.BorderArt`); each micro button has `.Background`, `.PushedBackground` (atlas `UI-HUD-MicroMenu-ButtonBG-Up/Down`); icons are separate unnamed textures. Button frame 40 tall, Background art 41, `ActionButton1` is 45.
- Bags: `BagsBar` (`.BorderArt`), `MainMenuBarBackpackButton`, `CharacterBag0Slot`..`CharacterBag3Slot`, `CharacterReagentBag0Slot`, `KeyRingButton`; each has `NormalTexture` (atlas `ui-hud-actionbar-iconframe-bags`), `IconBorder`, masks.
- Minimap: `MinimapCluster`, `MinimapBackdrop`, `MinimapCompassTexture`, `MinimapCluster.ZoneTextButton`.
- Panels: `PlayerSpellsFrame` (+`NineSlice`, `TopTileStreaks`, global `PlayerSpellsFrameBg`), `CommunitiesFrame` (+`CommunitiesFrameBg`), `LFGListingFrame` (+`LFGListingFrameBg`), `CollectionsJournal`, `LegacySystemFrame`, `WorldMapFrame.BorderFrame.NineSlice`.
- Trackers: `ObjectiveTrackerFrame` (`.NineSlice`, `.Header.Background`), `QuestObjectiveTracker.Header.Background`.
- Buffs: `BuffFrame.AuraContainer` children, each with `.Icon`.
- Readouts the user gave: `MicroMenuContainer` scale was 1.1250 then 1.0976 after our changes, anchored `BOTTOM` x=103.56 y=5.33; `MicroMenu` scale 1.

---

## 5. Critical Code & Artifacts

### `Core/Config.lua` (current defaults, abridged to what matters)
```lua
tracker = {
    enabled = true, mode = "XP", locked = false,
    layoutVersion = 2,              -- see TrackerBar:OnInit
    width = 640, height = 30, fontSize = 22, fontOutline = "OUTLINE",
    texture = "Flat", hideBlizzardXP = true, autoHideMaxXP = false,
    autoSwitchMaxLevel = false, selectedFaction = "",
    point = "BOTTOM", relPoint = "BOTTOM", x = 0, y = 45,
},
darkUI = {
    enabled = true,                              -- the "Darkened Bars" toggle
    color = { r = 0.18, g = 0.18, b = 0.22 },    -- "Bar Color"; blackoutMode was removed
    flatBars = true, classPortraits = true,
    hideHotkeys = false, hideMacroText = false,
    hideGryphons = false,                        -- also hides empty-slot art
},
buffReminders = {
    enabled = true, iconSize = 44,
    point = "CENTER", relPoint = "CENTER", x = 0, y = 120,
    classBuffs = {},                             -- per class: list of watched buff names
},
```

### `Core/BuffCatalog.lua` (format; one class shown, file has WARRIOR, PALADIN, PRIEST, MAGE, DRUID, HUNTER, WARLOCK, SHAMAN, DEATHKNIGHT; ROGUE intentionally absent)
```lua
ns.buffCatalog = {
    PALADIN = {
        { name = "Blessing of Might", alt = { "Greater Blessing of Might" } },
        -- ...Wisdom, Kings, Salvation, Light, Sanctuary the same way...
        { name = "Devotion Aura", group = "aura" },
        -- ...Retribution, Concentration, Sanctity, 3 resistance auras, Crusader Aura...
        { name = "Righteous Fury" },
    },
    -- name = exact English spell/buff name
    -- alt   = other buff names that count as the same buff
    -- group = mutually exclusive set (aura/armor/aspect/form/stance/shield/presence)
    -- UI fits at most 27 entries per class (3 columns x 9 rows)
}
```

### `Modules/BuffReminders.lua` (logic that matters)
```lua
-- file-local helpers: GetCatalog, FindEntry, EnsureList, SpellIsLearned(name),
-- GetPlayerBuffNames() (set of aura names via C_UnitAuras.GetAuraDataByIndex "HELPFUL"),
-- IsActive(have, name, entry) (name or any alt), GetMissingBuff()
-- GetMissingBuff: groups satisfied if any watched member active; skips unlearned
-- catalog spells; returns first missing name + icon; custom (non-catalog) names
-- are always reminded; returns nil,nil if auras unreadable.
-- Public methods on the module (used by UI.lua Buffs tab):
function BuffReminders:IsLearned(name)
function BuffReminders:IsWatched(classFile, name)
function BuffReminders:SetWatched(classFile, name, on)
function BuffReminders:GetCustom(classFile)        -- watched names not in catalog
function BuffReminders:AddBuff(classFile, name)    -- catalog name (case-insensitive) => checks it, else adds custom
function BuffReminders:RemoveLastCustom(classFile)
function BuffReminders:UpdateState()               -- shows ONE icon for first missing buff
-- Reminder button: SecureActionButtonTemplate, type=spell, unit=player.
-- Glow texture is centered and sized iconSize * 1.72 (Interface\Buttons\UI-ActionButton-Border).
```

### `Modules/DarkUI.lua` (structure and key helpers)
```lua
local function IsDarkened() return ns:GetDB().darkUI.enabled and true or false end
local function GetDarkColor()                       -- white when off => restores art
    local db = ns:GetDB().darkUI
    if not db.enabled then return 1, 1, 1 end
    return db.color.r, db.color.g, db.color.b
end
local function GetBarStrength() return IsDarkened() and ACTION_BAR_STRENGTH or 1 end  -- 0.7
local function ResolvePath(path)  -- "A.B.C" from _G, nil-safe; used for parentKey textures
local function SetLockedColor(tex, r, g, b)  -- sets color and re-applies via hooksecurefunc if Blizzard recolors
local function GetButtonBorder(btn, normal)  -- BACKGROUND copy of normal's atlas, outset by BORDER_THICKNESS (2)

-- Tunable constants: ACTION_BAR_STRENGTH 0.7, BORDER_THICKNESS 2,
--                    BAR_GAP_EXTRA 4, MICRO_SIZE_BOOST 1.2
-- Tables: DARK_TARGETS (frames whose NineSlice/named textures get tinted; entries may be
--         dotted paths), DARK_TEXTURES (unnamed textures by path), ACTION_BAR_TEXTURES,
--         BUTTON_PREFIXES, BAG_BUTTONS

-- Methods: ApplyFlatBars, ApplyClassPortraits, ApplyActionBarText, ApplyNamedTextures,
--   ApplyMicroButtons, ApplyMicroScale, ApplyMicroAlign, ApplyBarGap, ApplyBagButtons,
--   ApplyBuffBorders, ApplyGryphons, ApplyAll, OnEnable
function DarkUI:ApplyAll()
    local db = ns:GetDB().darkUI
    if not db then return end          -- runs even when "Darkened Bars" is off (to restore)
    for _, name in ipairs(DARK_TARGETS) do
        local frame = ResolvePath(name)
        if frame then DarkenFrame(frame) end
    end
    self:ApplyNamedTextures()
    self:ApplyMicroButtons()
    self:ApplyMicroScale()             -- also calls ApplyMicroAlign at its end
    self:ApplyBagButtons()
    self:ApplyBuffBorders()
    self:ApplyBarGap()
    self:ApplyGryphons()
    self:ApplyFlatBars()
    self:ApplyClassPortraits()
    self:ApplyActionBarText()
end
-- Events at file end: PLAYER_REGEN_ENABLED (flush barGapPending / microScalePending /
-- microAlignPending), UNIT_AURA player (queued C_Timer.After(0) -> ApplyBuffBorders),
-- ADDON_LOADED (re-runs ApplyAll when enabled; needed for load-on-demand frames like PlayerSpellsFrame).
```
Pattern used for moving Blizzard-managed frames (bar gap, micro align, micro scale): read current value; if it differs from what we last applied, treat it as Blizzard's new base; apply base + our offset; `hooksecurefunc(frame, "SetPoint"/"SetScale", ...)` with an `applying` guard flag re-runs the function; defer in combat.

### `Modules/TrackerBar.lua` (changed parts)
```lua
local XP_COLORS = {
    gained = { 0.10, 0.27, 0.80, 0.95 },   -- dark blue
    rested = { 0.45, 0.75, 1.00, 0.85 },   -- light blue
    quest  = { 1.00, 0.82, 0.00, 0.95 },   -- quest "?" yellow
}
-- Layers (back to front): restedBar (cur+rested), questBar (cur+completedQuestXP), mainBar (cur)
-- bottomRight text: "|cffFFD100Completed: x%|r - |cff73BFFFRested: y%|r"
function TrackerBar:OnInit()   -- one-time upgrade of old saved settings
    local db = ns:GetDB().tracker
    if not db.layoutVersion or db.layoutVersion < 2 then
        db.fontSize = math.min(32, (db.fontSize or 11) * 2)
        db.height = math.max(db.height or 20, 30)
        db.width = math.max(db.width or 480, 640)
        db.layoutVersion = 2
    end
end
```
UI font slider range is now 8-32.

### `Core/UI.lua` Dark UI tab (new controls)
Checkbox "Darkened Bars" -> `db.darkUI.enabled` + `ApplyAll`. Swatch + button "Bar Color" (`ColorPickerFrame:SetupColorPickerAndShow` with `swatchFunc`/`cancelFunc(prev)`) + Hex `EditBox` (accepts `#RRGGBB` or `RRGGBB`, applies on Enter, Esc reverts). Other checkboxes below unchanged: flat bars, class portraits, hide hotkeys, hide macro text, "Hide Action Bar Gryphons & Empty Slot Art".

---

## 6. Open Issues / Bugs / TODOs

### Verify first (all untested)
1. `/reload`, check BugSack for errors (a typo anywhere would surface here; no local linter).
2. Buffs tab renders; checkboxes toggle; custom add/remove; gray = not learned; reminder icon shows when a checked buff is missing; group logic works.
3. Dark UI tab: "Darkened Bars" on/off restores and re-darkens everything; Bar Color wheel (Cancel restores), hex box paste. Possible: the Blizzard picker may already include its own hex box (user might see two).
4. Micro menu vertical alignment after the latest change; check it does not overlap bags or the main bar after scaling to ~1.3x.
5. Buff icon outlines appear and follow buffs that appear/disappear.
6. Tracker bar: 22pt font fits (height 30 / width 640), colors read correctly, in-bar texts don't collide at width 640 (left "Level N", center "cur / max (rem)", right "x% (y%)").
7. Quest tracker header darkened.

### Known / suspected problems
- **Reagent bag** outline: user once reported it missing; later not mentioned. Unconfirmed either way.
- **Bag black squares**: unresolved, dropped by user.
- **Gryphon option** also hides empty-slot art; relies on `btn.SlotBackground` / `btn.SlotArt`.
- **Other Objective Tracker sections** (achievements, scenario, etc.) likely have their own `Header.Background` still bright.
- **Debuff borders / TempEnchant** not darkened (only buffs requested).
- **Default color** is `#2E2E38`, not true black; user may want `#000000` as default.
- **Buff reminder** shows only the first missing buff (one icon). Idea: one icon per missing buff.
- **Catalog accuracy**: spell names are English and Classic-era guesses; the "learned" check relies on `C_Spell.GetSpellInfo(name)` returning nil for unlearned spells (unverified in this client). If a known spell shows gray, the lookup behaves differently than assumed.
- **Stances/forms/presences** are listed as buffs; assumed they appear as auras (unverified).
- **Rogue** has no catalog (poisons are weapon enchants, not auras). Shaman imbues same.
- `FutureHooks.lua` is a placeholder (swing timer, seal twisting); `NOTES.md` checklist was never filled in.
- Mentioned earlier, not acted on: `ns.session`/`ApplyAll` on every `ADDON_LOADED` event is wasteful but harmless.
- QoL, WorldMap, WindowMover modules: never reviewed. The user's original problem statement was "needs a lot of debugging"; ask what is still broken there.

### Next concrete steps
1. Ask the user what they see after `/reload` and fix reported errors one at a time.
2. Fix anything from the "verify" list that fails (use `/fstack` screenshots for names).
3. Ask which broken things remain in QoL / WorldMap / WindowMover / Tracker modes (REP, HONOR, RANK).
4. When the user says so: commit and push (see commit attribution rule below).

---

## 7. Conversation Notes / Preferences

From the user's global `CLAUDE.md` and this session:
- **Never use emojis.** No praise openers. Avoid "I think / I feel / I believe", "I'm excited/happy to". Avoid the "That's not X, it's Y" frame and "honestly".
- No commenting on the user's emotional state. No padding; a one-sentence answer stays one sentence.
- Take a clear position when asked; give the strongest counter-argument once; push back on gaps in their reasoning, measured.
- Honesty first: say "I don't know", say what can't be done and why, flag uncertainty, own mistakes briefly and **wait for confirmation before fixing a mistake**. Never pretend a failed action worked.
- If they suggest a bad idea: first time, say why and suggest an alternative; if they insist, state the specific risk once more and ask to confirm; after confirmation do it with no further commentary.
- Structure: answer first, then explanation. Headers for long answers. Complex instructions one step at a time (2-3 simple steps may go together). Tables only for 4+ items. **Bold only the single key takeaway.**
- Code: the user is new to coding; explain terms (function, API, variable, library) with analogies when useful; full code with line-by-line explanation when giving code. (In practice this session: edits were made directly to files and summarized in plain language.)
- After finishing a task, offer 2-3 next directions. Do not suggest tangential improvements mid-task. If the user is clearly done, stop.
- If you spot a bug they didn't ask about, mention it briefly, then wait.
- Address them as "you". Contractions, short sentences, no slang or forced humor.
- Pronouns: use they/them if unknown.

Session-specific:
- The user dictates visual requests loosely ("thicker", "goofy", "weird rectangle") and sends screenshots; interpret, state the interpretation, and tune via a constant they can ask to nudge ("more/less").
- **No pushing to GitHub until they say so.** Commit trailer rule for this project: end commit messages with the `Co-Authored-By` line the harness specifies; end PR bodies with its generated-by line.
- Always copy to the in-game folder after edits so the user only has to `/reload`.
- Model guidance already given: Sonnet 5.5 at Medium effort for coding; Opus only for a bug Sonnet fails twice; Haiku for prompt drafting. Token-saving advice: fresh chat per bug, send exact error text, keep `CLAUDE.md` short.
- WoW: Forever client facts the user supplied: addons load from `...\World of Warcraft\_forever_\Interface\AddOns`; they play a Paladin (level 36 seen in screenshots).

---

## 8. What the new Claude should do first

1. Read `CLAUDE.md` in `JackiesForeverSuiteRepo\JackiesForeverSuite\` and this file. Do not re-debate the decisions in section 3.
2. Confirm the deployed in-game copy matches the repo (run the robocopy command in section 2; it is safe to repeat).
3. Tell the user, in a few lines, that the following are written but untested and ask them to `/reload` and report BugSack errors first: Buffs tab, Dark UI tab (Darkened Bars / Bar Color), micro menu alignment, buff outlines, tracker bar, quest header.
4. Work only from `/fstack` screenshots or `/run print(...)` readouts for any new frame; never guess frame names.
5. Fix one reported issue at a time: edit in the repo, deploy via robocopy, give a short summary with "what to check" and any assumptions, then wait.
6. Do not commit or push until the user asks. When they do, commit everything listed in section 2 (including `Core/BuffCatalog.lua`, `CLAUDE.md`, `NOTES.md`; ask whether `HANDOFF.md` should be included).
7. End the turn by offering 2-3 next directions.
