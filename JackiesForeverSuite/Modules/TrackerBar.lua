local addonName, ns = ...
local TrackerBar = {}
ns:RegisterModule("TrackerBar", TrackerBar)

local RANK_THRESHOLDS = {
    750, 1650, 2700, 3900, 5250, 6750, 8400,
    10200, 12150, 14250, 16600, 19100, 21750, 24750,
}

local TEXTURES = {
    Flat = "Interface\\Buttons\\WHITE8X8",
    Blizzard = "Interface\\TargetingFrame\\UI-StatusBar",
    Minimal = "Interface\\RaidFrame\\Raid-Bar-Hp-Fill",
}

-- XP bar colors: dark blue = XP gained, light blue = rested, amber = XP from
-- completed quests (same amber as EasyExperienceBar's default, #FF9600).
local XP_COLORS = {
    gained = { 0.10, 0.27, 0.80, 0.95 },
    rested = { 0.45, 0.75, 1.00, 0.85 },
    quest  = { 1.00, 0.589, 0.00, 1 },
}

local barFrame
local timeThisLevel = 0
-- Session totals live in ns.session (Core/Init.lua), which is saved, kept
-- through /reload and started fresh on each login, so XP/Hour survives a reload.
local function Totals()
    local t = ns.session.tracker
    if type(t) ~= "table" then
        t = { xp = 0, rep = 0, honor = 0, rankPts = 0 }
        ns.session.tracker = t
    end
    return t
end
local lastXP, lastRep, lastHonor, lastRankPts

-- Numbers over 999 get one decimal and a suffix: 3150 -> "3.2k", 1250000 -> "1.3m".
local function ShortNumber(n)
    n = math.floor((tonumber(n) or 0) + 0.5)
    local a = math.abs(n)
    if a < 1000 then return tostring(n) end
    -- Rounded by hand: printf would turn 3150 into "3.1k" (3.15 isn't exact in binary).
    local tenths = math.floor(n / 100 + 0.5)            -- thousands, in tenths
    if math.abs(tenths) < 10000 then return string.format("%.1fk", tenths / 10) end
    return string.format("%.1fm", math.floor(n / 100000 + 0.5) / 10)
end

local function FormatDuration(sec)
    if not sec or sec < 0 or sec == math.huge then return "--" end
    sec = math.floor(sec)
    local d = math.floor(sec / 86400)
    local h = math.floor((sec % 86400) / 3600)
    local m = math.floor((sec % 3600) / 60)
    if d > 0 then
        return string.format("%dd %dh %dm", d, h, m)
    elseif h > 0 then
        return string.format("%dh %dm", h, m)
    end
    return string.format("%dm", m)
end

-- Adding up the XP of every completed quest walks the whole quest log, so the
-- result is kept and only recalculated when the quest log changes (or every
-- 10 seconds as a safety net).
local questXPCache, questXPDirty, questXPStamp = 0, true, 0
local QUEST_XP_MAX_AGE = 10

local function GetCompletedQuestXP()
    local now = GetTime()
    if not questXPDirty and now - questXPStamp < QUEST_XP_MAX_AGE then
        return questXPCache
    end
    questXPDirty, questXPStamp = false, now

    local total = 0
    local numEntries = C_QuestLog.GetNumQuestLogEntries()
    for i = 1, numEntries do
        local info = C_QuestLog.GetInfo(i)
        if info and not info.isHeader and info.questID and C_QuestLog.IsComplete(info.questID) then
            local xp = GetQuestLogRewardXP and GetQuestLogRewardXP(info.questID) or 0
            total = total + (xp or 0)
        end
    end
    questXPCache = total
    return total
end

-- The bar refreshes every second. Walking the whole currency and reputation
-- lists each time is wasted work, so the results are kept until the game says
-- they changed (CURRENCY_DISPLAY_UPDATE, UPDATE_FACTION).
local currencyCache = {}
local factionCache, factionCacheValid = nil, false

local function FindCurrencyByName(target)
    local cached = currencyCache[target]
    if cached ~= nil then return cached or nil end
    if not C_CurrencyInfo or not C_CurrencyInfo.GetCurrencyListSize then return nil end
    local found = false
    local lowerTarget = string.lower(target)
    for i = 1, C_CurrencyInfo.GetCurrencyListSize() do
        local info = C_CurrencyInfo.GetCurrencyListInfo(i)
        if info and not info.isHeader and info.name and string.find(string.lower(info.name), lowerTarget, 1, true) then
            found = info
            break
        end
    end
    currencyCache[target] = found   -- false = looked, not found
    return found or nil
end

local function ReadSelectedFactionData()
    local db = ns:GetDB().tracker
    if not C_Reputation or not C_Reputation.GetNumFactions then return nil end
    local num = C_Reputation.GetNumFactions()
    local firstValid
    for i = 1, num do
        local data = C_Reputation.GetFactionDataByIndex(i)
        if data and not data.isHeader and data.name then
            if not firstValid then firstValid = data end
            if db.selectedFaction == data.name then
                return data
            end
        end
    end
    if firstValid then
        db.selectedFaction = firstValid.name
    end
    return firstValid
end

local function GetSelectedFactionData()
    if not factionCacheValid then
        factionCache = ReadSelectedFactionData()
        factionCacheValid = true
    end
    return factionCache
end

function TrackerBar:CycleFaction()
    local db = ns:GetDB().tracker
    if not C_Reputation or not C_Reputation.GetNumFactions then return end
    local list = {}
    for i = 1, C_Reputation.GetNumFactions() do
        local data = C_Reputation.GetFactionDataByIndex(i)
        if data and not data.isHeader and data.name then
            table.insert(list, data.name)
        end
    end
    if #list == 0 then return end
    local idx = 1
    for i, name in ipairs(list) do
        if name == db.selectedFaction then
            idx = (i % #list) + 1
            break
        end
    end
    db.selectedFaction = list[idx]
    factionCacheValid = false
    ns:Print("Tracking Reputation: " .. db.selectedFaction)
    self:Refresh()
end

function TrackerBar:ResetSession()
    ns.session.sessionStart = GetTime()
    Totals().xp, Totals().rep, Totals().honor, Totals().rankPts = 0, 0, 0, 0
    ns:Print("Tracker session timer reset.")
    self:Refresh()
end

local function BuildBar()
    if barFrame then return barFrame end
    local db = ns:GetDB().tracker

    barFrame = CreateFrame("Frame", "JackiesForeverSuiteTrackerBar", UIParent, "BackdropTemplate")
    barFrame:SetSize(db.width, db.height)
    barFrame:SetPoint(db.point, UIParent, db.relPoint, db.x, db.y)
    barFrame:SetMovable(true)
    barFrame:EnableMouse(true)
    barFrame:RegisterForDrag("LeftButton")
    barFrame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    barFrame:SetBackdropColor(0.06, 0.06, 0.08, 0.85)
    barFrame:SetBackdropBorderColor(0.25, 0.25, 0.30, 1)

    barFrame:SetScript("OnDragStart", function(self)
        if not ns:GetDB().tracker.locked then
            self:StartMoving()
        end
    end)
    barFrame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        local tdb = ns:GetDB().tracker
        tdb.point, tdb.relPoint, tdb.x, tdb.y = p, rp, x, y
    end)
    barFrame:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" then
            local modes = { "XP", "REP", "HONOR", "RANK" }
            local cur = ns:GetDB().tracker.mode
            local nextIdx = 1
            for i, m in ipairs(modes) do
                if m == cur then
                    nextIdx = (i % #modes) + 1
                    break
                end
            end
            ns:GetDB().tracker.mode = modes[nextIdx]
            TrackerBar:Refresh()
        end
    end)

    -- Three-segment bars (Rested in back, Quest in middle, Main in front)
    barFrame.restedBar = CreateFrame("StatusBar", nil, barFrame)
    barFrame.restedBar:SetAllPoints()
    barFrame.restedBar:SetFrameLevel(barFrame:GetFrameLevel() + 1)
    barFrame.restedBar:SetStatusBarColor(unpack(XP_COLORS.rested))

    barFrame.questBar = CreateFrame("StatusBar", nil, barFrame)
    barFrame.questBar:SetAllPoints()
    barFrame.questBar:SetFrameLevel(barFrame:GetFrameLevel() + 2)
    barFrame.questBar:SetStatusBarColor(unpack(XP_COLORS.quest))

    barFrame.mainBar = CreateFrame("StatusBar", nil, barFrame)
    barFrame.mainBar:SetAllPoints()
    barFrame.mainBar:SetFrameLevel(barFrame:GetFrameLevel() + 3)
    barFrame.mainBar:SetStatusBarColor(unpack(XP_COLORS.gained))

    local textLayer = CreateFrame("Frame", nil, barFrame)
    textLayer:SetAllPoints()
    textLayer:SetFrameLevel(barFrame:GetFrameLevel() + 5)

    local function MakeText(anchor, relAnchor, x, y)
        local fs = textLayer:CreateFontString(nil, "OVERLAY")
        fs:SetPoint(anchor, barFrame, relAnchor, x, y)
        return fs
    end

    barFrame.topLeft = MakeText("BOTTOMLEFT", "TOPLEFT", 2, 3)
    barFrame.topRight = MakeText("BOTTOMRIGHT", "TOPRIGHT", -2, 3)
    barFrame.barLeft = MakeText("LEFT", "LEFT", 6, 0)
    barFrame.barCenter = MakeText("CENTER", "CENTER", 0, 0)
    barFrame.barRight = MakeText("RIGHT", "RIGHT", -6, 0)
    local BOTTOM_TEXT_DROP = 7   -- px below the bar; clears the 2px dark outline
    barFrame.bottomLeft = MakeText("TOPLEFT", "BOTTOMLEFT", 2, -BOTTOM_TEXT_DROP)
    barFrame.bottomRight = MakeText("TOPRIGHT", "BOTTOMRIGHT", -2, -BOTTOM_TEXT_DROP)
    -- All seven texts in one list, so they can be restyled together.
    barFrame.texts = {
        barFrame.topLeft, barFrame.topRight, barFrame.barLeft, barFrame.barCenter,
        barFrame.barRight, barFrame.bottomLeft, barFrame.bottomRight,
    }

    -- Dark UI outline and colors (no-op if the Dark UI module isn't loaded).
    if ns.modules.DarkUI and ns.modules.DarkUI.ApplyTrackerBar then
        ns.modules.DarkUI:ApplyTrackerBar()
    end

    return barFrame
end

function TrackerBar:Refresh()
    local db = ns:GetDB().tracker
    local f = BuildBar()

    -- Blizzard XP bar visibility
    -- Uses Blizzard's plain SetShownBase (not its Edit Mode SetShown) so this
    -- doesn't taint the bottom bar layout, and only when the state changes.
    local xpBar = MainStatusTrackingBarContainer
    if xpBar and not ns:IsCombatLocked() then
        local wantShown = not (db.enabled and db.hideBlizzardXP)
        if xpBar:IsShown() ~= wantShown then
            local setShown = xpBar.SetShownBase or xpBar.SetShown
            setShown(xpBar, wantShown)
        end
    end

    if not db.enabled then
        f:Hide()
        return
    end

    local maxLevel = GetMaxLevelForPlayerExpansion and GetMaxLevelForPlayerExpansion() or 60
    local level = UnitLevel("player") or 1
    if level >= maxLevel then
        if db.autoSwitchMaxLevel and db.mode == "XP" then
            db.mode = "HONOR"
        elseif db.autoHideMaxXP and db.mode == "XP" then
            f:Hide()
            return
        end
    end

    f:Show()
    f:SetSize(db.width, db.height)

    -- Textures and fonts only change when the settings do, not every second.
    local tex = TEXTURES[db.texture] or TEXTURES.Flat
    if f.appliedTexture ~= tex then
        f.appliedTexture = tex
        f.restedBar:SetStatusBarTexture(tex)
        f.questBar:SetStatusBarTexture(tex)
        f.mainBar:SetStatusBarTexture(tex)
    end

    local fontKey = db.fontSize .. "|" .. tostring(db.fontOutline)
    if f.appliedFont ~= fontKey then
        f.appliedFont = fontKey
        for _, fs in ipairs(f.texts) do
            fs:SetFont(STANDARD_TEXT_FONT, db.fontSize, db.fontOutline)
        end
    end

    local elapsed = math.max(1, GetTime() - (ns.session.sessionStart or GetTime()))
    local hours = elapsed / 3600

    f.topRight:SetText("Time this session: " .. FormatDuration(elapsed))

    if db.mode == "XP" then
        local cur = UnitXP("player") or 0
        local max = math.max(1, UnitXPMax("player") or 1)
        local rem = math.max(0, max - cur)
        local rested = GetXPExhaustion() or 0
        local questXP = GetCompletedQuestXP()

        f.mainBar:SetStatusBarColor(unpack(XP_COLORS.gained))
        f.mainBar:SetMinMaxValues(0, max)
        f.mainBar:SetValue(cur)

        -- SetStatusBarTexture above resets these layers to white, so recolor every refresh.
        f.questBar:SetStatusBarColor(unpack(XP_COLORS.quest))
        f.restedBar:SetStatusBarColor(unpack(XP_COLORS.rested))

        f.questBar:Show()
        f.questBar:SetMinMaxValues(0, max)
        f.questBar:SetValue(math.min(max, cur + questXP))

        f.restedBar:Show()
        f.restedBar:SetMinMaxValues(0, max)
        f.restedBar:SetValue(math.min(max, cur + rested))

        local curPct = (cur / max) * 100
        local projPct = (math.min(max, cur + questXP) / max) * 100
        local compPct = (questXP / max) * 100
        local restPct = (rested / max) * 100
        local xpPerHour = Totals().xp / hours
        local ttl = xpPerHour > 0 and (rem / xpPerHour) * 3600 or nil

        f.topLeft:SetText("Time this level: " .. FormatDuration(timeThisLevel))
        f.barLeft:SetText("Level " .. level)
        f.barCenter:SetText(string.format("%s / %s (%s)", ShortNumber(cur), ShortNumber(max), ShortNumber(rem)))
        f.barRight:SetText(string.format("%.1f%% (%.1f%%)", curPct, projPct))
        f.bottomLeft:SetText(string.format("Leveling in: %s (%s XP/Hour)", FormatDuration(ttl), ShortNumber(math.floor(xpPerHour))))
        f.bottomRight:SetText(string.format(
            "|cffFF9600Completed: %.1f%%|r - |cff73BFFFRested: %.1f%%|r", compPct, restPct))

    elseif db.mode == "REP" then
        f.questBar:Hide()
        f.restedBar:Hide()
        local data = GetSelectedFactionData()
        if not data then
            -- Clear the text left over from the previous mode.
            for _, fs in ipairs(f.texts) do fs:SetText("") end
            f.topRight:SetText("Time this session: " .. FormatDuration(elapsed))
            f.mainBar:SetValue(0)
            f.barCenter:SetText("No Reputation Faction Found")
            return
        end
        local minV = data.currentReactionThreshold or 0
        local maxV = data.nextReactionThreshold or 1
        local curV = (data.currentStanding or 0) - minV
        local reqV = math.max(1, maxV - minV)
        local remV = math.max(0, reqV - curV)
        local pct = (curV / reqV) * 100
        local repPerHour = Totals().rep / hours
        local ttn = repPerHour > 0 and (remV / repPerHour) * 3600 or nil

        f.mainBar:SetStatusBarColor(0.20, 0.75, 0.35, 0.95)
        f.mainBar:SetMinMaxValues(0, reqV)
        f.mainBar:SetValue(curV)

        local standingLabel = _G["FACTION_STANDING_LABEL" .. (data.reaction or 4)] or "Neutral"
        f.topLeft:SetText(data.name)
        f.barLeft:SetText(standingLabel)
        f.barCenter:SetText(string.format("%s / %s (%s)", ShortNumber(curV), ShortNumber(reqV), ShortNumber(remV)))
        f.barRight:SetText(string.format("%.1f%%", pct))
        f.bottomLeft:SetText(string.format("Next standing: %s (%s Rep/Hour)", FormatDuration(ttn), ShortNumber(math.floor(repPerHour))))
        f.bottomRight:SetText("")

    elseif db.mode == "HONOR" then
        f.questBar:Hide()
        f.restedBar:Hide()
        local honorInfo = FindCurrencyByName("Honor")
        local cur = honorInfo and honorInfo.quantity or 0
        local cap = 25000
        local rem = math.max(0, cap - cur)
        local pct = (cur / cap) * 100
        local hph = Totals().honor / hours

        f.mainBar:SetStatusBarColor(0.85, 0.22, 0.22, 0.95)
        f.mainBar:SetMinMaxValues(0, cap)
        f.mainBar:SetValue(math.min(cap, cur))

        f.topLeft:SetText("Honor Currency (25,000 Cap)")
        f.barLeft:SetText("Honor")
        f.barCenter:SetText(string.format("%s / %s (%s)", ShortNumber(cur), ShortNumber(cap), ShortNumber(rem)))
        f.barRight:SetText(string.format("%.1f%%", pct))
        f.bottomLeft:SetText(string.format("Session: +%s Honor (%s/Hour)", ShortNumber(Totals().honor), ShortNumber(math.floor(hph))))
        f.bottomRight:SetText("")

    elseif db.mode == "RANK" then
        f.questBar:Hide()
        f.restedBar:Hide()
        local rankInfo = FindCurrencyByName("Rank Points")
        local pts = rankInfo and rankInfo.quantity or 0
        local curRank = 0
        local nextThreshold = RANK_THRESHOLDS[1]
        for r, thresh in ipairs(RANK_THRESHOLDS) do
            if pts >= thresh then
                curRank = r
            else
                nextThreshold = thresh
                break
            end
        end
        if curRank >= 14 then nextThreshold = 24750 end
        local prevThreshold = curRank > 0 and RANK_THRESHOLDS[curRank] or 0
        local span = math.max(1, nextThreshold - prevThreshold)
        local curInRank = math.max(0, pts - prevThreshold)
        local rem = math.max(0, nextThreshold - pts)
        local pct = (curInRank / span) * 100
        local rph = Totals().rankPts / hours

        f.mainBar:SetStatusBarColor(0.85, 0.65, 0.15, 0.95)
        f.mainBar:SetMinMaxValues(0, span)
        f.mainBar:SetValue(math.min(span, curInRank))

        f.topLeft:SetText(string.format("PvP Rank %d -> Rank %d", curRank, math.min(14, curRank + 1)))
        f.barLeft:SetText("Rank " .. curRank)
        f.barCenter:SetText(string.format("%s / %s (%s)", ShortNumber(pts), ShortNumber(nextThreshold), ShortNumber(rem)))
        f.barRight:SetText(string.format("%.1f%%", pct))
        f.bottomLeft:SetText(string.format("Rank Points: +%s (%s/Hour)", ShortNumber(Totals().rankPts), ShortNumber(math.floor(rph))))
        f.bottomRight:SetText("Max Rank 14: 24,750")
    end
end

-- Saved settings from before the bigger default (fonts 2x) keep the old small
-- size, so they are upgraded once. New installs already start at the new size.
function TrackerBar:OnInit()
    local db = ns:GetDB().tracker
    if not db.layoutVersion or db.layoutVersion < 2 then
        db.fontSize = math.min(32, (db.fontSize or 11) * 2)
        db.height = math.max(db.height or 20, 30)
        db.width = math.max(db.width or 480, 640)
        db.layoutVersion = 2
    end
    -- Version 3 doubled the font (12 became 24), which was too big.
    -- Version 4 makes it 25% bigger than before instead (12 becomes 15), once.
    if db.layoutVersion < 3 then
        db.fontSize = math.floor((db.fontSize or 12) * 1.25 + 0.5)
        db.layoutVersion = 4
    elseif db.layoutVersion < 4 then
        db.fontSize = math.floor((db.fontSize or 24) / 2 * 1.25 + 0.5)
        db.layoutVersion = 4
    end
end

function TrackerBar:OnEnable()
    -- OnEnable runs after every loading screen. Asking for /played each time
    -- prints the "Total time played" lines to chat every time you zone, so it
    -- is only asked once per game session; level-ups reset the timer below.
    if RequestTimePlayed and not self.askedTimePlayed then
        self.askedTimePlayed = true
        RequestTimePlayed()
    end
    -- Lists may have been empty before the loading screen; read them fresh.
    wipe(currencyCache)
    factionCacheValid = false
    lastXP = UnitXP("player") or 0
    local rep = GetSelectedFactionData()
    lastRep = rep and rep.currentStanding or 0
    local h = FindCurrencyByName("Honor")
    lastHonor = h and h.quantity or 0
    local rp = FindCurrencyByName("Rank Points")
    lastRankPts = rp and rp.quantity or 0

    self:Refresh()

    if not self.ticker then
        self.ticker = C_Timer.NewTicker(1, function()
            timeThisLevel = timeThisLevel + 1
            if barFrame and barFrame:IsShown() then
                TrackerBar:Refresh()
            end
        end)
    end
end

ns:RegisterEvent("TIME_PLAYED_MSG", function(_, totalTime, levelTime)
    timeThisLevel = levelTime or timeThisLevel
end)

-- A new level starts the "Time this level" clock from zero.
ns:RegisterEvent("PLAYER_LEVEL_UP", function()
    timeThisLevel = 0
    questXPDirty = true
end)

-- The completed-quest XP total is recalculated after the quest log changes.
ns:RegisterEvent("QUEST_LOG_UPDATE", function()
    questXPDirty = true
end)

ns:RegisterEvent("PLAYER_XP_UPDATE", function()
    questXPDirty = true
    local cur = UnitXP("player") or 0
    if lastXP and cur > lastXP then
        Totals().xp = Totals().xp + (cur - lastXP)
    end
    lastXP = cur
    TrackerBar:Refresh()
end)

ns:RegisterEvent("UPDATE_FACTION", function()
    factionCacheValid = false
    local data = GetSelectedFactionData()
    if data and data.currentStanding then
        if lastRep and data.currentStanding > lastRep then
            Totals().rep = Totals().rep + (data.currentStanding - lastRep)
        end
        lastRep = data.currentStanding
    end
    TrackerBar:Refresh()
end)

ns:RegisterEvent("CURRENCY_DISPLAY_UPDATE", function()
    wipe(currencyCache)
    local h = FindCurrencyByName("Honor")
    if h and h.quantity then
        if lastHonor and h.quantity > lastHonor then
            Totals().honor = Totals().honor + (h.quantity - lastHonor)
        end
        lastHonor = h.quantity
    end
    local rp = FindCurrencyByName("Rank Points")
    if rp and rp.quantity then
        if lastRankPts and rp.quantity > lastRankPts then
            Totals().rankPts = Totals().rankPts + (rp.quantity - lastRankPts)
        end
        lastRankPts = rp.quantity
    end
    TrackerBar:Refresh()
end)