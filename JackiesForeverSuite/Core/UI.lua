local addonName, ns = ...

local mainFrame
local navButtons = {}
local panels = {}
local pageTitle, titlePill

----------------------------------------------------------------------
-- Look and feel. Every size, color, font and texture the windows use is
-- here, so the whole style can be tuned without touching the pages below.
----------------------------------------------------------------------
local WINDOW_W, WINDOW_H = 960, 720
local WINDOW_RADIUS = 26                    -- corner radius of the settings window
local WINDOW_BORDER = 3                     -- dark outline around the window
local SIDEBAR_W = 232
local CONTENT_X = SIDEBAR_W + 48            -- left edge of page content
local CONTENT_RIGHT = 40                    -- space right of the page content
local PAGE_W = WINDOW_W - CONTENT_X - CONTENT_RIGHT    -- usable page width (640)
local COL_GAP = 28
local COL_W = math.floor((PAGE_W - COL_GAP) / 2)       -- width of one column (306)
local COL2 = COL_W + COL_GAP                -- x of the right-hand column (334)

-- Turns "D9262E" into WoW's 0-1 numbers, so the table below reads like the design spec.
local function Hex(hex, alpha)
    return {
        tonumber(string.sub(hex, 1, 2), 16) / 255,
        tonumber(string.sub(hex, 3, 4), 16) / 255,
        tonumber(string.sub(hex, 5, 6), 16) / 255,
        alpha or 1,
    }
end

-- Candy-cane palette: chocolate sidebar, cream pages, candy-red accents.
local C = {
    sidebar    = Hex("4A2A25"),   -- chocolate
    outline    = Hex("2E1A17"),   -- darkest outline, window border
    bg         = Hex("FBF1E4"),   -- cream page
    cream      = Hex("F7EBDD"),   -- selected nav pill, sidebar text
    creamHi    = Hex("FFF8EE"),   -- knob fill, scallops, text on red
    red        = Hex("D9262E"),   -- candy red, the main accent
    redDark    = Hex("B81E27"),   -- outlines and section labels
    redDeep    = Hex("96141B"),   -- bottom edge of candy buttons
    redSel     = Hex("8E1219"),   -- selected nav text
    coral      = Hex("E8836A"),   -- top trim
    peach1     = Hex("E8A27F"),   -- polka dots
    peach2     = Hex("F3C9A0"),
    peach3     = Hex("D98E6E"),
    peach4     = Hex("F0C3A3"),
    text       = Hex("3A211D"),   -- body text on cream
    muted      = Hex("7A4E43"),   -- small labels
    dim        = Hex("B39684"),   -- disabled and placeholder text
    track      = Hex("F1DCC8"),   -- toggle and slider track, list row hover
    trackEdge  = Hex("E2C2A8"),
    boxFill    = Hex("FFFDF8"),   -- unchecked checkbox, inputs, lists
    boxEdge    = Hex("B98A73"),
    segText    = Hex("5A3530"),   -- unselected toggle option
    btnTop     = Hex("EE4A50"),   -- candy button, light top half
    btnTopHi   = Hex("F4676C"),   -- top half while hovered
    btnBottom  = Hex("C21C25"),   -- candy button, darker lower half
    btnOff     = Hex("D8C3B2"),   -- grayed-out button
    btnOffTop  = Hex("E6D6C8"),
    shadow     = Hex("2E1A17", 0.35),
}
-- Older names some pages below still use.
C.accent  = C.redDark
C.border  = C.boxEdge
C.surface = C.boxFill
C.hover   = C.track

-- Polka dots: three overlapping grids, like the reference mockup.
local SIDEBAR_DOTS = {
    { size = 11, step = 90,  ox = 10, oy = 20, color = C.peach1 },
    { size = 7,  step = 70,  ox = 45, oy = 55, color = C.cream },
    { size = 15, step = 130, ox = 80, oy = 5,  color = C.peach2 },
}
local CONTENT_DOTS = {
    { size = 13, step = 110, ox = 20,  oy = 30, color = C.peach1 },
    { size = 9,  step = 80,  ox = 60,  oy = 10, color = C.peach3 },
    { size = 19, step = 150, ox = 100, oy = 70, color = C.peach4 },
}
local SIDEBAR_DOT_ALPHA, CONTENT_DOT_ALPHA = 0.35, 0.18

local ADDON_PATH = "Interface\\AddOns\\" .. addonName .. "\\"
local MEDIA = ADDON_PATH .. "Media\\"
local FONTS = ADDON_PATH .. "Fonts\\"
local TEX_WHITE     = "Interface\\Buttons\\WHITE8X8"
local TEX_CIRCLE    = MEDIA .. "Circle.tga"
local TEX_ROUNDRECT = MEDIA .. "RoundRect.tga"
local TEX_STRIPE    = MEDIA .. "StripeTile.tga"
local TEX_SCALLOP_H = MEDIA .. "ScallopH.tga"
local TEX_SCALLOP_V = MEDIA .. "ScallopV.tga"
local TEX_LOGO      = MEDIA .. "Logo.tga"     -- Jackie's art: shown exactly as provided, only sized
local QUESTION_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

-- On-screen size of one 64 px stripe tile. 28 gives about 5 px red and 2 px
-- cream; 40 gives wider stripes for the title ribbon and slider.
local STRIPE_TILE_SMALL, STRIPE_TILE_BIG = 28, 40
local SCALLOP_TILE = 48                     -- on-screen length of one scallop tile (two bumps)

-- Fredoka (titles, buttons) and Nunito (body), SIL Open Font License, see Fonts/OFL-*.txt.
local FONT_HEAD      = FONTS .. "Fredoka-SemiBold.ttf"
local FONT_HEAD_BOLD = FONTS .. "Fredoka-Bold.ttf"
local FONT_BODY      = FONTS .. "Nunito-SemiBold.ttf"
local FONT_BODY_BOLD = FONTS .. "Nunito-Bold.ttf"
local FONT_FALLBACK  = MEDIA .. "Poppins-SemiBold.ttf"   -- used only if a file above won't load
local fontsMissing = false

local function SamePath(a, b)
    if not a or not b then return false end
    return string.lower((string.gsub(a, "/", "\\"))) == string.lower((string.gsub(b, "/", "\\")))
end

local function MakeFont(name, path, size, color)
    local f = CreateFont(name)
    f:SetFont(FONT_FALLBACK, size, "")
    local ok = f:SetFont(path, size, "")
    if ok == false or not SamePath(f:GetFont(), path) then
        f:SetFont(FONT_FALLBACK, size, "")
        fontsMissing = true
    end
    f:SetTextColor(color[1], color[2], color[3], color[4] or 1)
    f:SetShadowOffset(0, 0)
    return f
end
MakeFont("JFS_FontBody", FONT_BODY, 15, C.text)
MakeFont("JFS_FontBodySmall", FONT_BODY, 13, C.text)
MakeFont("JFS_FontSmall", FONT_BODY_BOLD, 13, C.muted)
MakeFont("JFS_FontSection", FONT_HEAD, 13, C.redDark)
MakeFont("JFS_FontTitle", FONT_HEAD_BOLD, 28, C.sidebar)
MakeFont("JFS_FontWindowTitle", FONT_HEAD_BOLD, 22, C.sidebar)
MakeFont("JFS_FontBrand", FONT_HEAD_BOLD, 22, C.creamHi)
MakeFont("JFS_FontBrandSmall", FONT_BODY_BOLD, 11, C.peach2)
MakeFont("JFS_FontFooter", FONT_HEAD, 13, C.peach2)
MakeFont("JFS_FontButton", FONT_HEAD, 14, C.creamHi)
MakeFont("JFS_FontClose", FONT_HEAD_BOLD, 20, C.creamHi)
MakeFont("JFS_FontNav", FONT_BODY, 15, C.cream)
MakeFont("JFS_FontNavSel", FONT_BODY_BOLD, 15, C.redSel)
MakeFont("JFS_FontSeg", FONT_BODY, 14, C.segText)
MakeFont("JFS_FontValue", FONT_HEAD, 14, C.redDark)

-- Say so in chat rather than quietly showing a different font.
ns:RegisterEvent("PLAYER_LOGIN", function()
    if fontsMissing then
        ns:Print("Some fonts in the Fonts folder didn't load, so Poppins is used instead. New font files need a full game restart, not just /reload.")
    end
end)

local PAGES = {
    { nav = "Quality of Life", icon = "Interface\\Icons\\INV_Misc_Bag_08" },
    { nav = "World Map",       icon = "Interface\\Icons\\INV_Misc_Map_01" },
    { nav = "Tracker Bar",     icon = "Interface\\Icons\\INV_Misc_Spyglass_02" },
    { nav = "Dark UI",         icon = "Interface\\Icons\\Ability_Stealth" },
    { nav = "Buff Reminders",  icon = "Interface\\Icons\\Spell_Holy_WordFortitude" },
    { nav = "Macros",          icon = "Interface\\Icons\\INV_Misc_Note_01" },
    { nav = "Swing Timer",     icon = "Interface\\Icons\\INV_Misc_PocketWatch_01" },
    { nav = "DoT Calculator",  icon = "Interface\\Icons\\Spell_Shadow_ShadowWordPain" },
    { nav = "Fishing",         icon = "Interface\\Icons\\Trade_Fishing" },
}

----------------------------------------------------------------------
-- Shapes. A rounded rectangle is four quarter circles (Media/Circle.tga)
-- plus three plain strips, so any radius works at any size. Every piece is
-- white and tinted, so one call recolors the whole shape.
----------------------------------------------------------------------
local Shape = {}
Shape.__index = Shape
function Shape:SetColor(c, alpha)
    for _, t in ipairs(self.parts) do
        t:SetVertexColor(c[1], c[2], c[3], alpha or c[4] or 1)
    end
end
function Shape:SetShown(on)
    for _, t in ipairs(self.parts) do t:SetShown(on and true or false) end
end
function Shape:Show() self:SetShown(true) end
function Shape:Hide() self:SetShown(false) end

local CORNERS = {
    { key = "tl", point = "TOPLEFT",     left = true,  top = true,  tc = { 0, 0.5, 0, 0.5 } },
    { key = "tr", point = "TOPRIGHT",    left = false, top = true,  tc = { 0.5, 1, 0, 0.5 } },
    { key = "bl", point = "BOTTOMLEFT",  left = true,  top = false, tc = { 0, 0.5, 0.5, 1 } },
    { key = "br", point = "BOTTOMRIGHT", left = false, top = false, tc = { 0.5, 1, 0.5, 1 } },
}

-- o: layer, sub (draw sublevel, -8 to 7), radius, color, alpha, inset (all
-- sides) or l/t/r/b, x/y (shift), to (region to fit, default the frame),
-- square = { tr = true, ... } for corners that stay square.
local function RoundRect(frame, o)
    local to = o.to or frame
    local i = o.inset or 0
    local L, T, R, B = o.l or i, o.t or i, o.r or i, o.b or i
    local x, y = o.x or 0, o.y or 0
    local rad = o.radius or 6
    local shape = setmetatable({ parts = {} }, Shape)
    local function Piece()
        local tex = frame:CreateTexture(nil, o.layer or "BACKGROUND", nil, o.sub or 0)
        tex:SetTexture(TEX_WHITE)
        shape.parts[#shape.parts + 1] = tex
        return tex
    end
    for _, c in ipairs(CORNERS) do
        local tex = Piece()
        tex:SetSize(rad, rad)
        tex:SetPoint(c.point, to, c.point, (c.left and L or -R) + x, (c.top and -T or B) + y)
        if not (o.square and o.square[c.key]) then
            tex:SetTexture(TEX_CIRCLE)
            tex:SetTexCoord(c.tc[1], c.tc[2], c.tc[3], c.tc[4])
        end
    end
    local mid = Piece()       -- full height, between the left and right corners
    mid:SetPoint("TOPLEFT", to, "TOPLEFT", L + rad + x, -T + y)
    mid:SetPoint("BOTTOMRIGHT", to, "BOTTOMRIGHT", -R - rad + x, B + y)
    local left = Piece()      -- between the two left corners
    left:SetPoint("TOPLEFT", to, "TOPLEFT", L + x, -T - rad + y)
    left:SetPoint("BOTTOMRIGHT", to, "BOTTOMLEFT", L + rad + x, B + rad + y)
    local right = Piece()     -- between the two right corners
    right:SetPoint("TOPLEFT", to, "TOPRIGHT", -R - rad + x, -T - rad + y)
    right:SetPoint("BOTTOMRIGHT", to, "BOTTOMRIGHT", -R + x, B + rad + y)
    shape:SetColor(o.color or C.boxFill, o.alpha)
    return shape
end

-- Fully rounded ends: the radius is half the height (the frame's height must be set first).
local function Pill(frame, o)
    local i = o.inset or 0
    local h = frame:GetHeight() - (o.t or i) - (o.b or i)
    o.radius = math.max(1, math.floor(h / 2))
    return RoundRect(frame, o)
end

local function Circle(frame, layer, sub, size, color)
    local tex = frame:CreateTexture(nil, layer, nil, sub)
    tex:SetTexture(TEX_CIRCLE)
    tex:SetSize(size, size)
    tex:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
    return tex
end

-- Colors a shape or a plain texture.
local function Fill(obj, color)
    if getmetatable(obj) == Shape then
        obj:SetColor(color)
    else
        obj:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
    end
end

local function SetColor(fs, color)
    fs:SetTextColor(color[1], color[2], color[3], color[4] or 1)
end

-- Clips a texture to the shape of a mask file. Returns false if the client
-- can't (the texture then stays square).
local function AddMask(frame, tex, file)
    if not (frame.CreateMaskTexture and tex.AddMaskTexture) then return false end
    local mask = frame:CreateMaskTexture()
    mask:SetTexture(file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(tex)
    tex:AddMaskTexture(mask)
    return true
end

-- Candy stripes that repeat instead of stretching.
local function StripeTexture(frame, layer, sub, tile)
    local tex = frame:CreateTexture(nil, layer, nil, sub)
    tex:SetTexture(TEX_STRIPE, "REPEAT", "REPEAT")
    tex.tile = tile or STRIPE_TILE_SMALL
    return tex
end

-- Sets texture coordinates so the stripes keep their size. x0 lets pieces
-- sitting side by side continue one pattern.
local function FitStripes(tex, w, h, x0)
    local t = tex.tile
    x0 = x0 or 0
    tex:SetTexCoord(x0 / t, (x0 + w) / t, 0, h / t)
end

-- A pill of stripes filling holder: two round caps (masked) and a middle
-- strip. Re-fits itself whenever holder changes size (the slider fill does).
local function StripedPill(holder, layer, sub, tile)
    local left = StripeTexture(holder, layer, sub, tile)
    local mid = StripeTexture(holder, layer, sub, tile)
    local right = StripeTexture(holder, layer, sub, tile)
    AddMask(holder, left, TEX_CIRCLE)
    AddMask(holder, right, TEX_CIRCLE)
    left:SetPoint("LEFT")
    right:SetPoint("RIGHT")
    local function Layout()
        local w, h = holder:GetSize()
        if not w or not h or w <= 0 or h <= 0 then return end
        local half = h / 2
        left:SetSize(h, h)
        right:SetSize(h, h)
        mid:ClearAllPoints()
        mid:SetPoint("TOPLEFT", half, 0)
        mid:SetPoint("BOTTOMRIGHT", -half, 0)
        FitStripes(left, h, h, 0)
        FitStripes(mid, math.max(0, w - h), h, half)
        FitStripes(right, h, h, math.max(0, w - h))
    end
    holder:HookScript("OnSizeChanged", Layout)
    Layout()
end

-- Faint polka dots over an area of frame. Dots closer than margin to an edge
-- are skipped. Returns the dots; each knows its position (dotX, dotY) from
-- the frame's top left, so a frame that changes size can hide the ones outside.
local function AddDots(frame, x0, y0, w, h, layers, alpha, margin)
    local dots = {}
    for _, d in ipairs(layers) do
        for gx = d.ox + d.step / 2, w, d.step do
            for gy = d.oy + d.step / 2, h, d.step do
                if gx > margin and gx < w - margin and gy > margin and gy < h - margin then
                    local dot = Circle(frame, "BORDER", -8, d.size, d.color)
                    dot:SetAlpha(alpha)
                    dot:SetPoint("CENTER", frame, "TOPLEFT", x0 + gx, -(y0 + gy))
                    dot.dotX, dot.dotY = x0 + gx, y0 + gy
                    dots[#dots + 1] = dot
                end
            end
        end
    end
    return dots
end

-- Rounded box with an outline: the outline color fills the whole shape and
-- the fill color sits inside it, inset by the outline thickness.
local function AddBox(frame, fillColor, borderColor, radius, thickness)
    radius = radius or 8
    thickness = thickness or 1
    frame.boxBorder = RoundRect(frame, { sub = -7, radius = radius, color = borderColor or C.boxEdge })
    frame.boxFill = RoundRect(frame, {
        sub = -6, radius = math.max(1, radius - thickness), inset = thickness, color = fillColor or C.boxFill,
    })
end

local function Text(parent, font, x, y, str)
    local fs = parent:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetJustifyH("LEFT")
    if str then fs:SetText(str) end
    return fs
end

-- Section label: uppercase, dark red, no divider line.
local function CreateSection(parent, label, y, x)
    return Text(parent, "JFS_FontSection", x or 0, y, string.upper(label))
end

-- Round red button with a cream ring and a cream x, like a sewn-on button.
local function CreateCloseButton(parent, size)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    Circle(b, "BACKGROUND", 0, size + 4, C.redDark):SetPoint("CENTER")
    Circle(b, "BACKGROUND", 1, size, C.creamHi):SetPoint("CENTER")
    local face = Circle(b, "BACKGROUND", 2, size - 6, C.red)
    face:SetPoint("CENTER")
    local x = b:CreateFontString(nil, "OVERLAY", "JFS_FontClose")
    x:SetPoint("CENTER", 0, 1)
    x:SetText("\195\151")     -- the multiplication sign
    b:SetScript("OnEnter", function() face:SetVertexColor(C.btnTop[1], C.btnTop[2], C.btnTop[3], 1) end)
    b:SetScript("OnLeave", function() face:SetVertexColor(C.red[1], C.red[2], C.red[3], 1) end)
    return b
end

----------------------------------------------------------------------
-- Controls
----------------------------------------------------------------------
local CHECK_SIZE = 22

local function CreateCheckbox(parent, label, x, y, getter, setter)
    local cb = CreateFrame("CheckButton", nil, parent)
    cb:SetSize(CHECK_SIZE, CHECK_SIZE)
    cb:SetPoint("TOPLEFT", x, y)

    local shadow = RoundRect(cb, { sub = -8, radius = 7, y = -1, color = C.shadow })
    local edge = RoundRect(cb, { sub = -7, radius = 7, color = C.boxEdge })
    RoundRect(cb, { sub = -6, radius = 5, inset = 2, color = C.boxFill })
    -- Checked: solid candy stripes, clipped to the rounded box.
    local stripes = StripeTexture(cb, "ARTWORK", 0, STRIPE_TILE_SMALL)
    stripes:SetPoint("TOPLEFT", 2, -2)
    stripes:SetPoint("BOTTOMRIGHT", -2, 2)
    FitStripes(stripes, CHECK_SIZE - 4, CHECK_SIZE - 4)
    AddMask(cb, stripes, TEX_ROUNDRECT)
    -- Faint light line along the top of a checked box.
    local shine = cb:CreateTexture(nil, "ARTWORK", nil, 1)
    shine:SetTexture(TEX_WHITE)
    shine:SetVertexColor(1, 1, 1, 0.35)
    shine:SetHeight(2)
    shine:SetPoint("TOPLEFT", 6, -3)
    shine:SetPoint("TOPRIGHT", -6, -3)

    cb.Text = cb:CreateFontString(nil, "OVERLAY", "JFS_FontBody")
    cb.Text:SetPoint("LEFT", cb, "RIGHT", 10, 0)
    cb.Text:SetJustifyH("LEFT")
    cb.Text:SetText(label)
    -- Let a click on the label toggle the box too.
    cb:SetHitRectInsets(0, -(cb.Text:GetStringWidth() + 10), 0, 0)

    local function UpdateMark()
        local on = cb:GetChecked() and true or false
        stripes:SetShown(on)
        shine:SetShown(on)
        shadow:SetShown(on)
        if on then
            edge:SetColor(C.redDeep)
        else
            edge:SetColor(cb.hovered and C.red or C.boxEdge)
        end
    end
    hooksecurefunc(cb, "SetChecked", UpdateMark)

    cb:SetScript("OnEnter", function(self) self.hovered = true; UpdateMark() end)
    cb:SetScript("OnLeave", function(self) self.hovered = false; UpdateMark() end)
    cb:SetScript("OnShow", function(self) self:SetChecked(getter()) end)
    cb:SetScript("OnClick", function(self)
        UpdateMark()
        setter(self:GetChecked() and true or false)
    end)
    UpdateMark()
    return cb
end

-- Applies the right colors to a candy button for its state (normal, hovered, grayed out).
local function RestyleButton(btn, hovered)
    local enabled = btn:IsEnabled()
    if not enabled then
        btn.edge:SetColor(C.boxEdge)
        btn.body:SetColor(C.btnOff)
        btn.gloss:SetColor(C.btnOffTop)
        btn.shine:Hide()
        btn.shadow:Hide()
    else
        btn.edge:SetColor(C.redDeep)
        btn.body:SetColor(hovered and C.red or C.btnBottom)
        btn.gloss:SetColor(hovered and C.btnTopHi or C.btnTop)
        btn.shine:Show()
        btn.shadow:Show()
    end
    SetColor(btn.label, C.creamHi)
end

-- Every button is a glossy candy pill: a darker bottom edge, a lighter top
-- half, a thin white shine and a soft shadow. primary is kept for callers
-- but no longer changes the look.
local function CreateButton(parent, text, x, y, w, h, onClick, primary)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetPoint("TOPLEFT", x, y)
    btn:SetSize(w, h)
    btn.shadow = Pill(btn, { sub = -8, y = -2, color = C.shadow })
    btn.edge = Pill(btn, { sub = -7, color = C.redDeep })
    btn.body = Pill(btn, { sub = -6, b = 3, color = C.btnBottom })
    btn.gloss = Pill(btn, { sub = -5, l = 4, r = 4, t = 2, b = math.floor(h / 2) + 1, color = C.btnTop })
    btn.shine = btn:CreateTexture(nil, "BACKGROUND", nil, -4)
    btn.shine:SetTexture(TEX_WHITE)
    btn.shine:SetVertexColor(1, 1, 1, 0.45)
    btn.shine:SetHeight(1)
    btn.shine:SetPoint("TOPLEFT", math.floor(h / 2), -2)
    btn.shine:SetPoint("TOPRIGHT", -math.floor(h / 2), -2)

    local fs = btn:CreateFontString(nil, "OVERLAY", "JFS_FontButton")
    fs:SetPoint("CENTER", 0, 1)
    btn:SetFontString(fs)
    btn:SetText(text)
    btn:SetPushedTextOffset(0, -1)
    btn.label, btn.primary = fs, primary and true or false
    btn:SetScript("OnEnter", function(self) RestyleButton(self, true) end)
    btn:SetScript("OnLeave", function(self) RestyleButton(self, false) end)
    btn:SetScript("OnClick", onClick)
    RestyleButton(btn, false)
    return btn
end

-- Pill-shaped track where exactly one option is active (a glossy red pill).
-- segW is ignored: each option is as wide as its text.
local SEG_H, SEG_PAD = 34, 3
local function CreateSegmented(parent, label, x, y, options, getter, setter, segW)
    Text(parent, "JFS_FontSmall", x, y, label)

    local group = CreateFrame("Frame", nil, parent)
    group:SetPoint("TOPLEFT", x, y - 20)
    group:SetSize(10, SEG_H + SEG_PAD * 2)

    local segs = {}
    local function Refresh()
        local cur = getter()
        for _, s in ipairs(segs) do
            s.selected = (s.value == cur)
            s.pill:SetShown(s.selected)
            s.gloss:SetShown(s.selected)
            SetColor(s.text, s.selected and C.creamHi or C.segText)
        end
    end

    local cx = SEG_PAD
    for i, opt in ipairs(options) do
        local s = CreateFrame("Button", nil, group)
        s.text = s:CreateFontString(nil, "OVERLAY", "JFS_FontSeg")
        s.text:SetPoint("CENTER")
        s.text:SetText(opt.label)
        local w = math.ceil(s.text:GetStringWidth()) + 32
        s:SetSize(w, SEG_H)
        s:SetPoint("TOPLEFT", cx, -SEG_PAD)
        cx = cx + w
        s.value = opt.value
        s.pill = Pill(s, { sub = -6, color = C.btnBottom })
        s.gloss = Pill(s, { sub = -5, l = 4, r = 4, t = 2, b = math.floor(SEG_H / 2) + 1, color = C.btnTop })
        s:SetScript("OnEnter", function(self)
            if not self.selected then SetColor(self.text, C.redDark) end
        end)
        s:SetScript("OnLeave", Refresh)
        s:SetScript("OnClick", function()
            setter(opt.value)
            Refresh()
        end)
        segs[i] = s
    end
    group:SetWidth(cx + SEG_PAD)
    Pill(group, { sub = -8, color = C.trackEdge })
    Pill(group, { sub = -7, inset = 2, color = C.track })

    group:SetScript("OnShow", Refresh)
    Refresh()
    return group
end

-- Label and value on top; a rounded track whose filled part is candy
-- stripes; a cream knob with a dark red ring.
local KNOB_SIZE = 24
local function CreateSlider(parent, label, x, y, minVal, maxVal, step, getter, setter, width)
    width = width or COL_W
    Text(parent, "JFS_FontSmall", x, y, label)

    local valText = parent:CreateFontString(nil, "OVERLAY", "JFS_FontValue")
    valText:SetPoint("TOPRIGHT", parent, "TOPLEFT", x + width, y + 1)

    local slider = CreateFrame("Slider", nil, parent)
    slider:SetPoint("TOPLEFT", x, y - 22)
    slider:SetSize(width, KNOB_SIZE)
    slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(minVal, maxVal)
    slider:SetValueStep(step)
    slider:SetObeyStepOnDrag(true)
    slider:EnableMouse(true)

    -- The real thumb is invisible; the knob frame below is drawn over it.
    slider:SetThumbTexture(TEX_WHITE)
    local thumb = slider:GetThumbTexture()
    thumb:SetSize(KNOB_SIZE, KNOB_SIZE)
    thumb:SetVertexColor(1, 1, 1, 0)

    local TRACK_H = 12
    local inset = (KNOB_SIZE - TRACK_H) / 2
    RoundRect(slider, { sub = -7, radius = TRACK_H / 2, t = inset, b = inset, color = C.track })

    -- Filled part, from the left end up to the middle of the knob.
    local fill = CreateFrame("Frame", nil, slider)
    fill:SetPoint("TOPLEFT", slider, "LEFT", 0, TRACK_H / 2)
    fill:SetPoint("BOTTOMRIGHT", thumb, "CENTER", 0, -TRACK_H / 2)
    RoundRect(fill, { sub = -7, radius = TRACK_H / 2, color = C.redDark })
    local stripes = CreateFrame("Frame", nil, fill)
    stripes:SetPoint("TOPLEFT", 2, -2)
    stripes:SetPoint("BOTTOMRIGHT", -2, 2)
    StripedPill(stripes, "ARTWORK", 0, STRIPE_TILE_BIG)

    local knob = CreateFrame("Frame", nil, slider)
    knob:SetSize(KNOB_SIZE, KNOB_SIZE)
    knob:SetPoint("CENTER", thumb, "CENTER")
    knob:SetFrameLevel(fill:GetFrameLevel() + 5)
    Circle(knob, "BACKGROUND", 0, KNOB_SIZE, C.shadow):SetPoint("CENTER", 0, -2)
    local ring = Circle(knob, "ARTWORK", 0, KNOB_SIZE, C.redDark)
    ring:SetPoint("CENTER")
    Circle(knob, "ARTWORK", 1, KNOB_SIZE - 6, C.creamHi):SetPoint("CENTER")

    local fmt = (step >= 1) and "%d" or "%.1f"
    local function UpdateText(val)
        valText:SetText(string.format(fmt, val))
    end

    slider:SetScript("OnEnter", function() ring:SetVertexColor(C.red[1], C.red[2], C.red[3], 1) end)
    slider:SetScript("OnLeave", function() ring:SetVertexColor(C.redDark[1], C.redDark[2], C.redDark[3], 1) end)
    slider:SetScript("OnShow", function(self)
        local v = getter()
        -- Moving the slider to show the saved value must not count as the player
        -- changing it (that would re-save and re-apply the setting on every open).
        self.syncing = true
        self:SetValue(v)
        self.syncing = false
        UpdateText(v)
    end)
    slider:SetScript("OnValueChanged", function(self, value)
        if self.syncing then return end
        value = math.floor((value / step) + 0.5) * step
        UpdateText(value)
        setter(value)
    end)
    slider:EnableMouseWheel(true)
    slider:SetScript("OnMouseWheel", function(self, delta)
        self:SetValue(self:GetValue() + delta * step)
    end)
    return slider
end

local INPUT_H = 30
local function CreateInput(parent, x, y, w, placeholder, h)
    local box = CreateFrame("EditBox", nil, parent)
    box:SetPoint("TOPLEFT", x, y)
    box:SetSize(w, h or INPUT_H)
    box:SetAutoFocus(false)
    box:SetFontObject("JFS_FontBody")
    box:SetTextInsets(10, 10, 0, 0)
    AddBox(box, C.boxFill, C.boxEdge, 8, 1)
    box:SetScript("OnEditFocusGained", function(self) Fill(self.boxBorder, C.red) end)
    box:SetScript("OnEditFocusLost", function(self) Fill(self.boxBorder, C.boxEdge) end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    if placeholder then
        local ph = box:CreateFontString(nil, "OVERLAY", "JFS_FontBodySmall")
        ph:SetPoint("LEFT", 10, 0)
        ph:SetText(placeholder)
        SetColor(ph, C.dim)
        local function UpdatePlaceholder()
            ph:SetShown(box:GetText() == "" and not box:HasFocus())
        end
        box:HookScript("OnTextChanged", UpdatePlaceholder)
        box:HookScript("OnEditFocusGained", UpdatePlaceholder)
        box:HookScript("OnEditFocusLost", UpdatePlaceholder)
    end
    return box
end

-- Rounded color preview. Returns the inner shape: swatch:SetColor({ r, g, b }).
local function CreateSwatch(parent, x, y, size)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetPoint("TOPLEFT", x, y)
    holder:SetSize(size, size)
    RoundRect(holder, { sub = -7, radius = 8, color = C.boxEdge })
    return RoundRect(holder, { sub = -6, radius = 6, inset = 2, color = C.boxFill })
end

-- Color picker row: preview swatch, a button that opens Blizzard's color wheel,
-- and a hex box. getColor returns { r, g, b }; setColor(r, g, b) saves and applies.
local COLOR_ROW_H = 32
local function HexOf(c)
    return string.format("#%02X%02X%02X",
        math.floor(c.r * 255 + 0.5), math.floor(c.g * 255 + 0.5), math.floor(c.b * 255 + 0.5))
end

local function CreateColorRow(parent, x, y, buttonLabel, getColor, setColor)
    local swatch = CreateSwatch(parent, x, y, COLOR_ROW_H)
    local hexBox = CreateInput(parent, x + 172, y, 100, nil, COLOR_ROW_H)
    hexBox:SetMaxLetters(7)

    local function Refresh()
        local c = getColor()
        swatch:SetColor({ c.r, c.g, c.b })
        hexBox:SetText(HexOf(c))
    end
    local function Set(r, g, b)
        setColor(r, g, b)
        Refresh()
    end

    hexBox:SetScript("OnEnterPressed", function(self)
        local hex = string.gsub(self:GetText() or "", "[#%s]", "")
        if string.len(hex) == 6 and string.find(hex, "^%x+$") then
            Set(tonumber(string.sub(hex, 1, 2), 16) / 255,
                tonumber(string.sub(hex, 3, 4), 16) / 255,
                tonumber(string.sub(hex, 5, 6), 16) / 255)
        else
            Refresh()
        end
        self:ClearFocus()
    end)
    hexBox:SetScript("OnEscapePressed", function(self)
        Refresh()
        self:ClearFocus()
    end)

    local original     -- color before the wheel opened, put back on Cancel
    CreateButton(parent, buttonLabel, x + 42, y, 120, COLOR_ROW_H, function()
        local c = getColor()
        original = { r = c.r, g = c.g, b = c.b }
        ColorPickerFrame:SetupColorPickerAndShow({
            r = c.r, g = c.g, b = c.b,
            swatchFunc = function()
                local r, g, b = ColorPickerFrame:GetColorRGB()
                Set(r, g, b)
            end,
            cancelFunc = function()
                if original then Set(original.r, original.g, original.b) end
            end,
        })
    end)

    parent:HookScript("OnShow", Refresh)
    Refresh()
end

-- Simple dropdown: a box showing the chosen option; clicking opens the list.
-- options = { { value = ..., label = "..." }, ... }
local DROP_H = 30
local function CreateDropdown(parent, label, x, y, w, options, getter, setter)
    local ROW_H = 28
    Text(parent, "JFS_FontSmall", x, y, label)

    local drop = CreateFrame("Button", nil, parent)
    drop:SetPoint("TOPLEFT", x, y - 20)
    drop:SetSize(w, DROP_H)
    AddBox(drop, C.boxFill, C.boxEdge, 8, 1)
    local text = drop:CreateFontString(nil, "OVERLAY", "JFS_FontBody")
    text:SetPoint("LEFT", 12, 0)
    text:SetPoint("RIGHT", -28, 0)
    text:SetJustifyH("LEFT")
    local arrow = drop:CreateFontString(nil, "OVERLAY", "JFS_FontSmall")
    arrow:SetPoint("RIGHT", -12, 0)
    arrow:SetText("v")

    local list = CreateFrame("Frame", nil, parent)
    list:SetPoint("TOPLEFT", drop, "BOTTOMLEFT", 0, -4)
    list:SetSize(w, #options * ROW_H + 8)
    list:SetFrameLevel(parent:GetFrameLevel() + 20)
    list:EnableMouse(true)          -- stops clicks falling through to the page below
    AddBox(list, C.boxFill, C.boxEdge, 10, 1)
    list:Hide()

    local function Refresh()
        local cur = getter()
        for _, opt in ipairs(options) do
            if opt.value == cur then text:SetText(opt.label) end
        end
    end

    for i, opt in ipairs(options) do
        local row = CreateFrame("Button", nil, list)
        row:SetPoint("TOPLEFT", 4, -4 - (i - 1) * ROW_H)
        row:SetSize(w - 8, ROW_H)
        local hover = RoundRect(row, { radius = 7, color = C.track })
        hover:Hide()
        local rowText = row:CreateFontString(nil, "OVERLAY", "JFS_FontBody")
        rowText:SetPoint("LEFT", 8, 0)
        rowText:SetText(opt.label)
        row:SetScript("OnEnter", function() hover:Show() end)
        row:SetScript("OnLeave", function() hover:Hide() end)
        row:SetScript("OnClick", function()
            list:Hide()
            setter(opt.value)
            Refresh()
        end)
    end

    drop:SetScript("OnEnter", function(self) Fill(self.boxBorder, C.red) end)
    drop:SetScript("OnLeave", function(self) Fill(self.boxBorder, C.boxEdge) end)
    drop:SetScript("OnClick", function() list:SetShown(not list:IsShown()) end)
    parent:HookScript("OnShow", Refresh)
    parent:HookScript("OnHide", function() list:Hide() end)
    Refresh()
    return drop
end

-- Square icon picker: a box showing the chosen option's icon; clicking opens
-- a grid of icons, with each name on hover.
-- options = { { value = ..., icon = ..., label = "..." }, ... }, or a function
-- returning such a list (asked again each time the grid opens, for lists
-- that change, like the food in your bags). An option without an icon shows
-- its label instead (used for "None"). The grid opens under the box.
local PICK_BOX = 36         -- the box on the page
local PICK_INSET = 4        -- space between the box edge and its icon
local PICK_CELL = 32        -- one icon in the grid
local PICK_GAP = 6
local PICK_COLS = 8         -- icons per grid row (8 keeps grids short near the page bottom)
local function CreateIconPicker(parent, x, y, options, getter, setter)
    local function GetOptions()
        if type(options) == "function" then return options() or {} end
        return options
    end

    local box = CreateFrame("Button", nil, parent)
    box:SetPoint("TOPLEFT", x, y)
    box:SetSize(PICK_BOX, PICK_BOX)
    AddBox(box, C.boxFill, C.boxEdge, 6, 1)
    local icon = box:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", PICK_INSET, -PICK_INSET)
    icon:SetPoint("BOTTOMRIGHT", -PICK_INSET, PICK_INSET)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)   -- trims the built-in icon border
    local empty = box:CreateFontString(nil, "OVERLAY", "JFS_FontSmall")
    empty:SetPoint("CENTER")

    local grid = CreateFrame("Frame", nil, parent)
    grid:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -4)
    grid:SetFrameLevel(parent:GetFrameLevel() + 20)
    grid:EnableMouse(true)          -- stops clicks falling through to the page below
    AddBox(grid, C.boxFill, C.boxEdge, 10, 1)
    grid:Hide()

    local selectedLabel
    local function Refresh()
        local cur = getter()
        selectedLabel = nil
        icon:Hide()
        empty:SetText("")
        for _, opt in ipairs(GetOptions()) do
            if opt.value == cur then
                selectedLabel = opt.label
                if opt.icon then
                    icon:SetTexture(opt.icon)
                    icon:Show()
                else
                    empty:SetText(opt.label or "")
                end
            end
        end
    end

    -- Grid cells are made as needed and reused when the grid is rebuilt.
    local cells = {}
    local function GetCell(i)
        if cells[i] then return cells[i] end
        local cell = CreateFrame("Button", nil, grid)
        cell:SetSize(PICK_CELL, PICK_CELL)
        local col = (i - 1) % PICK_COLS
        local row = math.floor((i - 1) / PICK_COLS)
        cell:SetPoint("TOPLEFT", PICK_GAP + col * (PICK_CELL + PICK_GAP), -PICK_GAP - row * (PICK_CELL + PICK_GAP))

        -- Red ring around the chosen icon and the one under the mouse.
        cell.ring = cell:CreateTexture(nil, "BACKGROUND", nil, -1)
        cell.ring:SetPoint("TOPLEFT", -2, 2)
        cell.ring:SetPoint("BOTTOMRIGHT", 2, -2)
        Fill(cell.ring, C.red)
        cell.bg = cell:CreateTexture(nil, "BACKGROUND")
        cell.bg:SetAllPoints()
        Fill(cell.bg, C.track)
        cell.icon = cell:CreateTexture(nil, "ARTWORK")
        cell.icon:SetAllPoints()
        cell.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        cell.text = cell:CreateFontString(nil, "OVERLAY", "JFS_FontSmall")
        cell.text:SetPoint("CENTER")

        cell:SetScript("OnEnter", function(self)
            self.ring:Show()
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.label or "", 1, 1, 1)
            GameTooltip:Show()
        end)
        cell:SetScript("OnLeave", function(self)
            self.ring:SetShown(self.selected)
            GameTooltip:Hide()
        end)
        cell:SetScript("OnClick", function(self)
            grid:Hide()
            GameTooltip:Hide()
            setter(self.value)
            Refresh()
        end)
        cells[i] = cell
        return cell
    end

    local function BuildGrid()
        local opts = GetOptions()
        local cur = getter()
        for i, opt in ipairs(opts) do
            local cell = GetCell(i)
            cell.value, cell.label = opt.value, opt.label
            cell.selected = (opt.value == cur)
            cell.ring:SetShown(cell.selected)
            if opt.icon then
                cell.icon:SetTexture(opt.icon)
                cell.icon:Show()
                cell.text:SetText("")
            else
                cell.icon:Hide()
                cell.text:SetText(opt.label or "")
            end
            cell:Show()
        end
        for i = #opts + 1, #cells do cells[i]:Hide() end
        local cols = math.max(1, math.min(#opts, PICK_COLS))
        local rows = math.max(1, math.ceil(#opts / PICK_COLS))
        grid:SetSize(PICK_GAP + cols * (PICK_CELL + PICK_GAP), PICK_GAP + rows * (PICK_CELL + PICK_GAP))
    end

    box:SetScript("OnEnter", function(self)
        Fill(self.boxBorder, C.red)
        if selectedLabel then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(selectedLabel, 1, 1, 1)
            GameTooltip:Show()
        end
    end)
    box:SetScript("OnLeave", function(self)
        Fill(self.boxBorder, C.boxEdge)
        GameTooltip:Hide()
    end)
    box:SetScript("OnClick", function()
        if grid:IsShown() then
            grid:Hide()
        else
            BuildGrid()
            grid:Show()
        end
    end)
    parent:HookScript("OnShow", Refresh)
    parent:HookScript("OnHide", function() grid:Hide() end)
    Refresh()
    return box
end

-- A small window (Cooldown Combo, Fishing): cream, rounded, dark outline,
-- title top left and the round close button top right.
local function StyleSmallWindow(f, title)
    AddBox(f, C.bg, C.outline, 18, WINDOW_BORDER)
    Text(f, "JFS_FontWindowTitle", 20, -20, title)
    local close = CreateCloseButton(f, 26)
    close:SetPoint("TOPRIGHT", -14, -16)
    close:SetScript("OnClick", function() f:Hide() end)
    return close
end

----------------------------------------------------------------------
-- Window
----------------------------------------------------------------------
-- Grays a button out (and stops it clicking) or brings it back.
local function SetButtonEnabled(btn, enabled)
    btn:SetEnabled(enabled)
    RestyleButton(btn, false)
end

-- Shared with module files (the spellbook's Spells I Can Learn panel) so
-- every window draws from the same colors, shapes and buttons.
ns.Style = {
    C = C,
    RoundRect = RoundRect, Pill = Pill, Circle = Circle, AddBox = AddBox, AddMask = AddMask,
    StripeTexture = StripeTexture, FitStripes = FitStripes, AddDots = AddDots,
    CreateButton = CreateButton, RestyleButton = RestyleButton,
    CONTENT_DOTS = CONTENT_DOTS, CONTENT_DOT_ALPHA = CONTENT_DOT_ALPHA,
    TEX_WHITE = TEX_WHITE, TEX_CIRCLE = TEX_CIRCLE, TEX_ROUNDRECT = TEX_ROUNDRECT,
    TEX_SCALLOP_H = TEX_SCALLOP_H, SCALLOP_TILE = SCALLOP_TILE,
}

----------------------------------------------------------------------
-- Spell picker: a box that opens one shared scrolling list of spells.
-- Hovering a spell that has several ranks for HOVER_DELAY seconds opens a
-- flyout of its ranks. Clicking the spell itself picks no rank, which the
-- macro writes as the bare name, so WoW casts the highest rank.
----------------------------------------------------------------------
local POPUP_ROW_H, POPUP_ROWS, FLYOUT_ROWS = 26, 10, 12
local POPUP_PAD = 4                  -- space between a list's rounded edge and its rows
local HOVER_DELAY = 0.3
local NONE_ENTRY = { name = "None", none = true }
local popup, flyout, catcher        -- built on first use

local function MakeListRow(parent, width)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(width, POPUP_ROW_H)
    row.hover = RoundRect(row, { radius = 7, color = C.track })
    row.hover:Hide()
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(18, 18)
    row.icon:SetPoint("LEFT", 6, 0)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.text = row:CreateFontString(nil, "OVERLAY", "JFS_FontBodySmall")
    row.text:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
    return row
end

local function HideFlyout()
    if flyout then flyout:Hide() end
end

local function ClosePopup()
    HideFlyout()
    if popup then popup:Hide(); popup.owner = nil end
    if catcher then catcher:Hide() end
end

local function ShowFlyout(row, entry)
    flyout:ClearAllPoints()
    flyout:SetPoint("TOPLEFT", row, "TOPRIGHT", 2, 1)
    local count = math.min(#entry.ranks, FLYOUT_ROWS)
    flyout:SetSize(140, count * POPUP_ROW_H + POPUP_PAD * 2)
    for i, r in ipairs(flyout.rows) do
        local rank = entry.ranks[i]
        if i <= count and rank then
            r.entry, r.rank = entry, rank
            r.icon:SetTexture(entry.icon)
            r.text:SetText(rank.text)
            r:Show()
        else
            r:Hide()
        end
    end
    flyout:Show()
end

local function PickFromPopup(entry, rank)
    local owner = popup and popup.owner
    ClosePopup()
    if not owner then return end
    if entry.none then
        owner:SetPick(nil)
    elseif rank then
        owner:SetPick({ name = entry.name, icon = entry.icon, spellID = rank.spellID, rankText = rank.text })
    else
        owner:SetPick({ name = entry.name, icon = entry.icon, spellID = entry.spellID, itemID = entry.itemID })
    end
end

local function BuildPopup()
    -- Invisible full-screen layer: a click outside the list lands here and closes it.
    catcher = CreateFrame("Frame", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("FULLSCREEN_DIALOG")
    catcher:SetFrameLevel(1)
    catcher:EnableMouse(true)
    catcher:SetScript("OnMouseDown", ClosePopup)
    catcher:Hide()

    popup = CreateFrame("Frame", nil, UIParent)
    popup:SetFrameStrata("FULLSCREEN_DIALOG")
    popup:SetFrameLevel(10)
    popup:SetClampedToScreen(true)
    popup:EnableMouse(true)
    popup:EnableMouseWheel(true)
    AddBox(popup, C.boxFill, C.boxEdge, 10, 1)
    popup:Hide()
    popup.offset, popup.data, popup.rows = 0, {}, {}

    flyout = CreateFrame("Frame", nil, UIParent)
    flyout:SetFrameStrata("FULLSCREEN_DIALOG")
    flyout:SetFrameLevel(20)
    flyout:SetClampedToScreen(true)
    flyout:EnableMouse(true)
    AddBox(flyout, C.boxFill, C.boxEdge, 10, 1)
    flyout:Hide()
    flyout.rows = {}
    for i = 1, FLYOUT_ROWS do
        local r = MakeListRow(flyout, 140 - POPUP_PAD * 2)
        r:SetPoint("TOPLEFT", POPUP_PAD, -POPUP_PAD - (i - 1) * POPUP_ROW_H)
        r:SetScript("OnEnter", function(self) self.hover:Show() end)
        r:SetScript("OnLeave", function(self) self.hover:Hide() end)
        r:SetScript("OnClick", function(self) PickFromPopup(self.entry, self.rank) end)
        flyout.rows[i] = r
    end

    local hoverToken = 0            -- bumped on every enter/leave, so a stale timer does nothing
    for i = 1, POPUP_ROWS do
        local row = MakeListRow(popup, 300 - POPUP_PAD * 2)
        row:SetPoint("TOPLEFT", POPUP_PAD, -POPUP_PAD - (i - 1) * POPUP_ROW_H)
        row:SetScript("OnEnter", function(self)
            self.hover:Show()
            hoverToken = hoverToken + 1
            local token, entry = hoverToken, self.entry
            if entry and entry.ranks then
                C_Timer.After(HOVER_DELAY, function()
                    if token == hoverToken and popup:IsShown() and self.entry == entry and self:IsMouseOver() then
                        ShowFlyout(self, entry)
                    end
                end)
            else
                HideFlyout()
            end
        end)
        row:SetScript("OnLeave", function(self)
            self.hover:Hide()
            hoverToken = hoverToken + 1
        end)
        row:SetScript("OnClick", function(self) PickFromPopup(self.entry) end)
        popup.rows[i] = row
    end

    local function RefreshRows()
        for i, row in ipairs(popup.rows) do
            local entry = popup.data[popup.offset + i]
            row.entry = entry
            if entry then
                row.icon:SetShown(not entry.none)
                if not entry.none then row.icon:SetTexture(entry.icon) end
                row.text:ClearAllPoints()
                if entry.none then
                    row.text:SetPoint("LEFT", 10, 0)
                    SetColor(row.text, C.muted)
                else
                    row.text:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
                    SetColor(row.text, C.text)
                end
                -- A small arrow marks spells that have a rank flyout.
                row.text:SetText(entry.ranks and (entry.name .. "  >") or entry.name)
                row:Show()
            else
                row:Hide()
            end
        end
    end
    popup.RefreshRows = RefreshRows

    popup:SetScript("OnMouseWheel", function(self, delta)
        local maxOffset = math.max(0, #self.data - POPUP_ROWS)
        self.offset = math.max(0, math.min(maxOffset, self.offset - delta))
        HideFlyout()
        RefreshRows()
    end)
end

-- A box showing the chosen spell. getList() returns the spells to offer.
-- optional adds a "None" row at the top. onChange(pick) runs after a pick.
-- pick = { name, icon, spellID, rankText } or nil.
local function CreateSpellPicker(parent, x, y, w, getList, onChange, optional)
    local drop = CreateFrame("Button", nil, parent)
    drop:SetPoint("TOPLEFT", x, y)
    drop:SetSize(w, 32)
    AddBox(drop, C.boxFill, C.boxEdge, 8, 1)
    local icon = drop:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("LEFT", 5, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local text = drop:CreateFontString(nil, "OVERLAY", "JFS_FontBody")
    text:SetPoint("LEFT", icon, "RIGHT", 8, 0)
    text:SetPoint("RIGHT", -24, 0)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    local arrow = drop:CreateFontString(nil, "OVERLAY", "JFS_FontBody")
    arrow:SetPoint("RIGHT", -10, 0)
    arrow:SetText("v")
    SetColor(arrow, C.muted)

    drop.pick = nil
    drop.placeholder = "Choose a spell..."

    function drop:Refresh()
        local pick = self.pick
        if pick then
            icon:SetTexture(pick.icon)
            icon:Show()
            text:SetText(pick.rankText and (pick.name .. " (" .. pick.rankText .. ")") or pick.name)
            SetColor(text, C.text)
        else
            icon:Hide()
            text:SetText(self.placeholder)
            SetColor(text, C.muted)
        end
    end

    function drop:SetPick(pick)
        self.pick = pick
        self:Refresh()
        if onChange then onChange(pick) end
    end

    -- Forget the pick if that spell is no longer in the list.
    function drop:Validate(list)
        if not self.pick then return end
        for _, s in ipairs(list) do
            if s.name == self.pick.name then return end
        end
        self.pick = nil
    end

    drop:SetScript("OnEnter", function(self) Fill(self.boxBorder, C.red) end)
    drop:SetScript("OnLeave", function(self) Fill(self.boxBorder, C.boxEdge) end)
    drop:SetScript("OnClick", function(self)
        if not popup then BuildPopup() end
        if popup:IsShown() and popup.owner == self then
            ClosePopup()
            return
        end
        local list = getList()
        local data = {}
        if optional then data[1] = NONE_ENTRY end
        for _, s in ipairs(list) do data[#data + 1] = s end
        if #data == 0 then return end
        HideFlyout()
        popup.owner, popup.data, popup.offset = self, data, 0
        popup:ClearAllPoints()
        popup:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -2)
        popup:SetSize(300, math.min(#data, POPUP_ROWS) * POPUP_ROW_H + POPUP_PAD * 2)
        popup.RefreshRows()
        catcher:Show()
        popup:Show()
    end)
    drop:SetScript("OnHide", function(self)
        if popup and popup.owner == self then ClosePopup() end
    end)
    drop:Refresh()
    return drop
end

----------------------------------------------------------------------
-- Cooldown Combo Macro Creator: a separate small window opened from the
-- Macros page. Off-GCD spells, gear and items fire first, the main spell last.
----------------------------------------------------------------------
local comboFrame
local MAX_COMBO_ROWS = 4

-- Small trash-can button drawn from plain rectangles.
local function CreateTrashButton(parent, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(32, 32)
    AddBox(b, C.boxFill, C.boxEdge, 8, 1)
    local parts = {}
    local function Part(layer, w, h, ox, oy, color)
        local t = b:CreateTexture(nil, layer)
        t:SetSize(w, h)
        t:SetPoint("CENTER", ox, oy)
        Fill(t, color)
        return t
    end
    parts[1] = Part("ARTWORK", 4, 2, 0, 8, C.muted)       -- handle
    parts[2] = Part("ARTWORK", 14, 2, 0, 5, C.muted)      -- lid
    parts[3] = Part("ARTWORK", 10, 10, 0, -2, C.muted)    -- body
    Part("OVERLAY", 1, 6, -2, -2, C.surface)               -- slats
    Part("OVERLAY", 1, 6, 2, -2, C.surface)
    b:SetScript("OnEnter", function(self)
        Fill(self.boxBorder, C.red)
        for _, t in ipairs(parts) do Fill(t, C.red) end
    end)
    b:SetScript("OnLeave", function(self)
        Fill(self.boxBorder, C.border)
        for _, t in ipairs(parts) do Fill(t, C.muted) end
    end)
    b:SetScript("OnClick", onClick)
    return b
end

local function BuildComboWindow(db)
    local function Module() return ns.modules.MacroMaker end
    local f = CreateFrame("Frame", "JFSComboFrame", UIParent)
    comboFrame = f
    f:SetSize(460, 400)
    f:SetPoint("CENTER", 120, 0)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    table.insert(UISpecialFrames, "JFSComboFrame")   -- Escape closes it
    f:Hide()
    StyleSmallWindow(f, "Cooldown Combo")

    local cdb = db.macroMaker.combo
    local spells = {}
    local Update, RemoveRow

    local function GetSpells() return spells end
    local function GetItems() return Module():GetBagItems() end

    -- A list of dropdown rows: a spare empty row appears when the last one is
    -- filled (EnsureSpareRow), and the trash can removes a row.
    local function NewList(getList, placeholder)
        return { rows = {}, count = 0, getList = getList, placeholder = placeholder }
    end
    local spellList = NewList(GetSpells, "Choose a spell...")
    local itemList = NewList(GetItems, "Choose an item...")

    local function AddRow(L)
        if L.count >= MAX_COMBO_ROWS then return end
        L.count = L.count + 1
        local row = L.rows[L.count]
        if not row then
            row = {}
            row.picker = CreateSpellPicker(f, 0, 0, 380, L.getList, function() Update() end, true)
            row.picker.placeholder = L.placeholder
            row.trash = CreateTrashButton(f, function() RemoveRow(L, row) end)
            L.rows[L.count] = row
        end
        row.picker.pick = nil
        row.picker:Refresh()
        row.picker:Show()
        row.trash:Show()
    end

    RemoveRow = function(L, row)
        local at
        for i = 1, L.count do
            if L.rows[i] == row then at = i end
        end
        if not at then return end
        for i = at, L.count - 1 do
            L.rows[i].picker.pick = L.rows[i + 1].picker.pick
            L.rows[i].picker:Refresh()
        end
        local last = L.rows[L.count]
        last.picker.pick = nil
        last.picker:Hide()
        last.trash:Hide()
        L.count = L.count - 1
        Update()
    end

    local abilityLabel = Text(f, "JFS_FontSmall", 20, -62, "Ability")
    local abilityPick = CreateSpellPicker(f, 20, -86, 420, GetSpells, function() Update() end)

    local spellHeader = Text(f, "JFS_FontSmall", 20, -130, "Off-GCD spells")

    local gearLabel = Text(f, "JFS_FontSmall", 20, -200, "Gear")
    local gearBoxes = {}
    local gearX = { 20, 120, 220, 340 }
    for i, g in ipairs(Module().GEAR_SLOTS) do
        gearBoxes[i] = CreateCheckbox(f, g.label, gearX[i], -220,
            function() return cdb[g.key] end,
            function(v) cdb[g.key] = v; Update() end)
    end

    local itemHeader = Text(f, "JFS_FontSmall", 20, -260, "Items")

    local preview = Text(f, "JFS_FontBodySmall", 20, -300)
    preview:SetWidth(420)
    preview:SetJustifyV("TOP")
    SetColor(preview, C.muted)
    local status = Text(f, "JFS_FontBody", 20, -330)
    status:SetWidth(420)
    local generate

    local function Gather()
        local cooldowns, items, gear = {}, {}, {}
        for i = 1, spellList.count do
            local pick = spellList.rows[i].picker.pick
            if pick then cooldowns[#cooldowns + 1] = pick end
        end
        for i = 1, itemList.count do
            local pick = itemList.rows[i].picker.pick
            if pick then items[#items + 1] = pick end
        end
        for _, g in ipairs(Module().GEAR_SLOTS) do
            if cdb[g.key] then gear[#gear + 1] = g.slot end
        end
        return { main = abilityPick.pick, cooldowns = cooldowns, gear = gear, items = items }
    end

    local function Place(region, x, y)
        region:ClearAllPoints()
        region:SetPoint("TOPLEFT", f, "TOPLEFT", x, y)
    end

    -- Stacks everything top to bottom and sizes the window to fit.
    local function Layout()
        local function PlaceRows(L, y)
            for i = 1, L.count do
                Place(L.rows[i].picker, 20, y)
                Place(L.rows[i].trash, 408, y)
                y = y - 40
            end
            return y
        end
        local y = -66
        Place(abilityLabel, 20, y)
        Place(abilityPick, 20, y - 20)
        y = y - 20 - 32 - 20
        Place(spellHeader, 20, y)
        y = PlaceRows(spellList, y - 22) - 6
        Place(gearLabel, 20, y)
        for i, box in ipairs(gearBoxes) do Place(box, gearX[i], y - 22) end
        y = y - 22 - 22 - 22
        Place(itemHeader, 20, y)
        y = PlaceRows(itemList, y - 22) - 6
        Place(preview, 20, y)
        y = y - math.max(16, preview:GetStringHeight()) - 12
        Place(status, 20, y)
        y = y - 40
        Place(generate, 20, y)
        y = y - 40 - 22
        f:SetHeight(-y)
    end

    -- Keeps exactly one empty row at the end of a list: fill the last row and a
    -- new one drops down; clear a row and the spare one goes away.
    local function EnsureSpareRow(L)
        while L.count > 1 and not L.rows[L.count].picker.pick and not L.rows[L.count - 1].picker.pick do
            local last = L.rows[L.count]
            last.picker:Hide()
            last.trash:Hide()
            L.count = L.count - 1
        end
        if L.count == 0 or (L.rows[L.count].picker.pick and L.count < MAX_COMBO_ROWS) then
            AddRow(L)
        end
    end

    Update = function()
        EnsureSpareRow(spellList)
        EnsureSpareRow(itemList)
        local opts = Gather()
        local body = Module():GetComboBody(opts)
        preview:SetText(body or "")
        local warn = body and Module():CheckGCD(opts)
        status:SetText(warn or "")
        SetColor(status, C.red)
        SetButtonEnabled(generate, body ~= nil)
        Layout()
    end

    generate = CreateButton(f, "Generate Combo Macro", 20, -360, 420, 40, function()
        local ok, msg = Module():CreateComboMacro(Gather())
        status:SetText(msg or "")
        SetColor(status, ok and C.text or C.red)
    end, true)

    f:SetScript("OnShow", function()
        spells = Module():GetSpells()
        abilityPick:Validate(spells)
        abilityPick:Refresh()
        local bag = Module():GetBagItems()
        for i = 1, spellList.count do
            spellList.rows[i].picker:Validate(spells)
            spellList.rows[i].picker:Refresh()
        end
        for i = 1, itemList.count do
            itemList.rows[i].picker:Validate(bag)
            itemList.rows[i].picker:Refresh()
        end
        Update()
    end)
end

local function OpenComboWindow(db)
    if ns:IsCombatLocked() then return false end
    if not comboFrame then BuildComboWindow(db) end
    comboFrame:Show()
    return true
end

local function SelectTab(index)
    for i, p in ipairs(panels) do
        p:SetShown(i == index)
    end
    for i, b in ipairs(navButtons) do
        b:SetSelected(i == index)
    end
    pageTitle:SetText(PAGES[index].nav)
    titlePill:SetWidth(math.ceil(pageTitle:GetStringWidth()) + 50)
end

local NAV_W, NAV_H, NAV_GAP = SIDEBAR_W - 36, 37, 4
local NAV_TOP = -186                         -- first nav row, from the top of the sidebar
local NAV_ICON = 26

local function CreateNavButton(parent, index, page)
    local nav = CreateFrame("Button", nil, parent)
    nav:SetSize(NAV_W, NAV_H)
    nav:SetPoint("TOPLEFT", 18 - WINDOW_BORDER, NAV_TOP - (index - 1) * (NAV_H + NAV_GAP))

    nav.pill = Pill(nav, { sub = -7, color = C.cream })            -- selected
    nav.hover = Pill(nav, { sub = -6, color = C.creamHi, alpha = 0.10 })
    nav.hover:Hide()

    -- Game icon with rounded corners and a thin dark outline.
    local holder = CreateFrame("Frame", nil, nav)
    holder:SetSize(NAV_ICON, NAV_ICON)
    holder:SetPoint("LEFT", 6, 0)
    RoundRect(holder, { sub = -7, radius = 8, color = C.outline })
    local icon = holder:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", -2, 2)
    icon:SetTexture(page.icon)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    AddMask(holder, icon, TEX_ROUNDRECT)

    nav.text = nav:CreateFontString(nil, "OVERLAY", "JFS_FontNav")
    nav.text:SetPoint("LEFT", holder, "RIGHT", 10, 0)
    nav.text:SetText(page.nav)

    -- Small round candy-stripe dot at the right end of the selected row.
    local dot = CreateFrame("Frame", nil, nav)
    dot:SetSize(14, 14)
    dot:SetPoint("RIGHT", -12, 0)
    local dotTex = StripeTexture(dot, "ARTWORK", 0, 20)
    dotTex:SetAllPoints()
    FitStripes(dotTex, 14, 14)
    AddMask(dot, dotTex, TEX_CIRCLE)

    function nav:SetSelected(on)
        self.selected = on
        self.pill:SetShown(on)
        self.hover:Hide()
        dot:SetShown(on)
        self.text:SetFontObject(on and "JFS_FontNavSel" or "JFS_FontNav")
    end

    nav:SetScript("OnEnter", function(self)
        if not self.selected then self.hover:Show() end
    end)
    nav:SetScript("OnLeave", function(self) self.hover:Hide() end)
    nav:SetScript("OnClick", function() SelectTab(index) end)
    return nav
end

local function BuildSettingsWindow()
    if mainFrame then return mainFrame end

    mainFrame = CreateFrame("Frame", "JackiesForeverSuiteFrame", UIParent)
    mainFrame:SetSize(WINDOW_W, WINDOW_H)
    mainFrame:SetPoint("CENTER")
    mainFrame:SetFrameStrata("DIALOG")
    mainFrame:SetClampedToScreen(true)
    mainFrame:SetMovable(true)
    mainFrame:EnableMouse(true)
    mainFrame:RegisterForDrag("LeftButton")
    mainFrame:SetScript("OnDragStart", mainFrame.StartMoving)
    mainFrame:SetScript("OnDragStop", mainFrame.StopMovingOrSizing)

    -- Soft drop shadow (two faint layers), dark outline, cream page.
    RoundRect(mainFrame, { sub = -8, radius = WINDOW_RADIUS + 8, inset = -8, y = -10, color = C.outline, alpha = 0.16 })
    RoundRect(mainFrame, { sub = -8, radius = WINDOW_RADIUS + 3, inset = -3, y = -5, color = C.outline, alpha = 0.22 })
    RoundRect(mainFrame, { sub = -7, radius = WINDOW_RADIUS, color = C.outline })
    RoundRect(mainFrame, { sub = -6, radius = WINDOW_RADIUS - WINDOW_BORDER, inset = WINDOW_BORDER, color = C.bg })
    AddDots(mainFrame, SIDEBAR_W, WINDOW_BORDER, WINDOW_W - SIDEBAR_W - WINDOW_BORDER,
        WINDOW_H - 2 * WINDOW_BORDER, CONTENT_DOTS, CONTENT_DOT_ALPHA, 28)

    -- Top trim: a coral strip with cream scallops hanging down. Its right end
    -- follows the window's rounded corner (the top rows of a quarter circle).
    local TRIM_H = 14
    local corner = WINDOW_RADIUS - WINDOW_BORDER
    local trimW = WINDOW_W - WINDOW_BORDER - corner - SIDEBAR_W
    local trim = mainFrame:CreateTexture(nil, "ARTWORK", nil, 0)
    trim:SetTexture(TEX_WHITE)
    trim:SetVertexColor(C.coral[1], C.coral[2], C.coral[3], 1)
    trim:SetPoint("TOPLEFT", SIDEBAR_W, -WINDOW_BORDER)
    trim:SetSize(trimW, TRIM_H)
    local trimCorner = mainFrame:CreateTexture(nil, "ARTWORK", nil, 0)
    trimCorner:SetTexture(TEX_CIRCLE)
    trimCorner:SetVertexColor(C.coral[1], C.coral[2], C.coral[3], 1)
    trimCorner:SetSize(corner, TRIM_H)
    trimCorner:SetPoint("TOPRIGHT", -WINDOW_BORDER, -WINDOW_BORDER)
    trimCorner:SetTexCoord(0.5, 1, 0, 0.5 * TRIM_H / corner)
    local scallops = mainFrame:CreateTexture(nil, "ARTWORK", nil, 1)
    scallops:SetTexture(TEX_SCALLOP_H, "REPEAT", "CLAMP")
    scallops:SetVertexColor(C.creamHi[1], C.creamHi[2], C.creamHi[3], 1)
    scallops:SetPoint("TOPLEFT", SIDEBAR_W, -WINDOW_BORDER)
    scallops:SetSize(trimW, TRIM_H)
    scallops:SetTexCoord(0, trimW / SCALLOP_TILE, 0, 1)

    -- Frames listed here close when Escape is pressed.
    table.insert(UISpecialFrames, "JackiesForeverSuiteFrame")
    mainFrame:Hide()

    -- Sidebar: chocolate, rounded on the left like the window, with faint dots.
    local sidebar = CreateFrame("Frame", nil, mainFrame)
    sidebar:SetPoint("TOPLEFT", WINDOW_BORDER, -WINDOW_BORDER)
    sidebar:SetPoint("BOTTOMLEFT", WINDOW_BORDER, WINDOW_BORDER)
    sidebar:SetWidth(SIDEBAR_W - WINDOW_BORDER)
    RoundRect(sidebar, {
        sub = -8, radius = WINDOW_RADIUS - WINDOW_BORDER, square = { tr = true, br = true }, color = C.sidebar,
    })
    AddDots(sidebar, 0, 0, SIDEBAR_W - WINDOW_BORDER, WINDOW_H - 2 * WINDOW_BORDER,
        SIDEBAR_DOTS, SIDEBAR_DOT_ALPHA, 14)

    -- Seam: a column of cream scallops where the sidebar meets the page.
    local seam = CreateFrame("Frame", nil, mainFrame)
    seam:SetPoint("TOPLEFT", SIDEBAR_W, -WINDOW_BORDER)
    seam:SetPoint("BOTTOMLEFT", SIDEBAR_W, WINDOW_BORDER)
    seam:SetWidth(14)
    local seamBg = seam:CreateTexture(nil, "BACKGROUND")
    seamBg:SetAllPoints()
    Fill(seamBg, C.sidebar)
    local seamH = WINDOW_H - 2 * WINDOW_BORDER
    local seamScallops = seam:CreateTexture(nil, "ARTWORK")
    seamScallops:SetTexture(TEX_SCALLOP_V, "CLAMP", "REPEAT")
    seamScallops:SetVertexColor(C.creamHi[1], C.creamHi[2], C.creamHi[3], 1)
    seamScallops:SetAllPoints()
    seamScallops:SetTexCoord(0, 1, 0, seamH / SCALLOP_TILE)

    -- Logo and name.
    local logo = sidebar:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(TEX_LOGO)
    logo:SetSize(96, 96)
    logo:SetPoint("TOP", 0, -(30 - WINDOW_BORDER))
    local brandSmall = sidebar:CreateFontString(nil, "OVERLAY", "JFS_FontBrandSmall")
    brandSmall:SetPoint("TOP", logo, "BOTTOM", 0, -8)
    brandSmall:SetText("JACKIE'S")
    local brand = sidebar:CreateFontString(nil, "OVERLAY", "JFS_FontBrand")
    brand:SetPoint("TOP", brandSmall, "BOTTOM", 0, -2)
    brand:SetText("Forever Suite")

    for i, page in ipairs(PAGES) do
        navButtons[i] = CreateNavButton(sidebar, i, page)
    end

    local footer = sidebar:CreateFontString(nil, "OVERLAY", "JFS_FontFooter")
    footer:SetPoint("BOTTOM", sidebar, "BOTTOM", 0, 22 - WINDOW_BORDER)
    footer:SetText("/jfs")

    local SIDE_BTN_H = 36
    local reloadBtn = CreateButton(sidebar, "Reload UI", 0, 0, NAV_W, SIDE_BTN_H, function()
        ReloadUI()
    end)
    reloadBtn:ClearAllPoints()
    reloadBtn:SetPoint("BOTTOMLEFT", 18 - WINDOW_BORDER, 45 - WINDOW_BORDER)

    -- Quick Keybind: the same thing Blizzard's options button does (it closes
    -- the options panel and shows QuickKeybindFrame). We close our window first.
    local quickBindBtn = CreateButton(sidebar, "Quick Keybind", 0, 0, NAV_W, SIDE_BTN_H, function()
        if ns:IsCombatLocked() then
            ns:Print("Quick Keybind can't be opened in combat.")
            return
        end
        if not QuickKeybindFrame and C_AddOns and C_AddOns.LoadAddOn then
            pcall(C_AddOns.LoadAddOn, "Blizzard_QuickKeybind")
        end
        if not QuickKeybindFrame then
            ns:Print("Quick Keybind isn't available in this client.")
            return
        end
        mainFrame:Hide()
        QuickKeybindFrame:Show()
    end)
    quickBindBtn:ClearAllPoints()
    quickBindBtn:SetPoint("BOTTOMLEFT", reloadBtn, "TOPLEFT", 0, 10)

    -- Close button
    local closeBtn = CreateCloseButton(mainFrame, 34)
    closeBtn:SetPoint("TOPRIGHT", -22, -24)
    closeBtn:SetScript("OnClick", function() mainFrame:Hide() end)

    -- Page title: a candy-stripe ribbon with a cream pill holding the page name.
    local ribbon = CreateFrame("Frame", nil, mainFrame)
    ribbon:SetPoint("TOPLEFT", CONTENT_X, -60)
    ribbon:SetSize(PAGE_W - 60, 16)
    Pill(ribbon, { sub = -7, color = C.redDark })
    local ribbonStripes = CreateFrame("Frame", nil, ribbon)
    ribbonStripes:SetPoint("TOPLEFT", 2, -2)
    ribbonStripes:SetPoint("BOTTOMRIGHT", -2, 2)
    StripedPill(ribbonStripes, "ARTWORK", 0, STRIPE_TILE_BIG)

    titlePill = CreateFrame("Frame", nil, mainFrame)
    titlePill:SetSize(200, 50)
    titlePill:SetPoint("LEFT", ribbon, "LEFT", 18, 0)
    titlePill:SetFrameLevel(ribbon:GetFrameLevel() + 5)
    Pill(titlePill, { sub = -7, color = C.redDark })
    Pill(titlePill, { sub = -6, inset = 3, color = C.bg })
    pageTitle = titlePill:CreateFontString(nil, "OVERLAY", "JFS_FontTitle")
    pageTitle:SetPoint("CENTER", 0, 1)

    for i = 1, #PAGES do
        local panel = CreateFrame("Frame", nil, mainFrame)
        panel:SetPoint("TOPLEFT", CONTENT_X, -112)
        panel:SetPoint("BOTTOMRIGHT", -CONTENT_RIGHT, 24)
        panel:Hide()
        panels[i] = panel
    end

    local db = ns:GetDB()

    -- Page 1: Quality of Life
    do
        local p = panels[1]
        local function ApplyCVars() if ns.modules.QoL then ns.modules.QoL:ApplyCVars() end end
        local pauseKeys = { { label = "Shift", value = "SHIFT" }, { label = "Alt", value = "ALT" } }

        CreateSection(p, "General", 0)
        CreateCheckbox(p, "Enable QoL Module", 0, -26,
            function() return db.qol.enabled end,
            function(v) db.qol.enabled = v; ApplyCVars() end)
        CreateCheckbox(p, "Faster Auto-Loot", COL2, -26,
            function() return db.qol.fasterAutoLoot end,
            function(v) db.qol.fasterAutoLoot = v end)

        CreateSection(p, "Vendors", -76)
        CreateCheckbox(p, "Auto-Sell Grey Junk", 0, -102,
            function() return db.qol.autoSellJunk end,
            function(v) db.qol.autoSellJunk = v end)
        CreateSegmented(p, "Hold to pause selling", COL2, -102, pauseKeys,
            function() return db.qol.sellModifier end,
            function(v) db.qol.sellModifier = v end, 70)
        CreateSegmented(p, "Auto-repair", 0, -136,
            {
                { label = "Guild First", value = "guild_first" },
                { label = "Personal", value = "personal_only" },
                { label = "Off", value = "disabled" },
            },
            function() return db.qol.autoRepair end,
            function(v) db.qol.autoRepair = v end, 90)

        CreateSection(p, "Questing", -224)
        CreateCheckbox(p, "Fast Quest Accept / Complete / Skip Gossip", 0, -250,
            function() return db.qol.fastQuest end,
            function(v) db.qol.fastQuest = v end)
        CreateSegmented(p, "Hold to pause", COL2, -250, pauseKeys,
            function() return db.qol.questModifier end,
            function(v) db.qol.questModifier = v end, 70)
        CreateCheckbox(p, "Quest Items Sparkle", 0, -282,
            function() return db.qol.lootSparkles end,
            function(v) db.qol.lootSparkles = v; ApplyCVars() end)

        CreateSection(p, "Camera & Screen", -336)
        CreateCheckbox(p, "Max Camera Zoom", 0, -362,
            function() return db.qol.maxCameraZoom end,
            function(v) db.qol.maxCameraZoom = v; ApplyCVars() end)
        CreateSlider(p, "Camera zoom factor", COL2, -362, 1.0, 2.6, 0.1,
            function() return db.qol.cameraZoomFactor end,
            function(v) db.qol.cameraZoomFactor = v; ApplyCVars() end)
        CreateCheckbox(p, "Disable Screen Effects", 0, -394,
            function() return db.qol.disableScreenEffects end,
            function(v) db.qol.disableScreenEffects = v; ApplyCVars() end)
        CreateCheckbox(p, "Disable Drunken Haze", 0, -426,
            function() return db.qol.disableDrunkHaze end,
            function(v) db.qol.disableDrunkHaze = v; ApplyCVars() end)
        CreateCheckbox(p, "Keep Audio Synced to OS Default Output Device", 0, -458,
            function() return db.qol.keepAudioSynced end,
            function(v) db.qol.keepAudioSynced = v end)
    end

    -- Page 2: World Map
    do
        local p = panels[2]
        local function Refresh() if ns.modules.WorldMap then ns.modules.WorldMap:Refresh() end end

        CreateSection(p, "General", 0)
        CreateCheckbox(p, "Enable World Map Module", 0, -26,
            function() return db.worldMap.enabled end,
            function(v) db.worldMap.enabled = v; Refresh() end)

        CreateSection(p, "Map", -76)
        CreateCheckbox(p, "Reveal Unexplored Areas & Map Art", 0, -102,
            function() return db.worldMap.revealMap end,
            function(v) db.worldMap.revealMap = v; Refresh() end)
        CreateCheckbox(p, "Tint Unexplored Areas", 0, -134,
            function() return db.worldMap.tintUnexplored end,
            function(v) db.worldMap.tintUnexplored = v; Refresh() end)

        CreateSection(p, "Points of Interest", -184)
        CreateCheckbox(p, "Show Faction Flight Masters", 0, -210,
            function() return db.worldMap.showFlightMasters end,
            function(v) db.worldMap.showFlightMasters = v; Refresh() end)
        CreateCheckbox(p, "Show Boats, Zeppelins & Trams", 0, -242,
            function() return db.worldMap.showTransport end,
            function(v) db.worldMap.showTransport = v; Refresh() end)
        CreateCheckbox(p, "Show Dungeons & Raids (Classic + Forever)", 0, -274,
            function() return db.worldMap.showDungeons end,
            function(v) db.worldMap.showDungeons = v; Refresh() end)
    end

    -- Page 3: Tracker Bar
    do
        local p = panels[3]
        local function Refresh() if ns.modules.TrackerBar then ns.modules.TrackerBar:Refresh() end end

        CreateSection(p, "General", 0)
        CreateCheckbox(p, "Enable Multi-Mode Tracker Bar", 0, -26,
            function() return db.tracker.enabled end,
            function(v) db.tracker.enabled = v; Refresh() end)
        CreateCheckbox(p, "Lock Bar Position", COL2, -26,
            function() return db.tracker.locked end,
            function(v) db.tracker.locked = v; Refresh() end)

        CreateSection(p, "Mode", -76)
        CreateSegmented(p, "Show", 0, -102,
            {
                { label = "XP", value = "XP" },
                { label = "Reputation", value = "REP" },
                { label = "Honor", value = "HONOR" },
                { label = "PvP Rank", value = "RANK" },
            },
            function() return db.tracker.mode end,
            function(v) db.tracker.mode = v; Refresh() end, 96)

        CreateSection(p, "Look", -190)
        CreateSegmented(p, "Bar texture", 0, -216,
            {
                { label = "Flat", value = "Flat" },
                { label = "Blizzard", value = "Blizzard" },
                { label = "Minimal", value = "Minimal" },
            },
            function() return db.tracker.texture end,
            function(v) db.tracker.texture = v; Refresh() end, 80)
        CreateSegmented(p, "Font outline", COL2, -216,
            {
                { label = "Outline", value = "OUTLINE" },
                { label = "Thick", value = "THICKOUTLINE" },
                { label = "None", value = "" },
            },
            function() return db.tracker.fontOutline end,
            function(v) db.tracker.fontOutline = v; Refresh() end, 80)
        CreateSlider(p, "Bar width", 0, -296, 260, 900, 10,
            function() return db.tracker.width end,
            function(v) db.tracker.width = v; Refresh() end)
        CreateSlider(p, "Bar height", COL2, -296, 12, 40, 1,
            function() return db.tracker.height end,
            function(v) db.tracker.height = v; Refresh() end)
        CreateSlider(p, "Font size", 0, -360, 8, 32, 1,
            function() return db.tracker.fontSize end,
            function(v) db.tracker.fontSize = v; Refresh() end)

        CreateSection(p, "Behavior", -436)
        CreateCheckbox(p, "Hide Blizzard Default XP Bar", 0, -462,
            function() return db.tracker.hideBlizzardXP end,
            function(v) db.tracker.hideBlizzardXP = v; Refresh() end)
        CreateButton(p, "Reset Session Timer", COL2, -455, 200, 36, function()
            if ns.modules.TrackerBar then ns.modules.TrackerBar:ResetSession() end
        end)
    end

    -- Page 4: Dark UI
    do
        local p = panels[4]
        local function ApplyAll()
            if ns.modules.DarkUI then ns.modules.DarkUI:ApplyAll() end
            -- The swing timer frame uses the bar color too.
            if ns.modules.SwingTimer then ns.modules.SwingTimer:Apply() end
            -- So does the frame of the "Dark Blizzard" cast bar style.
            if ns.modules.CastBar then ns.modules.CastBar:Apply() end
            -- And the outline around the buff reminder icons.
            if ns.modules.BuffReminders then ns.modules.BuffReminders:ApplyOutline() end
        end

        CreateSection(p, "Bars", 0)
        CreateCheckbox(p, "Darkened Bars", 0, -26,
            function() return db.darkUI.enabled end,
            function(v) db.darkUI.enabled = v; ApplyAll() end)

        -- Bar color: a preview swatch, one button that opens the color wheel,
        -- and a box where a hex code can be typed or pasted.
        local BAR_COLOR_Y = -60
        local swatch = CreateSwatch(p, 0, BAR_COLOR_Y, COLOR_ROW_H)

        local hexBox = CreateInput(p, 172, BAR_COLOR_Y, 100, nil, COLOR_ROW_H)
        hexBox:SetMaxLetters(7)

        local function RefreshBarColor()
            local c = db.darkUI.color
            swatch:SetColor({ c.r, c.g, c.b })
            hexBox:SetText(HexOf(c))
        end

        -- Dragging the color wheel fires this dozens of times a second, and each
        -- full restyle is heavy. The color is saved at once; the restyle runs once
        -- shortly after the last change.
        local applyQueued = false
        local function SetBarColor(r, g, b)
            db.darkUI.color = { r = r, g = g, b = b }
            RefreshBarColor()
            if not applyQueued then
                applyQueued = true
                C_Timer.After(0.05, function()
                    applyQueued = false
                    ApplyAll()
                end)
            end
        end

        local function ApplyHexText(text)
            local hex = string.gsub(text or "", "[#%s]", "")
            if string.len(hex) == 6 and string.find(hex, "^%x+$") then
                SetBarColor(
                    tonumber(string.sub(hex, 1, 2), 16) / 255,
                    tonumber(string.sub(hex, 3, 4), 16) / 255,
                    tonumber(string.sub(hex, 5, 6), 16) / 255)
                return true
            end
            return false
        end

        hexBox:SetScript("OnEnterPressed", function(self)
            if not ApplyHexText(self:GetText()) then
                RefreshBarColor()
            end
            self:ClearFocus()
        end)
        hexBox:SetScript("OnEscapePressed", function(self)
            RefreshBarColor()
            self:ClearFocus()
        end)

        -- Class color shortcuts: a small panel beside the color wheel, shown only
        -- while the wheel is open for Bar Color. Classes this client lacks are skipped.
        local CLASS_LIST = {
            "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST",
            "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "DRUID",
        }
        local presetFrame
        local pickerOriginal          -- color before the wheel opened, for Cancel
        local OpenBarColorPicker
        -- The wheel window is made a little taller while Bar Color is open, so the
        -- Blackout button has its own room above OK. Put back when the wheel closes.
        local PICKER_EXTRA_HEIGHT = 28
        local pickerBaseHeight

        -- A class button applies its color and moves the open wheel to match.
        -- The wheel is NOT reopened: reopening closes it first, which Blizzard
        -- treats as Cancel and puts the old color back.
        local function ApplyPresetColor(r, g, b)
            SetBarColor(r, g, b)
            local wheel = ColorPickerFrame.Content and ColorPickerFrame.Content.ColorPicker
            if wheel and wheel.SetColorRGB then
                wheel:SetColorRGB(r, g, b)
            end
        end

        local function BuildPresets()
            -- Must be a child of ColorPickerFrame: Blizzard cancels and closes the
            -- wheel on any mouse press outside the wheel's own frames.
            presetFrame = CreateFrame("Frame", nil, ColorPickerFrame)
            presetFrame:SetWidth(150)
            presetFrame:SetPoint("TOPLEFT", ColorPickerFrame, "TOPRIGHT", 6, 0)
            presetFrame:SetFrameLevel(ColorPickerFrame:GetFrameLevel() + 10)
            presetFrame:EnableMouse(true)
            AddBox(presetFrame, C.bg, C.outline, 12, 2)
            Text(presetFrame, "JFS_FontSection", 12, -10, "CLASS COLORS")

            local y = -30
            for _, file in ipairs(CLASS_LIST) do
                local cc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[file]
                if cc then
                    local btn = CreateFrame("Button", nil, presetFrame)
                    btn:SetPoint("TOPLEFT", 6, y)
                    btn:SetSize(138, 22)
                    local hover = RoundRect(btn, { radius = 6, color = C.track })
                    hover:Hide()

                    local sw = btn:CreateTexture(nil, "ARTWORK")
                    sw:SetSize(14, 14)
                    sw:SetPoint("LEFT", 6, 0)
                    sw:SetColorTexture(cc.r, cc.g, cc.b, 1)

                    local label = btn:CreateFontString(nil, "OVERLAY", "JFS_FontBodySmall")
                    label:SetPoint("LEFT", sw, "RIGHT", 8, 0)
                    label:SetText((LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[file]) or file)

                    btn:SetScript("OnEnter", function() hover:Show() end)
                    btn:SetScript("OnLeave", function() hover:Hide() end)
                    btn:SetScript("OnClick", function() ApplyPresetColor(cc.r, cc.g, cc.b) end)
                    y = y - 22
                end
            end
            presetFrame:SetHeight(-y + 8)

            -- Blackout: solid black in one click, sitting just above the Okay button
            -- at the same width. It is a child of the panel (and so of the wheel), so
            -- clicking it does not cancel the wheel.
            local okay = ColorPickerFrame.Footer and ColorPickerFrame.Footer.OkayButton
            -- Made at its final height: the candy pill's round ends are sized from it.
            local blackout = CreateButton(presetFrame, "Blackout", 0, 0, 100, 22, function()
                ApplyPresetColor(0, 0, 0)
            end)
            blackout:ClearAllPoints()
            if okay then
                blackout:SetPoint("BOTTOMLEFT", okay, "TOPLEFT", 0, 2)
                blackout:SetPoint("BOTTOMRIGHT", okay, "TOPRIGHT", 0, 2)
            else
                blackout:SetPoint("TOPLEFT", ColorPickerFrame, "BOTTOMLEFT", 0, -6)
                blackout:SetPoint("TOPRIGHT", ColorPickerFrame, "BOTTOMRIGHT", 0, -6)
            end

            -- Hide the shortcuts whenever the wheel closes (OK, Cancel or Escape).
            ColorPickerFrame:HookScript("OnHide", function()
                presetFrame:Hide()
                if pickerBaseHeight then
                    ColorPickerFrame:SetHeight(pickerBaseHeight)
                    pickerBaseHeight = nil
                end
            end)
        end

        -- Opens (or re-opens) the wheel at a color and applies it right away.
        OpenBarColorPicker = function(r, g, b)
            SetBarColor(r, g, b)
            ColorPickerFrame:SetupColorPickerAndShow({
                r = r, g = g, b = b,
                swatchFunc = function()
                    local nr, ng, nb = ColorPickerFrame:GetColorRGB()
                    SetBarColor(nr, ng, nb)
                end,
                cancelFunc = function()
                    if pickerOriginal then
                        SetBarColor(pickerOriginal.r, pickerOriginal.g, pickerOriginal.b)
                    end
                end,
            })
            if not presetFrame then BuildPresets() end
            if not pickerBaseHeight then
                pickerBaseHeight = ColorPickerFrame:GetHeight()
                ColorPickerFrame:SetHeight(pickerBaseHeight + PICKER_EXTRA_HEIGHT)
            end
            presetFrame:Show()
        end

        CreateButton(p, "Bar Color", 42, BAR_COLOR_Y, 120, COLOR_ROW_H, function()
            local c = db.darkUI.color
            pickerOriginal = { r = c.r, g = c.g, b = c.b }
            OpenBarColorPicker(c.r, c.g, c.b)
        end)

        p:HookScript("OnShow", RefreshBarColor)

        CreateSection(p, "Unit Frames", -122)
        CreateCheckbox(p, "Flat Status Bar Textures (Unit Frames & Castbars)", 0, -148,
            function() return db.darkUI.flatBars end,
            function(v) db.darkUI.flatBars = v; ApplyAll() end)
        CreateCheckbox(p, "Class Color Frames", 0, -212,
            function() return db.darkUI.classColorFrames end,
            function(v) db.darkUI.classColorFrames = v; if ns.modules.DarkUI then ns.modules.DarkUI:ApplyClassColorFrame() end end)
        CreateCheckbox(p, "Class Icon Portraits", 0, -180,
            function() return db.darkUI.classPortraits end,
            function(v) db.darkUI.classPortraits = v; ApplyAll() end)

        CreateSegmented(p, "Dragon on Player Frame", 0, -246,
            {
                { label = "None", value = "none" },
                { label = "Gold (Elite)", value = "gold" },
                { label = "Silver (Rare)", value = "silver" },
            },
            function() return db.darkUI.eliteDragon end,
            function(v) db.darkUI.eliteDragon = v; if ns.modules.DarkUI then ns.modules.DarkUI:ApplyEliteDragon() end end, 110)

        CreateSection(p, "Action Bars", -334)
        CreateCheckbox(p, "Hide Action Bar Keybind / Hotkey Text", 0, -360,
            function() return db.darkUI.hideHotkeys end,
            function(v) db.darkUI.hideHotkeys = v; if ns.modules.DarkUI then ns.modules.DarkUI:ApplyActionBarText() end end)
        CreateCheckbox(p, "Hide Action Bar Macro Name Text", 0, -392,
            function() return db.darkUI.hideMacroText end,
            function(v) db.darkUI.hideMacroText = v; if ns.modules.DarkUI then ns.modules.DarkUI:ApplyActionBarText() end end)
        CreateCheckbox(p, "Hide Action Bar Gryphons & Empty Slot Art", 0, -424,
            function() return db.darkUI.hideGryphons end,
            function(v) db.darkUI.hideGryphons = v; if ns.modules.DarkUI then ns.modules.DarkUI:ApplyGryphons() end end)
    end

    -- (The Windows page was removed: Window Mover is always on, see WindowMover:OnInit.)

    -- Page 5: Buff Reminders
    do
        local p = panels[5]
        local function Module() return ns.modules.BuffReminders end
        local function GetIcon(name)
            local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(name)
            return info and info.iconID or QUESTION_ICON
        end

        CreateCheckbox(p, "Enable Per-Class Missing Buff Reminders", 0, 0,
            function() return db.buffReminders.enabled end,
            function(v) db.buffReminders.enabled = v; if Module() then Module():UpdateState() end end)
        CreateCheckbox(p, "Turn Off in Cities", COL2, 0,
            function() return db.buffReminders.hideInCities end,
            function(v) db.buffReminders.hideInCities = v; if Module() then Module():UpdateState() end end)

        local className, classFile = UnitClass("player")
        local catalog = (ns.buffCatalog and ns.buffCatalog[classFile]) or {}

        CreateSection(p, (className or "Class") .. " buffs", -44)
        local hint = Text(p, "JFS_FontSmall", 0, -68)
        if #catalog == 0 then
            hint:SetText("No built-in buff list for this class. Add buffs by name below.")
        end

        -- One row per buff: checkbox, spell icon, name. Three columns.
        local COLUMNS, ROW_HEIGHT, GRID_TOP = 3, 32, -70
        local COLUMN_WIDTH = math.floor(PAGE_W / COLUMNS)
        local ICON_SIZE = 20
        local checks = {}
        local RefreshAll   -- defined below; redraws every checkbox
        for i, entry in ipairs(catalog) do
            local col = (i - 1) % COLUMNS
            local row = math.floor((i - 1) / COLUMNS)
            local cb = CreateCheckbox(p, entry.name, col * COLUMN_WIDTH, GRID_TOP - row * ROW_HEIGHT,
                function() return Module() and Module():IsWatched(classFile, entry.name) or false end,
                function(v)
                    if Module() then
                        Module():SetWatched(classFile, entry.name, v)
                        Module():UpdateState()
                        -- Checking one buff of a group unchecks the others; show that.
                        RefreshAll()
                    end
                end)

            local icon = cb:CreateTexture(nil, "ARTWORK")
            icon:SetSize(ICON_SIZE, ICON_SIZE)
            icon:SetPoint("LEFT", cb, "RIGHT", 8, 0)
            icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)   -- trims the built-in icon border

            local iconEdge = cb:CreateTexture(nil, "BORDER")
            iconEdge:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
            iconEdge:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)
            Fill(iconEdge, C.outline)

            cb.Text:SetFontObject("JFS_FontBodySmall")
            cb.Text:ClearAllPoints()
            cb.Text:SetPoint("LEFT", icon, "RIGHT", 8, 0)
            cb.Text:SetWidth(COLUMN_WIDTH - CHECK_SIZE - ICON_SIZE - 8 - 8 - 10)
            cb.Text:SetWordWrap(false)
            cb:SetHitRectInsets(0, -(COLUMN_WIDTH - CHECK_SIZE - 10), 0, 0)

            checks[#checks + 1] = { cb = cb, icon = icon, name = entry.name }
        end

        CreateSection(p, "Custom buffs", -262)
        local customText = Text(p, "JFS_FontBody", 0, -288)
        customText:SetWidth(PAGE_W)
        customText:SetJustifyV("TOP")

        RefreshAll = function()
            local mod = Module()
            for _, c in ipairs(checks) do
                c.cb:SetChecked(mod and mod:IsWatched(classFile, c.name) or false)
                local learned = mod and mod:IsLearned(c.name)
                c.icon:SetTexture(GetIcon(c.name))
                c.icon:SetDesaturated(not learned)
                c.icon:SetAlpha(learned and 1 or 0.45)
                SetColor(c.cb.Text, learned and C.text or C.dim)
            end
            local custom = mod and mod:GetCustom(classFile) or {}
            if #custom == 0 then
                customText:SetText("|cff7a4e43None yet. Type an exact spell name below.|r")
            else
                local parts = {}
                for _, name in ipairs(custom) do
                    parts[#parts + 1] = "|T" .. GetIcon(name) .. ":16:16|t " .. name
                end
                customText:SetText(table.concat(parts, "     "))
            end
        end
        p:HookScript("OnShow", RefreshAll)

        local editBox = CreateInput(p, 0, -322, 260, "Exact spell name", 32)

        local function AddFromBox()
            local name = strtrim(editBox:GetText() or "")
            if name ~= "" and Module() then
                Module():AddBuff(classFile, name)
                editBox:SetText("")
                RefreshAll()
                Module():UpdateState()
            end
        end
        editBox:SetScript("OnEnterPressed", function(self)
            AddFromBox()
            self:ClearFocus()
        end)

        CreateButton(p, "Add Buff", 272, -322, 120, 32, AddFromBox)
        CreateButton(p, "Remove Last Custom", 404, -322, 200, 32, function()
            if Module() then
                Module():RemoveLastCustom(classFile)
                RefreshAll()
                Module():UpdateState()
            end
        end)

        CreateSection(p, "Food and sleeping bag", -380)
        CreateCheckbox(p, "Well Fed", 0, -406,
            function() return db.buffReminders.wellFed end,
            function(v) db.buffReminders.wellFed = v; if Module() then Module():UpdateState() end end)

        -- Food the Well Fed icon eats when clicked: Well Fed food in your
        -- bags, read each time the list opens. A chosen food you have run
        -- out of stays in the list.
        local function FoodOptions()
            local opts = { { value = 0, label = "None" } }
            local mod = Module()
            local saved = db.buffReminders.wellFedFood or 0
            local listed = false
            for _, food in ipairs(mod and mod:GetWellFedFoods() or {}) do
                opts[#opts + 1] = { value = food.itemID, icon = food.icon, label = food.name }
                if food.itemID == saved then listed = true end
            end
            if saved > 0 and not listed and mod then
                opts[#opts + 1] = { value = saved, icon = mod:GetFoodIcon(saved) or QUESTION_ICON, label = mod:GetFoodName(saved) }
            end
            return opts
        end
        CreateIconPicker(p, 110, -400, FoodOptions,
            function() return db.buffReminders.wellFedFood or 0 end,
            function(v) db.buffReminders.wellFedFood = v; if Module() then Module():UpdateState() end end)
        CreateCheckbox(p, "Well-Rested (Sleeping Bag)", COL2, -406,
            function() return db.buffReminders.wellRested end,
            function(v) db.buffReminders.wellRested = v; if Module() then Module():UpdateState() end end)

        local function ApplyReminder() if ns.modules.SealReminder then ns.modules.SealReminder:Apply() end end
        -- Your learned seals, read each time the grid opens. A chosen seal
        -- you have not learned stays in the list with a question mark.
        local function SealOptions()
            local opts = {}
            local saved = db.sealReminder.seals[1]
            local listed = false
            for _, name in ipairs(ns.paladinSeals or {}) do
                local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(name)
                if info then
                    opts[#opts + 1] = { value = name, icon = info.iconID, label = name }
                    if name == saved then listed = true end
                end
            end
            if saved and not listed then
                opts[#opts + 1] = { value = saved, icon = QUESTION_ICON, label = saved }
            end
            return opts
        end
        CreateSection(p, "Seal Reminder", -460)
        CreateCheckbox(p, "Seal Reminder", 0, -486,
            function() return db.sealReminder.enabled end,
            function(v) db.sealReminder.enabled = v; ApplyReminder() end)
        CreateIconPicker(p, 160, -479, SealOptions,
            function() return db.sealReminder.seals[1] end,
            function(v) db.sealReminder.seals[1] = v; ApplyReminder() end)
    end

    -- Page 6: Macros
    do
        local p = panels[6]
        local function Module() return ns.modules.MacroMaker end
        local spells = {}
        local pickA, pickB, generate, highest, status, preview

        local function TypeInfo()
            local types = Module().TYPES
            for _, t in ipairs(types) do
                if t.key == db.macroMaker.macroType then return t end
            end
            return types[1]
        end

        local function ListA()
            local t = TypeInfo()
            if t.key == "helpharm" then return Module():FilterSpells(spells, "help") end
            return Module():FilterSpells(spells, t.filter)
        end
        local function ListB() return Module():FilterSpells(spells, "harm") end

        -- Same pick without a rank: the bare name makes WoW cast the highest rank.
        local function Bare(pick)
            return pick and { name = pick.name, icon = pick.icon, spellID = pick.spellID }
        end

        -- Refresh the preview and gray the buttons out until the macro can be built.
        local function Update()
            local t = TypeInfo()
            local twoSpells = (t.key == "helpharm")
            pickB:SetShown(twoSpells)
            local body, why = Module():GetMacroBody(t.key, pickA.pick, twoSpells and pickB.pick or nil)
            preview:SetText(body or why or "")
            status:SetText("")
            SetButtonEnabled(generate, body ~= nil)
            SetButtonEnabled(highest, body ~= nil)
        end

        local function RefreshType()
            local t = TypeInfo()
            local twoSpells = (t.key == "helpharm")
            pickA:Validate(ListA())
            pickB:Validate(ListB())
            pickA.placeholder = twoSpells and "Helpful spell..." or "Choose a spell..."
            pickB.placeholder = "Harmful spell..."
            pickA:Refresh()
            pickB:Refresh()
            Update()
        end

        CreateSection(p, "Macro", 0)
        local typeOptions = {}
        for _, t in ipairs(Module().TYPES) do
            typeOptions[#typeOptions + 1] = { value = t.key, label = t.label }
        end
        CreateDropdown(p, "Type", 0, -26, COL_W, typeOptions,
            function() return db.macroMaker.macroType end,
            function(v) db.macroMaker.macroType = v; RefreshType() end)
        CreateSegmented(p, "Save as", COL2, -26,
            {
                { label = "Character", value = true },
                { label = "Account", value = false },
            },
            function() return db.macroMaker.perCharacter end,
            function(v) db.macroMaker.perCharacter = v end, 100)

        CreateSection(p, "Spell", -114)
        pickA = CreateSpellPicker(p, 0, -140, COL_W, ListA, Update)
        pickB = CreateSpellPicker(p, COL2, -140, COL_W, ListB, Update)
        CreateCheckbox(p, "Put on cursor", 0, -186,
            function() return db.macroMaker.putOnCursor end,
            function(v) db.macroMaker.putOnCursor = v end)

        local function Run(rankless)
            local t = TypeInfo()
            local a, b = pickA.pick, (t.key == "helpharm") and pickB.pick or nil
            if rankless then a, b = Bare(a), Bare(b) end
            local ok, msg = Module():CreateTypedMacro(t.key, a, b)
            status:SetText(msg or "")
            SetColor(status, ok and C.text or C.muted)
        end

        generate = CreateButton(p, "Generate Macro", 0, -226, 190, 40, function() Run(false) end, true)
        highest = CreateButton(p, "Highest Rank", 202, -226, 160, 40, function() Run(true) end, true)
        CreateButton(p, "Cooldown Combo Macro Creator", 374, -226, PAGE_W - 374, 40, function()
            if not OpenComboWindow(db) then
                status:SetText("Can't open this in combat.")
                SetColor(status, C.muted)
            end
        end, true)

        status = Text(p, "JFS_FontBody", 0, -282)
        status:SetWidth(PAGE_W)

        CreateSection(p, "Preview", -318)
        preview = Text(p, "JFS_FontBodySmall", 0, -344)
        preview:SetWidth(PAGE_W)
        preview:SetJustifyV("TOP")
        SetColor(preview, C.muted)

        -- Named Target needs to notice you changing target while the page is open.
        local events = CreateFrame("Frame")
        events:SetScript("OnEvent", function()
            if TypeInfo().key == "target" then Update() end
        end)

        -- Re-read the spellbook each time the page opens, so new spells show up.
        p:HookScript("OnShow", function()
            spells = Module():GetSpells()
            events:RegisterEvent("PLAYER_TARGET_CHANGED")
            RefreshType()
        end)
        p:HookScript("OnHide", function() events:UnregisterAllEvents() end)
    end

    -- Page 7: Swing Timer
    do
        local p = panels[7]
        local function Apply() if ns.modules.SwingTimer then ns.modules.SwingTimer:Apply() end end
        local function ApplyCast() if ns.modules.CastBar then ns.modules.CastBar:Apply() end end

        CreateSection(p, "Swing Timer", 0)
        CreateCheckbox(p, "Better Swing Timer", 0, -26,
            function() return db.swingTimer.darkStyle end,
            function(v) db.swingTimer.darkStyle = v; Apply() end)
        CreateColorRow(p, COL2, -80, "Fill Color",
            function() return db.swingTimer.color end,
            function(r, g, b) db.swingTimer.color = { r = r, g = g, b = b }; Apply() end)
        -- The swing bars keep the size set in Edit Mode, so there is no Slim style here.
        CreateDropdown(p, "Style", 0, -60, COL_W, {
                { value = "dark",    label = "Dark Blizzard" },
                { value = "classic", label = "Classic" },
                { value = "rounded", label = "Rounded" },
            },
            function() return db.swingTimer.style end,
            function(v) db.swingTimer.style = v; Apply() end)

        CreateSection(p, "Cast Bar", -140)
        CreateCheckbox(p, "Better Cast Bar", 0, -166,
            function() return db.castBar.enabled end,
            function(v) db.castBar.enabled = v; ApplyCast() end)
        CreateCheckbox(p, "Unlock (drag to move)", COL2, -166,
            function() return db.castBar.unlocked end,
            function(v) db.castBar.unlocked = v; ApplyCast() end)
        CreateButton(p, "Reset Position", COL2, -214, 160, 36, function()
            if ns.modules.CastBar then ns.modules.CastBar:ResetPosition() end
        end)
        CreateColorRow(p, 0, -266, "Fill Color",
            function() return db.castBar.color end,
            function(r, g, b) db.castBar.color = { r = r, g = g, b = b }; ApplyCast() end)
        CreateCheckbox(p, "Show Latency (red slit)", COL2, -271,
            function() return db.castBar.showLatency end,
            function(v) db.castBar.showLatency = v; ApplyCast() end)
        CreateDropdown(p, "Style", 0, -200, COL_W, {
                { value = "classic",  label = "Classic" },
                { value = "rounded",  label = "Rounded" },
                { value = "blizzard", label = "Dark Blizzard" },
                { value = "slim",     label = "Slim" },
            },
            function() return db.castBar.style end,
            function(v) db.castBar.style = v; ApplyCast() end)

        local function ApplySeal() if ns.modules.SealTwister then ns.modules.SealTwister:Apply() end end
        CreateSection(p, "Seal Twisting", -326)
        CreateCheckbox(p, "Echo Tracker", 0, -352,
            function() return db.sealTwister.enabled end,
            function(v) db.sealTwister.enabled = v; ApplySeal() end)
        CreateCheckbox(p, "Require Talent", 0, -384,
            function() return db.sealTwister.requireTalent end,
            function(v) db.sealTwister.requireTalent = v; ApplySeal() end)
        CreateCheckbox(p, "Red Flash", COL2, -352,
            function() return db.sealTwister.redFlash end,
            function(v) db.sealTwister.redFlash = v; ApplySeal() end)
        CreateSlider(p, "Glow at stacks", COL2, -384, 1, 3, 1,
            function() return db.sealTwister.glowThreshold end,
            function(v) db.sealTwister.glowThreshold = v; ApplySeal() end)
    end

    -- Page 8: DoT Calculator
    do
        local p = panels[8]
        local function Apply() if ns.modules.DotCalculator then ns.modules.DotCalculator:Apply() end end

        CreateSection(p, "DoT Calculator", 0)
        CreateCheckbox(p, "Enable DoT Calculator", 0, -26,
            function() return db.dotCalculator.enabled end,
            function(v) db.dotCalculator.enabled = v; Apply() end)
        CreateCheckbox(p, "Kill Skull Icon", COL2, -26,
            function() return db.dotCalculator.showSkull end,
            function(v) db.dotCalculator.showSkull = v; Apply() end)
        CreateSlider(p, "Overlay opacity", 0, -66, 0.1, 1.0, 0.1,
            function() return db.dotCalculator.opacity end,
            function(v) db.dotCalculator.opacity = v; Apply() end)
        CreateColorRow(p, 0, -134, "Overlay Color",
            function() return db.dotCalculator.color end,
            function(r, g, b) db.dotCalculator.color = { r = r, g = g, b = b }; Apply() end)
    end

    -- Page 9: Fishing. One button in the middle that does what /jfs fishing does.
    do
        local p = panels[9]
        local open = CreateButton(p, "Open Fishing Window", 0, 0, 260, 44, function()
            ns:ToggleFishingMenu()
        end, true)
        open:ClearAllPoints()
        open:SetPoint("CENTER", p, "CENTER", 0, 0)
    end

    SelectTab(1)
    return mainFrame
end

-- Asked for during combat: the window opens as soon as combat ends.
local openAfterCombat = false

function ns:ToggleSettings()
    -- Closing is always allowed; opening waits for combat to end.
    if mainFrame and mainFrame:IsShown() then
        mainFrame:Hide()
        return
    end
    if ns:IsCombatLocked() then
        openAfterCombat = true
        ns:Print("Jackie's Forever Suite will open when combat ends.")
        return
    end
    BuildSettingsWindow():Show()
end

ns:RegisterEvent("PLAYER_REGEN_ENABLED", function()
    if not openAfterCombat then return end
    openAfterCombat = false
    if not ns:IsCombatLocked() then
        BuildSettingsWindow():Show()
    end
end)

----------------------------------------------------------------------
-- Fishing menu (/jfs fishing): a small window with a key box and Start/Clear.
----------------------------------------------------------------------
local fishingFrame
local MODIFIER_KEYS = {
    LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true,
    LALT = true, RALT = true, LMETA = true, RMETA = true,
}

local function BuildFishingWindow()
    local function Module() return ns.modules.FishingEnhancer end
    local f = CreateFrame("Frame", "JFSFishingFrame", UIParent)
    fishingFrame = f
    f:SetSize(300, 188)
    f:SetPoint("CENTER", 0, 120)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    table.insert(UISpecialFrames, "JFSFishingFrame")   -- Escape closes it
    f:Hide()
    StyleSmallWindow(f, "Fishing")

    Text(f, "JFS_FontSmall", 20, -62, "Fishing bind")

    -- Key box: click it, then press the key to use.
    local box = CreateFrame("Button", nil, f)
    box:SetPoint("TOPLEFT", 20, -82)
    box:SetSize(260, 32)
    AddBox(box, C.boxFill, C.boxEdge, 8, 1)
    local boxText = box:CreateFontString(nil, "OVERLAY", "JFS_FontBody")
    boxText:SetPoint("CENTER")
    local capturing = false

    local startBtn, clearBtn

    local function Refresh()
        if capturing then
            boxText:SetText("Press a key...")
            SetColor(boxText, C.red)
        else
            boxText:SetText(Module():GetKeyText())
            SetColor(boxText, C.text)
        end
        local active = Module():IsActive()
        startBtn:SetText(active and "Stop" or "Start")
        RestyleButton(startBtn, false)
        RestyleButton(clearBtn, false)
    end

    local function EndCapture()
        if not capturing then return end
        capturing = false
        box:EnableKeyboard(false)
        Fill(box.boxBorder, C.boxEdge)
        Refresh()
    end

    local function BeginCapture()
        if ns:IsCombatLocked() then return end
        capturing = true
        box:EnableKeyboard(true)
        box:SetPropagateKeyboardInput(false)   -- the pressed key is recorded, not used by the game
        Fill(box.boxBorder, C.red)
        Refresh()
    end

    box:SetScript("OnClick", function()
        if capturing then EndCapture() else BeginCapture() end
    end)
    box:SetScript("OnEnter", function(self) if not capturing then Fill(self.boxBorder, C.red) end end)
    box:SetScript("OnLeave", function(self) if not capturing then Fill(self.boxBorder, C.boxEdge) end end)
    box:SetScript("OnKeyDown", function(_, key)
        if key == "ESCAPE" then
            EndCapture()          -- cancels the capture only; the key press is consumed
            return
        end
        if MODIFIER_KEYS[key] then return end
        local combo = (IsAltKeyDown() and "ALT-" or "")
            .. (IsControlKeyDown() and "CTRL-" or "")
            .. (IsShiftKeyDown() and "SHIFT-" or "")
            .. key
        EndCapture()
        Module():SetKey(combo)
    end)

    startBtn = CreateButton(f, "Start", 20, -130, 126, 36, function()
        local m = Module()
        if m:IsActive() then m:Stop() else m:Start() end
        Refresh()
    end, true)
    clearBtn = CreateButton(f, "Clear", 154, -130, 126, 36, function()
        EndCapture()
        Module():ClearKey()
        Refresh()
    end)

    f:SetScript("OnShow", Refresh)
    f:SetScript("OnHide", EndCapture)
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:SetScript("OnEvent", EndCapture)
    Module().onChange = function() if f:IsShown() then Refresh() end end
    return f
end

function ns:ToggleFishingMenu()
    if fishingFrame and fishingFrame:IsShown() then
        fishingFrame:Hide()
        return
    end
    if ns:IsCombatLocked() then
        ns:Print("Jackie's Forever Suite can't be opened in combat.")
        return
    end
    if not fishingFrame then BuildFishingWindow() end
    fishingFrame:Show()
end

SLASH_JACKIESFOREVERSUITE1 = "/reindeer"
SLASH_JACKIESFOREVERSUITE2 = "/jfs"
SlashCmdList["JACKIESFOREVERSUITE"] = function(msg)
    if strlower(strtrim(msg or "")) == "fishing" then
        ns:ToggleFishingMenu()
    else
        ns:ToggleSettings()
    end
end

-- Welcome line on each fresh login (not after a /reload).
ns:RegisterEvent("PLAYER_ENTERING_WORLD", function(_, isInitialLogin)
    if isInitialLogin then
        ns:Print("Thanks for using Jackie's Forever Suite! Type /jfs to open the settings.")
    end
end)

-- Blizzard AddOns Settings Integration
ns:RegisterEvent("PLAYER_LOGIN", function()
    if Settings and Settings.RegisterCanvasLayoutCategory then
        local panel = CreateFrame("Frame")
        local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 16, -16)
        title:SetText("JackiesForeverSuite")

        local desc = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        desc:SetPoint("TOPLEFT", 16, -48)
        desc:SetText("Click below to open the standalone /jfs configuration window.\nNote: Some UI changes (like Dark UI or Action Bar text) may require a /reload.")

        local btn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        btn:SetPoint("TOPLEFT", 16, -94)
        btn:SetSize(200, 28)
        btn:SetText("Open /jfs Settings")
        btn:SetScript("OnClick", function()
            ns:ToggleSettings()
        end)

        local category = Settings.RegisterCanvasLayoutCategory(panel, "JackiesForeverSuite")
        Settings.RegisterAddOnCategory(category)
    end
end)
