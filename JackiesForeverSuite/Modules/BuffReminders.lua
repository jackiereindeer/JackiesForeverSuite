local addonName, ns = ...
local BuffReminders = {}
ns:RegisterModule("BuffReminders", BuffReminders)

local btn
local pendingUpdate = false

local function PlayerHasExactBuff(spellName)
    if not C_UnitAuras or not C_UnitAuras.GetAuraDataByIndex then return true end
    local i = 1
    while true do
        local aura = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
        if not aura then break end
        local name = ns:SafeValue(aura.name)
        if name and name == spellName then
            return true
        end
        i = i + 1
    end
    return false
end

local function GetMissingBuff()
    local db = ns:GetDB().buffReminders
    local _, classFile = UnitClass("player")
    local list = db.classBuffs[classFile] or {}
    for _, spellName in ipairs(list) do
        if not PlayerHasExactBuff(spellName) then
            local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(spellName)
            local tex = info and info.iconID or "Interface\\Icons\\INV_Misc_QuestionMark"
            return spellName, tex
        end
    end
    return nil, nil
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
    btn.glow:SetPoint("TOPLEFT", -6, 6)
    btn.glow:SetPoint("BOTTOMRIGHT", 6, -6)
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