local addonName, ns = ...
local SwingTimer = {}
ns:RegisterModule("SwingTimer", SwingTimer)

-- Restyles Blizzard's own swing timer bars (main hand, off hand, ranged).
-- Blizzard still runs the timer; only colors and textures change, which
-- never touches combat-protected code. Size and position belong to Edit Mode,
-- so no style here resizes or moves the bar frames themselves.

local MEDIA = "Interface\\AddOns\\" .. addonName .. "\\Media\\"

-- Pictures the styles use (same ones as the cast bar).
local TEX_GRAIN = "Interface\\TargetingFrame\\UI-StatusBar"      -- classic unit frame fill
local TEX_ROUND = MEDIA .. "RoundBar.tga"                       -- rounded bar made for this addon
local TEX_SPARK = "Interface\\CastingBar\\UI-CastingBar-Spark"  -- old UI's glowing spark

-- Look of the "dark" style. Each is r, g, b, alpha (0 to 1).
local BAR_BACKGROUND = { 0.03, 0.03, 0.04, 0.92 }   -- the empty bar: near black
-- The filling part comes from the color wheel on the Swing Timer page
-- (db.swingTimer.color, deep crimson by default).
local function GetFillColor()
    local c = ns:GetDB().swingTimer.color
    if c then return c.r, c.g, c.b end
    return 0.68, 0.16, 0.16
end
-- The frame around the bar follows your Dark UI bar color (the color wheel).
-- This is only used when "Darkened Bars" is off.
local BAR_BORDER     = { 0.10, 0.10, 0.12, 1 }

local function GetBorderColor()
    local dark = ns:GetDB().darkUI
    if dark and dark.enabled and dark.color then
        return dark.color.r, dark.color.g, dark.color.b
    end
    return BAR_BORDER[1], BAR_BORDER[2], BAR_BORDER[3]
end

-- Blizzard's original art, used to put the bar back between styles.
local BLIZZ_BACKGROUND_ATLAS = "ui-swingtimerbar-background"
local BLIZZ_BORDER_ATLAS = "ui-swingtimerbar-frame"
local BLIZZ_PIP_ATLAS = "ui-swingtimerbar-pip"

-- Gap between the bar frame and the fill in the classic and rounded styles.
local INSET = 2

local BAR_NAMES = { "SwingTimerMainHandFrame", "SwingTimerOffHandFrame", "SwingTimerRangedFrame" }

-- Puts every part back to how Blizzard builds it, so each style starts clean.
local function ResetBar(frame)
    local bg, border, bar = frame.Background, frame.Border, frame.StatusBar
    bg:SetAtlas(BLIZZ_BACKGROUND_ATLAS)
    bg:SetVertexColor(1, 1, 1, 1)
    border:SetAtlas(BLIZZ_BORDER_ATLAS)
    border:SetVertexColor(1, 1, 1, 1)

    -- The bar's own anchors are the ones in Blizzard's XML (5 px sideways, 4 px up and down).
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", frame, "TOPLEFT", 5, -4)
    bar:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -5, 4)

    if bar.TypeLabelShadow then bar.TypeLabelShadow:SetAlpha(1) end
    local pip = bar.Pip
    if pip then
        pip:SetAtlas(BLIZZ_PIP_ATLAS, true)
        pip:SetBlendMode("BLEND")
        pip:SetAlpha(1)
    end
end

local function StyleBar(frame, style)
    local bg, border, bar = frame.Background, frame.Border, frame.StatusBar
    if not (bg and border and bar) then return end

    ResetBar(frame)
    local pip = bar.Pip
    local fill = TEX_GRAIN
    local pipAnchor = "RIGHT"

    if style == "dark" then
        bg:SetColorTexture(BAR_BACKGROUND[1], BAR_BACKGROUND[2], BAR_BACKGROUND[3], BAR_BACKGROUND[4])
        local r, g, b = GetBorderColor()
        border:SetVertexColor(r, g, b, 1)

    elseif style == "classic" then
        -- Solid black box, grainy fill and the old UI's spark, like the Classic cast bar.
        bg:SetColorTexture(0, 0, 0, 1)
        border:SetColorTexture(0, 0, 0, 0)
        bar:ClearAllPoints()
        bar:SetPoint("TOPLEFT", frame, "TOPLEFT", INSET, -INSET)
        bar:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -INSET, INSET)
        if bar.TypeLabelShadow then bar.TypeLabelShadow:SetAlpha(0) end
        if pip then
            pip:SetTexture(TEX_SPARK)
            pip:SetTexCoord(0, 1, 0, 1)
            pip:SetBlendMode("ADD")
            pip:SetSize(16, math.max(16, frame:GetHeight() * 2))
        end
        pipAnchor = "CENTER"

    elseif style == "rounded" then
        -- Black rounded back and a smooth rounded fill, like the Rounded cast bar.
        bg:SetTexture(TEX_ROUND)
        bg:SetTexCoord(0, 1, 0, 1)
        bg:SetVertexColor(0, 0, 0, 1)
        border:SetColorTexture(0, 0, 0, 0)
        bar:ClearAllPoints()
        bar:SetPoint("TOPLEFT", frame, "TOPLEFT", INSET, -INSET)
        bar:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -INSET, INSET)
        if bar.TypeLabelShadow then bar.TypeLabelShadow:SetAlpha(0) end
        if pip then pip:SetAlpha(0) end
        fill = TEX_ROUND
    end

    bar:SetStatusBarTexture(fill)
    -- Setting a bar texture resets its color to white, so the color comes after.
    local fr, fg, fb = GetFillColor()
    bar:SetStatusBarColor(fr, fg, fb, 1)

    -- The spark at the end of the fill is anchored to the bar texture; re-anchor
    -- it in case changing the texture moved it.
    local fillTex = bar:GetStatusBarTexture()
    if pip and fillTex then
        pip:ClearAllPoints()
        pip:SetPoint(pipAnchor, fillTex, "RIGHT", 0, 0)
    end
end

-- "Better Swing Timer" off: Blizzard's own look, completely.
local function RestoreBar(frame)
    local bar = frame.StatusBar
    if not (frame.Background and frame.Border and bar) then return end
    ResetBar(frame)
    if frame.barTexture then
        bar:SetStatusBarTexture(frame.barTexture)
    end
    bar:SetStatusBarColor(1, 1, 1, 1)
    local pip, fillTex = bar.Pip, bar:GetStatusBarTexture()
    if pip and fillTex then
        pip:ClearAllPoints()
        pip:SetPoint("RIGHT", fillTex, "RIGHT", 0, 0)
    end
end

function SwingTimer:Apply()
    local db = ns:GetDB().swingTimer
    local style = db.style or "dark"
    for _, name in ipairs(BAR_NAMES) do
        local frame = _G[name]
        if frame then
            if db.darkStyle then
                StyleBar(frame, style)
            else
                RestoreBar(frame)
            end
        end
    end
end

function SwingTimer:OnEnable()
    self:Apply()
end

-- In case Blizzard's swing timer loads after this addon.
ns:RegisterEvent("ADDON_LOADED", function(_, loaded)
    if loaded == "Blizzard_SwingTimer" and ns:GetDB() then
        SwingTimer:Apply()
    end
end)
