local addonName, ns = ...
local SealReminder = {}
ns:RegisterModule("SealReminder", SealReminder)

-- During combat, shows the chosen seal's icon in the middle of the screen:
--   seal missing             -> full strength, gently pulsing
--   seal in its last seconds -> faint, gently pulsing, until it is recast
--   otherwise                -> nothing
-- Out of combat nothing shows. It is a plain frame, not a button: it can be
-- shown and hidden during combat and never catches mouse clicks.
--
-- How the seal is followed. In combat this client hides every buff from
-- addons (lookups return nothing, the buff list and the details of UNIT_AURA
-- are secret), but your own casts stay readable. So:
--   out of combat: the seal buff itself is read (is it up, when it ends, how long it lasts)
--   in combat:     casting the seal starts it, for the length learned out of combat;
--                  casting another seal ends it; so does its timer running out
--                  (Judgement does not use up the seal in Forever)
--
-- Seal twisting: the settings keep an ordered list of seals (db.seals). Today
-- only the first one is used. A twisting order (this seal, then this one, then
-- this one) would only change WantedSeal below.

local ICON_SIZE = 64
local POS_X, POS_Y = 0, 40          -- offset from the middle of the screen
local WARN_SECONDS = 5              -- the faint icon appears this long before the seal ends
local MISSING_ALPHA = 1
local FADING_ALPHA = 0.45           -- "faint but noticeable"
local PULSE_LOW = 0.55              -- the pulse dips to this share of the alpha above
local PULSE_TIME = 0.7              -- seconds per half pulse
local OUTLINE = 2
local DEFAULT_DURATION = 30         -- seal length until one has been read out of combat

local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

local frame
local inCombat = false
local testing = false               -- /jfsseal show, never saved
local sealUp = false                -- is the chosen seal on you (as far as we know)
local sealEnds                      -- GetTime() when it runs out; nil if unknown or it never ends
local durations = {}                -- seal name -> length in seconds, read out of combat
local warnTimer, endTimer

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------
local function GetDB() return ns:GetDB() and ns:GetDB().sealReminder end

local function IsPaladin()
    local _, classFile = UnitClass("player")
    return classFile == "PALADIN"
end

local function IsLearned(name)
    if not (C_Spell and C_Spell.GetSpellInfo) then return true end
    return C_Spell.GetSpellInfo(name) ~= nil
end

local function SealIcon(name)
    local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(name)
    return (info and info.iconID) or FALLBACK_ICON
end

local function IsSeal(name)
    for _, seal in ipairs(ns.paladinSeals or {}) do
        if seal == name then return true end
    end
    return false
end

-- The seal to remind about. A twisting order would pick the next seal here.
local function WantedSeal(db)
    return db.seals and db.seals[1]
end

local function IsDead()
    return UnitIsDeadOrGhost ~= nil and ns:SafeValue(UnitIsDeadOrGhost("player")) == true
end

----------------------------------------------------------------------
-- Frame
----------------------------------------------------------------------
local function Build()
    frame = CreateFrame("Frame", nil, UIParent)
    frame:SetSize(ICON_SIZE, ICON_SIZE)
    frame:SetPoint("CENTER", UIParent, "CENTER", POS_X, POS_Y)
    frame:SetFrameStrata("HIGH")
    frame:EnableMouse(false)
    frame:Hide()

    -- The pulse runs on this inner frame, so it never fights the alpha we set
    -- on the outer one (an alpha animation overwrites its own frame's alpha).
    local visual = CreateFrame("Frame", nil, frame)
    visual:SetAllPoints()

    frame.outline = visual:CreateTexture(nil, "BACKGROUND")
    frame.outline:SetPoint("TOPLEFT", -OUTLINE, OUTLINE)
    frame.outline:SetPoint("BOTTOMRIGHT", OUTLINE, -OUTLINE)
    frame.outline:SetColorTexture(0, 0, 0, 1)

    frame.icon = visual:CreateTexture(nil, "ARTWORK")
    frame.icon:SetAllPoints()
    frame.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local pulse = visual:CreateAnimationGroup()
    pulse:SetLooping("BOUNCE")
    local fade = pulse:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(PULSE_LOW)
    fade:SetDuration(PULSE_TIME)
    frame.pulse = pulse
end

local function HideIcon()
    if frame then
        frame.pulse:Stop()
        frame:Hide()
    end
end

local function ShowIcon(name, alpha)
    frame.icon:SetTexture(SealIcon(name))
    frame:SetAlpha(alpha)
    frame:Show()
    if not frame.pulse:IsPlaying() then frame.pulse:Play() end
end

-- Shows or hides the icon from what is already known. Reads no auras.
function SealReminder:Refresh()
    local db = GetDB()
    if not db then return end
    if not frame then Build() end

    local name = WantedSeal(db)
    if testing and name then
        ShowIcon(name, MISSING_ALPHA)
        return
    end
    if not (db.enabled and name and inCombat and IsPaladin() and IsLearned(name)) or IsDead() then
        HideIcon()
        return
    end

    if not sealUp then
        ShowIcon(name, MISSING_ALPHA)
    elseif sealEnds and sealEnds - GetTime() <= WARN_SECONDS then
        ShowIcon(name, FADING_ALPHA)
    else
        HideIcon()
    end
end

----------------------------------------------------------------------
-- Following the seal
----------------------------------------------------------------------
-- Two one-shot timers: one for the start of the last seconds, one for the end.
local function ScheduleTimers()
    if warnTimer then warnTimer:Cancel() warnTimer = nil end
    if endTimer then endTimer:Cancel() endTimer = nil end
    if not (sealUp and sealEnds) then return end

    local left = sealEnds - GetTime()
    if left - WARN_SECONDS > 0 then
        warnTimer = C_Timer.NewTimer(left - WARN_SECONDS, function()
            warnTimer = nil
            SealReminder:Refresh()
        end)
    end
    if left > 0 then
        endTimer = C_Timer.NewTimer(left, function()
            endTimer = nil
            sealUp, sealEnds = false, nil
            SealReminder:Refresh()
        end)
    else
        sealUp, sealEnds = false, nil
    end
end

-- Out of combat only: reads the seal buff itself. In combat the lookup
-- returns nothing even when the seal is up, so it is never trusted there.
local function ReadSeal()
    local db = GetDB()
    local name = db and WantedSeal(db)
    if not name or inCombat then return end
    -- Combat can start a moment before PLAYER_REGEN_DISABLED sets inCombat.
    if ns:SafeValue(UnitAffectingCombat("player")) == true or ns:IsCombatLocked() then return end
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName) then return end
    local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", name, "HELPFUL")
    if not ok then return end
    if not aura then
        sealUp, sealEnds = false, nil
        return
    end
    sealUp = true
    local length = ns:SafeValue(aura.duration)
    if type(length) == "number" and length > 0 then durations[name] = length end
    local ends = ns:SafeValue(aura.expirationTime)
    sealEnds = (type(ends) == "number" and ends > 0) and ends or nil
end

local function Update()
    ReadSeal()
    ScheduleTimers()
    SealReminder:Refresh()
end

function SealReminder:Apply()
    Update()
end

function SealReminder:OnEnable()
    inCombat = ns:SafeValue(UnitAffectingCombat("player")) == true
    Update()
end

-- Your own casts are readable in combat (checked in game in session 18).
local function OnCast(spellID)
    if issecretvalue and issecretvalue(spellID) then return end
    local db = GetDB()
    local wanted = db and WantedSeal(db)
    if not wanted then return end
    local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)
    if type(name) ~= "string" then return end

    if name == wanted then
        sealUp = true
        sealEnds = GetTime() + (durations[name] or DEFAULT_DURATION)
    elseif IsSeal(name) then
        -- A new seal replaces the old one. (Judgement does not use up the
        -- seal in Forever, so it changes nothing here.)
        sealUp, sealEnds = false, nil
    else
        return
    end
    ScheduleTimers()
    SealReminder:Refresh()
end

----------------------------------------------------------------------
-- /jfsseal check and /jfsseal show
----------------------------------------------------------------------
function SealReminder:PrintCheck()
    local db = GetDB()
    local name = db and WantedSeal(db)
    if not name then ns:Print("Seal Reminder: no seal chosen.") return end
    ns:Print("Seal Reminder: " .. name .. (IsLearned(name) and "" or " (not learned)")
        .. ", in combat: " .. tostring(inCombat))
    local state = "missing"
    if sealUp then
        state = sealEnds and string.format("up, %.1f s left", sealEnds - GetTime()) or "up, no end time"
    end
    ns:Print("Seal: " .. state .. ", length " .. (durations[name] or DEFAULT_DURATION) .. " s"
        .. (durations[name] and "" or " (default)"))
end

function SealReminder:ToggleTest()
    testing = not testing
    self:Refresh()
    return testing
end

----------------------------------------------------------------------
-- Events
----------------------------------------------------------------------
local pending = false
local function QueueUpdate()
    if pending then return end
    pending = true
    C_Timer.After(0.1, function()
        pending = false
        Update()
    end)
end

local isPaladin
local function PaladinOnly()
    if isPaladin == nil then isPaladin = IsPaladin() end
    return isPaladin
end

-- Out of combat only: in combat the buff can't be read (see ReadSeal).
ns:RegisterEvent("UNIT_AURA", function(_, unit)
    if unit == "player" and not inCombat and PaladinOnly() then QueueUpdate() end
end)
ns:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", function(_, unit, _, spellID)
    if unit == "player" and PaladinOnly() then OnCast(spellID) end
end)
ns:RegisterEvent("PLAYER_REGEN_DISABLED", function()
    inCombat = true
    SealReminder:Refresh()
end)
ns:RegisterEvent("PLAYER_REGEN_ENABLED", function()
    inCombat = false
    Update()
end)
ns:RegisterEvent("PLAYER_DEAD", function()
    sealUp, sealEnds = false, nil
    ScheduleTimers()
    SealReminder:Refresh()
end)
ns:RegisterEvent("PLAYER_ALIVE", QueueUpdate)
ns:RegisterEvent("PLAYER_UNGHOST", QueueUpdate)
ns:RegisterEvent("SPELLS_CHANGED", function() SealReminder:Refresh() end)
