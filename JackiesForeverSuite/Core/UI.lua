local addonName, ns = ...

local mainFrame
local navButtons = {}
local panels = {}
local pageTitle

----------------------------------------------------------------------
-- Look and feel. Every size, color and font the window uses is here,
-- so the whole style can be tuned without touching the pages below.
----------------------------------------------------------------------
local WINDOW_W, WINDOW_H = 860, 540
local SIDEBAR_W = 180
local CONTENT_X = SIDEBAR_W + 28            -- left edge of page content
local PAGE_W = WINDOW_W - CONTENT_X - 28    -- usable page width (624)
local COL2 = 320                            -- x of the right-hand column on a page

-- Warm dark palette: chocolate page, milk-chocolate sidebar, coral accent, cream text.
local C = {
    bg      = { 0.135, 0.098, 0.078, 1 },   -- dark chocolate page
    sidebar = { 0.215, 0.140, 0.105, 1 },   -- milk-chocolate brown
    border  = { 0.380, 0.255, 0.190, 1 },   -- warm brown lines
    surface = { 0.205, 0.150, 0.118, 1 },   -- button / box fill
    hover   = { 0.310, 0.210, 0.155, 1 },
    text    = { 0.980, 0.940, 0.880, 1 },   -- cream
    muted   = { 0.800, 0.650, 0.520, 1 },   -- tan
    dim     = { 0.560, 0.430, 0.350, 1 },
    onAccent = { 0.150, 0.095, 0.075, 1 },  -- text drawn on top of the accent color
    accent  = { 0.900, 0.500, 0.370, 1 },   -- orange coral, like the fur
    accentHi = { 1.000, 0.620, 0.480, 1 },  -- brighter coral for hovered primary buttons
    red     = { 0.870, 0.150, 0.200, 1 },   -- candy-cane red, used in small touches
    brand   = { 0.985, 0.850, 0.720, 1 },   -- cream peach, the name on the sidebar
    navText = { 0.930, 0.810, 0.690, 1 },   -- sidebar labels
    navDim  = { 0.700, 0.540, 0.430, 1 },
}
local TEXT_SHADOW_ALPHA = 0.5
local ROUND_TEX = "Interface\\AddOns\\" .. addonName .. "\\Media\\Round.tga"
local ROUND_MARGIN = 8                      -- corner size in px; lower = less round

-- Poppins ships inside the addon (Media folder, SIL Open Font License, see Media/OFL.txt).
local MEDIA = "Interface\\AddOns\\" .. addonName .. "\\Media\\"
local FONT_BODY = MEDIA .. "Poppins-Regular.ttf"
local FONT_HEAD = MEDIA .. "Poppins-SemiBold.ttf"
local QUESTION_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

local function MakeFont(name, path, size, color)
    local f = CreateFont(name)
    f:SetFont(path, size, "")
    f:SetTextColor(color[1], color[2], color[3], color[4])
    f:SetShadowOffset(1, -1)
    f:SetShadowColor(0, 0, 0, TEXT_SHADOW_ALPHA)
    return f
end
MakeFont("JFS_FontBody", FONT_BODY, 12, C.text)
MakeFont("JFS_FontSmall", FONT_BODY, 11, C.muted)
MakeFont("JFS_FontSection", FONT_HEAD, 10, C.accent)
MakeFont("JFS_FontClose", FONT_BODY, 16, C.muted)
MakeFont("JFS_FontTitle", FONT_HEAD, 19, C.text)
MakeFont("JFS_FontBrand", FONT_HEAD, 16, C.brand)
MakeFont("JFS_FontFooter", FONT_HEAD, 13, C.navDim)
MakeFont("JFS_FontButton", FONT_HEAD, 13, C.onAccent)

local PAGES = {
    { nav = "Quality of Life" },
    { nav = "World Map" },
    { nav = "Tracker Bar" },
    { nav = "Dark UI" },
    { nav = "Buff Reminders" },
    { nav = "Macros" },
    { nav = "Swing Timer" },
    { nav = "DoT Calculator" },
    { nav = "Fishing" },
}

----------------------------------------------------------------------
-- Small drawing helpers
----------------------------------------------------------------------
local function Fill(tex, color)
    if tex.isRound then
        tex:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
    else
        tex:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
    end
end

-- Turns a texture into a rounded-corner shape (nine-slice of Media/Round.tga).
-- If this client lacks SetTextureSliceMargins, the texture stays a flat square.
local function MakeRound(tex)
    if not tex.SetTextureSliceMargins then return end
    tex:SetTexture(ROUND_TEX)
    tex:SetTextureSliceMargins(ROUND_MARGIN, ROUND_MARGIN, ROUND_MARGIN, ROUND_MARGIN)
    tex.isRound = true
end

local function SetColor(fs, color)
    fs:SetTextColor(color[1], color[2], color[3], color[4] or 1)
end

-- Flat box with a 1px border: a border-colored texture behind,
-- and a fill texture inset by 1px on top of it.
local function AddBox(frame, fillColor, borderColor)
    local border = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
    border:SetAllPoints()
    MakeRound(border)
    Fill(border, borderColor or C.border)
    local inner = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
    inner:SetPoint("TOPLEFT", 1, -1)
    inner:SetPoint("BOTTOMRIGHT", -1, 1)
    MakeRound(inner)
    Fill(inner, fillColor or C.surface)
    frame.boxBorder, frame.boxFill = border, inner
end

local function Text(parent, font, x, y, str)
    local fs = parent:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetJustifyH("LEFT")
    if str then fs:SetText(str) end
    return fs
end

-- Small accent caps label with a hairline running to the right edge of the page.
local function CreateSection(parent, label, y)
    local fs = Text(parent, "JFS_FontSection", 0, y, string.upper(label))
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetPoint("LEFT", fs, "RIGHT", 10, 0)
    line:SetWidth(math.max(1, PAGE_W - fs:GetStringWidth() - 10))
    Fill(line, C.border)
    return fs
end

----------------------------------------------------------------------
-- Controls
----------------------------------------------------------------------
local function CreateCheckbox(parent, label, x, y, getter, setter)
    local cb = CreateFrame("CheckButton", nil, parent)
    cb:SetSize(18, 18)
    cb:SetPoint("TOPLEFT", x, y)
    AddBox(cb, C.surface, C.border)

    local mark = cb:CreateTexture(nil, "ARTWORK")
    mark:SetPoint("TOPLEFT", 4, -4)
    mark:SetPoint("BOTTOMRIGHT", -4, 4)
    Fill(mark, C.red)

    cb.Text = cb:CreateFontString(nil, "OVERLAY", "JFS_FontBody")
    cb.Text:SetPoint("LEFT", cb, "RIGHT", 8, 0)
    cb.Text:SetJustifyH("LEFT")
    cb.Text:SetText(label)
    -- Let a click on the label toggle the box too.
    cb:SetHitRectInsets(0, -(cb.Text:GetStringWidth() + 8), 0, 0)

    local function UpdateMark()
        mark:SetShown(cb:GetChecked() and true or false)
    end
    hooksecurefunc(cb, "SetChecked", UpdateMark)

    cb:SetScript("OnEnter", function(self) Fill(self.boxBorder, C.accent) end)
    cb:SetScript("OnLeave", function(self) Fill(self.boxBorder, C.border) end)
    cb:SetScript("OnShow", function(self) self:SetChecked(getter()) end)
    cb:SetScript("OnClick", function(self)
        UpdateMark()
        setter(self:GetChecked() and true or false)
    end)
    UpdateMark()
    return cb
end

-- Applies the right colors to a button for its state (normal, hovered, disabled).
-- Primary buttons are solid coral with dark text; the rest are quiet boxes.
local function RestyleButton(btn, hovered)
    local enabled = btn:IsEnabled()
    local fill, border, text
    if not enabled then
        fill, border, text = C.bg, C.border, C.dim
    elseif btn.primary then
        fill, border, text = hovered and C.accentHi or C.accent, hovered and C.text or C.accent, C.onAccent
    else
        fill, border, text = hovered and C.hover or C.surface, hovered and C.accent or C.border, C.text
    end
    Fill(btn.boxFill, fill)
    Fill(btn.boxBorder, border)
    SetColor(btn.label, text)
    btn.glow:SetShown(hovered and enabled and true or false)
end

local function CreateButton(parent, text, x, y, w, h, onClick, primary)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetPoint("TOPLEFT", x, y)
    btn:SetSize(w, h)
    -- Soft warm glow that shows on hover, drawn first so it sits behind the box.
    local glow = btn:CreateTexture(nil, "BACKGROUND", nil, -8)
    glow:SetPoint("TOPLEFT", -3, 3)
    glow:SetPoint("BOTTOMRIGHT", 3, -3)
    MakeRound(glow)
    Fill(glow, { C.accent[1], C.accent[2], C.accent[3], 0.28 })
    glow:Hide()
    AddBox(btn, C.surface, C.border)
    local fs = btn:CreateFontString(nil, "OVERLAY", primary and "JFS_FontButton" or "JFS_FontBody")
    fs:SetPoint("CENTER")
    btn:SetFontString(fs)
    btn:SetText(text)
    btn.glow, btn.label, btn.primary = glow, fs, primary and true or false
    btn:SetScript("OnEnter", function(self) RestyleButton(self, true) end)
    btn:SetScript("OnLeave", function(self) RestyleButton(self, false) end)
    btn:SetScript("OnClick", onClick)
    RestyleButton(btn, false)
    return btn
end

-- Row of joined buttons where exactly one is active (replaces the old cycle buttons).
local function CreateSegmented(parent, label, x, y, options, getter, setter, segW)
    segW = segW or 90
    Text(parent, "JFS_FontSmall", x, y, label)

    local group = CreateFrame("Frame", nil, parent)
    group:SetPoint("TOPLEFT", x, y - 18)
    group:SetSize(#options * segW + 1, 24)
    local border = group:CreateTexture(nil, "BACKGROUND")
    border:SetAllPoints()
    Fill(border, C.border)

    local segs = {}
    local function Refresh()
        local cur = getter()
        for _, s in ipairs(segs) do
            s.selected = (s.value == cur)
            Fill(s.bg, s.selected and C.accent or C.surface)
            SetColor(s.text, s.selected and C.onAccent or C.muted)
        end
    end

    for i, opt in ipairs(options) do
        local s = CreateFrame("Button", nil, group)
        s:SetPoint("TOPLEFT", 1 + (i - 1) * segW, -1)
        s:SetSize(segW - 1, 22)
        s.value = opt.value
        s.bg = s:CreateTexture(nil, "BACKGROUND")
        s.bg:SetAllPoints()
        s.text = s:CreateFontString(nil, "OVERLAY", "JFS_FontBody")
        s.text:SetPoint("CENTER")
        s.text:SetText(opt.label)
        s:SetScript("OnEnter", function(self)
            if not self.selected then
                Fill(self.bg, C.hover)
                SetColor(self.text, C.text)
            end
        end)
        s:SetScript("OnLeave", Refresh)
        s:SetScript("OnClick", function()
            setter(opt.value)
            Refresh()
        end)
        segs[i] = s
    end

    group:SetScript("OnShow", Refresh)
    Refresh()
    return group
end

local function CreateSlider(parent, label, x, y, minVal, maxVal, step, getter, setter, width)
    width = width or 240
    Text(parent, "JFS_FontSmall", x, y, label)

    local valText = parent:CreateFontString(nil, "OVERLAY", "JFS_FontBody")
    valText:SetPoint("TOPRIGHT", parent, "TOPLEFT", x + width, y + 1)
    SetColor(valText, C.accent)

    local slider = CreateFrame("Slider", nil, parent)
    slider:SetPoint("TOPLEFT", x, y - 20)
    slider:SetSize(width, 14)
    slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(minVal, maxVal)
    slider:SetValueStep(step)
    slider:SetObeyStepOnDrag(true)
    slider:EnableMouse(true)

    slider:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
    local thumb = slider:GetThumbTexture()
    thumb:SetSize(8, 14)
    thumb:SetVertexColor(C.text[1], C.text[2], C.text[3], 1)

    local track = slider:CreateTexture(nil, "BACKGROUND")
    track:SetPoint("LEFT")
    track:SetPoint("RIGHT")
    track:SetHeight(4)
    Fill(track, C.border)

    -- Accent fill from the left end of the track up to the thumb.
    local fill = slider:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("LEFT", track, "LEFT")
    fill:SetPoint("RIGHT", thumb, "CENTER")
    fill:SetHeight(4)
    Fill(fill, C.accent)

    local fmt = (step >= 1) and "%d" or "%.1f"
    local function UpdateText(val)
        valText:SetText(string.format(fmt, val))
    end

    slider:SetScript("OnEnter", function() thumb:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 1) end)
    slider:SetScript("OnLeave", function() thumb:SetVertexColor(C.text[1], C.text[2], C.text[3], 1) end)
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

local function CreateInput(parent, x, y, w, placeholder)
    local box = CreateFrame("EditBox", nil, parent)
    box:SetPoint("TOPLEFT", x, y)
    box:SetSize(w, 24)
    box:SetAutoFocus(false)
    box:SetFontObject("JFS_FontBody")
    box:SetTextInsets(8, 8, 0, 0)
    AddBox(box, C.surface, C.border)
    box:SetScript("OnEditFocusGained", function(self) Fill(self.boxBorder, C.accent) end)
    box:SetScript("OnEditFocusLost", function(self) Fill(self.boxBorder, C.border) end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    if placeholder then
        local ph = box:CreateFontString(nil, "OVERLAY", "JFS_FontSmall")
        ph:SetPoint("LEFT", 8, 0)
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

-- Color picker row: preview swatch, a button that opens Blizzard's color wheel,
-- and a hex box. getColor returns { r, g, b }; setColor(r, g, b) saves and applies.
local function HexOf(c)
    return string.format("#%02X%02X%02X",
        math.floor(c.r * 255 + 0.5), math.floor(c.g * 255 + 0.5), math.floor(c.b * 255 + 0.5))
end

local function CreateColorRow(parent, x, y, buttonLabel, getColor, setColor)
    local swatchBorder = parent:CreateTexture(nil, "BACKGROUND")
    swatchBorder:SetSize(24, 24)
    swatchBorder:SetPoint("TOPLEFT", x, y)
    Fill(swatchBorder, C.border)

    local swatch = parent:CreateTexture(nil, "ARTWORK")
    swatch:SetSize(22, 22)
    swatch:SetPoint("CENTER", swatchBorder, "CENTER")

    local hexBox = CreateInput(parent, x + 154, y, 90)
    hexBox:SetMaxLetters(7)

    local function Refresh()
        local c = getColor()
        swatch:SetColorTexture(c.r, c.g, c.b, 1)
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
    CreateButton(parent, buttonLabel, x + 34, y, 110, 24, function()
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
local function CreateDropdown(parent, label, x, y, w, options, getter, setter)
    local ROW_H = 24
    Text(parent, "JFS_FontSmall", x, y, label)

    local drop = CreateFrame("Button", nil, parent)
    drop:SetPoint("TOPLEFT", x, y - 18)
    drop:SetSize(w, 26)
    AddBox(drop, C.surface, C.border)
    local text = drop:CreateFontString(nil, "OVERLAY", "JFS_FontBody")
    text:SetPoint("LEFT", 10, 0)
    text:SetPoint("RIGHT", -24, 0)
    text:SetJustifyH("LEFT")
    local arrow = drop:CreateFontString(nil, "OVERLAY", "JFS_FontBody")
    arrow:SetPoint("RIGHT", -10, 0)
    arrow:SetText("v")
    SetColor(arrow, C.muted)

    local list = CreateFrame("Frame", nil, parent)
    list:SetPoint("TOPLEFT", drop, "BOTTOMLEFT", 0, -2)
    list:SetSize(w, #options * ROW_H + 2)
    list:SetFrameLevel(parent:GetFrameLevel() + 20)
    list:EnableMouse(true)          -- stops clicks falling through to the page below
    AddBox(list, C.bg, C.accent)
    list:Hide()

    local function Refresh()
        local cur = getter()
        for _, opt in ipairs(options) do
            if opt.value == cur then text:SetText(opt.label) end
        end
    end

    for i, opt in ipairs(options) do
        local row = CreateFrame("Button", nil, list)
        row:SetPoint("TOPLEFT", 1, -1 - (i - 1) * ROW_H)
        row:SetSize(w - 2, ROW_H)
        local hover = row:CreateTexture(nil, "BACKGROUND")
        hover:SetAllPoints()
        Fill(hover, C.hover)
        hover:Hide()
        local rowText = row:CreateFontString(nil, "OVERLAY", "JFS_FontBody")
        rowText:SetPoint("LEFT", 10, 0)
        rowText:SetText(opt.label)
        row:SetScript("OnEnter", function() hover:Show() end)
        row:SetScript("OnLeave", function() hover:Hide() end)
        row:SetScript("OnClick", function()
            list:Hide()
            setter(opt.value)
            Refresh()
        end)
    end

    drop:SetScript("OnEnter", function(self) Fill(self.boxBorder, C.accent) end)
    drop:SetScript("OnLeave", function(self) Fill(self.boxBorder, C.border) end)
    drop:SetScript("OnClick", function() list:SetShown(not list:IsShown()) end)
    parent:HookScript("OnShow", Refresh)
    parent:HookScript("OnHide", function() list:Hide() end)
    Refresh()
    return drop
end

----------------------------------------------------------------------
-- Window
----------------------------------------------------------------------
-- Grays a button out (and stops it clicking) or brings it back.
local function SetButtonEnabled(btn, enabled)
    btn:SetEnabled(enabled)
    RestyleButton(btn, false)
end

----------------------------------------------------------------------
-- Spell picker: a box that opens one shared scrolling list of spells.
-- Hovering a spell that has several ranks for HOVER_DELAY seconds opens a
-- flyout of its ranks. Clicking the spell itself picks no rank, which the
-- macro writes as the bare name, so WoW casts the highest rank.
----------------------------------------------------------------------
local POPUP_ROW_H, POPUP_ROWS, FLYOUT_ROWS = 24, 10, 12
local HOVER_DELAY = 0.3
local NONE_ENTRY = { name = "None", none = true }
local popup, flyout, catcher        -- built on first use

local function MakeListRow(parent, width)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(width, POPUP_ROW_H)
    row.hover = row:CreateTexture(nil, "BACKGROUND")
    row.hover:SetAllPoints()
    Fill(row.hover, C.hover)
    row.hover:Hide()
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(18, 18)
    row.icon:SetPoint("LEFT", 6, 0)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.text = row:CreateFontString(nil, "OVERLAY", "JFS_FontBody")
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
    flyout:SetSize(130, count * POPUP_ROW_H + 2)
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
    AddBox(popup, C.bg, C.accent)
    popup:Hide()
    popup.offset, popup.data, popup.rows = 0, {}, {}

    flyout = CreateFrame("Frame", nil, UIParent)
    flyout:SetFrameStrata("FULLSCREEN_DIALOG")
    flyout:SetFrameLevel(20)
    flyout:SetClampedToScreen(true)
    flyout:EnableMouse(true)
    AddBox(flyout, C.bg, C.accent)
    flyout:Hide()
    flyout.rows = {}
    for i = 1, FLYOUT_ROWS do
        local r = MakeListRow(flyout, 128)
        r:SetPoint("TOPLEFT", 1, -1 - (i - 1) * POPUP_ROW_H)
        r:SetScript("OnEnter", function(self) self.hover:Show() end)
        r:SetScript("OnLeave", function(self) self.hover:Hide() end)
        r:SetScript("OnClick", function(self) PickFromPopup(self.entry, self.rank) end)
        flyout.rows[i] = r
    end

    local hoverToken = 0            -- bumped on every enter/leave, so a stale timer does nothing
    for i = 1, POPUP_ROWS do
        local row = MakeListRow(popup, 298)
        row:SetPoint("TOPLEFT", 1, -1 - (i - 1) * POPUP_ROW_H)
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
    drop:SetSize(w, 28)
    AddBox(drop, C.surface, C.border)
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

    drop:SetScript("OnEnter", function(self) Fill(self.boxBorder, C.accent) end)
    drop:SetScript("OnLeave", function(self) Fill(self.boxBorder, C.border) end)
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
        popup:SetSize(300, math.min(#data, POPUP_ROWS) * POPUP_ROW_H + 2)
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
    b:SetSize(28, 28)
    AddBox(b, C.surface, C.border)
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
    f:SetSize(440, 400)
    f:SetPoint("CENTER", 120, 0)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    AddBox(f, C.bg, C.border)
    table.insert(UISpecialFrames, "JFSComboFrame")   -- Escape closes it
    f:Hide()

    Text(f, "JFS_FontTitle", 20, -18, "Cooldown Combo")
    local close = CreateFrame("Button", nil, f)
    close:SetSize(26, 26)
    close:SetPoint("TOPRIGHT", -10, -10)
    local closeText = close:CreateFontString(nil, "OVERLAY", "JFS_FontClose")
    closeText:SetPoint("CENTER")
    closeText:SetText("x")
    close:SetScript("OnEnter", function() SetColor(closeText, C.red) end)
    close:SetScript("OnLeave", function() SetColor(closeText, C.muted) end)
    close:SetScript("OnClick", function() f:Hide() end)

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
            row.picker = CreateSpellPicker(f, 0, 0, 364, L.getList, function() Update() end, true)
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
    local abilityPick = CreateSpellPicker(f, 20, -80, 400, GetSpells, function() Update() end)

    local spellHeader = Text(f, "JFS_FontSmall", 20, -130, "Off-GCD spells")

    local gearLabel = Text(f, "JFS_FontSmall", 20, -200, "Gear")
    local gearBoxes = {}
    local gearX = { 20, 120, 220, 330 }
    for i, g in ipairs(Module().GEAR_SLOTS) do
        gearBoxes[i] = CreateCheckbox(f, g.label, gearX[i], -220,
            function() return cdb[g.key] end,
            function(v) cdb[g.key] = v; Update() end)
    end

    local itemHeader = Text(f, "JFS_FontSmall", 20, -260, "Items")

    local preview = Text(f, "JFS_FontBody", 20, -300)
    preview:SetWidth(400)
    preview:SetJustifyV("TOP")
    SetColor(preview, C.muted)
    local status = Text(f, "JFS_FontBody", 20, -330)
    status:SetWidth(400)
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
                Place(L.rows[i].trash, 392, y)
                y = y - 34
            end
            return y
        end
        local y = -62
        Place(abilityLabel, 20, y)
        Place(abilityPick, 20, y - 18)
        y = y - 18 - 28 - 20
        Place(spellHeader, 20, y)
        y = PlaceRows(spellList, y - 22) - 6
        Place(gearLabel, 20, y)
        for i, box in ipairs(gearBoxes) do Place(box, gearX[i], y - 20) end
        y = y - 20 - 18 - 22
        Place(itemHeader, 20, y)
        y = PlaceRows(itemList, y - 22) - 6
        Place(preview, 20, y)
        y = y - math.max(16, preview:GetStringHeight()) - 12
        Place(status, 20, y)
        y = y - 40
        Place(generate, 20, y)
        y = y - 36 - 20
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

    generate = CreateButton(f, "Generate Combo Macro", 20, -360, 400, 36, function()
        local ok, msg = Module():CreateComboMacro(Gather())
        status:SetText(msg or "")
        SetColor(status, ok and C.accent or C.red)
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
end

local function CreateNavButton(parent, index, label)
    local nav = CreateFrame("Button", nil, parent)
    nav:SetSize(SIDEBAR_W, 32)
    nav:SetPoint("TOPLEFT", 0, -86 - (index - 1) * 34)

    nav.bg = nav:CreateTexture(nil, "BACKGROUND")
    nav.bg:SetAllPoints()
    nav.bg:SetColorTexture(1, 1, 1, 0)

    nav.bar = nav:CreateTexture(nil, "ARTWORK")
    nav.bar:SetPoint("TOPLEFT")
    nav.bar:SetPoint("BOTTOMLEFT")
    nav.bar:SetWidth(3)
    Fill(nav.bar, C.red)

    nav.text = nav:CreateFontString(nil, "OVERLAY", "JFS_FontBody")
    nav.text:SetPoint("LEFT", 22, 0)
    nav.text:SetText(label)

    function nav:SetSelected(on)
        self.selected = on
        self.bar:SetShown(on)
        if on then
            Fill(self.bg, C.bg)
            SetColor(self.text, C.text)          -- cream when selected
        else
            self.bg:SetColorTexture(1, 1, 1, 0)
            SetColor(self.text, C.navText)
        end
    end

    nav:SetScript("OnEnter", function(self)
        if not self.selected then
            Fill(self.bg, C.hover)
            SetColor(self.text, C.brand)
        end
    end)
    nav:SetScript("OnLeave", function(self) self:SetSelected(self.selected) end)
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
    AddBox(mainFrame, C.bg, C.border)

    -- Frames listed here close when Escape is pressed.
    table.insert(UISpecialFrames, "JackiesForeverSuiteFrame")
    mainFrame:Hide()

    -- Sidebar
    local sidebar = CreateFrame("Frame", nil, mainFrame)
    sidebar:SetPoint("TOPLEFT", 1, -1)
    sidebar:SetPoint("BOTTOMLEFT", 1, 1)
    sidebar:SetWidth(SIDEBAR_W - 1)
    local sideBg = sidebar:CreateTexture(nil, "BACKGROUND")
    sideBg:SetAllPoints()
    MakeRound(sideBg)                 -- rounded so it follows the window's corners
    Fill(sideBg, C.sidebar)
    local sideFill = sidebar:CreateTexture(nil, "BACKGROUND")   -- squares off the right edge
    sideFill:SetPoint("TOPRIGHT")
    sideFill:SetPoint("BOTTOMRIGHT")
    sideFill:SetWidth(ROUND_MARGIN * 2)
    Fill(sideFill, C.sidebar)
    local sideLine = sidebar:CreateTexture(nil, "ARTWORK")
    sideLine:SetPoint("TOPRIGHT")
    sideLine:SetPoint("BOTTOMRIGHT")
    sideLine:SetWidth(1)
    Fill(sideLine, C.border)
    local brandSmall = Text(sidebar, "JFS_FontSmall", 22, -24, "JACKIE'S")
    SetColor(brandSmall, C.navDim)
    Text(sidebar, "JFS_FontBrand", 22, -40, "Forever Suite")

    for i, page in ipairs(PAGES) do
        navButtons[i] = CreateNavButton(sidebar, i, page.nav)
    end

    local reloadBtn = CreateButton(sidebar, "Reload UI", 0, 0, SIDEBAR_W - 40, 26, function()
        ReloadUI()
    end)
    reloadBtn:ClearAllPoints()
    reloadBtn:SetPoint("BOTTOMLEFT", 20, 46)

    -- Quick Keybind: the same thing Blizzard's options button does (it closes
    -- the options panel and shows QuickKeybindFrame). We close our window first.
    local quickBindBtn = CreateButton(sidebar, "Quick Keybind", 0, 0, SIDEBAR_W - 40, 26, function()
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
    quickBindBtn:SetPoint("BOTTOMLEFT", 20, 78)

    local footer = sidebar:CreateFontString(nil, "OVERLAY", "JFS_FontSmall")
    footer:SetFontObject("JFS_FontFooter")
    footer:SetPoint("BOTTOM", sidebar, "BOTTOM", 0, 20)
    footer:SetText("/jfs")
    SetColor(footer, C.navDim)

    -- Close button
    local closeBtn = CreateFrame("Button", nil, mainFrame)
    closeBtn:SetSize(26, 26)
    closeBtn:SetPoint("TOPRIGHT", -12, -12)
    local closeText = closeBtn:CreateFontString(nil, "OVERLAY", "JFS_FontClose")
    closeText:SetPoint("CENTER")
    closeText:SetText("x")
    closeBtn:SetScript("OnEnter", function() SetColor(closeText, C.red) end)
    closeBtn:SetScript("OnLeave", function() SetColor(closeText, C.muted) end)
    closeBtn:SetScript("OnClick", function() mainFrame:Hide() end)

    -- Page header
    pageTitle = Text(mainFrame, "JFS_FontTitle", CONTENT_X, -26)
    -- Candy-cane stripe under the page title: red and cream blocks in a row.
    local STRIPE_W, STRIPE_H = 8, 3
    local stripeCount = math.floor(PAGE_W / STRIPE_W)
    for i = 0, stripeCount - 1 do
        local seg = mainFrame:CreateTexture(nil, "ARTWORK")
        seg:SetPoint("TOPLEFT", CONTENT_X + i * STRIPE_W, -76)
        seg:SetSize(STRIPE_W, STRIPE_H)
        Fill(seg, (i % 2 == 0) and C.red or C.text)
    end

    for i = 1, #PAGES do
        local panel = CreateFrame("Frame", nil, mainFrame)
        panel:SetPoint("TOPLEFT", CONTENT_X, -96)
        panel:SetPoint("BOTTOMRIGHT", -28, 24)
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
        CreateCheckbox(p, "Enable QoL Module", 0, -24,
            function() return db.qol.enabled end,
            function(v) db.qol.enabled = v; ApplyCVars() end)
        CreateCheckbox(p, "Faster Auto-Loot", COL2, -24,
            function() return db.qol.fasterAutoLoot end,
            function(v) db.qol.fasterAutoLoot = v end)

        CreateSection(p, "Vendors", -56)
        CreateCheckbox(p, "Auto-Sell Grey Junk", 0, -80,
            function() return db.qol.autoSellJunk end,
            function(v) db.qol.autoSellJunk = v end)
        CreateSegmented(p, "Hold to pause selling", COL2, -76, pauseKeys,
            function() return db.qol.sellModifier end,
            function(v) db.qol.sellModifier = v end, 70)
        CreateSegmented(p, "Auto-repair", 0, -110,
            {
                { label = "Guild First", value = "guild_first" },
                { label = "Personal", value = "personal_only" },
                { label = "Off", value = "disabled" },
            },
            function() return db.qol.autoRepair end,
            function(v) db.qol.autoRepair = v end, 90)

        CreateSection(p, "Questing", -166)
        CreateCheckbox(p, "Fast Quest Accept / Complete / Skip Gossip", 0, -190,
            function() return db.qol.fastQuest end,
            function(v) db.qol.fastQuest = v end)
        CreateSegmented(p, "Hold to pause", COL2, -186, pauseKeys,
            function() return db.qol.questModifier end,
            function(v) db.qol.questModifier = v end, 70)
        CreateCheckbox(p, "Quest Items Sparkle", 0, -218,
            function() return db.qol.lootSparkles end,
            function(v) db.qol.lootSparkles = v; ApplyCVars() end)

        CreateSection(p, "Camera & Screen", -242)
        CreateCheckbox(p, "Max Camera Zoom", 0, -266,
            function() return db.qol.maxCameraZoom end,
            function(v) db.qol.maxCameraZoom = v; ApplyCVars() end)
        CreateSlider(p, "Camera zoom factor", COL2, -262, 1.0, 2.6, 0.1,
            function() return db.qol.cameraZoomFactor end,
            function(v) db.qol.cameraZoomFactor = v; ApplyCVars() end)
        CreateCheckbox(p, "Disable Screen Effects", 0, -304,
            function() return db.qol.disableScreenEffects end,
            function(v) db.qol.disableScreenEffects = v; ApplyCVars() end)
        CreateCheckbox(p, "Disable Drunken Haze", 0, -332,
            function() return db.qol.disableDrunkHaze end,
            function(v) db.qol.disableDrunkHaze = v; ApplyCVars() end)
        CreateCheckbox(p, "Keep Audio Synced to OS Default Output Device", 0, -360,
            function() return db.qol.keepAudioSynced end,
            function(v) db.qol.keepAudioSynced = v end)
    end

    -- Page 2: World Map
    do
        local p = panels[2]
        local function Refresh() if ns.modules.WorldMap then ns.modules.WorldMap:Refresh() end end

        CreateSection(p, "General", 0)
        CreateCheckbox(p, "Enable World Map Module", 0, -24,
            function() return db.worldMap.enabled end,
            function(v) db.worldMap.enabled = v; Refresh() end)

        CreateSection(p, "Map", -58)
        CreateCheckbox(p, "Reveal Unexplored Areas & Map Art", 0, -82,
            function() return db.worldMap.revealMap end,
            function(v) db.worldMap.revealMap = v; Refresh() end)
        CreateCheckbox(p, "Tint Unexplored Areas", 0, -110,
            function() return db.worldMap.tintUnexplored end,
            function(v) db.worldMap.tintUnexplored = v; Refresh() end)

        CreateSection(p, "Points of Interest", -144)
        CreateCheckbox(p, "Show Faction Flight Masters", 0, -168,
            function() return db.worldMap.showFlightMasters end,
            function(v) db.worldMap.showFlightMasters = v; Refresh() end)
        CreateCheckbox(p, "Show Boats, Zeppelins & Trams", 0, -196,
            function() return db.worldMap.showTransport end,
            function(v) db.worldMap.showTransport = v; Refresh() end)
        CreateCheckbox(p, "Show Dungeons & Raids (Classic + Forever)", 0, -224,
            function() return db.worldMap.showDungeons end,
            function(v) db.worldMap.showDungeons = v; Refresh() end)
    end

    -- Page 3: Tracker Bar
    do
        local p = panels[3]
        local function Refresh() if ns.modules.TrackerBar then ns.modules.TrackerBar:Refresh() end end

        CreateSection(p, "General", 0)
        CreateCheckbox(p, "Enable Multi-Mode Tracker Bar", 0, -24,
            function() return db.tracker.enabled end,
            function(v) db.tracker.enabled = v; Refresh() end)
        CreateCheckbox(p, "Lock Bar Position", COL2, -24,
            function() return db.tracker.locked end,
            function(v) db.tracker.locked = v; Refresh() end)

        CreateSection(p, "Mode", -56)
        CreateSegmented(p, "Show", 0, -78,
            {
                { label = "XP", value = "XP" },
                { label = "Reputation", value = "REP" },
                { label = "Honor", value = "HONOR" },
                { label = "PvP Rank", value = "RANK" },
            },
            function() return db.tracker.mode end,
            function(v) db.tracker.mode = v; Refresh() end, 96)

        CreateSection(p, "Look", -136)
        CreateSegmented(p, "Bar texture", 0, -158,
            {
                { label = "Flat", value = "Flat" },
                { label = "Blizzard", value = "Blizzard" },
                { label = "Minimal", value = "Minimal" },
            },
            function() return db.tracker.texture end,
            function(v) db.tracker.texture = v; Refresh() end, 80)
        CreateSegmented(p, "Font outline", COL2, -158,
            {
                { label = "Outline", value = "OUTLINE" },
                { label = "Thick", value = "THICKOUTLINE" },
                { label = "None", value = "" },
            },
            function() return db.tracker.fontOutline end,
            function(v) db.tracker.fontOutline = v; Refresh() end, 80)
        CreateSlider(p, "Bar width", 0, -214, 260, 900, 10,
            function() return db.tracker.width end,
            function(v) db.tracker.width = v; Refresh() end)
        CreateSlider(p, "Bar height", COL2, -214, 12, 40, 1,
            function() return db.tracker.height end,
            function(v) db.tracker.height = v; Refresh() end)
        CreateSlider(p, "Font size", 0, -258, 8, 32, 1,
            function() return db.tracker.fontSize end,
            function(v) db.tracker.fontSize = v; Refresh() end)

        CreateSection(p, "Behavior", -308)
        CreateCheckbox(p, "Hide Blizzard Default XP Bar", 0, -332,
            function() return db.tracker.hideBlizzardXP end,
            function(v) db.tracker.hideBlizzardXP = v; Refresh() end)
        CreateButton(p, "Reset Session Timer", COL2, -330, 170, 26, function()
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
        CreateCheckbox(p, "Darkened Bars", 0, -24,
            function() return db.darkUI.enabled end,
            function(v) db.darkUI.enabled = v; ApplyAll() end)

        -- Bar color: a preview swatch, one button that opens the color wheel,
        -- and a box where a hex code can be typed or pasted.
        local swatchBorder = p:CreateTexture(nil, "BACKGROUND")
        swatchBorder:SetSize(24, 24)
        swatchBorder:SetPoint("TOPLEFT", 0, -52)
        Fill(swatchBorder, C.border)

        local swatch = p:CreateTexture(nil, "ARTWORK")
        swatch:SetSize(22, 22)
        swatch:SetPoint("CENTER", swatchBorder, "CENTER")

        local hexBox = CreateInput(p, 154, -52, 90)
        hexBox:SetMaxLetters(7)

        local function RefreshBarColor()
            local c = db.darkUI.color
            swatch:SetColorTexture(c.r, c.g, c.b, 1)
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
            AddBox(presetFrame, C.bg, C.border)
            Text(presetFrame, "JFS_FontSection", 12, -10, "CLASS COLORS")

            local y = -30
            for _, file in ipairs(CLASS_LIST) do
                local cc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[file]
                if cc then
                    local btn = CreateFrame("Button", nil, presetFrame)
                    btn:SetPoint("TOPLEFT", 6, y)
                    btn:SetSize(138, 22)
                    local hover = btn:CreateTexture(nil, "BACKGROUND")
                    hover:SetAllPoints()
                    Fill(hover, C.hover)
                    hover:Hide()

                    local sw = btn:CreateTexture(nil, "ARTWORK")
                    sw:SetSize(14, 14)
                    sw:SetPoint("LEFT", 6, 0)
                    sw:SetColorTexture(cc.r, cc.g, cc.b, 1)

                    local label = btn:CreateFontString(nil, "OVERLAY", "JFS_FontBody")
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
            local blackout = CreateButton(presetFrame, "Blackout", 0, 0, 100, 26, function()
                ApplyPresetColor(0, 0, 0)
            end)
            blackout:SetHeight(18)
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

        CreateButton(p, "Bar Color", 34, -52, 110, 24, function()
            local c = db.darkUI.color
            pickerOriginal = { r = c.r, g = c.g, b = c.b }
            OpenBarColorPicker(c.r, c.g, c.b)
        end)

        p:HookScript("OnShow", RefreshBarColor)

        CreateSection(p, "Unit Frames", -112)
        CreateCheckbox(p, "Flat Status Bar Textures (Unit Frames & Castbars)", 0, -136,
            function() return db.darkUI.flatBars end,
            function(v) db.darkUI.flatBars = v; ApplyAll() end)
        CreateCheckbox(p, "Class Color Frames", COL2, -164,
            function() return db.darkUI.classColorFrames end,
            function(v) db.darkUI.classColorFrames = v; if ns.modules.DarkUI then ns.modules.DarkUI:ApplyClassColorFrame() end end)
        CreateCheckbox(p, "Class-Colored / Class Icon Player Portraits", 0, -164,
            function() return db.darkUI.classPortraits end,
            function(v) db.darkUI.classPortraits = v; ApplyAll() end)

        CreateSegmented(p, "Dragon on Player Frame", 0, -192,
            {
                { label = "None", value = "none" },
                { label = "Gold (Elite)", value = "gold" },
                { label = "Silver (Rare)", value = "silver" },
            },
            function() return db.darkUI.eliteDragon end,
            function(v) db.darkUI.eliteDragon = v; if ns.modules.DarkUI then ns.modules.DarkUI:ApplyEliteDragon() end end, 110)

        CreateSection(p, "Action Bars", -250)
        CreateCheckbox(p, "Hide Action Bar Keybind / Hotkey Text", 0, -274,
            function() return db.darkUI.hideHotkeys end,
            function(v) db.darkUI.hideHotkeys = v; if ns.modules.DarkUI then ns.modules.DarkUI:ApplyActionBarText() end end)
        CreateCheckbox(p, "Hide Action Bar Macro Name Text", 0, -302,
            function() return db.darkUI.hideMacroText end,
            function(v) db.darkUI.hideMacroText = v; if ns.modules.DarkUI then ns.modules.DarkUI:ApplyActionBarText() end end)
        CreateCheckbox(p, "Hide Action Bar Gryphons & Empty Slot Art", 0, -330,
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

        CreateCheckbox(p, "Enable Per-Class Missing Buff Reminders", 0, -4,
            function() return db.buffReminders.enabled end,
            function(v) db.buffReminders.enabled = v; if Module() then Module():UpdateState() end end)

        local className, classFile = UnitClass("player")
        local catalog = (ns.buffCatalog and ns.buffCatalog[classFile]) or {}

        CreateSection(p, (className or "Class") .. " buffs", -38)
        local hint = Text(p, "JFS_FontSmall", 0, -58)
        if #catalog == 0 then
            hint:SetText("No built-in buff list for this class. Add buffs by name below.")
        end

        -- One row per buff: checkbox, spell icon, name. Three columns.
        local COLUMNS, COLUMN_WIDTH, ROW_HEIGHT, GRID_TOP = 3, 208, 26, -84
        local ICON_SIZE = 18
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
            icon:SetPoint("LEFT", cb, "RIGHT", 7, 0)
            icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)   -- trims the built-in icon border

            local iconEdge = cb:CreateTexture(nil, "BORDER")
            iconEdge:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
            iconEdge:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)
            iconEdge:SetColorTexture(0, 0, 0, 1)

            cb.Text:ClearAllPoints()
            cb.Text:SetPoint("LEFT", icon, "RIGHT", 7, 0)
            cb.Text:SetWidth(COLUMN_WIDTH - 18 - ICON_SIZE - 7 - 7 - 10)
            cb.Text:SetWordWrap(false)
            cb:SetHitRectInsets(0, -(COLUMN_WIDTH - 18 - 10), 0, 0)

            checks[#checks + 1] = { cb = cb, icon = icon, name = entry.name }
        end

        CreateSection(p, "Custom buffs", -324)
        local customText = Text(p, "JFS_FontBody", 0, -346)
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
                customText:SetText("|cff5c5c66None yet. Type an exact spell name below.|r")
            else
                local parts = {}
                for _, name in ipairs(custom) do
                    parts[#parts + 1] = "|T" .. GetIcon(name) .. ":16:16|t " .. name
                end
                customText:SetText(table.concat(parts, "     "))
            end
        end
        p:HookScript("OnShow", RefreshAll)

        local editBox = CreateInput(p, 0, -376, 240, "Exact spell name")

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

        CreateButton(p, "Add Buff", 250, -376, 90, 24, AddFromBox)
        CreateButton(p, "Remove Last Custom", 350, -376, 150, 24, function()
            if Module() then
                Module():RemoveLastCustom(classFile)
                RefreshAll()
                Module():UpdateState()
            end
        end)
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
        CreateDropdown(p, "Type", 0, -24, 300, typeOptions,
            function() return db.macroMaker.macroType end,
            function(v) db.macroMaker.macroType = v; RefreshType() end)
        CreateSegmented(p, "Save as", COL2, -24,
            {
                { label = "Character", value = true },
                { label = "Account", value = false },
            },
            function() return db.macroMaker.perCharacter end,
            function(v) db.macroMaker.perCharacter = v end, 100)

        CreateSection(p, "Spell", -88)
        pickA = CreateSpellPicker(p, 0, -112, 300, ListA, Update)
        pickB = CreateSpellPicker(p, COL2, -112, 300, ListB, Update)
        CreateCheckbox(p, "Put on cursor", 0, -158,
            function() return db.macroMaker.putOnCursor end,
            function(v) db.macroMaker.putOnCursor = v end)

        local function Run(rankless)
            local t = TypeInfo()
            local a, b = pickA.pick, (t.key == "helpharm") and pickB.pick or nil
            if rankless then a, b = Bare(a), Bare(b) end
            local ok, msg = Module():CreateTypedMacro(t.key, a, b)
            status:SetText(msg or "")
            SetColor(status, ok and C.accent or C.muted)
        end

        generate = CreateButton(p, "Generate Macro", 0, -196, 180, 38, function() Run(false) end, true)
        highest = CreateButton(p, "Highest Rank", 190, -196, 150, 38, function() Run(true) end, true)
        CreateButton(p, "Cooldown Combo Macro Creator", 350, -196, 274, 38, function()
            if not OpenComboWindow(db) then
                status:SetText("Can't open this in combat.")
                SetColor(status, C.muted)
            end
        end, true)

        status = Text(p, "JFS_FontBody", 0, -246)
        status:SetWidth(PAGE_W)

        CreateSection(p, "Preview", -280)
        preview = Text(p, "JFS_FontBody", 0, -304)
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
        CreateCheckbox(p, "Better Swing Timer", 0, -24,
            function() return db.swingTimer.darkStyle end,
            function(v) db.swingTimer.darkStyle = v; Apply() end)
        CreateColorRow(p, 0, -108, "Fill Color",
            function() return db.swingTimer.color end,
            function(r, g, b) db.swingTimer.color = { r = r, g = g, b = b }; Apply() end)
        -- The swing bars keep the size set in Edit Mode, so there is no Slim style here.
        CreateDropdown(p, "Style", 0, -52, 244, {
                { value = "dark",    label = "Dark Blizzard" },
                { value = "classic", label = "Classic" },
                { value = "rounded", label = "Rounded" },
            },
            function() return db.swingTimer.style end,
            function(v) db.swingTimer.style = v; Apply() end)

        CreateSection(p, "Cast Bar", -152)
        CreateCheckbox(p, "Better Cast Bar", 0, -176,
            function() return db.castBar.enabled end,
            function(v) db.castBar.enabled = v; ApplyCast() end)
        CreateCheckbox(p, "Unlock (drag to move)", COL2, -176,
            function() return db.castBar.unlocked end,
            function(v) db.castBar.unlocked = v; ApplyCast() end)
        CreateButton(p, "Reset Position", COL2, -222, 140, 26, function()
            if ns.modules.CastBar then ns.modules.CastBar:ResetPosition() end
        end)
        CreateColorRow(p, 0, -264, "Fill Color",
            function() return db.castBar.color end,
            function(r, g, b) db.castBar.color = { r = r, g = g, b = b }; ApplyCast() end)
        CreateCheckbox(p, "Show Latency (red slit)", COL2, -267,
            function() return db.castBar.showLatency end,
            function(v) db.castBar.showLatency = v; ApplyCast() end)
        CreateDropdown(p, "Style", 0, -204, 244, {
                { value = "classic",  label = "Classic" },
                { value = "rounded",  label = "Rounded" },
                { value = "blizzard", label = "Dark Blizzard" },
                { value = "slim",     label = "Slim" },
            },
            function() return db.castBar.style end,
            function(v) db.castBar.style = v; ApplyCast() end)

        local function ApplySeal() if ns.modules.SealTwister then ns.modules.SealTwister:Apply() end end
        CreateSection(p, "Seal Twisting", -312)
        CreateCheckbox(p, "Echo Tracker", 0, -336,
            function() return db.sealTwister.enabled end,
            function(v) db.sealTwister.enabled = v; ApplySeal() end)
        CreateCheckbox(p, "Require Talent", 0, -364,
            function() return db.sealTwister.requireTalent end,
            function(v) db.sealTwister.requireTalent = v; ApplySeal() end)
        CreateCheckbox(p, "Red Flash", COL2, -336,
            function() return db.sealTwister.redFlash end,
            function(v) db.sealTwister.redFlash = v; ApplySeal() end)
        CreateSlider(p, "Glow at stacks", COL2, -364, 1, 3, 1,
            function() return db.sealTwister.glowThreshold end,
            function(v) db.sealTwister.glowThreshold = v; ApplySeal() end)
    end

    -- Page 8: DoT Calculator
    do
        local p = panels[8]
        local function Apply() if ns.modules.DotCalculator then ns.modules.DotCalculator:Apply() end end

        CreateSection(p, "DoT Calculator", 0)
        CreateCheckbox(p, "Enable DoT Calculator", 0, -24,
            function() return db.dotCalculator.enabled end,
            function(v) db.dotCalculator.enabled = v; Apply() end)
        CreateCheckbox(p, "Kill Skull Icon", COL2, -24,
            function() return db.dotCalculator.showSkull end,
            function(v) db.dotCalculator.showSkull = v; Apply() end)
        CreateSlider(p, "Overlay opacity", 0, -64, 0.1, 1.0, 0.1,
            function() return db.dotCalculator.opacity end,
            function(v) db.dotCalculator.opacity = v; Apply() end)
        CreateColorRow(p, 0, -120, "Overlay Color",
            function() return db.dotCalculator.color end,
            function(r, g, b) db.dotCalculator.color = { r = r, g = g, b = b }; Apply() end)
    end

    -- Page 9: Fishing. One button in the middle that does what /jfs fishing does.
    do
        local p = panels[9]
        local open = CreateButton(p, "Open Fishing Window", 0, 0, 240, 40, function()
            ns:ToggleFishingMenu()
        end, true)
        open:ClearAllPoints()
        open:SetPoint("CENTER", p, "CENTER", 0, 0)
    end

    SelectTab(1)
    return mainFrame
end

function ns:ToggleSettings()
    -- Closing is always allowed; opening is blocked during combat.
    if mainFrame and mainFrame:IsShown() then
        mainFrame:Hide()
        return
    end
    if ns:IsCombatLocked() then
        ns:Print("Jackie's Forever Suite can't be opened in combat.")
        return
    end
    BuildSettingsWindow():Show()
end

----------------------------------------------------------------------
-- Fishing menu (/jfs fishing): a small window with a key box and Start/Clear.
----------------------------------------------------------------------
local fishingFrame
local MODIFIER_KEYS = {
    LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true,
    LALT = true, RALT = true, LMETA = true, RMETA = true,
}

local function BuildFishingWindow()
    local function Module() return ns.modules.BetterFishing end
    local f = CreateFrame("Frame", "JFSFishingFrame", UIParent)
    fishingFrame = f
    f:SetSize(280, 160)
    f:SetPoint("CENTER", 0, 120)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    AddBox(f, C.bg, C.border)
    table.insert(UISpecialFrames, "JFSFishingFrame")   -- Escape closes it
    f:Hide()

    Text(f, "JFS_FontTitle", 20, -18, "Fishing")
    local close = CreateFrame("Button", nil, f)
    close:SetSize(26, 26)
    close:SetPoint("TOPRIGHT", -10, -10)
    local closeText = close:CreateFontString(nil, "OVERLAY", "JFS_FontClose")
    closeText:SetPoint("CENTER")
    closeText:SetText("x")
    close:SetScript("OnEnter", function() SetColor(closeText, C.red) end)
    close:SetScript("OnLeave", function() SetColor(closeText, C.muted) end)
    close:SetScript("OnClick", function() f:Hide() end)

    Text(f, "JFS_FontSmall", 20, -58, "Fishing bind")

    -- Key box: click it, then press the key to use.
    local box = CreateFrame("Button", nil, f)
    box:SetPoint("TOPLEFT", 20, -78)
    box:SetSize(240, 28)
    AddBox(box, C.surface, C.border)
    local boxText = box:CreateFontString(nil, "OVERLAY", "JFS_FontBody")
    boxText:SetPoint("CENTER")
    local capturing = false

    local startBtn, clearBtn

    local function Refresh()
        if capturing then
            boxText:SetText("Press a key...")
            SetColor(boxText, C.accent)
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
        Fill(box.boxBorder, C.border)
        Refresh()
    end

    local function BeginCapture()
        if ns:IsCombatLocked() then return end
        capturing = true
        box:EnableKeyboard(true)
        box:SetPropagateKeyboardInput(false)   -- the pressed key is recorded, not used by the game
        Fill(box.boxBorder, C.accent)
        Refresh()
    end

    box:SetScript("OnClick", function()
        if capturing then EndCapture() else BeginCapture() end
    end)
    box:SetScript("OnEnter", function(self) if not capturing then Fill(self.boxBorder, C.accent) end end)
    box:SetScript("OnLeave", function(self) if not capturing then Fill(self.boxBorder, C.border) end end)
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

    startBtn = CreateButton(f, "Start", 20, -122, 116, 28, function()
        local m = Module()
        if m:IsActive() then m:Stop() else m:Start() end
        Refresh()
    end, true)
    clearBtn = CreateButton(f, "Clear", 144, -122, 116, 28, function()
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
