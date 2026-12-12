local addonName, ns = ...
local SwingTimer = {}
ns:RegisterModule("SwingTimer", SwingTimer)

-- Restyles Blizzard's own swing timer bars (main hand, off hand, ranged).
-- Blizzard still runs the timer; only colors and textures change, which
-- never touches combat-protected code.

-- WoW's classic unit frame bar texture: a light grain and sheen instead of a
-- flat color, so the bar reads as part of the game. "Interface\\Buttons\\WHITE8X8"
-- would give the flat, modern look instead.
local BAR_TEX = "Interface\\TargetingFrame\\UI-StatusBar"

-- Look of the dark style. Each is r, g, b, alpha (0 to 1).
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

-- Blizzard's original art, used to put the bar back when the style is off.
local BLIZZ_BACKGROUND_ATLAS = "ui-swingtimerbar-background"
local BLIZZ_BORDER_ATLAS = "ui-swingtimerbar-frame"

local BAR_NAMES = { "SwingTimerMainHandFrame", "SwingTimerOffHandFrame", "SwingTimerRangedFrame" }

local function StyleBar(frame, on)
    local bg, border, bar = frame.Background, frame.Border, frame.StatusBar
    if not (bg and border and bar) then return end

    if on then
        bg:SetColorTexture(BAR_BACKGROUND[1], BAR_BACKGROUND[2], BAR_BACKGROUND[3], BAR_BACKGROUND[4])
        local r, g, b = GetBorderColor()
        border:SetVertexColor(r, g, b, 1)
        bar:SetStatusBarTexture(BAR_TEX)
        -- Setting a bar texture resets its color to white, so the color comes after.
        local fr, fg, fb = GetFillColor()
        bar:SetStatusBarColor(fr, fg, fb, 1)
    else
        bg:SetAtlas(BLIZZ_BACKGROUND_ATLAS)
        border:SetVertexColor(1, 1, 1, 1)
        if frame.barTexture then
            bar:SetStatusBarTexture(frame.barTexture)
        end
        bar:SetStatusBarColor(1, 1, 1, 1)
    end

    -- The spark at the end of the fill is anchored to the bar texture; re-anchor
    -- it in case changing the texture moved it.
    local pip = bar.Pip
    local fill = bar:GetStatusBarTexture()
    if pip and fill then
        pip:ClearAllPoints()
        pip:SetPoint("RIGHT", fill, "RIGHT", 0, 0)
    end
end

function SwingTimer:Apply()
    local on = ns:GetDB().swingTimer.darkStyle
    for _, name in ipairs(BAR_NAMES) do
        local frame = _G[name]
        if frame then
            StyleBar(frame, on)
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
