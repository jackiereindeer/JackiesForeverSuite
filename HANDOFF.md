# JackiesForeverSuite - Handoff Document

Updated 2026-12-12 (end of fourth session; sessions 2, 3 and 4 were all on 2026-12-12). Read this fully before touching anything. Nothing here has been run by the tooling: there is no way to run WoW from here, so everything marked "untested" is exactly that. "Confirmed" means the user said so or a screenshot showed it; the note says which.

---

## 1. Project / Goal Summary

A modular World of Warcraft addon, **JackiesForeverSuite**, for the **"WoW: Forever"** client (`## Interface: 16001`). Lua only. The owner (Jackie, new to coding) started with a baseline addon from another AI that needed a lot of debugging and polish.
- Session 1: Dark UI polish, rebuilt Buffs tab, tracker bar restyle.
- Session 2: full redesign of the settings window (Poppins font), more Dark UI coverage.
- Session 3: fixed a combat taint bug that made the main action bar vanish in combat; stance button outline and position; two new modules (Mouseover Macros, Swing Timer reskin); buff reminders show one icon per missing buff and the Buffs tab enforces pick-one groups; `/jfs` command, combat lock on opening, login message; tracker font change; chat menu button icon.
- Session 4: new spell cast bar module (`Modules/CastBar.lua`, four styles picked from a dropdown, red latency slit with a small ms readout, total time for crafting queues) on the Swing Timer page; swing timer fill color wheel and "Better Swing Timer" label; settings cleanup (all help/description text the user pointed out in screenshots, the whole Windows page, two tracker checkboxes and the Cycle Watched Faction button removed); Window Mover forced on and its `UIPanelWindows` taint source removed.

Modules (one file each in `Modules/`): QoL, WorldMap, TrackerBar, DarkUI, WindowMover, BuffReminders, MacroMaker, SwingTimer, CastBar (new in session 4), FutureHooks (placeholder only). Settings window opens with `/jfs` or `/reindeer`; it refuses to open in combat (prints "Jackie's Forever Suite can't be opened in combat.") but can always be closed.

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
Branch `main`, remote `origin` = `https://github.com/jackiereindeer/JackiesForeverSuite.git`. Everything through the end of session 4 is pushed: `92c27a4` (cast bar, settings cleanup, WindowMover taint fix) and `245bffb` (swing timer styles, rounded buff outlines, player frame outline/dividers/dragon, tracker bar dark style), plus a small follow-up commit with this handoff text. Check `git log -3` and `git status` to confirm. Do not commit or push again unless the user says so. "Commit" means a local commit; push to GitHub only when they say push.

PowerShell gotcha: `git commit -F - @'...'@` does not work (the here-string becomes a pathspec). Write the message to a file in the scratchpad and use `git commit -F <file>`.

### Deploy step (do after EVERY edit; WoW reads the Program Files copy)
```powershell
$src='C:\Users\braej\Documents\JackiesForeverSuiteRepo\JackiesForeverSuite'; $dst='C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\JackiesForeverSuite'; robocopy $src $dst /E /XF CLAUDE.md NOTES.md /NJH /NJS /NP
```
Robocopy exit code 1 means "files copied", not an error (the tool reports it as an error; ignore that). The user then runs `/reload`. **Exception: new files (fonts in `Media/`, new `.lua` files added to the `.toc`) are only noticed when the game fully restarts.** If the settings window text is blank, or a new module does nothing, that is the first thing to check. `MacroMaker.lua` and `SwingTimer.lua` have already been loaded by a restart (the user used both).

### Done and CONFIRMED working by the user
- (From session 1) Dark UI on panels, action bars, micro menu, bags, gryphon toggle, buff reminder glow size, micro menu size.
- Class color strip behind the player name: user saw it, asked for brighter, and said "it looks good" before that (shade now 0.85, brightness change not yet re-confirmed).
- Quest XP layer on the tracker bar is no longer gray. The amber color shows in a session 3 screenshot of the tracker bar.
- (Session 3) Settings window renders in Poppins with the sidebar layout (seen in a screenshot of the Buff Reminders page).
- (Session 3) Stance/aura button outline: user said "it looks much better and persists" (persists through aura switching).
- (Session 3) Swing timer dark reskin applies in game: user said the first (flat soft red) version "looks good, but something off", then asked for the textured crimson version (that version is untested).
- (Session 3) Mouseover Macros page loads and its dropdown lists spells: the user saw Seals, Auras and Will of the Forsaken in it, which led to the range filter.
- (Session 3, implied) The action bar combat fix: after it, the user moved straight on to other requests and never reported the bars vanishing again. They did not say "fixed" in words.
- (Session 4) The new cast bar works ("it functions good"); the Rounded style was the one they had saved and looked at.
- (Session 4) The red latency slit displays ("looks like it worked"). Their `/run print(GetNetStats())` readout showed 30 ms world latency, which makes the slit a thin sliver on a 1.5s cast.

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

Session 3 (all deployed; none confirmed unless listed in the CONFIRMED section above):
- **Action bar combat taint fix** (`DarkUI.lua`, `TrackerBar.lua`). See section 3 "Edit Mode taint rule" for the cause and the rule.
- **Stance bar raised 4px**: `"StanceBar"` added to `BAR_GAP_FRAMES`, so it gets the same `BAR_GAP_EXTRA = 4` lift as the two bottom MultiBars when Darkened Bars is on. Never commented on by the user.
- **Stance button outline** (`ApplyStanceIcons`): confirmed (see above). Blizzard's `NormalTexture` is hidden (alpha 0) and our own copy of its atlas sits on OVERLAY sublevel 7.
- **Mouseover Macros module** (`Modules/MacroMaker.lua`, settings page 7). Range filter (`C_Spell.SpellHasRange`) untested. Actually creating a macro, the cursor option, the macro window option (including selecting on the Character tab), the duplicate check, and the macro casting on a mouseover target are all untested.
- **Buff reminders: one icon per missing buff**, in a row (`ICON_GAP = 6`), Shift+drag any icon moves the row. Untested.
- **Buffs tab pick-one groups**: checking a buff unchecks the others in its `group`. Paladin blessings got `group = "blessing"`, Mage Dampen/Amplify Magic got `group = "magic"`. `BuffReminders:OnInit` cleans saved lists holding two of one group (keeps the first). Untested.
- **`/jfs`**, combat lock on opening, login message ("Thanks for using Jackie's Forever Suite! Type /jfs to open the settings." on every fresh login, not on `/reload`; the user chose every login). Untested.
- **Tracker bar font**: doubled 12 to 24 (user: way too big), then set to 15 (+25% over the original 12). Untested at 15.
- **Swing timer**: textured crimson version and frame color following the Dark UI bar color are untested.
- **Chat menu button** (bottom chat button): dark frame plus yellow bubble. Untested; the crop value is a guess.

Session 4 (all deployed; none confirmed unless listed in the CONFIRMED section above):
- **Four cast bar styles** (dropdown on the Swing Timer page): Classic (default, black box frame, grainy fill, old-UI spark, bar turns green on finish), Rounded (the `RoundBar.tga` look), Dark Blizzard (Blizzard's modern `ui-castingbar-*` atlases darkened, frame follows the Dark UI bar color), Slim (thin line, name above, timer below). Only Rounded has been seen; the atlas names come from Blizzard's source and were not checked in this client.
- **Classic frame set to solid black** (`CLASSIC_FRAME = {0,0,0,1}`), at the user's request.
- **Blizzard font** (`STANDARD_TEXT_FONT`) on every cast bar style, replacing Poppins, which the user called "child like / cartoon like".
- **Latency ms text** (faded white, bottom right inside Classic/Rounded, under the bar for Dark Blizzard/Slim). Just added, unseen.
- **Crafting queue total time** ("Potion 3/20" and a m:ss countdown for the whole queue via `C_TradeSkillUI.GetRemainingRecasts`). Never tested; that function is in Blizzard's current retail source but not confirmed in this client.
- Interrupt behavior (red fill, "Interrupted", fade), unlocked sample bar, drag to move, Reset Position, Fill Color wheel on the cast bar: all unseen.
- **Swing timer**: fill color wheel (`db.swingTimer.color`) and the "Better Swing Timer" checkbox label. Unseen.
- **Swing timer styles** (`db.swingTimer.style`: `"dark"` = the old look and default, `"classic"`, `"rounded"`; Style dropdown on the Swing Timer page, cast bar rows moved down 32px). `SwingTimer.lua` was rewritten: `ResetBar` restores Blizzard's parts, `StyleBar` applies one style, `RestoreBar` is "Better Swing Timer" off. No Slim style on purpose: Edit Mode owns the swing frames' size (default height 15, a preset uses 6). The classic spark is sized from the frame height at apply time only. Unseen.
- **Player frame outline** (`DarkUI:ApplyPlayerOutline`, newest): 8 copies of `PlayerFrame.PlayerFrameContainer.FrameTexture`'s art, each shifted `PLAYER_OUTLINE_THICKNESS` (2.5, raised from 2 on request: "super slightly thicker") px in a different direction, desaturated and tinted bar color x strength, on BACKGROUND sublevel -8 behind the art, so the outline follows the frame's real shape. Class color strip moved to sublevel -7 so it stays above the outline. Re-synced through `hooksecurefunc` on the frame texture's `SetAtlas`/`SetTexture`. Shown only when Darkened Bars is on. Unseen; if it misses a piece (level badge, portrait ring) a `/run` region list of `PlayerFrame.PlayerFrameContainer` and `PlayerFrame.PlayerFrameContent.PlayerFrameContentMain` is the next step.
- **Player frame dragon** (`DarkUI:ApplyEliteDragon`, setting `darkUI.eliteDragon` = none/gold/silver, three-button selector on the Dark UI page): Blizzard's target-frame boss art (`UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold` offset 0,1; `...Boss-Rare-Silver-Winged` offset 8,-7, from Camelot/TargetFrameUtils.lua), flipped horizontally and anchored TOPLEFT of `PlayerFrameContainer`. Unseen; the flip and offsets are untested guesses. Action Bars section on that page moved down 52px. Check `CreateSegmented` really exists in UI.lua (used for the selector) if the page errors.
- **Tracker bar dark style** (`DarkUI:ApplyTrackerBar`, also called from `BuildBar` in TrackerBar.lua): 2px outline of four edge textures outside the bar in the Dark UI color x strength, black inner backdrop border, darker background; reverts to the old colors when Darkened Bars is off. Unseen.
- **Player frame dividers** (`DarkUI:ApplyPlayerDividers`, experiment the user asked to "see how it looks"): 5 black 2px lines on a holder frame (child of `PlayerFrame`, level +50): name plate/health, health/mana, under mana, and left/right of the bar column. Geometry from the user's `/run` readouts (screen coords): `PlayerFrame_GetHealthBarContainer()` 124x15 (L 605.26, R 729.26, T 304, B 289), `HealthBar` 20 high but masked to 15, `ManaBarArea.ManaBar` 124x9 directly under (T 289, B 280), `FrameTexture` 198x71. Constants `DIVIDER_THICKNESS`, `DIVIDER_COLOR`, `DIVIDER_PLATE_HEIGHT`. Unseen. Gotcha: a `/run` over 255 characters is cut off by the chat box and silently does nothing; keep readout commands short or split them.
- **Outline shape fix**: the user pointed out the straight-line outlines formed a hard square around icons that have rounded corners (both buff reminders and the Dark UI buff icons). Both now use a slightly bigger, desaturated, dark-tinted copy of the icon texture drawn behind it (BACKGROUND sublevel -8), so the outline inherits the icon's rounded alpha. Buff icons: `BUFF_BORDER_THICKNESS 2`, the copy follows the icon through a `hooksecurefunc(icon, "SetTexture", ...)` and `ns:SafeValue`; reminders: `f.outline:SetTexture(buff.icon)` in `UpdateState`. Blizzard's aura `Icon` is a plain texture (no mask), per `BuffFrameTemplates.xml`. Unseen. The older description below (four lines on the icon edge) is superseded.
- **Buff reminder outline**: the yellow `UI-ActionButton-Border` glow was replaced by a thin outline of four lines on each icon's own edge, the same way the Dark UI outlines buff icons (`OUTLINE_THICKNESS 2`, `OUTLINE_STRENGTH 0.85`, `ICON_GAP 8`: the halfway point between the rejected 3px/1.0 version and the 1px/0.7 version the user called "back to what it was at first"; color = Dark UI bar color, fallback `0.10, 0.10, 0.12` when Darkened Bars is off). `BuffReminders:ApplyOutline()` is called from the Dark UI page's `ApplyAll`. The first version (3px solid box behind the icon, gap 10) was rejected as "too thick and dark ... needs to be more natural". Unseen.
- **Settings cleanup**: window now has 7 pages; every help/description line from the user's screenshots is gone (the Mouseover Macros page description was kept, it was not in the screenshots); the "(ffx...)" brackets are gone from two QoL labels; Tracker Bar lost "Auto-Hide XP Mode at Max Level", "Auto-Switch to Honor at Max Level" and the "Cycle Watched Faction" button (their saved values were both false; the code and defaults for them still exist).
- **Window Mover**: the Windows page is gone, `WindowMover:OnInit` forces `enabled = true`, and `ApplyNoAutoClose` plus the `noAutoClose` default were deleted (it wrote into Blizzard's `UIPanelWindows`, a taint source). Panels now close each other the Blizzard way. Needs BugGrabber confirmation after play.

### Removed / abandoned
- **Chat window background darkening** was removed at the user's request (Blizzard's own chat settings control color and opacity). Blizzard fades chat opacity and the lock caused a solid-then-fading look.
- **Black square behind bag icons**: dropped by the user ("honestly its fine"). Harmless leftover code in `ApplyBagButtons`.

- **Stance icon trim** (session 3): cropping the stance icons with `SetTexCoord` made a "box within a box" and was removed.
- **Flat square stance outline** (session 3, four `SetColorTexture` edges): user said it was not smooth and did not look natural. Replaced by the rounded atlas copy.
- **Swing timer as a fully custom bar**: not built. The user's swing timer request became a reskin of Blizzard's bars. A custom bar driven by `PLAYER_SWING` is possible (section 4) if they ask for features Blizzard's bar lacks; what "better" means was never specified.

### Not touched at all
QoL, WorldMap, WindowMover, FutureHooks modules have not been reviewed or debugged in any session, apart from WindowMover being identified as a taint source (section 6, not fixed). The user's original complaint was "things not working"; ask what is still broken there. (Their settings pages were restyled but the modules behind them were not changed.)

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

New in session 3:
- **Edit Mode taint rule (cost a vanished main action bar).** Edit Mode replaces `SetPoint`, `SetScale`, `ClearAllPoints`, `SetShown`, `Hide` on its system frames (action bars, `StanceBar`, `MicroMenuContainer`, `MainStatusTrackingBarContainer`, the swing timer bars, etc.) with Lua overrides that also write Edit Mode bookkeeping (`SetSnappedToFrame`, `EditModeManagerFrame:OnEditModeSystemAnchorChanged`, `BreakSnappedFrames`). Calling those from addon code taints that bookkeeping. Later, Blizzard's `EditModeManagerFrame:UpdateBottomActionBarPositions` (fired e.g. by `PetActionBar:Update` in combat) runs tainted: it clears `MainActionBar`'s points, then `SetPointBase` is blocked, leaving the bar with no position (readout showed `IsVisible` true, alpha 1, `GetPoint` nothing). BugSack error: `[ADDON_ACTION_BLOCKED] AddOn 'JackiesForeverSuite' tried to call the protected function 'MainActionBar:SetPointBase()'`. **Rule: on Edit Mode frames, call the plain originals `frame.SetPointBase`, `frame.SetScaleBase`, `frame.SetShownBase` when they exist.** `DarkUI.lua` has `SafeSetPoint(frame, ...)` and `SafeSetScale(frame, scale)` (repeats Blizzard's offset rescale with plain functions). `TrackerBar.lua` hides the Blizzard XP bar with `SetShownBase` and only when the state changes (it used to call `SetShown` every second from the ticker). Plain texture/color calls (`SetVertexColor`, `SetAtlas`, `SetStatusBarTexture`, `SetAlpha` on regions) are safe.
- **Reading BugSack errors directly**: errors are saved to `C:\Program Files (x86)\World of Warcraft\_forever_\WTF\Account\54628131#1\SavedVariables\!BugGrabber.lua` on `/reload` or logout. Read that file (with full stack traces) instead of asking the user to copy errors. `/console taintLog 2` was tried; `Logs\taint.log` came out empty (0 bytes) in this client, so do not rely on it.
- **Readouts before fixes.** Two guessed stance fixes in a row failed (icon trim; hiding Blizzard's frame). What worked: a `/run` that lists every region of a frame (`GetDebugName`, `GetAtlas() or GetTexture()`, `IsShown`, `GetDrawLayer`, `GetVertexColor`), then elimination (`SetAlpha(0)` on one texture and screenshot). Note a multi-return call in the middle of a `print(...)` argument list is cut to one value.
- **Stance buttons** are Blizzard "small" action buttons: 30x30, `NormalTexture` atlas `UI-HUD-ActionBar-IconFrame-AddRow` sized 35x35 on OVERLAY, `IconMask` 45x45. Our generic outline (a 2px-larger copy on BACKGROUND -8) sat under the icon and made a double box. Final design: `StanceButton` is excluded from the generic outline in `ApplyNamedTextures`; `ApplyStanceIcons` hides Blizzard's `NormalTexture` (alpha 0) and draws our own copy of the same atlas on OVERLAY 7, tinted bar color times `ACTION_BAR_STRENGTH`. Blizzard was seen changing its own NormalTexture's vertex color after an aura switch, which is why our own texture is used.
- **Swing timer = reskin of Blizzard's bars, not a custom bar.** Colors/textures only, no positioning (Edit Mode owns position and visibility). The user rejected the flat soft red as "too modern ... like Fortnite"; the current look uses WoW's `Interface\TargetingFrame\UI-StatusBar` texture in crimson. The frame follows the Dark UI bar color.
- **Buff groups mean "pick one"**: a `group` in `BuffCatalog.lua` is a set the player can only keep one of themselves (auras, stances, own blessings, armors, forms, aspects, shields, presences, Dampen/Amplify). Only one per group can be checked. Buffs from other players count: the reminder checks buff names on the player, not the caster, so someone else's Blessing of Might (or Greater Blessing) hides a Might reminder. A different blessing from another paladin does not hide it (you can still add yours).
- **Mouseover macro design**: body `#showtooltip` + `/cast [@mouseover,help,nodead][] <Spell>`; name `"@" .. spell` cut to 16 letters (the `@` avoids clashing with the user's own macros); icon `INV_MISC_QUESTIONMARK` (with `#showtooltip` shows the spell's icon). Spell list = learned, non-passive, `C_Spell.IsSpellHelpful` **and** `C_Spell.SpellHasRange` (drops self-only spells such as Seals, Auras, Will of the Forsaken; also drops ranged-less group spells like Prayer of Healing, accepted). User chose: Character/Account picker; "Put on cursor" (default) or "Open macros". Auto-placing on a bar slot was rejected (it would pick the slot). Out of combat only.
- **Tracker font**: 15 (+25% of the original 12). Doubling to 24 was rejected. Migration via `layoutVersion` (now 4) in `TrackerBar:OnInit`.
- **Login message on every fresh login** (user's choice), not after `/reload`.

New in session 4:
- **Cast bar replaces Blizzard's player cast bar by event removal only.** `SetBlizzardBarHidden` unregisters the events `CastingBarMixin:SetUnit` registers on `PlayerCastingBarFrame` (and re-registers them when the bar is turned off); a `hooksecurefunc` on its `SetUnit` re-unregisters. No `Show/Hide/SetPoint` on Blizzard's frame (Edit Mode taint rule).
- **Fonts**: Blizzard's `STANDARD_TEXT_FONT` for in-game bars; Poppins stays for the settings window only.
- **Latency**: the gap between `UNIT_SPELLCAST_SENT` and `UNIT_SPELLCAST_START` came out as 0 in this client (the cast starts in the same frame), so lag = `math.max(measured gap, GetNetStats world latency / 1000)`. Confirmed visible by the user. Queued spells count from the end of the previous cast.
- **Crafting queue**: total = `GetRemainingRecasts() + 1` (same formula as Blizzard's crafting window); time left = current craft remaining + remaining recasts x craft duration, shown as m:ss; crafts less than `QUEUE_GAP` (1.5s) apart count as one queue.
- **Cast bar styles are built by `ApplyStyle()`**: hide and reset every part, then place only what the chosen style needs. Default style is `"classic"`; this user has `"rounded"` saved.
- **`RoundBar.tga`** (256x32, radius 8, white with a light top-to-bottom shade) was generated with a PowerShell byte-array script (uncompressed 32-bit TGA, top-left origin). It renders in game.
- **Settings helpers added**: `CreateColorRow` (swatch, color wheel button, hex box; no class colors or Blackout) and `CreateDropdown` (flat dropdown, used for cast bar style).
- **"Flavor text" means the help/description lines in the settings window.** The user removed exactly what their screenshots showed. Do not add such text back.
- **Window Mover is always on**, with no settings page. Dragging, Ctrl+wheel scaling and the reset shortcuts remain.

---

## 4. Technical Context

### Stack
- Lua 5.1 (WoW flavor), no libraries, no Ace3. Plain frames and events. No Lua interpreter available locally: **nothing can be syntax-checked outside the game.** Python is not installed (use PowerShell for scripted edits). `gh` CLI is not installed (use `Invoke-RestMethod` against the GitHub API).
- Files are mostly CRLF; `BuffCatalog.lua`, `MacroMaker.lua`, `SwingTimer.lua` and `HANDOFF.md` are LF in the working copy (git warns it will convert them to CRLF; harmless).
- The Gethe source mirror can be searched from PowerShell: fetch the tree once with `Invoke-RestMethod` (URL in section 3), filter `.tree` paths, then `Invoke-WebRequest` the raw files. `Blizzard_APIDocumentationGenerated/*Documentation.lua` lists modern API functions with arguments and returns. Old global functions (`CreateMacro`, `PickupMacro`, `PlaceAction`, `GetNumMacros`, `GetMacroIndexByName`) are **not** in those docs; verify them with a `/run print(FunctionName)` readout.

### File structure (`JackiesForeverSuite/`)
```
JackiesForeverSuite.toc     Interface 16001, SavedVariables: JackiesForeverSuiteDB
CLAUDE.md                   project rules (also loaded by Claude Code)
NOTES.md                    status checklist, mostly never filled in
Core/Init.lua               ns, event bus, module registry, DB helpers
Core/Config.lua             ns.defaults (all default settings)
Core/BuffCatalog.lua        ns.buffCatalog (per-class buff list)
Core/UI.lua                 settings window (7 pages), /jfs and /reindeer, login message
Media/                      Poppins-Regular.ttf, Poppins-SemiBold.ttf, OFL.txt, RoundBar.tga
Modules/QoL.lua WorldMap.lua TrackerBar.lua DarkUI.lua
        WindowMover.lua BuffReminders.lua MacroMaker.lua SwingTimer.lua CastBar.lua FutureHooks.lua
```
TOC load order: Init, Config, BuffCatalog, UI, then QoL, WorldMap, TrackerBar, DarkUI, WindowMover, BuffReminders, MacroMaker, SwingTimer, CastBar, FutureHooks. (Check the `.toc` if adding files; `Media/` files are not listed there, fonts are referenced by path.) `Config.lua` still has an unused `future = { swingTimerPlaceholder, sealTwistPlaceholder }` table.

### Architecture
- `local addonName, ns = ...` in every file. `ns:RegisterEvent(event, fn)`; `ns:RegisterModule(key, table)` (calls `OnInit` on `ADDON_LOADED` after defaults merge, `OnEnable` on `PLAYER_ENTERING_WORLD`); `ns:GetDB()` returns `JackiesForeverSuiteDB`; `ns:IsCombatLocked()`, `ns:SafeValue(v)`, `ns:Print(msg)`.

### Settings window (`Core/UI.lua`, rewritten in session 2, pages 7-8 added in session 3)
- Constants at top: `WINDOW_W, WINDOW_H = 860, 540`, `SIDEBAR_W = 180`, `CONTENT_X`, `PAGE_W`, `COL2 = 320` (x of the right-hand column on a page). Color table `C` (bg, sidebar, border, surface, hover, text, muted, dim, onAccent, accent). Fonts created with `CreateFont`: `JFS_FontBody` (12), `JFS_FontSmall` (11), `JFS_FontSection` (SemiBold 10, accent), `JFS_FontClose`, `JFS_FontTitle` (SemiBold 19), `JFS_FontBrand` (SemiBold 16). `MEDIA = "Interface\\AddOns\\" .. addonName .. "\\Media\\"`.
- `PAGES` table (nav label + description) drives the sidebar and page header: 1 Quality of Life, 2 World Map, 3 Tracker Bar, 4 Dark UI, 5 Buff Reminders, 6 Mouseover Macros, 7 Swing Timer (the Windows page was removed in session 4). `panels[1..7]`. Only Mouseover Macros still has a `desc` line; `SelectTab` uses `desc or ""`. Nav buttons stack at `y = -86 - (i-1)*34`; there is room for roughly 4 more before reaching the Reload UI button.
- `ns:ToggleSettings()`: closes if open; refuses to open in combat (prints a message); otherwise builds and shows. Slash: `SLASH_JACKIESFOREVERSUITE1 = "/reindeer"`, `SLASH_JACKIESFOREVERSUITE2 = "/jfs"`. Sidebar footer reads "/jfs  or  /reindeer". Login message is a `PLAYER_ENTERING_WORLD` handler (only when `isInitialLogin`) at the bottom of `UI.lua`.
- Helpers (page content coordinates are relative to the page panel, x/y from top-left, y negative): `AddBox(frame, fill, border)`, `Text(parent, font, x, y, str)`, `CreateSection(parent, label, y)`, `CreateCheckbox(parent, label, x, y, getter, setter)`, `CreateButton(parent, text, x, y, w, h, onClick)`, `CreateSegmented(parent, label, x, y, options, getter, setter, segW)`, `CreateSlider(parent, label, x, y, min, max, step, getter, setter, width)`, `CreateInput(parent, x, y, w, placeholder)`, `CreateNavButton`, `SelectTab`.
- Frame name `JackiesForeverSuiteFrame` is in `UISpecialFrames` (Escape closes it). Reload UI button is at the bottom of the sidebar.
- Dark UI page: "Darkened Bars" checkbox, swatch + "Bar Color" button + hex input, then Unit Frames (flat bars, class portraits, **Class Color Frames** in the right column) and Action Bars sections. The class color panel and Blackout button live inside the Bar Color click handler's setup (`BuildPresets`, `ApplyPresetColor`, `OpenBarColorPicker`, `PICKER_EXTRA_HEIGHT`).
- Dark UI page: its local `ApplyAll()` calls `DarkUI:ApplyAll()` `SwingTimer:Apply()` **and** `CastBar:Apply()` (the Dark Blizzard cast bar frame follows the color), so every color change (wheel, hex, class buttons, Blackout, Darkened Bars toggle) also recolors the swing timer frame.
- Buffs page: 3-column grid, each row = checkbox, 18px spell icon (`C_Spell.GetSpellInfo(name).iconID`, question-mark fallback, `SetTexCoord(0.08, 0.92, ...)`, black 1px edge), name; custom buffs listed with inline `|T...|t` icons; Enter in the input adds a buff. Each checkbox setter calls `RefreshAll()` (forward-declared local) so a buff unchecked by its group visibly clears.
- Mouseover Macros page (6): custom flat dropdown built inline (`DROP_W = 300`, `ROW_H = 24`, `VISIBLE_ROWS = 10`, mouse wheel scrolls, list frame level +20 with `EnableMouse` so clicks don't fall through); segmented "Save as" (Character `true` / Account `false`) and "After creating" (`"cursor"` / `"window"`); "Generate Mouseover Macro" button; status line; preview of the macro text. The spell list is re-read from the spellbook on every `OnShow`.
- Swing Timer page (7): "Swing Timer" section (checkbox "Better Swing Timer" = `db.swingTimer.darkStyle`, Fill Color row = `db.swingTimer.color`) and "Cast Bar" section ("Better Cast Bar" = `db.castBar.enabled`, "Unlock (drag to move)", Style dropdown, Reset Position, Fill Color row, "Show Latency (red slit)"). The Style dropdown is created after the rows under it so its open list draws on top. Position and visibility of the swing bar itself are Blizzard Edit Mode settings.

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

Session 3 additions (readouts in game unless marked "source"):
- `MainActionBar.visibility` is `nil` (no Edit Mode visibility rule on the main bar in this client).
- `StanceBar:GetPoint(1)` = `BOTTOMLEFT, MainActionBar, BOTTOMLEFT, 30, ~98`, `IsInDefaultPosition()` true. It sits above the MultiBars, which our bar gap lifts.
- `StanceButton1` regions: `Icon` (BACKGROUND), `IconMask`, `SlotBackground` (shown, vertex alpha 0), `SlotArt` (hidden), `NormalTexture` (atlas `UI-HUD-ActionBar-IconFrame-AddRow`, 35x35, OVERLAY), `PushedTexture` (`...-AddRow-Down`), `HighlightTexture`, `CheckedTexture`, `Border`, `Flash`, `NewActionTexture`, `SpellHighlightTexture` (`UI-HUD-ActionBar-IconFrame-Mouseover`). Button is 30x30. `StanceBar` and the button's child frames have no visible textures.
- Chat buttons: `ChatFrameChannelButton` normal = atlas `chatframe-button-up` (ARTWORK), highlight `chatframe-button-highlight`; its speaker icon is separate (source: atlas `chatframe-button-icon-voicechat`, set via `AddStateAtlas`). `ChatFrameMenuButton` normal = file ID `130949`, highlight `130757`: one picture with the bubble painted in (source: `Interface\ChatFrame\UI-ChatIcon-Chat-Up/Down`, a `DropdownButton`).
- Swing timer (source `Interface/AddOns/Blizzard_SwingTimer`, confirmed present in game): frames `SwingTimerMainHandFrame`, `SwingTimerOffHandFrame`, `SwingTimerRangedFrame` (Edit Mode managed, `BottomManagedFrameTemplate`), each with `.Background` (atlas `ui-swingtimerbar-background`), `.Border` (`ui-swingtimerbar-frame`), `.StatusBar` (with `.Pip`, `.TypeLabel`, `.TimeLabel`), `.barTexture` (atlas name of the fill). CVar `showSwingTimer` = 1. Event `PLAYER_SWING` gives `(swingDuration, swingType)`; addons can register it and the values are **not** secret (read 3.8 / 0 / `issecretvalue` false). `Enum.PlayerSwingType`: MainHand 0, OffHand 1, Ranged 2. The TOC says `AllowLoadGameType: camelot`, so this client is the "camelot" game type (`Blizzard_EditMode/Camelot/` exists in source).
- Macro APIs present in game (readout printed functions): `CreateMacro`, `PickupMacro`, `PlaceAction`, `GetNumMacros`, `C_Spell.IsSpellHelpful`, `C_SpellBook.GetNumSpellBookSkillLines`. `GetMacroIndexByName` was not checked (code guards it). Macro window (source): `ShowMacroFrame()`, `MacroFrame:ChangeTab(2)` for character macros, `MacroFrame:SelectMacro(index, true)` where character index = macro index minus `Constants.MacroConsts.MAX_ACCOUNT_MACROS`.

---

## 5. Critical Code & Artifacts

### Defaults (`Core/Config.lua`, relevant parts)
```lua
tracker = { enabled = true, mode = "XP", locked = false, layoutVersion = 4,
    width = 640, height = 30, fontSize = 15, fontOutline = "OUTLINE", texture = "Flat",
    hideBlizzardXP = true, autoHideMaxXP = false, autoSwitchMaxLevel = false,
    selectedFaction = "", point = "BOTTOM", relPoint = "BOTTOM", x = 0, y = 45 },
darkUI = { enabled = true, color = { r = 0.18, g = 0.18, b = 0.22 },
    flatBars = true, classPortraits = true, hideHotkeys = false, hideMacroText = false,
    hideGryphons = false, classColorFrames = true },
buffReminders = { enabled = true, iconSize = 44, point = "CENTER", relPoint = "CENTER",
    x = 0, y = 120, classBuffs = {} },
swingTimer = { darkStyle = true, style = "dark", color = { r = 0.68, g = 0.16, b = 0.16 } },
castBar = { enabled = true, unlocked = false, style = "classic", showLatency = true,
    color = { r = 0.95, g = 0.75, b = 0.15 }, point = "CENTER", relPoint = "CENTER", x = 0, y = -180 },
windowMover = { enabled = true },   -- forced true in WindowMover:OnInit; noAutoClose was removed
macroMaker = { perCharacter = true, afterCreate = "cursor" },   -- "cursor" or "window"
```
The user's own saved values differ from the defaults: tracker `width = 900`, `height = 40` (font becomes 15 through the version 4 migration). Saved variables file: `...\_forever_\WTF\Account\54628131#1\SavedVariables\JackiesForeverSuite.lua` (readable; only rewritten on `/reload` or logout).

### `Modules/DarkUI.lua` key tunables
`ACTION_BAR_STRENGTH 0.7`, `BORDER_THICKNESS 2`, `BAR_GAP_EXTRA 4`, `BAR_GAP_FRAMES = { "MultiBarBottomLeft", "MultiBarBottomRight", "StanceBar" }`, `MICRO_SIZE_BOOST 1.2`, `STANCE_BORDER_GROW 0` (px per side added to the stance outline), `CHAT_MENU_ICON_CROP 0.22` (edge trim of the chat menu bubble, a guess), `MAIL_MIN_BRIGHTNESS 0.45`, `MAIL_OUTLINE_SIZE 1.5`, `CLASS_NAME_SHADE 0.85`, `CLASS_NAME_HEIGHT 14`. Helpers near the top: `SafeSetPoint`, `SafeSetScale` (see the Edit Mode taint rule). Public methods: `ApplyAll`, `ApplyNamedTextures` (skips the generic outline for `StanceButton`), `ApplyMicroButtons/Scale/Align`, `ApplyBarGap`, `ApplyBagButtons`, `ApplyBuffBorders`, `ApplyStanceIcons` (new), `ApplyGryphons`, `ApplyChat` (tabs, edit box, side buttons; calls local `ApplyChatMenuButton`, which swaps the menu button to `chatframe-button-up/down` atlases plus an untinted cropped copy of its original picture as the icon, and restores the original textures when off), `ApplyMinimapExtras` (header, mail icon, day/night dial, LibDBIcon rings), `ApplyClassColorFrame`, `ApplyFlatBars`, `ApplyClassPortraits`, `ApplyActionBarText`. `ApplyAll` runs even when Darkened Bars is off (to restore). `OnEnable` also calls `ApplyClassColorFrame` immediately and after 1s, and re-applies chat/minimap extras after 3s.

### `Modules/SwingTimer.lua` (new)
`BAR_TEX = "Interface\\TargetingFrame\\UI-StatusBar"`, `BAR_BACKGROUND = { 0.03, 0.03, 0.04, 0.92 }`, fill color from `db.swingTimer.color` through `GetFillColor()` (default crimson 0.68, 0.16, 0.16), `BAR_BORDER = { 0.10, 0.10, 0.12, 1 }` (only used when Darkened Bars is off; otherwise the frame uses `db.darkUI.color`). `StyleBar(frame, on)`: background `SetColorTexture`, border `SetVertexColor`, fill `SetStatusBarTexture` then `SetStatusBarColor` (order matters), re-anchors `.Pip`; off restores `ui-swingtimerbar-background`, white border, `frame.barTexture`. `SwingTimer:Apply()` runs on `OnEnable`, on `ADDON_LOADED` of `Blizzard_SwingTimer`, and from the Dark UI and Swing Timer pages.

### `Modules/CastBar.lua` (new in session 4)
Tunables at the top: `FONT = STANDARD_TEXT_FONT`, `NAME_SIZE 13`, `TIME_SIZE 10`, `INTERRUPT_COLOR`, `FADE_TIME 0.4`, `QUEUE_GAP 1.5`, `LAG_COLOR` (red, alpha 0.75), `LAG_STALE 2`, `LAG_TEXT_SIZE 9`, `LAG_TEXT_ALPHA 0.55`, textures (`TEX_GRAIN` = `Interface\TargetingFrame\UI-StatusBar`, `TEX_ROUND` = `Media\RoundBar.tga`, `TEX_FLAT`, `TEX_SPARK` = `Interface\CastingBar\UI-CastingBar-Spark`), Classic constants (`CLASSIC_HEIGHT 38`, `CLASSIC_FRAME` black, `CLASSIC_FRAME_SIZE 2`, `CLASSIC_FINISH` green), Dark Blizzard tints, `STYLE_WIDTH 260`. Events registered with `RegisterUnitEvent(..., "player")`: SENT, START, STOP, FAILED, INTERRUPTED, DELAYED, CHANNEL_START/UPDATE/STOP. Parts built once in `Build()` (frame, `boxOuter/boxFrame/boxInner/blizzTextBox/back` textures, `statusBar`, `lagTex`, `blizzBorder`, `spark`, `nameText`, `timeText`, `lagText`); `ApplyStyle()` resets and places them per style and sets `barWidth` (used to size the latency slit). `OnUpdate` fills or drains the bar and updates text; `StartCast`/`EndCast`/`RefreshTimes` handle events; `ShowLag(share, atStart, seconds)` draws the slit and ms text (rounded style cuts the slit from `RoundBar.tga` with `SetTexCoord`). Public: `CastBar:Apply()`, `CastBar:ResetPosition()`, `OnEnable`. Blizzard's frame is only touched through event registration (`SetBlizzardBarHidden`) and a `SetUnit` hook.

### `Modules/MacroMaker.lua` (new)
`MAX_NAME_LENGTH 16`, `NAME_PREFIX "@"`, `AUTO_ICON "INV_MISC_QUESTIONMARK"`. `GetHelpfulSpells()` walks `C_SpellBook` skill lines (skips `shouldHide` and `offSpecID` lines), `Enum.SpellBookSpellBank.Player`, keeps `itemType == Enum.SpellBookItemType.Spell`, not passive, helpful and ranged, de-duplicated by name, sorted. `CreateMouseoverMacro(spellName)` returns `ok, message`: refuses in combat, reuses an existing macro of the same name (`GetMacroIndexByName`, guarded), checks slot limits (`Constants.MacroConsts` with 120/18 fallbacks), `CreateMacro(name, icon, body, perCharacter or nil)`, then `PickupMacro(index)` or opens the macro window on it.

### `Modules/BuffReminders.lua`
`GetMissingBuffs()` returns every missing watched buff in list order, at most one per group, skipping unlearned spells. One `SecureActionButtonTemplate` button per missing buff (`JackiesForeverSuiteBuffReminder1..n`, made on demand), children of an invisible anchor frame at the saved position, laid out in a centered row (`ICON_GAP 6`). Shift+drag any icon moves the anchor and saves it. `UpdateState` is deferred to `PLAYER_REGEN_ENABLED` in combat (secure buttons). `SetWatched` removes other members of the same group when checking one; `OnInit` cleans saved lists.

### `Modules/TrackerBar.lua`
```lua
local XP_COLORS = {
    gained = { 0.10, 0.27, 0.80, 0.95 },   -- dark blue
    rested = { 0.45, 0.75, 1.00, 0.85 },   -- light blue
    quest  = { 1.00, 0.589, 0.00, 1 },     -- amber, EasyExperienceBar default #FF9600
}
```
Layers back to front: restedBar, questBar, mainBar. In XP mode `Refresh` re-sets quest and rested colors every refresh (see decision about `SetStatusBarTexture`). Bottom-right text: `"|cffFF9600Completed: %.1f%%|r - |cff73BFFFRested: %.1f%%|r"`. The tracker bar's own text still uses `STANDARD_TEXT_FONT`, not Poppins. `Refresh` runs every second from a ticker; the Blizzard XP bar is hidden with `SetShownBase` only when its state differs. `OnInit` migrations: version <2 doubles font and enlarges the bar; version <3 (never doubled) sets font x1.25; version 3 (doubled to 24) sets font to half x1.25 = 15; both end at version 4.

---

## 6. Open Issues / Bugs / TODOs

### Verify first (all untested)
Session 4 items:
1. Cast bar: all four styles in turn (Unlock shows the sample); Dark Blizzard and Slim atlases/spark actually draw; Blizzard's own player cast bar stays gone and comes back when "Better Cast Bar" is unticked.
2. Crafting 10+ of one item shows "Name x/N" and a m:ss total that counts down (depends on `GetRemainingRecasts` working in this client).
3. Interrupted cast: red bar, "Interrupted", fade. Latency ms text placement in each style.
4. Swing timer fill color wheel recolors the Blizzard bars live.
5. Settings window after the cleanup: 7 pages, nothing overlapping where text was removed (Tracker Bar Behavior section, Swing Timer page spacing).
6. Read `!BugGrabber.lua` after play: the `ClearTarget()` and "secret value" errors naming JackiesForeverSuite should stop now that `UIPanelWindows` is no longer written.

Session 3 items, most recent first:
1. Main action bar stays put through several fights, including with a pet bar update; read `!BugGrabber.lua` for any new `ADDON_ACTION_BLOCKED` naming JackiesForeverSuite.
2. Swing timer crimson textured look (user's taste call), and its frame recoloring live with the color wheel.
3. Chat menu button: dark frame, yellow bubble, menu still opens on click; crop may need "more"/"less" (`CHAT_MENU_ICON_CROP`).
4. Mouseover Macros end to end: list no longer has Seals/Auras; create with cursor; create with macro window (Character tab selection); duplicate click reuses; macro heals a moused-over party member.
5. Buff reminders: two missing buffs show two icons; each icon casts its buff; Shift+drag moves the row and survives `/reload`; a buff from another player hides the icon (after combat).
6. Buffs tab: checking Wisdom unchecks Might; checking a second aura unchecks the first.
7. `/jfs` opens/closes; blocked in combat with the message; closing works in combat; login message appears on a fresh login.
8. Tracker bar text at 15; no overlap of the long center text with the left text.
9. Stance bar 4px higher sits evenly above the MultiBars.

Older, still unverified:
1. Full `/jfs` window check: long labels fit, buff names do not truncate badly, all 8 pages render. (Poppins itself is confirmed rendering.)
2. Class color buttons in the Bar Color wheel: clicking Hunter must turn bars green and keep the wheel open; Cancel restores the starting color; OK keeps it.
3. Blackout button position and the wheel window growth (`PICKER_EXTRA_HEIGHT`): does the button clear the wheel, does the window grow the way assumed (wheel pinned top, footer pinned bottom)? If not, ask for a screenshot.
4. Mail icon look, day/night dial, chat tabs, chat edit box, chat side buttons, zone header, LibDBIcon rings (user may find some pieces still bright; needs `/fstack` for those).
5. Class color strip brightness at 0.85; later maybe 0.95 if still too dark.
6. All session 1 untested items (Buffs logic, Darkened Bars toggle, micro alignment, buff outlines, tracker 22pt font, quest header).

### Known / suspected problems
- **WindowMover taint (session 4: fixed by deleting `ApplyNoAutoClose` and the `noAutoClose` setting, not yet confirmed by a clean BugGrabber file; one possible remaining source: Shift+right-click reset calls Blizzard's `UpdateUIPanelPositions` from addon code, left unchanged):** it used to write `UIPanelWindows[name].allowOtherPanels = 1` (default `noAutoClose = true`). Writing into Blizzard's `UIPanelWindows` table taints the panel manager. Likely cause of old BugGrabber errors where opening Edit Mode from a menu went through `ShowUIPanel` tainted: `ADDON_ACTION_FORBIDDEN ... 'ClearTarget()'` and `CompactUnitFrame.lua:698: attempt to compare local 'oldR' (a secret number value, while execution tainted by 'JackiesForeverSuite')`. Other older errors in that file (`StanceButton1:SetShown()` blocked, `ActionButton.lua:891 SetCooldown` secret values, `Blizzard_GamepadActionBars ActionBarButton.lua:965`) were most likely from the Edit Mode taint that is now fixed; re-check the file after the user plays.
- Settings window dimensions assumed to fit text at the new Poppins sizes; untested.
- Day/night dial, mail icon (`MiniMapMailIcon` global), chat edit box end pieces, chat tab pieces other than Middle/ActiveMiddle are by Blizzard naming convention; the code skips missing ones.
- Reagent bag outline (once reported missing), bag black squares (dropped), other Objective Tracker section headers likely still bright, debuff borders not darkened.
- Default bar color `#2E2E38` vs true black: the user keeps choosing black; unresolved whether the default should change.
- (Fixed in session 3) Buff reminder showed only the first missing buff. Now one icon per missing buff.
- Buffs from a different class that do a similar job under another name do not count unless added to an entry's `alt` list.
- The stance active-aura highlight (`CheckedTexture`, Blizzard's mouseover-style atlas) was left untouched on purpose; the user has not complained since the outline fix.
- Catalog spell names are English guesses; "learned" test relies on `C_Spell.GetSpellInfo(name)` returning nil when unknown (unverified in this client).
- Rogue has no catalog (poisons are weapon enchants).
- Ideas offered, not done: class color strip on target/focus frames; push to GitHub; a custom swing timer with extra features; a separate stance-bar-only lift constant if 4px is not enough.
- Macro names are cut to 16 letters by assumption (retail limit); not verified in this client.
- `ApplyAll` on every `ADDON_LOADED` is wasteful but harmless.
- QoL, WorldMap, WindowMover never reviewed.
- Tracker bar text uses Blizzard's standard font, not Poppins (not requested).

### Next concrete steps
1. Ask the user to `/reload` (a restart is not needed for session 3 code; both new files are already loaded), test the "Verify first" items, and send screenshots. Read `!BugGrabber.lua` yourself for errors.
2. Fix reported issues one at a time (see workflow in section 8).
3. After the user has played, read `!BugGrabber.lua` to confirm the WindowMover taint is gone; offer to make the Shift+right-click reset taint-safe.
4. Ask which broken things remain in QoL / WorldMap / WindowMover / tracker modes (REP, HONOR, RANK).
5. Commit locally when asked; push to GitHub only when told to.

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
- **No pushing to GitHub until they say so.** Local commits only when asked. They asked to commit everything locally at the end of session 2 (done, `704397f`) and session 3 (they said "push locally to git", meaning a local commit; done, `a6be3a8`).
- (Session 3) When they ask "is this possible?" they want the answer and the risks **before** any code ("tell me if its possible first before coding or doing anything"). Verify APIs in Blizzard's source or with a `/run print(...)` readout, then present it. A table of steps with a "verified?" column worked well.
- (Session 3) When they are unsure between options ("idk", "im not sure on that one"), pick a recommendation, say why in one or two sentences, and build it; or build a small picker if they explicitly ask for an option. They are fine with you deciding.
- (Session 3) Vague visual feedback ("looks too modern, like Fortnite", "not smooth and clean", "box within a box", "looks silly") means: state your interpretation in one line, change one thing, and expose the constant that controls it. After two wrong guesses in a row, stop and ask for a region readout; propose the new plan and get a "yes" before building it (they answered "yeah do that pls").
- (Session 3) Their wording "double the default" / "25%" was relative to what they saw on screen, not to the code default. Check their saved variables before changing a default.
- (Session 3) They may interrupt a task with a new one ("the text is way too big ... fix"). Do the interruption, then say you are returning to the original task and finish it.
- (Session 3) They like being told plainly when something already works ("it already works that way, no change needed").
- Always deploy to the in-game folder after edits so the user only has to `/reload` (and fully restart after new files).
- (Session 4) "Get ready to push" means prepare only: update the handoff, commit locally, check the remote. Do not push until they say push.
- (Session 4) The user sends several screenshots at once to say what to remove, and may add "also get rid of these" mid-turn. Remove exactly what the screenshots show, say what was kept on purpose.
- (Session 4) Style feedback like "child like / cartoon like" pointed at the font. Use Blizzard's font for in-game bars, Poppins only in the settings window. They like a dropdown of styles plus one-line constants to nudge.
- (Session 4) When something does not show up in game (the latency slit), ask for a `/run print(...)` readout and read BugGrabber before guessing. A `GetNetStats` readout settled it.
- (Session 4) The model was switched from Opus 5.5 to Sonnet 5.5 mid-session with `/model`; commits in session 4 use the trailer the harness gives at the time.
- WoW: Forever client facts the user supplied: addons load from `...\World of Warcraft\_forever_\Interface\AddOns`; they play a Paladin (level 36 in screenshots), BugSack and EasyExperienceBar are installed.
- Model guidance already given: Sonnet 5.5 at Medium effort for coding; Opus only for a bug Sonnet fails twice; Haiku for prompt drafting. Fresh chat per bug, send exact error text, keep `CLAUDE.md` short.

---

## 7b. OPEN QUESTIONS the user asked that are STILL UNANSWERED (answer these first in the new chat)
The user asked in session 4: "tell me the easiest way that i can distribute this with friends. can i put it on curse? are there any legal implications considering this addon was made with ai and a lot of the prompts said 'copy x addon or how x addon does it'?" Not answered yet. Plan:
1. Easiest sharing: a GitHub Release zip with a top-level `JackiesForeverSuite` folder (exclude CLAUDE.md and NOTES.md). Friends unzip into `...\_forever_\Interface\AddOns`. The repo root also has HANDOFF.md and a subfolder, so plain "Download ZIP" is confusing. Check whether the repo is public. Ask before publishing a release.
2. CurseForge: not sure "WoW: Forever" (Interface 16001) is a game version they support. Say so and tell the user to check.
3. Legal, as non-legal-advice: Blizzard's UI add-on policy (free, no obfuscation, no in-game monetization). Ideas and features are not copyrightable but copied code is, so audit for verbatim copying (the session 1 baseline came from another AI, provenance unknown). Many addons are All Rights Reserved or GPL. Poppins is OFL (OFL.txt bundled). RoundBar.tga was generated here. Blizzard art is referenced by path, not redistributed. AI-generated code may have weak copyright, so pick a license (e.g. MIT) knowing enforceability is limited. Offer to scan the repo against locally installed addons for copied code.

## 7c. Unverified session 4 visuals (user has not confirmed in game)
Buff reminder and Dark UI buff outlines (tinted rounded copy of the icon), player frame outline (8 offset copies, 2.5px), player frame black dividers (5 lines; left line may overlap the portrait ring, plate reach 14px is a guess), player frame dragon (flip and offset untested), tracker bar dark outline. Also untested: crafting queue timer, Classic/Dark Blizzard/Slim cast styles, swing timer styles. Expect thickness/position tweaks as feedback. Python is not installed here; use Edit/Bash/PowerShell for file edits.

## 8. What the new Claude should do first

1. Read `CLAUDE.md` in `JackiesForeverSuiteRepo\JackiesForeverSuite\` and this file. Do not re-debate the decisions in section 3.
2. Run the robocopy deploy (section 2) to confirm the in-game copy matches the repo; it is safe to repeat. (At the end of session 3 the in-game copy matched `a6be3a8`.)
3. Read `!BugGrabber.lua` (path in section 3) for any errors since the last session.
4. Tell the user, in a few lines, what is written but untested (section 6 "Verify first", session 3 list first) and ask them to `/reload`, test, and send screenshots.
5. Work only from `/fstack` screenshots, `/run print(...)` readouts, saved-variable/BugGrabber files, or Blizzard's real source (Gethe mirror) for any new frame or API behavior. Never guess frame names or API behavior. Never call Edit Mode overrides (`SetPoint`, `SetScale`, `SetShown`...) on Blizzard system frames: use the `*Base` versions.
6. Fix one reported issue at a time: edit in the repo, deploy, give a short summary with "what to check" and assumptions, then wait.
7. Do not commit or push until the user asks. Commit locally only unless they say push to GitHub.
8. End the turn by offering 2-3 next directions.
