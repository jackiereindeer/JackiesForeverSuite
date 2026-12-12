local addonName, ns = ...
local DarkUI = {}
ns:RegisterModule("DarkUI", DarkUI)

local FLAT_TEX = "Interface\\Buttons\\WHITE8X8"

local DARK_TARGETS = {
    "PlayerFrame", "TargetFrame", "FocusFrame", "MinimapCluster",
    "MainMenuBar", "MultiBarBottomLeft", "MultiBarBottomRight",
    "MultiBarRight", "MultiBarLeft", "CharacterFrame", "GameMenuFrame",
    "MerchantFrame", "GossipFrame", "QuestFrame", "MailFrame",
    "PlayerSpellsFrame", "ObjectiveTrackerFrame",
    "CommunitiesFrame", "LFGListingFrame", "CollectionsJournal",
    "LegacySystemFrame", "WorldMapFrame.BorderFrame",
}

-- Extra darkening for action bar art. 1 = same as other panels, lower = darker.
local ACTION_BAR_STRENGTH = 0.7

-- Textures with no usable global name, found with /fstack. Each entry is a path
-- from a global, for example "MainActionBar.EndCaps.LeftEndCap".
local DARK_TEXTURES = {
    "MinimapCompassTexture",
    "PlayerSpellsFrameBg",
    "PlayerSpellsFrame.TopTileStreaks",
    "ObjectiveTrackerFrame.Header.Background",
    "QuestObjectiveTracker.Header.Background",
    "CommunitiesFrameBg",
    "CommunitiesFrame.TopTileStreaks",
    "LFGListingFrameBg",
    "LFGListingFrame.TopTileStreaks",
}

-- Action bar art, darkened by ACTION_BAR_STRENGTH on top of the normal color.
local ACTION_BAR_TEXTURES = {
    "MainActionBar.EndCaps.LeftEndCap",
    "MainActionBar.EndCaps.RightEndCap",
}

local BUTTON_PREFIXES = {
    "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
    "MultiBarRightButton", "MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button",
    "MultiBar7Button", "StanceButton", "PetActionButton",
}

local function ResolvePath(path)
    local obj = _G
    for key in string.gmatch(path, "[^%.]+") do
        if type(obj) ~= "table" then return nil end
        obj = obj[key]
        if obj == nil then return nil end
    end
    return obj
end

local function IsDarkened()
    return ns:GetDB().darkUI.enabled and true or false
end

-- White leaves Blizzard's art untouched, so turning "Darkened Bars" off restores it.
local function GetDarkColor()
    local db = ns:GetDB().darkUI
    if not db.enabled then
        return 1, 1, 1
    end
    return db.color.r, db.color.g, db.color.b
end

local function GetBarStrength()
    return IsDarkened() and ACTION_BAR_STRENGTH or 1
end

-- Edit Mode replaces SetPoint/SetScale on its frames with Lua versions that
-- also update Edit Mode's own bookkeeping. If our addon calls those, that
-- bookkeeping becomes "tainted" and Blizzard's bar layout gets blocked in
-- combat (the main action bar lost its position). The *Base versions are the
-- plain originals, so we call those when they exist.
local function SafeSetPoint(frame, ...)
    local setPoint = frame.SetPointBase or frame.SetPoint
    setPoint(frame, ...)
end

-- Same idea for scale. Blizzard's version also rescales the anchor offsets so
-- the frame stays in place; that part is repeated here with the plain functions.
local function SafeSetScale(frame, newScale)
    if not frame.SetScaleBase then
        frame:SetScale(newScale)
        return
    end
    local oldScale = frame:GetScale()
    frame:SetScaleBase(newScale)
    if oldScale == newScale then return end
    local points = {}
    for i = 1, frame:GetNumPoints() do
        points[i] = { frame:GetPoint(i) }
    end
    for _, p in ipairs(points) do
        SafeSetPoint(frame, p[1], p[2], p[3], p[4] * oldScale / newScale, p[5] * oldScale / newScale)
    end
end

local function DarkenFrame(frame)
    if not frame or not frame.GetRegions then return end
    local r, g, b = GetDarkColor()
    for _, region in ipairs({ frame:GetRegions() }) do
        if region:GetObjectType() == "Texture" then
            local name = region:GetName() or ""
            if string.find(name, "Border") or string.find(name, "Background") or string.find(name, "Trim") or string.find(name, "Texture") then
                region:SetVertexColor(r, g, b, 1)
            end
        end
    end
    if frame.NineSlice then
        for _, region in ipairs({ frame.NineSlice:GetRegions() }) do
            if region.SetVertexColor then
                region:SetVertexColor(r, g, b, 1)
            end
        end
    end
end

function DarkUI:ApplyFlatBars()
    local db = ns:GetDB().darkUI
    if not db.enabled or not db.flatBars then return end
    local bars = {
        PlayerFrameHealthBar, PlayerFrameManaBar,
        TargetFrameHealthBar, TargetFrameManaBar,
        FocusFrameHealthBar, FocusFrameManaBar,
        PlayerCastingBarFrame, TargetFrameSpellBar,
    }
    for _, bar in ipairs(bars) do
        if bar and bar.SetStatusBarTexture then
            bar:SetStatusBarTexture(FLAT_TEX)
        end
    end
end

function DarkUI:ApplyClassPortraits()
    if self.portraitHooked then return end
    self.portraitHooked = true

    if UnitFramePortrait_Update then
        hooksecurefunc("UnitFramePortrait_Update", function(self)
            local db = ns:GetDB().darkUI
            if not db.enabled or not db.classPortraits then return end
            if self.portrait and self.unit and UnitIsPlayer(self.unit) then
                local _, class = UnitClass(self.unit)
                local coords = class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
                if coords then
                    self.portrait:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
                    self.portrait:SetTexCoord(unpack(coords))
                end
            elseif self.portrait then
                self.portrait:SetTexCoord(0, 1, 0, 1)
            end
        end)
    end
end

function DarkUI:ApplyActionBarText()
    local db = ns:GetDB().darkUI
    local prefixes = {
        "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
        "MultiBarRightButton", "MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button",
    }
    for _, prefix in ipairs(prefixes) do
        for i = 1, 12 do
            local btn = _G[prefix .. i]
            if btn then
                if btn.HotKey then
                    btn.HotKey:SetAlpha((db.enabled and db.hideHotkeys) and 0 or 1)
                end
                if btn.Name then
                    btn.Name:SetAlpha((db.enabled and db.hideMacroText) and 0 or 1)
                end
            end
        end
    end
end

-- Width of the dark outline drawn on each action button, in pixels.
-- Raise it for a thicker outline, lower it for a thinner one.
local BORDER_THICKNESS = 2

-- Kept in our own table so we never write fields onto Blizzard's frames.
local buttonBorders = {}

-- Draws a slightly larger copy of the button's own rounded frame behind it,
-- so the outline gets thicker while keeping the same curved corners.
local function GetButtonBorder(btn, normal)
    local copy = buttonBorders[btn]
    if not copy then
        copy = btn:CreateTexture(nil, "BACKGROUND", nil, -8)
        copy:SetPoint("TOPLEFT", normal, "TOPLEFT", -BORDER_THICKNESS, BORDER_THICKNESS)
        copy:SetPoint("BOTTOMRIGHT", normal, "BOTTOMRIGHT", BORDER_THICKNESS, -BORDER_THICKNESS)
        buttonBorders[btn] = copy
    end

    local atlas = normal.GetAtlas and normal:GetAtlas()
    if atlas then
        copy:SetAtlas(atlas)
    else
        copy:SetTexture(normal:GetTexture())
        copy:SetTexCoord(normal:GetTexCoord())
    end
    return copy
end

function DarkUI:ApplyNamedTextures()
    local r, g, b = GetDarkColor()

    for _, path in ipairs(DARK_TEXTURES) do
        local tex = ResolvePath(path)
        if tex and tex.SetVertexColor then
            tex:SetVertexColor(r, g, b, 1)
        end
    end

    local s = GetBarStrength()
    local br, bg, bb = r * s, g * s, b * s

    for _, path in ipairs(ACTION_BAR_TEXTURES) do
        local tex = ResolvePath(path)
        if tex and tex.SetVertexColor then
            tex:SetVertexColor(br, bg, bb, 1)
        end
    end

    -- The big rectangle around the whole main bar is removed; only the
    -- individual button outlines remain.
    local barBorder = ResolvePath("MainActionBar.BorderArt")
    if barBorder and barBorder.SetAlpha then
        barBorder:SetAlpha(IsDarkened() and 0 or 1)
    end

    for _, prefix in ipairs(BUTTON_PREFIXES) do
        for i = 1, 12 do
            local btn = _G[prefix .. i]
            local normal = btn and btn.GetNormalTexture and btn:GetNormalTexture()
            if normal then
                normal:SetVertexColor(br, bg, bb, 1)
            end
            -- Stance buttons get their own square outline instead (ApplyStanceIcons).
            if normal and btn.CreateTexture and prefix ~= "StanceButton" then
                local ring = GetButtonBorder(btn, normal)
                ring:SetVertexColor(br, bg, bb, 1)
                ring:SetAlpha(IsDarkened() and 1 or 0)
            end
        end
    end
end

-- Darkens the frame behind each micro menu button (found with /fstack).
-- Icons are separate textures and are left alone.
function DarkUI:ApplyMicroButtons()
    local menu = _G.MicroMenu
    if not menu or not menu.GetChildren then return end

    -- Remove the rectangle behind the menu so the buttons float on their own.
    local artAlpha = IsDarkened() and 0 or 1
    if menu.BackgroundArt then menu.BackgroundArt:SetAlpha(artAlpha) end
    if menu.BorderArt then menu.BorderArt:SetAlpha(artAlpha) end

    local r, g, b = GetDarkColor()
    for _, button in ipairs({ menu:GetChildren() }) do
        local bg = button.Background
        if bg and bg.SetVertexColor then
            bg:SetVertexColor(r, g, b, 1)
        end
        local pushed = button.PushedBackground
        if pushed and pushed.SetVertexColor then
            pushed:SetVertexColor(r, g, b, 1)
        end
    end
end

-- Scales the micro menu so its buttons are as tall as the action buttons.
-- The container is scaled (not the menu inside it) so the bars next to it
-- follow Blizzard's own anchors.
-- The button art has empty space around the visible shape, so matching its raw
-- height still looks small. Raise this for bigger micro buttons, lower for smaller.
local MICRO_SIZE_BOOST = 1.2

local microScaleBase = nil      -- the scale Blizzard / Edit Mode set
local microScaleApplied = nil   -- the scale we last set
local microScaleHooked = false
local microScaleApplying = false
local microScalePending = false

function DarkUI:ApplyMicroScale()
    if ns:IsCombatLocked() then
        microScalePending = true
        return
    end
    microScalePending = false

    local container = _G.MicroMenuContainer
    local menu = _G.MicroMenu
    local reference = _G.ActionButton1
    if not (container and container.SetScale and menu and menu.GetChildren and reference) then return end

    if not microScaleHooked then
        microScaleHooked = true
        hooksecurefunc(container, "SetScale", function()
            if not microScaleApplying then DarkUI:ApplyMicroScale() end
        end)
    end

    local current = container:GetScale()
    if not microScaleApplied or math.abs(current - microScaleApplied) > 0.001 then
        microScaleBase = current
    end

    local want = microScaleBase
    if IsDarkened() then
        -- Measure the visible button art (its Background texture), not the
        -- button frame, which is taller than what you actually see.
        local microHeight
        for _, child in ipairs({ menu:GetChildren() }) do
            local art = child.Background
            local height = art and art.GetHeight and art:GetHeight() or 0
            if height <= 0 and child.GetHeight then
                height = child:GetHeight()
            end
            if height > 0 then
                microHeight = height * child:GetEffectiveScale()
                break
            end
        end
        if microHeight then
            local targetHeight = reference:GetHeight() * reference:GetEffectiveScale() * MICRO_SIZE_BOOST
            want = current * (targetHeight / microHeight)
        end
    end

    if math.abs(want - current) > 0.001 then
        microScaleApplying = true
        SafeSetScale(container, want)
        microScaleApplying = false
    end
    microScaleApplied = container:GetScale()

    self:ApplyMicroAlign()
end

-- Moves the micro menu up or down inside its container so the buttons line up
-- with the middle of the action bar row.
local microAlignBaseY = nil     -- the offset Blizzard set
local microAlignAppliedY = nil  -- the offset we last set
local microAlignHooked = false
local microAlignApplying = false
local microAlignPending = false

function DarkUI:ApplyMicroAlign()
    if ns:IsCombatLocked() then
        microAlignPending = true
        return
    end
    microAlignPending = false

    local menu = _G.MicroMenu
    local reference = _G.ActionButton1
    if not (menu and menu.GetPoint and menu.GetChildren and reference) then return end

    local point, relativeTo, relativePoint, x, y = menu:GetPoint(1)
    if not point then return end

    if not microAlignHooked then
        microAlignHooked = true
        hooksecurefunc(menu, "SetPoint", function()
            if not microAlignApplying then DarkUI:ApplyMicroAlign() end
        end)
    end

    if not microAlignAppliedY or math.abs(y - microAlignAppliedY) > 0.01 then
        microAlignBaseY = y
    end

    local wantY = microAlignBaseY
    if IsDarkened() then
        local button
        for _, child in ipairs({ menu:GetChildren() }) do
            if child.Background then
                button = child
                break
            end
        end
        if button then
            local _, microCenter = button:GetCenter()
            local _, barCenter = reference:GetCenter()
            if microCenter and barCenter then
                local delta = barCenter * reference:GetEffectiveScale()
                    - microCenter * button:GetEffectiveScale()
                wantY = y + delta / menu:GetEffectiveScale()
            end
        end
    end

    if math.abs(wantY - y) > 0.01 then
        microAlignApplying = true
        SafeSetPoint(menu, point, relativeTo, relativePoint, x, wantY)
        microAlignApplying = false
    end
    local _, _, _, _, newY = menu:GetPoint(1)
    microAlignAppliedY = newY
end

-- Extra space, in pixels, between the main action bar and the bars above it.
local BAR_GAP_EXTRA = 4
-- StanceBar is included so it moves up with the bars it sits on top of.
local BAR_GAP_FRAMES = { "MultiBarBottomLeft", "MultiBarBottomRight", "StanceBar" }

local barGapState = {}      -- per bar: the Blizzard offset and the one we last set
local barGapHooked = {}
local barGapApplying = false
local barGapPending = false

function DarkUI:ApplyBarGap()
    -- These bars are protected, so they can't be moved during combat.
    if ns:IsCombatLocked() then
        barGapPending = true
        return
    end
    barGapPending = false

    local mainBar = _G.MainActionBar
    if not mainBar then return end

    barGapApplying = true
    for _, name in ipairs(BAR_GAP_FRAMES) do
        local bar = _G[name]
        if bar and bar.GetPoint then
            if not barGapHooked[name] then
                barGapHooked[name] = true
                hooksecurefunc(bar, "SetPoint", function()
                    if not barGapApplying then DarkUI:ApplyBarGap() end
                end)
            end

            local point, relativeTo, relativePoint, x, y = bar:GetPoint(1)
            -- Only touch bars sitting on the main bar, so a custom layout is left alone.
            if relativeTo == mainBar and y then
                local state = barGapState[name]
                if not state or math.abs(y - state.applied) > 0.01 then
                    state = { base = y, applied = y }
                    barGapState[name] = state
                end
                local target = state.base + (IsDarkened() and BAR_GAP_EXTRA or 0)
                if math.abs(target - y) > 0.01 then
                    SafeSetPoint(bar, point, relativeTo, relativePoint, x, target)
                    state.applied = target
                end
            end
        end
    end
    barGapApplying = false
end

-- Sets a texture's color and puts it back if Blizzard's code recolors it later
-- (bag slots do this whenever the bag updates).
local lockedColors = {}
local lockedHooked = {}
local lockedApplying = false

local function SetLockedColor(tex, r, g, b)
    lockedColors[tex] = { r, g, b }
    tex:SetVertexColor(r, g, b, 1)

    if not lockedHooked[tex] then
        lockedHooked[tex] = true
        hooksecurefunc(tex, "SetVertexColor", function(self)
            if lockedApplying then return end
            local c = lockedColors[self]
            if c then
                lockedApplying = true
                self:SetVertexColor(c[1], c[2], c[3], 1)
                lockedApplying = false
            end
        end)
    end
end

local BAG_BUTTONS = {
    "MainMenuBarBackpackButton",
    "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot",
    "CharacterReagentBag0Slot", "KeyRingButton",
}

-- Same dark frame and thicker outline as the action buttons, for each bag.
function DarkUI:ApplyBagButtons()
    -- Remove the rectangle behind the bag bar so the bags float on their own.
    local bagBorder = ResolvePath("BagsBar.BorderArt")
    if bagBorder and bagBorder.SetAlpha then
        bagBorder:SetAlpha(IsDarkened() and 0 or 1)
    end

    local r, g, b = GetDarkColor()
    local s = GetBarStrength()
    local br, bg, bb = r * s, g * s, b * s

    for _, name in ipairs(BAG_BUTTONS) do
        local btn = _G[name]
        if btn and btn.CreateTexture then
            local normal = (btn.GetNormalTexture and btn:GetNormalTexture()) or _G[name .. "NormalTexture"]
            if normal then
                SetLockedColor(normal, br, bg, bb)
                local ring = GetButtonBorder(btn, normal)
                ring:SetVertexColor(br, bg, bb, 1)
                ring:SetAlpha(IsDarkened() and 1 or 0)

                -- The black square behind the bag icon: an unnamed texture that
                -- uses the same atlas as the frame (found with /fstack). It is
                -- made transparent so the world shows through.
                local frameAtlas = normal.GetAtlas and normal:GetAtlas()
                local pushed = btn.GetPushedTexture and btn:GetPushedTexture()
                local highlight = btn.GetHighlightTexture and btn:GetHighlightTexture()
                if frameAtlas then
                    for _, region in ipairs({ btn:GetRegions() }) do
                        if region ~= normal and region ~= ring and region ~= pushed
                            and region ~= highlight and region ~= btn.SlotHighlightTexture
                            and region.GetAtlas and region:GetAtlas() == frameAtlas then
                            region:SetAlpha(IsDarkened() and 0 or 1)
                        end
                    end
                end
            end
        end
    end
end

-- Dark outline on each buff icon (buff icons have no border of their own).
-- Width in pixels; raise it for a heavier line.
local BUFF_BORDER_THICKNESS = 1
local buffBorders = {}

local function GetIconBorder(button, icon)
    local edges = buffBorders[button]
    if edges then return edges end

    -- A thin line drawn on the icon's own edge (not outside it), so it reads as
    -- the icon's border instead of a box around it.
    local t = BUFF_BORDER_THICKNESS
    edges = {}
    for i = 1, 4 do
        edges[i] = button:CreateTexture(nil, "OVERLAY", nil, 7)
    end
    edges[1]:SetPoint("TOPLEFT", icon, "TOPLEFT", 0, 0)
    edges[1]:SetPoint("TOPRIGHT", icon, "TOPRIGHT", 0, 0)
    edges[1]:SetHeight(t)
    edges[2]:SetPoint("BOTTOMLEFT", icon, "BOTTOMLEFT", 0, 0)
    edges[2]:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 0, 0)
    edges[2]:SetHeight(t)
    edges[3]:SetPoint("TOPLEFT", icon, "TOPLEFT", 0, 0)
    edges[3]:SetPoint("BOTTOMLEFT", icon, "BOTTOMLEFT", 0, 0)
    edges[3]:SetWidth(t)
    edges[4]:SetPoint("TOPRIGHT", icon, "TOPRIGHT", 0, 0)
    edges[4]:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 0, 0)
    edges[4]:SetWidth(t)

    buffBorders[button] = edges
    return edges
end

function DarkUI:ApplyBuffBorders()
    local container = ResolvePath("BuffFrame.AuraContainer")
    if not container or not container.GetChildren then return end

    local on = IsDarkened()
    local r, g, b = GetDarkColor()
    local s = GetBarStrength()

    for _, button in ipairs({ container:GetChildren() }) do
        local icon = button.Icon
        if icon and button.CreateTexture and (on or buffBorders[button]) then
            for _, edge in ipairs(GetIconBorder(button, icon)) do
                edge:SetColorTexture(r * s, g * s, b * s, 1)
                edge:SetAlpha(on and 1 or 0)
            end
        end
    end
end

-- Extra size, in pixels per side, for the stance/aura outline. 0 = same size as
-- Blizzard's own frame. Raise it for a slightly bigger, heavier outline.
local STANCE_BORDER_GROW = 0
local stanceBorders = {}

-- Our own copy of Blizzard's rounded small-button frame, drawn on the top layer.
-- (The earlier copy sat on the bottom layer, where the icon covered most of it.)
-- Being our own texture, Blizzard's button updates never hide or recolor it.
local function GetStanceBorder(btn, normal)
    local frame = stanceBorders[btn]
    if frame then return frame end

    local g = STANCE_BORDER_GROW
    frame = btn:CreateTexture(nil, "OVERLAY", nil, 7)
    frame:SetPoint("TOPLEFT", normal, "TOPLEFT", -g, g)
    frame:SetPoint("BOTTOMRIGHT", normal, "BOTTOMRIGHT", g, -g)
    local atlas = normal.GetAtlas and normal:GetAtlas()
    if atlas then
        frame:SetAtlas(atlas)
    else
        frame:SetTexture(normal:GetTexture())
        frame:SetTexCoord(normal:GetTexCoord())
    end

    stanceBorders[btn] = frame
    return frame
end

function DarkUI:ApplyStanceIcons()
    local on = IsDarkened()
    local r, g, b = GetDarkColor()
    local s = GetBarStrength()

    for i = 1, 10 do
        local btn = _G["StanceButton" .. i]
        local icon = btn and (btn.icon or _G["StanceButton" .. i .. "Icon"])
        if icon and btn.CreateTexture then
            -- Blizzard's frame art is hidden while darkened; our outline replaces it.
            local normal = btn.GetNormalTexture and btn:GetNormalTexture()
            if normal then
                normal:SetAlpha(on and 0 or 1)
            end

            if normal and (on or stanceBorders[btn]) then
                local frame = GetStanceBorder(btn, normal)
                frame:SetVertexColor(r * s, g * s, b * s, 1)
                frame:SetAlpha(on and 1 or 0)
            end
        end
    end
end

function DarkUI:ApplyGryphons()
    local db = ns:GetDB().darkUI
    local caps = ResolvePath("MainActionBar.EndCaps")
    if caps and caps.SetAlpha then
        caps:SetAlpha(db.hideGryphons and 0 or 1)
    end

    -- The dark art behind empty action slots goes with the gryphons.
    local alpha = db.hideGryphons and 0 or 1
    for _, prefix in ipairs(BUTTON_PREFIXES) do
        for i = 1, 12 do
            local btn = _G[prefix .. i]
            if btn then
                if btn.SlotBackground then btn.SlotBackground:SetAlpha(alpha) end
                if btn.SlotArt then btn.SlotArt:SetAlpha(alpha) end
            end
        end
    end
end

-- Locks a texture to the dark color while "Darkened Bars" is on; when it is off,
-- releases the lock and puts back the given normal color (white = untouched art).
local function ApplyTint(tex, on, r, g, b, nr, ng, nb)
    if not (tex and tex.SetVertexColor) then return end
    if on then
        SetLockedColor(tex, r, g, b)
    else
        lockedColors[tex] = nil
        tex:SetVertexColor(nr or 1, ng or 1, nb or 1, 1)
    end
end

-- The chat window background itself is left to Blizzard's own chat color and
-- opacity settings (right-click a chat tab), so it is not touched here.

-- Typing box under each chat window (ChatFrame1EditBoxMid etc.). Mid and FocusMid
-- were seen in /fstack; Left/Right are the matching end pieces, skipped if missing.
local CHAT_EDITBOX_SUFFIXES = {
    "EditBoxLeft", "EditBoxMid", "EditBoxRight",
    "EditBoxFocusLeft", "EditBoxFocusMid", "EditBoxFocusRight",
}

-- Chat tabs (ChatFrame1Tab.Middle etc.). Middle and ActiveMiddle were seen in
-- /fstack. Highlight pieces are left alone so tabs still light up on hover.
local CHAT_TAB_KEYS = {
    "Left", "Middle", "Right", "ActiveLeft", "ActiveMiddle", "ActiveRight",
}

-- Square buttons beside the chat (channels, chat menu, friends list).
local CHAT_BUTTONS = { "ChatFrameChannelButton", "ChatFrameMenuButton", "QuickJoinToastButton" }

-- The chat menu button (bottom) is one old picture with the speech bubble painted
-- into its frame, so darkening it darkened the bubble too. While darkened it uses
-- the same frame art as the channel button above it (which gets darkened below),
-- with the middle of the original picture, the bubble, drawn on top untinted.
-- Raise this to cut more of the original picture's edges off the bubble, lower to keep more.
local CHAT_MENU_ICON_CROP = 0.22
local chatMenuOriginal, chatMenuIcon

local function ApplyChatMenuButton(on)
    local btn = _G.ChatFrameMenuButton
    if not (btn and btn.GetNormalTexture and btn.SetNormalAtlas) then return end

    if not chatMenuOriginal then
        local normal, pushed = btn:GetNormalTexture(), btn:GetPushedTexture()
        chatMenuOriginal = {
            normal = normal and normal:GetTexture(),
            pushed = pushed and pushed:GetTexture(),
        }
    end

    if on then
        if not chatMenuIcon then
            local c = CHAT_MENU_ICON_CROP
            chatMenuIcon = btn:CreateTexture(nil, "OVERLAY")
            chatMenuIcon:SetTexture(chatMenuOriginal.normal)
            chatMenuIcon:SetTexCoord(c, 1 - c, c, 1 - c)
            chatMenuIcon:SetPoint("CENTER")
            chatMenuIcon:SetSize(btn:GetWidth() * (1 - 2 * c), btn:GetHeight() * (1 - 2 * c))
        end
        btn:SetNormalAtlas("chatframe-button-up")
        btn:SetPushedAtlas("chatframe-button-down")
        chatMenuIcon:Show()
    else
        if chatMenuOriginal.normal then btn:SetNormalTexture(chatMenuOriginal.normal) end
        if chatMenuOriginal.pushed then btn:SetPushedTexture(chatMenuOriginal.pushed) end
        if chatMenuIcon then chatMenuIcon:Hide() end
    end
end

function DarkUI:ApplyChat()
    local on = IsDarkened()
    local r, g, b = GetDarkColor()

    ApplyChatMenuButton(on)

    for i = 1, (NUM_CHAT_WINDOWS or 10) do
        for _, suffix in ipairs(CHAT_EDITBOX_SUFFIXES) do
            ApplyTint(_G["ChatFrame" .. i .. suffix], on, r, g, b)
        end
        local tab = _G["ChatFrame" .. i .. "Tab"]
        if tab then
            for _, key in ipairs(CHAT_TAB_KEYS) do
                ApplyTint(tab[key], on, r, g, b)
            end
        end
    end

    for _, name in ipairs(CHAT_BUTTONS) do
        local btn = _G[name]
        if btn and btn.GetNormalTexture then
            ApplyTint(btn:GetNormalTexture(), on, r, g, b)
            ApplyTint(btn:GetPushedTexture(), on, r, g, b)
        end
    end
end

-- Minimap pieces found with /fstack.
local MINIMAP_TEXTURES = {
    "MinimapCluster.ZoneTextButton.StateTexture",
    "MinimapCluster.ZoneTextButton.AddTexture",
}

-- The mail envelope is a small picture, so tinting it the full dark color turns it
-- into a black blob. Instead it gets a dimmed tint (never darker than this floor,
-- 0 = can go fully black, 1 = untouched) with a dark outline behind it.
local MAIL_MIN_BRIGHTNESS = 0.45
local MAIL_OUTLINE_SIZE = 1.5
local mailOutline

local function ApplyMailIcon(on, r, g, b)
    local icon = MiniMapMailIcon
    if not (icon and icon.SetVertexColor) then return end

    if not on then
        lockedColors[icon] = nil
        icon:SetVertexColor(1, 1, 1, 1)
        if mailOutline then mailOutline:Hide() end
        return
    end

    local f = MAIL_MIN_BRIGHTNESS
    SetLockedColor(icon, f + (1 - f) * r, f + (1 - f) * g, f + (1 - f) * b)

    if not mailOutline then
        -- A slightly larger copy of the envelope, one layer step behind it.
        local layer, sublevel = icon:GetDrawLayer()
        mailOutline = icon:GetParent():CreateTexture(nil, layer, nil, math.max(-8, (sublevel or 0) - 1))
    end
    local atlas = icon.GetAtlas and icon:GetAtlas()
    if atlas then
        mailOutline:SetAtlas(atlas)
    else
        mailOutline:SetTexture(icon:GetTexture())
        mailOutline:SetTexCoord(icon:GetTexCoord())
    end
    mailOutline:ClearAllPoints()
    mailOutline:SetPoint("TOPLEFT", icon, "TOPLEFT", -MAIL_OUTLINE_SIZE, MAIL_OUTLINE_SIZE)
    mailOutline:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", MAIL_OUTLINE_SIZE, -MAIL_OUTLINE_SIZE)
    mailOutline:SetVertexColor(r, g, b, 1)
    mailOutline:Show()
end

function DarkUI:ApplyMinimapExtras()
    local on = IsDarkened()
    local r, g, b = GetDarkColor()

    ApplyMailIcon(on, r, g, b)

    for _, path in ipairs(MINIMAP_TEXTURES) do
        ApplyTint(ResolvePath(path), on, r, g, b)
    end

    -- Day/night dial on the minimap. It has no name, so it is found by its art:
    -- the child of MinimapContainer whose .Background uses the DayCycle atlas.
    -- Both the sun/moon art and its ring (Frame-Cycle atlas) are tinted.
    local container = ResolvePath("MinimapCluster.MinimapContainer")
    if container and container.GetChildren then
        for _, child in ipairs({ container:GetChildren() }) do
            local bg = child.Background
            if bg and bg.GetAtlas and bg:GetAtlas() == "UI-HUD-Minimap-DayCycle" then
                ApplyTint(bg, on, r, g, b)
                for _, region in ipairs({ child:GetRegions() }) do
                    if region.GetAtlas and region:GetAtlas() == "UI-HUD-Minimap-Frame-Cycle" then
                        ApplyTint(region, on, r, g, b)
                    end
                end
            end
        end
    end

    -- Round minimap buttons that other addons make through LibDBIcon
    -- (LibDBIcon10_BugSack and so on). Only the gold ring (.border) is tinted.
    if Minimap and Minimap.GetChildren then
        for _, child in ipairs({ Minimap:GetChildren() }) do
            local name = child.GetName and child:GetName()
            if name and string.find(name, "^LibDBIcon10_") and child.border then
                ApplyTint(child.border, on, r, g, b)
            end
        end
    end
end

-- Class-colored strip in the clear box behind the player's name.
-- Works on its own, whether "Darkened Bars" is on or off.
local CLASS_NAME_SHADE = 0.85   -- 1 = full bright class color, lower = more muted/matte
local CLASS_NAME_HEIGHT = 14     -- height of the strip above the health bar
local classNameBg

function DarkUI:ApplyClassColorFrame()
    local db = ns:GetDB().darkUI
    local container = ResolvePath("PlayerFrame.PlayerFrameContainer")
    local health = PlayerFrame and (PlayerFrame.healthbar or PlayerFrameHealthBar)
    if not (container and health) then return end

    if not db.classColorFrames then
        if classNameBg then classNameBg:Hide() end
        return
    end

    local _, classFile = UnitClass("player")
    local c = classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
    if not c then return end

    if not classNameBg then
        -- Lives on the same frame as the frame art (FrameTexture), on the lowest
        -- layer, so the art's border sits on top and the color only shows
        -- through the clear name box.
        classNameBg = container:CreateTexture(nil, "BACKGROUND", nil, -8)
    end
    local s = CLASS_NAME_SHADE
    classNameBg:SetColorTexture(c.r * s, c.g * s, c.b * s, 1)

    -- Same width as the health bar, sitting right on top of it.
    classNameBg:ClearAllPoints()
    classNameBg:SetPoint("BOTTOMLEFT", health, "TOPLEFT", 0, 0)
    classNameBg:SetPoint("BOTTOMRIGHT", health, "TOPRIGHT", 0, 0)
    classNameBg:SetHeight(CLASS_NAME_HEIGHT)
    classNameBg:Show()
end

function DarkUI:ApplyAll()
    local db = ns:GetDB().darkUI
    if not db then return end

    -- Runs when "Darkened Bars" is off too: everything is set back to its normal look.
    for _, name in ipairs(DARK_TARGETS) do
        local frame = ResolvePath(name)
        if frame then
            DarkenFrame(frame)
        end
    end

    self:ApplyNamedTextures()
    self:ApplyMicroButtons()
    self:ApplyMicroScale()
    self:ApplyBagButtons()
    self:ApplyBuffBorders()
    self:ApplyBarGap()
    self:ApplyGryphons()
    self:ApplyStanceIcons()
    self:ApplyChat()
    self:ApplyMinimapExtras()

    self:ApplyFlatBars()
    self:ApplyClassPortraits()
    self:ApplyActionBarText()
end

function DarkUI:OnEnable()
    self:ApplyGryphons()
    self:ApplyClassColorFrame()
    -- Run once more after the frame has finished its layout, so the width is right.
    C_Timer.After(1, function() DarkUI:ApplyClassColorFrame() end)
    if IsDarkened() then
        self:ApplyAll()
        -- Some addons make their minimap buttons a moment after login; catch those too.
        C_Timer.After(3, function()
            if IsDarkened() then
                DarkUI:ApplyMinimapExtras()
                DarkUI:ApplyChat()
            end
        end)
    end
end

ns:RegisterEvent("PLAYER_REGEN_ENABLED", function()
    if barGapPending then
        DarkUI:ApplyBarGap()
    end
    if microScalePending then
        DarkUI:ApplyMicroScale()
    end
    if microAlignPending then
        DarkUI:ApplyMicroAlign()
    end
end)

-- Buff buttons are created and reused as buffs come and go, so the outlines
-- are refreshed after each aura change (one frame later, after Blizzard's update).
local buffUpdateQueued = false
ns:RegisterEvent("UNIT_AURA", function(_, unit)
    if unit ~= "player" or buffUpdateQueued then return end
    buffUpdateQueued = true
    C_Timer.After(0, function()
        buffUpdateQueued = false
        local db = ns:GetDB()
        if db and db.darkUI then
            DarkUI:ApplyBuffBorders()
        end
    end)
end)

ns:RegisterEvent("ADDON_LOADED", function()
    local db = ns:GetDB()
    if db and db.darkUI and db.darkUI.enabled then
        DarkUI:ApplyAll()
    end
end)