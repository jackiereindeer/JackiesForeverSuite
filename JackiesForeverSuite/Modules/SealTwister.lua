local addonName, ns = ...
local SealTwister = {}
ns:RegisterModule("SealTwister", SealTwister)

-- Shows a small row of icons under the swing timer, one per saved Echo (up to
-- three). The row is our own plain frame, so showing and hiding it is safe in
-- combat. Updates come from events, with no per-frame loop.

local MAX_ICONS = 3
local ICON_SIZE = 22
local ICON_GAP = 4
local GLOW_PAD = 3
local ROW_DROP = 4                  -- gap under the swing timer
local FALLBACK_X, FALLBACK_Y = 0, -150   -- used when the swing timer frame does not exist

local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local TEST_SPELL = "Seal of Righteousness"   -- icon used by the test helper
local RETRIBUTION_INDEX = 3

-- UNCONFIRMED GUESS. These names came from a planning spec and were never
-- checked in this client. Type /jfsseal in game to list your real buff names,
-- then fix this list. The same names double as the "talent learned" check.
local ECHO_NAMES = { "Unsealed Wrath", "Twist of Light" }
local echoSet = {}
for _, name in ipairs(ECHO_NAMES) do echoSet[name] = true end

local GLOW_GOLD = { 1.0, 0.82, 0.2 }
local GLOW_RED = { 0.95, 0.1, 0.1 }
local PULSE_SLOW, PULSE_FAST = 0.6, 0.2   -- seconds per half pulse

local row
local slots = {}
local anchoredTo
local testCount = 0       -- set by /jfsseal test, never saved
local pending = false

----------------------------------------------------------------------
-- Gating
----------------------------------------------------------------------
local function IsRetribution()
    local getSpec = (C_SpecializationInfo and C_SpecializationInfo.GetSpecialization) or GetSpecialization
    if not getSpec then return false end
    return getSpec() == RETRIBUTION_INDEX
end

local function HasEchoTalent()
    if not (C_Spell and C_Spell.GetSpellInfo) then return false end
    for _, name in ipairs(ECHO_NAMES) do
        if C_Spell.GetSpellInfo(name) ~= nil then return true end
    end
    return false
end

local function IsEligible(db)
    local _, classFile = UnitClass("player")
    if classFile ~= "PALADIN" then return false end
    if not db.requireTalent then return true end
    return IsRetribution() and HasEchoTalent()
end

----------------------------------------------------------------------
-- Reading the Echoes
----------------------------------------------------------------------
local function TestIcon()
    local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(TEST_SPELL)
    return (info and info.iconID) or FALLBACK_ICON
end

-- One icon per saved Echo, up to MAX_ICONS. An aura with several stacks counts
-- as that many Echoes.
local function CollectEchoes()
    local icons = {}
    if testCount > 0 then
        local tex = TestIcon()
        for i = 1, testCount do icons[i] = tex end
        return icons
    end
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName) then return icons end

    -- Each Echo is looked up by name. Walking the buff list by index is refused
    -- while auras are secret (in combat) and errored on every aura change.
    -- Buff Reminders uses this same lookup in combat; pcall guards it anyway.
    for _, echoName in ipairs(ECHO_NAMES) do
        local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", echoName, "HELPFUL")
        if ok and aura then
            local stacks = ns:SafeValue(aura.applications)
            if type(stacks) ~= "number" or stacks < 1 then stacks = 1 end
            local tex = ns:SafeValue(aura.icon) or FALLBACK_ICON
            for _ = 1, stacks do
                if #icons < MAX_ICONS then icons[#icons + 1] = tex end
            end
        end
    end
    return icons
end

----------------------------------------------------------------------
-- Frames
----------------------------------------------------------------------
local function BuildRow()
    row = CreateFrame("Frame", nil, UIParent)
    row:SetSize(MAX_ICONS * (ICON_SIZE + ICON_GAP), ICON_SIZE)
    row:SetFrameStrata("MEDIUM")
    row:Hide()

    for i = 1, MAX_ICONS do
        local slot = CreateFrame("Frame", nil, row)
        slot:SetSize(ICON_SIZE, ICON_SIZE)
        slot:SetPoint("LEFT", row, "LEFT", (i - 1) * (ICON_SIZE + ICON_GAP), 0)

        -- The glow is a slightly bigger solid square behind the icon, so only
        -- its edge shows, like a border.
        slot.glow = slot:CreateTexture(nil, "BACKGROUND")
        slot.glow:SetPoint("TOPLEFT", -GLOW_PAD, GLOW_PAD)
        slot.glow:SetPoint("BOTTOMRIGHT", GLOW_PAD, -GLOW_PAD)
        slot.glow:SetColorTexture(GLOW_GOLD[1], GLOW_GOLD[2], GLOW_GOLD[3], 1)
        slot.glow:Hide()

        slot.icon = slot:CreateTexture(nil, "ARTWORK")
        slot.icon:SetAllPoints()
        slot.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

        -- The pulse is an engine animation, not Lua code running every frame.
        slot.pulse = slot.glow:CreateAnimationGroup()
        slot.pulse:SetLooping("BOUNCE")
        slot.pulseAlpha = slot.pulse:CreateAnimation("Alpha")
        slot.pulseAlpha:SetFromAlpha(1)
        slot.pulseAlpha:SetToAlpha(0.3)
        slot.pulseAlpha:SetDuration(PULSE_SLOW)

        slot:Hide()
        slots[i] = slot
    end
end

-- Under the main hand swing bar, left edge. Only re-anchors when the target changes.
local function Anchor()
    local target = _G.SwingTimerMainHandFrame or UIParent
    if anchoredTo == target then return end
    anchoredTo = target
    row:ClearAllPoints()
    if target == UIParent then
        row:SetPoint("CENTER", UIParent, "CENTER", FALLBACK_X, FALLBACK_Y)
    else
        row:SetPoint("TOPLEFT", target, "BOTTOMLEFT", 0, -ROW_DROP)
    end
end

local function SetGlow(slot, on, red)
    if not on then
        slot.pulse:Stop()
        slot.glow:Hide()
        return
    end
    local c = red and GLOW_RED or GLOW_GOLD
    slot.glow:SetColorTexture(c[1], c[2], c[3], 1)
    slot.pulseAlpha:SetDuration(red and PULSE_FAST or PULSE_SLOW)
    slot.glow:Show()
    if not slot.pulse:IsPlaying() then slot.pulse:Play() end
end

function SealTwister:Refresh()
    local db = ns:GetDB() and ns:GetDB().sealTwister
    if not db then return end
    if not row then BuildRow() end

    local show = db.enabled and (testCount > 0 or IsEligible(db))
    local icons = show and CollectEchoes() or {}
    local count = #icons

    if count == 0 then
        row:Hide()
        for _, slot in ipairs(slots) do SetGlow(slot, false) slot:Hide() end
        return
    end

    Anchor()
    local threshold = math.max(1, math.min(MAX_ICONS, db.glowThreshold or MAX_ICONS))
    local glowing = count >= threshold
    for i, slot in ipairs(slots) do
        if icons[i] then
            slot.icon:SetTexture(icons[i])
            slot:Show()
            SetGlow(slot, glowing, db.redFlash)
        else
            SetGlow(slot, false)
            slot:Hide()
        end
    end
    row:Show()
end

SealTwister.Apply = SealTwister.Refresh

function SealTwister:OnEnable()
    self:Refresh()
end

----------------------------------------------------------------------
-- Events
----------------------------------------------------------------------
-- Aura events can come in bursts, so they fold into one refresh.
local function QueueRefresh()
    if pending then return end
    pending = true
    C_Timer.After(0.1, function()
        pending = false
        SealTwister:Refresh()
    end)
end

-- Only Paladins can ever see the row, so other classes skip the aura work
-- (the /jfsseal test still works for them through Refresh).
local isPaladin
ns:RegisterEvent("UNIT_AURA", function(_, unit)
    if unit ~= "player" then return end
    if isPaladin == nil then isPaladin = select(2, UnitClass("player")) == "PALADIN" end
    if isPaladin or testCount > 0 then QueueRefresh() end
end)
ns:RegisterEvent("SPELLS_CHANGED", QueueRefresh)
-- These may not exist in every client; a bad event name must not stop the load.
pcall(ns.RegisterEvent, ns, "PLAYER_TALENT_UPDATE", QueueRefresh)
pcall(ns.RegisterEvent, ns, "PLAYER_SPECIALIZATION_CHANGED", QueueRefresh)
ns:RegisterEvent("ADDON_LOADED", function(_, loaded)
    if loaded == "Blizzard_SwingTimer" then QueueRefresh() end
end)

----------------------------------------------------------------------
-- /jfsseal : find the real aura names, and simulate Echoes
--   /jfsseal          list your current buffs (watched ones are marked)
--   /jfsseal test 2   pretend 2 Echoes are saved (0 turns it off)
--   /jfsseal check    what the Seal Reminder can read (try it in combat)
--   /jfsseal show     show or hide the Seal Reminder icon outside combat
----------------------------------------------------------------------
SLASH_JFSSEAL1 = "/jfsseal"
SlashCmdList["JFSSEAL"] = function(msg)
    local cmd, arg = (msg or ""):match("^(%S*)%s*(%S*)")
    local reminder = ns.modules.SealReminder
    if cmd == "check" and reminder then
        reminder:PrintCheck()
        return
    end
    if cmd == "show" and reminder then
        ns:Print(reminder:ToggleTest() and "Seal Reminder icon shown." or "Seal Reminder icon hidden.")
        return
    end
    if cmd == "test" then
        local n = tonumber(arg) or 0
        testCount = math.max(0, math.min(MAX_ICONS, math.floor(n)))
        SealTwister:Refresh()
        ns:Print(testCount > 0 and ("Seal Twister test: " .. testCount .. " echo(es) shown.") or "Seal Twister test off.")
        return
    end

    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then
        ns:Print("Cannot read auras in this client.")
        return
    end
    ns:Print("Your buffs (watched names are marked *):")
    local i = 1
    while i <= 60 do
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
        if not ok then
            ns:Print("Buffs cannot be read in combat. Try again out of combat.")
            return
        end
        if not aura then break end
        local name = ns:SafeValue(aura.name)
        if name then
            local stacks = ns:SafeValue(aura.applications) or 0
            ns:Print((echoSet[name] and "* " or "  ") .. name .. " x" .. stacks)
        end
        i = i + 1
    end
end
