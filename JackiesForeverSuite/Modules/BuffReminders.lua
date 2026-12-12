local addonName, ns = ...
local BuffReminders = {}
ns:RegisterModule("BuffReminders", BuffReminders)

local btn
local pendingUpdate = false

local function GetCatalog(classFile)
    return (ns.buffCatalog and ns.buffCatalog[classFile]) or {}
end

local function FindEntry(classFile, name)
    for _, entry in ipairs(GetCatalog(classFile)) do
        if entry.name == name then
            return entry
        end
    end
    return nil
end

local function EnsureList(classFile)
    local db = ns:GetDB().buffReminders
    db.classBuffs[classFile] = db.classBuffs[classFile] or {}
    return db.classBuffs[classFile]
end

-- True if the character can cast this spell. Unlearned spells are never reminded.
local function SpellIsLearned(name)
    if not (C_Spell and C_Spell.GetSpellInfo) then return true end
    return C_Spell.GetSpellInfo(name) ~= nil
end

-- Set of every buff name currently on the player, or nil if auras can't be read.
local function GetPlayerBuffNames()
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return nil end
    local names = {}
    local i = 1
    while true do
        local aura = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
        if not aura then break end
        local name = ns:SafeValue(aura.name)
        if name then
            names[name] = true
        end
        i = i + 1
    end
    return names
end

local function IsActive(have, name, entry)
    if have[name] then return true end
    if entry and entry.alt then
        for _, altName in ipairs(entry.alt) do
            if have[altName] then return true end
        end
    end
    return false
end

local function GetMissingBuff()
    local db = ns:GetDB().buffReminders
    local _, classFile = UnitClass("player")
    local list = db.classBuffs[classFile] or {}

    local have = GetPlayerBuffNames()
    if not have then return nil, nil end

    -- A group is satisfied as soon as any watched member of it is active.
    local groupDone = {}
    for _, name in ipairs(list) do
        local entry = FindEntry(classFile, name)
        if entry and entry.group and IsActive(have, name, entry) then
            groupDone[entry.group] = true
        end
    end

    for _, name in ipairs(list) do
        local entry = FindEntry(classFile, name)
        local skip = false
        if entry then
            skip = (not SpellIsLearned(name)) or (entry.group and groupDone[entry.group]) or false
        end
        if not skip and not IsActive(have, name, entry) then
            local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(name)
            local tex = info and info.iconID or "Interface\\Icons\\INV_Misc_QuestionMark"
            return name, tex
        end
    end
    return nil, nil
end

function BuffReminders:IsLearned(name)
    return SpellIsLearned(name)
end

function BuffReminders:IsWatched(classFile, name)
    for _, watched in ipairs(EnsureList(classFile)) do
        if watched == name then return true end
    end
    return false
end

function BuffReminders:SetWatched(classFile, name, on)
    local list = EnsureList(classFile)
    for i = #list, 1, -1 do
        if list[i] == name then
            table.remove(list, i)
        end
    end
    if on then
        table.insert(list, name)
    end
end

-- Watched buffs that are not in the built-in list (typed in by hand).
function BuffReminders:GetCustom(classFile)
    local custom = {}
    for _, name in ipairs(EnsureList(classFile)) do
        if not FindEntry(classFile, name) then
            table.insert(custom, name)
        end
    end
    return custom
end

function BuffReminders:AddBuff(classFile, name)
    local lower = string.lower(name)
    for _, entry in ipairs(GetCatalog(classFile)) do
        if string.lower(entry.name) == lower then
            self:SetWatched(classFile, entry.name, true)
            return
        end
    end
    if not self:IsWatched(classFile, name) then
        table.insert(EnsureList(classFile), name)
    end
end

function BuffReminders:RemoveLastCustom(classFile)
    local list = EnsureList(classFile)
    for i = #list, 1, -1 do
        if not FindEntry(classFile, list[i]) then
            table.remove(list, i)
            return
        end
    end
end

local function BuildReminderButton()
    if btn then return btn end
    local db = ns:GetDB().buffReminders

    btn = CreateFrame("Button", "JackiesForeverSuiteBuffReminder", UIParent, "SecureActionButtonTemplate")
    btn:SetSize(db.iconSize, db.iconSize)
    btn:SetPoint(db.point, UIParent, db.relPoint, db.x, db.y)
    btn:SetMovable(true)
    btn:EnableMouse(true)
    btn:RegisterForClicks("AnyUp", "AnyDown")
    btn:RegisterForDrag("LeftButton")

    btn:SetAttribute("type", "spell")
    btn:SetAttribute("unit", "player")

    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    btn.icon:SetAllPoints()

    btn.glow = btn:CreateTexture(nil, "OVERLAY")
    -- This texture's visible frame fills only about 58% of the image, so the
    -- image has to be about 1.72x the icon for the frame to line up with it.
    btn.glow:SetPoint("CENTER", btn, "CENTER", 0, 0)
    btn.glow:SetSize(db.iconSize * 1.72, db.iconSize * 1.72)
    btn.glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    btn.glow:SetBlendMode("ADD")
    btn.glow:SetVertexColor(1, 0.85, 0.25, 0.7)

    local ag = btn:CreateAnimationGroup()
    ag:SetLooping("BOUNCE")
    local fade = ag:CreateAnimation("Alpha")
    fade:SetFromAlpha(0.35)
    fade:SetToAlpha(0.95)
    fade:SetDuration(0.9)
    ag:Play()

    btn:SetScript("OnDragStart", function(self)
        if not ns:IsCombatLocked() and IsShiftKeyDown() then
            self:StartMoving()
        end
    end)
    btn:SetScript("OnDragStop", function(self)
        if ns:IsCombatLocked() then return end
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        local bdb = ns:GetDB().buffReminders
        bdb.point, bdb.relPoint, bdb.x, bdb.y = p, rp, x, y
    end)

    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Missing Buff: " .. (self.missingSpell or ""), 1, 0.82, 0)
        GameTooltip:AddLine("Click to cast on yourself (Shift+Drag to move)", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    btn:Hide()
    return btn
end

function BuffReminders:UpdateState()
    if ns:IsCombatLocked() then
        pendingUpdate = true
        return
    end
    pendingUpdate = false

    local db = ns:GetDB().buffReminders
    local f = BuildReminderButton()

    if not db.enabled then
        f:Hide()
        return
    end

    local missingSpell, tex = GetMissingBuff()
    if missingSpell then
        f.missingSpell = missingSpell
        f.icon:SetTexture(tex)
        f:SetAttribute("spell", missingSpell)
        f:Show()
    else
        f:Hide()
    end
end

function BuffReminders:OnEnable()
    self:UpdateState()
end

ns:RegisterEvent("UNIT_AURA", function(_, unit)
    if unit == "player" then
        BuffReminders:UpdateState()
    end
end)

ns:RegisterEvent("PLAYER_REGEN_ENABLED", function()
    if pendingUpdate then
        BuffReminders:UpdateState()
    end
end)