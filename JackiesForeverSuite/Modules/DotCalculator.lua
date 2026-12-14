local addonName, ns = ...
local DotCalculator = {}
ns:RegisterModule("DotCalculator", DotCalculator)

-- Estimates how much damage your own damage-over-time effects still have to
-- deal on your target and on enemy nameplates. A shaded block on the health
-- bar shows that amount, and a skull appears when it is enough to kill.
--
-- How the estimate works: the aura API gives the time left on each of your
-- debuffs but not how hard they tick. So the module learns it. Every time one
-- of your DoTs ticks (combat log, SPELL_PERIODIC_DAMAGE from you), it saves the
-- tick damage and the time between ticks for that spell. Estimate = learned
-- tick damage x ticks left. A DoT that has not ticked yet this character is
-- not counted, so the estimate errs low (a skull never lies high from that).
--
-- Everything is event driven. There is no OnUpdate loop. If health, auras or
-- the combat log come back as restricted ("secret") values, the overlay hides.

local MAX_AURAS = 40
local DEFAULT_INTERVAL = 3            -- seconds, until a real interval is seen
local REFRESH_DELAY = 0.1             -- folds bursts of events into one redraw
local SKULL_ICON = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01"
local SKULL_SIZE_TARGET, SKULL_SIZE_PLATE = 18, 14
local SKULL_X, SKULL_Y = 3, 1         -- skull offset from the bar's top right corner
local MIN_SEGMENT = 0.5               -- narrower than this (pixels) is not drawn

local overlays = setmetatable({}, { __mode = "k" })   -- health bar -> its overlay
local plates = {}                     -- unit token -> health bar (enemy nameplates)
local dirty = {}                      -- unit token -> needs a redraw
local lastTick = {}                   -- "destGUID:spellID" -> time of last tick
local pending = false
local playerGUID

local function DB()
    return ns:GetDB().dotCalculator
end

----------------------------------------------------------------------
-- Finding the health bars
----------------------------------------------------------------------
local function Dig(obj, ...)
    for i = 1, select("#", ...) do
        if type(obj) ~= "table" then return nil end
        obj = obj[select(i, ...)]
    end
    return obj
end

local function IsUsableBar(bar)
    if type(bar) ~= "table" or not bar.GetObjectType then return false end
    if bar.IsForbidden and bar:IsForbidden() then return false end
    return true
end

local function FindStatusBar(parent)
    if type(parent) ~= "table" or not parent.GetChildren then return nil end
    for _, child in ipairs({ parent:GetChildren() }) do
        if child.GetObjectType and child:GetObjectType() == "StatusBar" then
            return child
        end
    end
    return nil
end

-- TargetFrameContent.TargetFrameContentMain.HealthBarsContainer.HealthBar comes
-- from Blizzard's TargetFrame.xml; TargetFrameHealthBar is the older global.
local function ResolveTargetBar()
    local bar = Dig(TargetFrame, "TargetFrameContent", "TargetFrameContentMain", "HealthBarsContainer", "HealthBar")
        or TargetFrameHealthBar
    if IsUsableBar(bar) then return bar end
    return nil
end

local function ResolvePlateBar(plate)
    if type(plate) ~= "table" then return nil end
    if plate.IsForbidden and plate:IsForbidden() then return nil end
    local uf = plate.UnitFrame
    if type(uf) ~= "table" then return nil end
    local bar = uf.healthBar
        or Dig(uf, "HealthBarsContainer", "healthBar")
        or Dig(uf, "HealthBarsContainer", "HealthBar")
        or FindStatusBar(uf.HealthBarsContainer)
        or FindStatusBar(uf)
    if IsUsableBar(bar) then return bar end
    return nil
end

----------------------------------------------------------------------
-- Overlay (our own child frame on the health bar; Blizzard's bar is not edited)
----------------------------------------------------------------------
local function GetOverlay(bar)
    local o = overlays[bar]
    if o then return o end

    local frame = CreateFrame("Frame", nil, bar)
    frame:SetAllPoints(bar)
    frame:SetFrameLevel(bar:GetFrameLevel() + 2)

    local shade = frame:CreateTexture(nil, "ARTWORK")
    shade:SetTexture("Interface\\Buttons\\WHITE8X8")
    shade:Hide()

    local skull = frame:CreateTexture(nil, "OVERLAY")
    skull:SetTexture(SKULL_ICON)
    skull:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    skull:Hide()

    o = { frame = frame, shade = shade, skull = skull }
    overlays[bar] = o
    return o
end

local function HideOverlay(bar)
    local o = overlays[bar]
    if o then
        o.shade:Hide()
        o.skull:Hide()
    end
end

local function HideAll()
    for bar in pairs(overlays) do
        HideOverlay(bar)
    end
end

-- health, maxHealth and dot are plain numbers here (checked by the caller).
local function Draw(bar, health, maxHealth, dot, isPlate)
    local db = DB()
    local width = ns:SafeValue(bar:GetWidth())
    if type(width) ~= "number" or width <= 0 then
        HideOverlay(bar)
        return
    end

    local o = GetOverlay(bar)

    -- The block sits at the current-health edge and reaches back toward the
    -- left by the DoT damage, never past either end of the bar.
    local right = math.min(health / maxHealth, 1) * width
    local reach = math.min(dot, health) / maxHealth * width
    local left = math.max(0, right - reach)
    local segment = right - left

    if segment < MIN_SEGMENT then
        o.shade:Hide()
    else
        local c = db.color
        o.shade:ClearAllPoints()
        o.shade:SetPoint("TOPLEFT", o.frame, "TOPLEFT", left, 0)
        o.shade:SetPoint("BOTTOMLEFT", o.frame, "BOTTOMLEFT", left, 0)
        o.shade:SetWidth(segment)
        o.shade:SetVertexColor(c.r, c.g, c.b, db.opacity)
        o.shade:Show()
    end

    if db.showSkull and dot >= health then
        local size = isPlate and SKULL_SIZE_PLATE or SKULL_SIZE_TARGET
        o.skull:SetSize(size, size)
        o.skull:ClearAllPoints()
        o.skull:SetPoint("BOTTOMLEFT", o.frame, "TOPRIGHT", SKULL_X, SKULL_Y)
        o.skull:Show()
    else
        o.skull:Hide()
    end
end

----------------------------------------------------------------------
-- Estimate
----------------------------------------------------------------------
-- Returns the estimated damage still to come from your DoTs on `unit`, or nil
-- when nothing can be read or none of your DoTs on it have a learned tick.
local function EstimateRemaining(unit)
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return nil end
    local db = DB()
    local now = GetTime()
    local total, found = 0, false

    for i = 1, MAX_AURAS do
        local aura = C_UnitAuras.GetAuraDataByIndex(unit, i, "HARMFUL|PLAYER")
        if not aura then break end

        local spellID = ns:SafeValue(aura.spellId)
        local expires = ns:SafeValue(aura.expirationTime)
        local perTick = type(spellID) == "number" and db.ticks[spellID]
        if perTick and type(expires) == "number" then
            local remaining = expires - now
            if remaining > 0 then
                local interval = db.intervals[spellID] or DEFAULT_INTERVAL
                total = total + perTick * math.floor(remaining / interval + 0.5)
                found = true
            end
        end
    end

    if found then return total end
    return nil
end

local function UpdateUnit(unit, bar)
    local db = DB()
    if not db.enabled or not UnitExists(unit) or not ns:SafeValue(UnitCanAttack("player", unit)) then
        HideOverlay(bar)
        return
    end

    local health = ns:SafeValue(UnitHealth(unit))
    local maxHealth = ns:SafeValue(UnitHealthMax(unit))
    if type(health) ~= "number" or type(maxHealth) ~= "number" or maxHealth <= 0 or health <= 0 then
        HideOverlay(bar)
        return
    end

    local dot = EstimateRemaining(unit)
    if not dot or dot <= 0 then
        HideOverlay(bar)
        return
    end

    Draw(bar, health, maxHealth, dot, unit ~= "target")
end

----------------------------------------------------------------------
-- Redraw queue
----------------------------------------------------------------------
local function Flush()
    pending = false
    for unit in pairs(dirty) do
        dirty[unit] = nil
        local bar
        if unit == "target" then
            bar = ResolveTargetBar()
        else
            bar = plates[unit]
        end
        if bar then
            -- A failure on one bar (for example a restricted frame) must not stop the rest.
            pcall(UpdateUnit, unit, bar)
        end
    end
end

local function QueueUnit(unit)
    dirty[unit] = true
    if pending then return end
    pending = true
    C_Timer.After(REFRESH_DELAY, Flush)
end

local function QueueAll()
    dirty.target = true
    for unit in pairs(plates) do
        dirty[unit] = true
    end
    if pending then return end
    pending = true
    C_Timer.After(REFRESH_DELAY, Flush)
end

----------------------------------------------------------------------
-- Learning tick damage from the combat log
----------------------------------------------------------------------
-- The combat log frame is only listening while the module is on, so a raid
-- full of other players' events costs nothing when it is off.
local logFrame = CreateFrame("Frame")

logFrame:SetScript("OnEvent", function()
    if not CombatLogGetCurrentEventInfo then return end
    local ok, _, subEvent, _, sourceGUID, _, _, _, destGUID, _, _, _, spellID, _, _, amount, _, _, _, _, _, critical =
        pcall(CombatLogGetCurrentEventInfo)
    if not ok then return end

    subEvent = ns:SafeValue(subEvent)
    if subEvent ~= "SPELL_PERIODIC_DAMAGE" then return end
    sourceGUID = ns:SafeValue(sourceGUID)
    if not playerGUID or sourceGUID ~= playerGUID then return end

    spellID = ns:SafeValue(spellID)
    amount = ns:SafeValue(amount)
    destGUID = ns:SafeValue(destGUID)
    if type(spellID) ~= "number" or type(amount) ~= "number" or amount <= 0 or not destGUID then return end

    local db = DB()
    -- Crit ticks are skipped so one lucky tick does not inflate the estimate.
    if ns:SafeValue(critical) ~= true then
        db.ticks[spellID] = amount
    end

    local key = destGUID .. ":" .. spellID
    local now = GetTime()
    local previous = lastTick[key]
    lastTick[key] = now
    if previous then
        local gap = now - previous
        if gap >= 0.9 and gap <= 6 then
            db.intervals[spellID] = math.floor(gap * 2 + 0.5) / 2   -- nearest half second
        end
    end

    QueueAll()
end)

-- This client forbids addons from registering COMBAT_LOG_EVENT_UNFILTERED
-- (ADDON_ACTION_FORBIDDEN on every try, even inside pcall), so the module no
-- longer asks for it. Without the log no tick is learned and nothing is drawn.
local function SetLogListening()
    logFrame:UnregisterAllEvents()
end

----------------------------------------------------------------------
-- Module
----------------------------------------------------------------------
function DotCalculator:Apply()
    local db = DB()
    if not db then return end
    playerGUID = UnitGUID("player")
    SetLogListening()
    if db.enabled then
        QueueAll()
    else
        HideAll()
    end
end

function DotCalculator:OnEnable()
    -- Pick up nameplates that were already up (after /reload or a loading screen).
    if C_NamePlate and C_NamePlate.GetNamePlates then
        for _, plate in ipairs(C_NamePlate.GetNamePlates() or {}) do
            local unit = plate.namePlateUnitToken
            local bar = unit and ResolvePlateBar(plate)
            if bar then plates[unit] = bar end
        end
    end
    self:Apply()
end

----------------------------------------------------------------------
-- Events
----------------------------------------------------------------------
local function OnUnitEvent(_, unit)
    -- Health and aura events fire constantly; with the module off there is nothing to draw.
    local db = ns:GetDB() and DB()
    if not (db and db.enabled) then return end
    if unit == "target" or plates[unit] then
        QueueUnit(unit)
    end
end

ns:RegisterEvent("UNIT_HEALTH", OnUnitEvent)
ns:RegisterEvent("UNIT_MAXHEALTH", OnUnitEvent)
ns:RegisterEvent("UNIT_AURA", OnUnitEvent)

ns:RegisterEvent("PLAYER_TARGET_CHANGED", function()
    -- The old target's bar is shared with the new one, so clear before redrawing.
    local bar = ResolveTargetBar()
    if bar then HideOverlay(bar) end
    QueueUnit("target")
end)

ns:RegisterEvent("NAME_PLATE_UNIT_ADDED", function(_, unit)
    if not unit or not C_NamePlate then return end
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    local bar = ResolvePlateBar(plate)
    if bar then
        plates[unit] = bar
        QueueUnit(unit)
    end
end)

ns:RegisterEvent("NAME_PLATE_UNIT_REMOVED", function(_, unit)
    local bar = plates[unit]
    if bar then
        HideOverlay(bar)
        plates[unit] = nil
    end
    dirty[unit] = nil
end)

ns:RegisterEvent("PLAYER_REGEN_ENABLED", function()
    -- Values that were restricted in combat can be read again; also drop old tick timestamps.
    for key in pairs(lastTick) do lastTick[key] = nil end
    QueueAll()
end)

----------------------------------------------------------------------
-- /jfsdot : readout for testing
----------------------------------------------------------------------
SLASH_JFSDOT1 = "/jfsdot"
SlashCmdList["JFSDOT"] = function()
    local db = DB()
    ns:Print("Target health bar: " .. (ResolveTargetBar() and "found" or "NOT found"))

    local plateCount = 0
    for _ in pairs(plates) do plateCount = plateCount + 1 end
    ns:Print("Enemy nameplates with a health bar: " .. plateCount)

    local learned = 0
    for spellID, tick in pairs(db.ticks) do
        learned = learned + 1
        local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(spellID)
        local name = info and info.name or tostring(spellID)
        ns:Print("  " .. name .. ": " .. tick .. " per tick, every " .. (db.intervals[spellID] or DEFAULT_INTERVAL) .. "s")
    end
    if learned == 0 then
        ns:Print("No DoT ticks learned yet. Let one of your DoTs tick on any enemy.")
    end

    local estimate = EstimateRemaining("target")
    local health = ns:SafeValue(UnitHealth("target"))
    ns:Print("Target: DoT estimate " .. (estimate and math.floor(estimate) or "none or unreadable")
        .. ", health " .. (type(health) == "number" and health or "unreadable"))
end
