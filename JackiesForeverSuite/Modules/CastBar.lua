local addonName, ns = ...
local CastBar = {}
ns:RegisterModule("CastBar", CastBar)

-- Our own spell cast bar for the player. It replaces Blizzard's player cast
-- bar (which stops listening for casts while this one is on) and adds up the
-- whole queue when you craft several items in a row. Four looks, picked on
-- the Swing Timer page (db.castBar.style).

----------------------------------------------------------------------
-- Look. Change these to nudge the design.
----------------------------------------------------------------------
local MEDIA = "Interface\\AddOns\\" .. addonName .. "\\Media\\"
local FONT = STANDARD_TEXT_FONT                  -- Blizzard's game font (Friz Quadrata)
local NAME_SIZE, TIME_SIZE = 13, 10
local INTERRUPT_COLOR = { 0.75, 0.12, 0.12 }     -- fill color when a cast is interrupted
local FADE_TIME = 0.4                            -- seconds the bar takes to fade out
local QUEUE_GAP = 1.5                            -- seconds between crafts that still count as one queue
-- Latency slit: red block at the end of the bar, as wide as your lag.
-- Once the fill reaches it, the cast is done on the server's side and the
-- next spell can be pressed.
local LAG_COLOR = { 1.0, 0.12, 0.12, 0.75 }
local LAG_STALE = 2                              -- ignore a "cast sent" older than this (seconds)
local LAG_TEXT_SIZE = 9                          -- the small "30ms" in the bottom right
local LAG_TEXT_ALPHA = 0.55                      -- how faded it is (0 = invisible, 1 = solid white)

-- Textures. The Interface\\CastingBar and ui-castingbar-* names are the ones
-- Blizzard's own cast bar code uses (classic look and modern look).
local TEX_GRAIN   = "Interface\\TargetingFrame\\UI-StatusBar"     -- classic unit frame fill
local TEX_ROUND   = MEDIA .. "RoundBar.tga"                      -- rounded bar made for this addon
local TEX_FLAT    = "Interface\\Buttons\\WHITE8X8"
local TEX_SPARK   = "Interface\\CastingBar\\UI-CastingBar-Spark" -- old UI's glowing spark

-- Classic: the box frame around the bar, outside to inside.
local CLASSIC_HEIGHT = 38
local CLASSIC_OUTER  = { 0, 0, 0, 1 }            -- 1px black line
local CLASSIC_FRAME  = { 0, 0, 0, 1 }            -- solid black frame (was silver-gray 0.55, 0.55, 0.58)
local CLASSIC_FRAME_SIZE = 2
local CLASSIC_FINISH = { 0.0, 0.80, 0.0 }        -- bar turns green when a cast lands, like the old UI

-- Dark Blizzard: tints over Blizzard's modern cast bar art.
local DARK_BACK_TINT = { 0.35, 0.35, 0.38 }
local DARK_TEXTBOX_TINT = { 0.30, 0.30, 0.33 }
local DARK_FRAME_FALLBACK = { 0.22, 0.22, 0.25 } -- frame color when Darkened Bars is off

local STYLE_WIDTH = 260

----------------------------------------------------------------------
-- Events
----------------------------------------------------------------------
-- Spell cast events our bar listens to (all exist in Blizzard's own cast bar code).
local OUR_EVENTS = {
    "UNIT_SPELLCAST_SENT",   -- you pressed the spell; used to measure lag
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
    "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED",
    "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_CHANNEL_STOP",
}

-- The events Blizzard's player cast bar registers in CastingBarMixin:SetUnit.
-- Unregistering them keeps that bar from ever starting; registering them puts it back.
local BLIZZARD_EVENTS = {
    "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED",
    "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_CHANNEL_STOP",
    "UNIT_SPELLCAST_EMPOWER_START", "UNIT_SPELLCAST_EMPOWER_UPDATE", "UNIT_SPELLCAST_EMPOWER_STOP",
    "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
}

-- Parts of the bar (made once in Build, arranged per style in ApplyStyle).
local frame, statusBar, nameText, timeText, lagText
local back, boxOuter, boxFrame, boxInner     -- background and the classic box
local blizzBorder, blizzTextBox, spark, lagTex
local barWidth = 0       -- width of the fill area in the current style
local sentTime           -- when the last spell was pressed (UNIT_SPELLCAST_SENT)
local lastEnd = 0        -- when the last cast ended
local cast = {}          -- the cast being shown right now
local queue = { total = 0, spell = nil, lastStop = 0 }
local fading, waitingSince = false, nil
local blizzardHidden = false
local currentStyle

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------
local function DB() return ns:GetDB().castBar end

local function GetFillColor()
    local c = DB().color
    return c.r, c.g, c.b
end

-- How many more crafts are queued after the current one (0 when not crafting).
-- Blizzard's crafting window shows this number plus one as the queue size.
local function GetRemainingRecasts()
    if C_TradeSkillUI and C_TradeSkillUI.GetRemainingRecasts then
        local n = ns:SafeValue(C_TradeSkillUI.GetRemainingRecasts())
        if type(n) == "number" and n > 0 then return n end
    end
    return 0
end

-- 100 -> "1:40", 7 -> "0:07"
local function FormatClock(seconds)
    seconds = math.max(0, math.floor(seconds + 0.5))
    return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function ReadCast(isChannel)
    local name, text, startMS, endMS, isTradeSkill, castID, _
    if isChannel then
        name, text, _, startMS, endMS, isTradeSkill = UnitChannelInfo("player")
    else
        name, text, _, startMS, endMS, isTradeSkill, castID = UnitCastingInfo("player")
    end
    name, text = ns:SafeValue(name), ns:SafeValue(text)
    startMS, endMS = ns:SafeValue(startMS), ns:SafeValue(endMS)
    -- Show the display text like Blizzard's bar does. Some spells (quest items:
    -- "Opening - No Text") have an internal name that isn't meant to be shown.
    if type(text) == "string" and text ~= "" then name = text end
    if type(name) == "string" then name = name:gsub("%s*%-%s*No Text$", "") end
    if not (name and startMS and endMS) then return nil end
    return name, startMS / 1000, endMS / 1000, ns:SafeValue(isTradeSkill), ns:SafeValue(castID)
end

local function SetFill(r, g, b)
    statusBar:SetStatusBarColor(r, g, b, 1)
end

local function Tint(tex, c)
    tex:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
end

----------------------------------------------------------------------
-- Styles
----------------------------------------------------------------------
-- Puts every part where the chosen style wants it.
local function ApplyStyle()
    local style = DB().style or "classic"
    currentStyle = style

    -- Start from a clean slate: hide every optional part.
    for _, tex in ipairs({ back, boxOuter, boxFrame, boxInner, blizzBorder, blizzTextBox, spark }) do
        tex:Hide()
        tex:ClearAllPoints()
        tex:SetVertexColor(1, 1, 1, 1)
    end
    statusBar:ClearAllPoints()
    nameText:ClearAllPoints()
    timeText:ClearAllPoints()
    lagText:ClearAllPoints()

    local fill = TEX_GRAIN
    if style == "classic" then
        -- The first version, cleaned up: a solid box frame like the old UI's cast bar.
        frame:SetSize(STYLE_WIDTH, CLASSIC_HEIGHT)
        boxOuter:SetAllPoints(); Tint(boxOuter, CLASSIC_OUTER); boxOuter:Show()
        boxFrame:SetPoint("TOPLEFT", 1, -1); boxFrame:SetPoint("BOTTOMRIGHT", -1, 1)
        Tint(boxFrame, CLASSIC_FRAME); boxFrame:Show()
        local inset = 1 + CLASSIC_FRAME_SIZE
        boxInner:SetPoint("TOPLEFT", inset, -inset); boxInner:SetPoint("BOTTOMRIGHT", -inset, inset)
        Tint(boxInner, { 0, 0, 0, 1 }); boxInner:Show()
        statusBar:SetPoint("TOPLEFT", inset + 1, -(inset + 1))
        statusBar:SetPoint("BOTTOMRIGHT", -(inset + 1), inset + 1)
        barWidth = STYLE_WIDTH - 2 * (inset + 1)
        nameText:SetPoint("CENTER", statusBar, "CENTER", 0, 5)
        timeText:SetPoint("BOTTOM", statusBar, "BOTTOM", 0, 2)
        fill = TEX_GRAIN

    elseif style == "rounded" then
        frame:SetSize(STYLE_WIDTH, 34)
        back:SetTexture(TEX_ROUND); back:SetTexCoord(0, 1, 0, 1)
        back:SetAllPoints(); Tint(back, { 0, 0, 0, 1 }); back:Show()
        statusBar:SetPoint("TOPLEFT", 2, -2)
        statusBar:SetPoint("BOTTOMRIGHT", -2, 2)
        barWidth = STYLE_WIDTH - 4
        nameText:SetPoint("CENTER", statusBar, "CENTER", 0, 5)
        timeText:SetPoint("BOTTOM", statusBar, "BOTTOM", 0, 2)
        fill = TEX_ROUND

    elseif style == "blizzard" then
        -- Blizzard's modern cast bar art, darkened. The frame follows your Dark UI bar color.
        frame:SetSize(STYLE_WIDTH, 34)
        statusBar:SetPoint("TOPLEFT", 3, -3)
        statusBar:SetPoint("TOPRIGHT", -3, -3)
        statusBar:SetHeight(16)
        barWidth = STYLE_WIDTH - 6
        back:SetAtlas("ui-castingbar-background")
        back:SetPoint("TOPLEFT", statusBar, "TOPLEFT", -1, 1)
        back:SetPoint("BOTTOMRIGHT", statusBar, "BOTTOMRIGHT", 1, -1)
        Tint(back, DARK_BACK_TINT); back:Show()
        blizzTextBox:SetAtlas("ui-castingbar-textbox")
        blizzTextBox:SetPoint("TOPLEFT", statusBar, "TOPLEFT", 0, 0)
        blizzTextBox:SetPoint("BOTTOMRIGHT", statusBar, "BOTTOMRIGHT", 0, -14)
        Tint(blizzTextBox, DARK_TEXTBOX_TINT); blizzTextBox:Show()
        blizzBorder:SetAtlas("ui-castingbar-frame")
        blizzBorder:SetPoint("TOPLEFT", statusBar, "TOPLEFT", -2, 2)
        blizzBorder:SetPoint("BOTTOMRIGHT", statusBar, "BOTTOMRIGHT", 2, -2)
        local dark = ns:GetDB().darkUI
        if dark and dark.enabled and dark.color then
            blizzBorder:SetVertexColor(dark.color.r, dark.color.g, dark.color.b, 1)
        else
            Tint(blizzBorder, DARK_FRAME_FALLBACK)
        end
        blizzBorder:Show()
        spark:SetAtlas("ui-castingbar-pip")
        spark:SetBlendMode("BLEND")
        spark:SetSize(8, 20)
        nameText:SetPoint("CENTER", statusBar, "CENTER", 0, 0)
        timeText:SetPoint("TOP", statusBar, "BOTTOM", 0, -2)
        fill = "ui-castingbar-filling-standard"

    else -- "slim": a thin line with the name above and the timer below
        frame:SetSize(STYLE_WIDTH, 42)
        statusBar:SetPoint("LEFT", 1, 0)
        statusBar:SetPoint("RIGHT", -1, 0)
        statusBar:SetHeight(6)
        barWidth = STYLE_WIDTH - 2
        back:SetColorTexture(0, 0, 0, 1)
        back:SetPoint("TOPLEFT", statusBar, "TOPLEFT", -1, 1)
        back:SetPoint("BOTTOMRIGHT", statusBar, "BOTTOMRIGHT", 1, -1)
        back:Show()
        spark:SetTexture(TEX_SPARK); spark:SetTexCoord(0, 1, 0, 1)
        spark:SetBlendMode("ADD")
        spark:SetSize(16, 22)
        nameText:SetPoint("BOTTOM", statusBar, "TOP", 0, 5)
        timeText:SetPoint("TOP", statusBar, "BOTTOM", 0, -5)
        fill = TEX_FLAT
    end

    if style == "classic" then
        spark:SetTexture(TEX_SPARK); spark:SetTexCoord(0, 1, 0, 1)
        spark:SetBlendMode("ADD")
        spark:SetSize(24, (CLASSIC_HEIGHT - 8) * 2)
    end

    -- Setting a bar texture resets its color to white, so the color comes after.
    statusBar:SetStatusBarTexture(fill)
    local barTex = statusBar:GetStatusBarTexture()
    -- Blizzard's fill picture is yellow; take its color out so your Fill Color shows.
    barTex:SetDesaturated(style == "blizzard")
    SetFill(GetFillColor())

    spark:ClearAllPoints()
    spark:SetPoint("CENTER", barTex, "RIGHT", 0, 0)
    nameText:SetWidth(STYLE_WIDTH - 16)

    -- Latency number: inside the bottom right of tall bars, on the timer's
    -- row under thin bars (Dark Blizzard, Slim).
    if style == "classic" or style == "rounded" then
        lagText:SetPoint("BOTTOMRIGHT", statusBar, "BOTTOMRIGHT", -6, 2)
    else
        lagText:SetPoint("TOPRIGHT", statusBar, "BOTTOMRIGHT", -2, -3)
    end
end

local function StyleHasSpark()
    return currentStyle == "classic" or currentStyle == "blizzard" or currentStyle == "slim"
end

-- Draws the latency slit over a share (0 to 1) of the bar: at the end for
-- casts, at the start for channels (they drain from right to left).
local function ShowLag(share, atStart, seconds)
    lagTex:ClearAllPoints()
    if not DB().showLatency or not share or share <= 0 then
        lagTex:Hide()
        lagText:Hide()
        return
    end
    if seconds then
        lagText:SetText(string.format("%dms", math.floor(seconds * 1000 + 0.5)))
        lagText:Show()
    else
        lagText:Hide()
    end
    share = math.min(1, share)
    if currentStyle == "rounded" then
        -- Cut from the rounded picture so the slit keeps the rounded end.
        lagTex:SetTexture(TEX_ROUND)
        if atStart then
            lagTex:SetTexCoord(0, share, 0, 1)
        else
            lagTex:SetTexCoord(1 - share, 1, 0, 1)
        end
    else
        lagTex:SetTexture(TEX_FLAT)
        lagTex:SetTexCoord(0, 1, 0, 1)
    end
    lagTex:SetVertexColor(LAG_COLOR[1], LAG_COLOR[2], LAG_COLOR[3], LAG_COLOR[4])
    local side = atStart and "LEFT" or "RIGHT"
    lagTex:SetPoint("TOP" .. side, statusBar, "TOP" .. side, 0, 0)
    lagTex:SetPoint("BOTTOM" .. side, statusBar, "BOTTOM" .. side, 0, 0)
    lagTex:SetWidth(math.max(1, barWidth * share))
    lagTex:Show()
end

local function UpdateLag()
    if cast.active and cast.lag then
        ShowLag(cast.lag / math.max(0.001, cast.finish - cast.start), cast.channel, cast.lag)
    else
        ShowLag(nil)
    end
end

----------------------------------------------------------------------
-- Drawing
----------------------------------------------------------------------
local function UpdateText(now)
    local duration = cast.finish - cast.start
    local remainingRecasts = cast.tradeSkill and GetRemainingRecasts() or 0

    if cast.tradeSkill and (remainingRecasts > 0 or queue.total > 1) then
        -- Crafting several: show which one this is and the time left for all of them.
        if remainingRecasts + 1 > queue.total then queue.total = remainingRecasts + 1 end
        local index = queue.total - remainingRecasts
        local left = math.max(0, cast.finish - now) + remainingRecasts * duration
        nameText:SetText(string.format("%s  %d/%d", cast.name, index, queue.total))
        timeText:SetText(FormatClock(left))
    elseif cast.channel then
        timeText:SetText(string.format("%.1fs / %.1fs", math.max(0, cast.finish - now), duration))
    else
        timeText:SetText(string.format("%.1fs / %.1fs", math.min(duration, math.max(0, now - cast.start)), duration))
    end
end

-- The bar moves every frame, but the numbers only need to change a few times
-- a second. Rebuilding the text 60 times a second just creates garbage.
local TEXT_INTERVAL = 0.05
local textTimer = TEXT_INTERVAL

-- The bar's range is the cast's length; it only changes when a cast starts or is pushed back.
local function SyncRange()
    statusBar:SetMinMaxValues(0, math.max(0.001, cast.finish - cast.start))
end

local function OnUpdate(self, elapsed)
    local now = GetTime()
    if cast.active then
        local duration = math.max(0.001, cast.finish - cast.start)
        local value
        if cast.channel then
            value = cast.finish - now     -- channels drain
        else
            value = now - cast.start      -- casts fill
        end
        value = math.max(0, math.min(duration, value))
        statusBar:SetValue(value)
        spark:SetShown(StyleHasSpark() and value > 0 and value < duration)
        textTimer = textTimer + elapsed
        if textTimer >= TEXT_INTERVAL then
            textTimer = 0
            UpdateText(now)
        end
    elseif waitingSince then
        -- Between two crafts of one queue: keep the bar up for the next one.
        if now - waitingSince > QUEUE_GAP then
            waitingSince = nil
            fading = true
        end
    elseif fading then
        local a = self:GetAlpha() - elapsed / FADE_TIME
        if a <= 0 then
            fading = false
            self:SetAlpha(1)
            self:Hide()
        else
            self:SetAlpha(a)
        end
    end
end

local function StartCast(isChannel)
    local name, startTime, endTime, isTradeSkill, castID = ReadCast(isChannel)
    if not name then return end

    -- Lag = time from pressing the spell to the cast starting. If the spell was
    -- queued during the previous cast, count from when that cast ended instead.
    local now = GetTime()
    local measured = 0
    if sentTime and now - sentTime < LAG_STALE then
        local prevEnd = cast.active and cast.finish or lastEnd
        measured = math.max(0, now - math.max(sentTime, prevEnd))
    end
    sentTime = nil
    -- This client starts the cast on your screen right away, often in the same
    -- frame as the key press, so "measured" can come out as 0. Your world
    -- latency (the number in Blizzard's network tooltip) is used as the floor.
    local worldLag = 0
    if GetNetStats then
        local _, _, _, latencyWorld = GetNetStats()
        latencyWorld = ns:SafeValue(latencyWorld)
        if type(latencyWorld) == "number" then worldLag = latencyWorld / 1000 end
    end
    local lag = math.max(measured, worldLag)

    if isTradeSkill then
        local remaining = GetRemainingRecasts()
        local sameQueue = (queue.spell == name) and (waitingSince or (now - queue.lastStop) <= QUEUE_GAP)
        if not sameQueue or remaining + 1 > queue.total then
            queue.total = remaining + 1
        end
        queue.spell = name
    else
        queue.total, queue.spell = 0, nil
    end

    cast.active = true
    cast.channel = isChannel
    cast.name = name
    cast.start, cast.finish = startTime, endTime
    cast.tradeSkill = isTradeSkill and true or false
    cast.castID = castID
    cast.lag = lag

    fading, waitingSince = false, nil
    SetFill(GetFillColor())
    SyncRange()
    nameText:SetText(name)
    frame:SetAlpha(1)
    frame:Show()
    textTimer = TEXT_INTERVAL   -- draw the text on this first frame
    OnUpdate(frame, 0)
    UpdateLag()
end

-- Re-read the times after pushback (casts) or a channel update.
local function RefreshTimes(isChannel)
    if not cast.active then return end
    local name, startTime, endTime = ReadCast(isChannel)
    if name then
        cast.start, cast.finish = startTime, endTime
        SyncRange()
        UpdateLag()   -- pushback makes the cast longer, so the slit gets narrower
    end
end

local function EndCast(interrupted)
    if not cast.active then return end
    cast.active = false
    lastEnd = GetTime()
    spark:Hide()
    lagTex:Hide()
    lagText:Hide()
    statusBar:SetMinMaxValues(0, 1)
    statusBar:SetValue(1)
    if interrupted then
        SetFill(INTERRUPT_COLOR[1], INTERRUPT_COLOR[2], INTERRUPT_COLOR[3])
        nameText:SetText(INTERRUPTED or "Interrupted")
        timeText:SetText("")
        queue.total, queue.spell = 0, nil
        fading = true
        return
    end

    if currentStyle == "classic" then
        SetFill(CLASSIC_FINISH[1], CLASSIC_FINISH[2], CLASSIC_FINISH[3])
    end
    if cast.tradeSkill then
        queue.lastStop = GetTime()
        if GetRemainingRecasts() > 0 then
            waitingSince = GetTime()   -- more crafts coming: hold the bar
            return
        end
    end
    timeText:SetText("")
    fading = true
end

----------------------------------------------------------------------
-- Blizzard's player cast bar
----------------------------------------------------------------------
-- Only plain event calls are used on Blizzard's frame: no Show/Hide/SetPoint,
-- which Edit Mode owns (see the Edit Mode taint rule in HANDOFF.md).
local function SetBlizzardBarHidden(hidden)
    local blizz = PlayerCastingBarFrame
    if not blizz then return end
    blizzardHidden = hidden
    for _, e in ipairs(BLIZZARD_EVENTS) do
        if hidden then
            blizz:UnregisterEvent(e)
        else
            blizz:RegisterUnitEvent(e, blizz.unit or "player")
        end
    end
end

----------------------------------------------------------------------
-- Building and moving
----------------------------------------------------------------------
local function SavePosition()
    local point, _, relPoint, x, y = frame:GetPoint(1)
    local db = DB()
    db.point, db.relPoint, db.x, db.y = point, relPoint, x, y
end

local function Build()
    if frame then return end

    frame = CreateFrame("Frame", "JackiesForeverSuiteCastBar", UIParent)
    frame:SetSize(STYLE_WIDTH, CLASSIC_HEIGHT)
    frame:SetFrameStrata("MEDIUM")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePosition()
    end)
    frame:Hide()

    -- Background layers, back to front.
    boxOuter = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
    boxOuter:SetTexture(TEX_FLAT)
    boxFrame = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
    boxFrame:SetTexture(TEX_FLAT)
    boxInner = frame:CreateTexture(nil, "BACKGROUND", nil, -6)
    boxInner:SetTexture(TEX_FLAT)
    blizzTextBox = frame:CreateTexture(nil, "BACKGROUND", nil, -5)
    back = frame:CreateTexture(nil, "BACKGROUND", nil, -4)

    statusBar = CreateFrame("StatusBar", nil, frame)
    statusBar:SetStatusBarTexture(TEX_GRAIN)
    statusBar:SetMinMaxValues(0, 1)
    statusBar:SetValue(0)
    lagTex = statusBar:CreateTexture(nil, "OVERLAY")   -- drawn over the fill
    lagTex:Hide()

    -- Frame art and the spark sit above the fill; text above everything.
    local deco = CreateFrame("Frame", nil, frame)
    deco:SetAllPoints()
    deco:SetFrameLevel(statusBar:GetFrameLevel() + 1)
    blizzBorder = deco:CreateTexture(nil, "ARTWORK")
    spark = deco:CreateTexture(nil, "OVERLAY")

    local textLayer = CreateFrame("Frame", nil, frame)
    textLayer:SetAllPoints()
    textLayer:SetFrameLevel(statusBar:GetFrameLevel() + 2)

    nameText = textLayer:CreateFontString(nil, "OVERLAY")
    nameText:SetFont(FONT, NAME_SIZE, "")
    nameText:SetTextColor(1, 1, 1)
    nameText:SetShadowColor(0, 0, 0, 1)
    nameText:SetShadowOffset(1, -1)
    nameText:SetWordWrap(false)

    timeText = textLayer:CreateFontString(nil, "OVERLAY")
    timeText:SetFont(FONT, TIME_SIZE, "")
    timeText:SetTextColor(1, 1, 1)
    timeText:SetShadowColor(0, 0, 0, 1)
    timeText:SetShadowOffset(1, -1)
    timeText:SetJustifyH("CENTER")

    lagText = textLayer:CreateFontString(nil, "OVERLAY")
    lagText:SetFont(FONT, LAG_TEXT_SIZE, "")
    lagText:SetTextColor(1, 1, 1, LAG_TEXT_ALPHA)
    lagText:SetShadowColor(0, 0, 0, LAG_TEXT_ALPHA)
    lagText:SetShadowOffset(1, -1)
    lagText:SetJustifyH("RIGHT")
    lagText:Hide()

    frame:SetScript("OnUpdate", OnUpdate)
    frame:SetScript("OnEvent", function(_, event, unit, castID)
        castID = ns:SafeValue(castID)
        if event == "UNIT_SPELLCAST_SENT" then
            sentTime = GetTime()
        elseif event == "UNIT_SPELLCAST_START" then
            StartCast(false)
        elseif event == "UNIT_SPELLCAST_CHANNEL_START" then
            StartCast(true)
        elseif event == "UNIT_SPELLCAST_DELAYED" then
            RefreshTimes(false)
        elseif event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
            RefreshTimes(true)
        elseif event == "UNIT_SPELLCAST_STOP" then
            if not cast.channel then EndCast(false) end
        elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then
            if cast.channel then EndCast(false) end
        elseif event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED" then
            -- Pressing another spell mid-cast fires FAILED for that other spell;
            -- only react when it is the cast on the bar.
            if not cast.channel and (castID == nil or cast.castID == nil or castID == cast.castID) then
                EndCast(true)
            end
        end
    end)
end

local function ApplyPosition()
    local db = DB()
    frame:ClearAllPoints()
    frame:SetPoint(db.point or "CENTER", UIParent, db.relPoint or "CENTER", db.x or 0, db.y or -180)
end

-- Unlocked: show a sample bar that can be dragged.
local function ApplyLock()
    local unlocked = DB().unlocked and DB().enabled
    frame:EnableMouse(unlocked and true or false)
    if unlocked then
        cast.active = false
        fading, waitingSince = false, nil
        SetFill(GetFillColor())
        statusBar:SetMinMaxValues(0, 1)
        statusBar:SetValue(0.6)
        spark:SetShown(StyleHasSpark())
        ShowLag(0.08, false, 0.030)   -- sample slit and "30ms"
        nameText:SetText("Spell Name (drag to move)")
        timeText:SetText("0.7s / 3.9s")
        frame:SetAlpha(1)
        frame:Show()
    elseif not cast.active and not fading and not waitingSince then
        frame:Hide()
    end
end

function CastBar:Apply()
    Build()
    local on = DB().enabled
    if on then
        for _, e in ipairs(OUR_EVENTS) do frame:RegisterUnitEvent(e, "player") end
    else
        frame:UnregisterAllEvents()
        cast.active, fading, waitingSince = false, false, nil
        frame:Hide()
    end
    if on ~= blizzardHidden then
        SetBlizzardBarHidden(on)
    end
    ApplyPosition()
    ApplyStyle()
    UpdateLag()   -- the slit's width and shape depend on the style
    ApplyLock()
end

function CastBar:ResetPosition()
    local db = DB()
    db.point, db.relPoint, db.x, db.y = "CENTER", "CENTER", 0, -180
    if frame then ApplyPosition() end
end

function CastBar:OnEnable()
    self:Apply()
    -- Blizzard calls SetUnit again in some cases (it re-registers the events);
    -- turn them back off when ours is on.
    if PlayerCastingBarFrame and PlayerCastingBarFrame.SetUnit and not self.hooked then
        self.hooked = true
        hooksecurefunc(PlayerCastingBarFrame, "SetUnit", function()
            if DB().enabled then
                blizzardHidden = false
                SetBlizzardBarHidden(true)
            end
        end)
    end
    -- Pick up a cast already running (for example after /reload mid-cast).
    if DB().enabled and not DB().unlocked then
        if UnitChannelInfo("player") then StartCast(true)
        elseif UnitCastingInfo("player") then StartCast(false) end
    end
end
