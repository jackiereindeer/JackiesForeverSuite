# Jackie's Forever Suite: master prompt for the visual restyle

Paste this whole file at the start of any coding session on the addon. Keep the other files from this handoff (`jackie_logo.png`, `Reference_Mockup.html`, and the `Media` folder) next to it, and attach `jackie_logo.png` plus a screenshot of `Reference_Mockup.html` if the agent can take images.

---

## Who you're working with

I'm building **Jackie's Forever Suite** (slash command `/jfs`), a World of Warcraft addon that merges about 15 addons into one: Quality of Life, World Map, Tracker Bar, Dark UI, Buff Reminders, Macros, Swing Timer, DoT Calculator, and Fishing. **All features already work. Do not change feature behavior, saved variables, or settings logic.** This job is visual only: restyle the options window to match the approved design below.

I'm new to coding. Explain what you change and why in plain language, change one thing at a time, and check in with me before big rewrites.

Before writing any code, open the addon's `.toc` file and check the `## Interface:` number so you use API calls that exist in my game client. If something in this spec isn't possible in my client (for example mask textures), tell me and propose the closest option. Don't silently skip it.

## Hard rule: my fursona's art

The logo is a crop of commissioned art of my character, Jackie (artist: @slushiekins). **Never generate, redraw, trace, extend, recolor, upscale with AI, or "fix" this art in any way.** Use `Media/Logo.tga` exactly as provided. If it needs a different size, scale it with `SetSize` in-game. Never edit the file itself. Don't add any other drawn mascots, animal ears, paw prints, or "cute" AI illustrations anywhere in the UI. The cute look comes from colors, shapes, stripes, and spots only.

## The look in one sentence

Candy-cane cute, based on Jackie's palette: a chocolate-brown sidebar beside a cream content area, red-and-white candy stripes, faint peach polka dots, fluffy white scalloped trim, rounded everything, and glossy hard-candy buttons. The cuteness level is "full": playful and clearly themed, but still easy to read mid-fight.

## Colors (exact hex values)

| Role | Hex |
|---|---|
| Sidebar background (chocolate) | `#4A2A25` |
| Darkest outline / window border | `#2E1A17` |
| Content background (cream) | `#FBF1E4` |
| Soft cream (selected nav pill, knob fill) | `#F7EBDD` / `#FFF8EE` |
| Candy red (main accent) | `#D9262E` |
| Dark red (borders, labels) | `#B81E27` |
| Deepest red (button bottom edge) | `#96141B` |
| Coral (logo ring, top trim backing) | `#E8836A` |
| Peach spots | `#E8A27F`, `#F3C9A0`, `#D98E6E` |
| Body text (on cream) | `#3A211D` |
| Secondary text (small labels) | `#7A4E43` |
| Sidebar text (on chocolate) | `#F7EBDD` |
| Toggle track background | `#F1DCC8`, edge `#E2C2A8` |
| Unchecked checkbox fill / border | `#FFFDF8` / `#B98A73` |

WoW colors are 0–1 floats: divide each hex pair by 255 (for example `#D9262E` is `0.851, 0.149, 0.180`). Put all of these in one color table at the top of the UI file so nothing is hard-coded twice.

## Fonts

- **Titles, section labels, buttons, the "/jfs" label:** Fredoka (chunky and rounded), SemiBold or Bold.
- **Body text and checkbox labels:** Nunito, SemiBold.
- Both are free (SIL Open Font License) on Google Fonts. I'll download the `.ttf` files and put them in `Fonts/` inside the addon. Load them with `SetFont("Interface\\AddOns\\<AddonFolder>\\Fonts\\Fredoka-SemiBold.ttf", size, "")`. If the files aren't there yet, ask me for them. Don't fall back silently.

## Window layout

- The whole window is about **960×720**, with rounded corners (about 26 px radius), a 3 px `#2E1A17` border, and a soft dark drop shadow.
- **Left sidebar** is 232 px wide and chocolate.
  - **Logo** at the top, centered: `Media/Logo.tga` at 96×96. Under it, centered, "JACKIE'S" in small spaced-out caps (`#F3C9A0`, 11 px, letter-spaced) and "Forever Suite" in Fredoka Bold, 22 px, cream.
  - **Nav list:** one button per section, each 37 px tall and pill-shaped. Each row has a 26×26 icon with rounded corners and a thin dark outline, then the section name.
    - **Selected row:** cream pill (`#F7EBDD`), dark-red bold text (`#8E1219`), and a small round candy-stripe dot at the right end.
    - **Unselected rows:** transparent background, cream text.
  - **Bottom of sidebar:** "Quick Keybind" and "Reload UI" as candy buttons (see Buttons), 36 px tall and full width, then "/jfs" centered in Fredoka, peach (`#F3C9A0`).
  - **Spots:** faint peach and cream polka dots scattered over the whole sidebar at about 35% opacity, behind everything.
- **Sidebar seam:** a column of fluffy white scallops (`Media/ScallopV.tga`, tinted `#FFF8EE`) runs down the edge where the sidebar meets the content, bumps facing into the content.
- **Content area** is cream (`#FBF1E4`), padded about 34 px top, 40 px right, 48 px left.
  - **Top trim:** a coral strip with fluffy white scallops hanging down (`Media/ScallopH.tga`), about 14 px tall, along the top edge.
  - **Spots:** the same polka dots, fainter, at about 18% opacity.
  - **Close button:** top right. A 34 px red circle with a cream "✕", a cream inner ring, and a dark-red outer ring, like a sewn-on button.

## Page title (every page)

A horizontal candy-stripe ribbon (red and cream diagonal stripes, 16 px tall, fully rounded ends, thin dark-red outline) runs across the page. On top of it, slightly in from the left, sits a cream pill with a 3 px dark-red border holding the page name in Fredoka Bold 28 px, `#4A2A25`. This replaces the old red-and-white dashed line.

## Section labels

Section labels are uppercase Fredoka SemiBold, 13 px, letter-spaced, dark red (`#B81E27`), for example GENERAL, VENDORS, QUESTING, CAMERA & SCREEN. They have no divider line. Content is laid out in two columns with about 28 px between them.

## Controls

- **Checkbox:** a 22×22 rounded square (about 7 px radius).
  - **Unchecked:** `#FFFDF8` fill with a 2 px `#B98A73` border.
  - **Checked:** solid candy red with **thin** cream diagonal stripes (red stripe about 5 px, cream stripe about 2 px; use `Media/StripeTile.tga`), a 2 px `#96141B` border, a faint light highlight along the top, and a tiny drop shadow. It must read as a solid red filled box, not a white box with red lines.
  - Label sits 10 px to the right, in Nunito SemiBold 15 px, `#3A211D`.
- **Segmented toggles** (Shift/Alt, Guild First/Personal/Off): a pill-shaped track (`#F1DCC8` with a `#E2C2A8` edge) with options inside. The selected option is a glossy red pill with cream text. Unselected options have no fill and `#5A3530` text. Small labels above toggles use Nunito Bold 13 px, `#7A4E43`.
- **Slider:** a 12 px rounded track. The filled part shows candy stripes with a thin dark-red outline, and the empty part is `#F1DCC8`. The knob is a 24 px cream circle with a 3 px dark-red ring. The value appears at the top right of the label row in Fredoka, red.
- **Buttons ("candy buttons"):** fully rounded pills with a glossy red vertical gradient (`#EE4A50` at the top to `#C21C25` at the bottom), a darker bottom edge (`#96141B`), a thin white shine along the top, a soft drop shadow, and cream Fredoka SemiBold text. This applies to every button: Add Buff, Generate Macro, Reload UI, and the rest.
- **Text inputs and dropdowns:** rounded, cream fill, thin `#B98A73` border, Nunito text. They should match the checkbox styling.

## Sidebar icons (use WoW's own icons, don't draw any)

Load these from the game's files, for example `texture:SetTexture("Interface\\Icons\\INV_Misc_Bag_08")`. Crop the edges slightly with `SetTexCoord(0.08, 0.92, 0.08, 0.92)` and put them in a rounded frame with a thin dark outline.

| Section | Icon |
|---|---|
| Quality of Life | `INV_Misc_Bag_08` |
| World Map | `INV_Misc_Map_01` |
| Tracker Bar | `INV_Misc_Spyglass_02` |
| Dark UI | `Ability_Stealth` |
| Buff Reminders | `Spell_Holy_WordFortitude` |
| Macros | `INV_Misc_Note_01` |
| Swing Timer | `INV_Misc_PocketWatch_01` |
| DoT Calculator | `Spell_Shadow_ShadowWordPain` |
| Fishing | `Trade_Fishing` |

All nine exist on Wowhead. If one shows as a green question mark in my client, tell me and suggest a replacement.

## Provided media (in `Media/`)

These are plain geometric shapes, not art, so they can be tinted with `SetVertexColor`:

- `Logo.tga`: 512×512, Jackie's badge. **Use as-is; see the hard rule above.**
- `StripeTile.tga`: 64×64 seamless red and cream diagonal stripes. Tile it with `SetHorizTile(true)`/`SetVertTile(true)` or texcoords for checkboxes, the title ribbon, the slider fill, and stripe dots.
- `Circle.tga`: 64×64 white circle. Use it for the polka dots (tint to the peach colors), the close button, and the slider knob.
- `ScallopH.tga` (64×16) and `ScallopV.tga` (16×64): tileable white scallop trims for the top edge and the sidebar seam.
- `RoundRect.tga`: 64×64 white rounded square for rounded panels, pills, and checkboxes. Use a 9-slice approach, or a mask texture if the client supports it.

Copy them into the addon folder and reference them with `Interface\\AddOns\\<AddonFolder>\\Media\\...`.

## Reference

`Reference_Mockup.html` is the approved design for the Quality of Life page. Open it in a browser to see exactly what the target looks like. Every other page (Buff Reminders, Macros, and so on) should use the same building blocks: title ribbon, section labels, checkboxes, toggles, candy buttons, and inputs. Don't invent new styles per page.

## How to work

1. Build the shared style pieces first: a color table, font objects, and helper functions like `CreateCandyButton`, `CreateStripeCheckbox`, `CreateSectionLabel`, and `CreateTitleRibbon`.
2. Restyle the window frame and sidebar.
3. Restyle one page (Quality of Life), then stop and let me check it in-game.
4. Roll the same pieces out to the other pages.
5. Don't change what any setting does, and don't rename saved variables.
