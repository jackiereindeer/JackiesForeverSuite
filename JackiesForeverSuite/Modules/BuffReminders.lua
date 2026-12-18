local addonName, ns = ...
local BuffReminders = {}
ns:RegisterModule("BuffReminders", BuffReminders)

local buttons = {}   -- reminder icons, one per missing buff, made as needed
local anchor         -- invisible frame the icons line up on
local pendingUpdate = false

local function GetCatalog(classFile)
    return (ns.buffCatalog and ns.buffCatalog[classFile]) or {}
end

-- Catalog entries looked up by name. Built once per class, so checking a buff
-- is a table lookup instead of a walk through the whole list every time.
local entryIndex = {}

local function FindEntry(classFile, name)
    local index = entryIndex[classFile]
    if not index then
        index = {}
        for _, entry in ipairs(GetCatalog(classFile)) do
            index[entry.name] = entry
        end
        entryIndex[classFile] = index
    end
    return index[name]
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

-- Set of every buff name currently on the player. Walking the buff list is
-- refused while auras are secret (in combat); then the set comes back empty
-- and every buff is checked by name instead (HasBuffNamed). Before this, the
-- refusal made the whole check fail and hid every reminder in combat.
local function GetPlayerBuffNames()
    local names = {}
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return names end
    pcall(function()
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
    end)
    return names
end

-- Asks the game directly whether a buff with this name is on the player.
-- Only whether an aura comes back is used, not any of its fields, so this
-- still works if aura details can't be read (for example during combat).
local function HasBuffNamed(name)
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName) then return false end
    local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", name, "HELPFUL")
    return ok and aura ~= nil
end

local function IsActive(have, name, entry)
    if have[name] or HasBuffNamed(name) then return true end
    if entry and entry.alt then
        for _, altName in ipairs(entry.alt) do
            if have[altName] or HasBuffNamed(altName) then return true end
        end
    end
    return false
end

-- Food and Cozy Sleeping Bag buffs, for every class, each switched on by its
-- own setting. They are found by buff name, so every food that gives "Well
-- Fed" counts. Clicking the Well Fed icon eats the food chosen on the Buffs
-- tab (while you have some); otherwise these icons do nothing when clicked.
local EXTRA_BUFFS = {
    { key = "wellFed", name = "Well Fed", icon = "Interface\\Icons\\Spell_Misc_Food" },
    { key = "wellRested", name = "Well-Rested", spellID = 429959, itemID = 211527 },   -- Cozy Sleeping Bag
}

local function ExtraIcon(extra)
    if extra.icon then return extra.icon end
    local info = extra.spellID and C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(extra.spellID)
    if info and info.iconID then return info.iconID end
    local itemIcon = extra.itemID and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(extra.itemID)
    return itemIcon or "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function ItemCount(itemID)
    local count = (C_Item and C_Item.GetItemCount and C_Item.GetItemCount(itemID)) or 0
    return ns:SafeValue(count) or 0
end

local function ItemName(itemID)
    local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)
    return name or ("Item " .. itemID)
end

-- The chosen Well Fed food's item ID, if you have any of it; else nil.
local function ChosenFood(db)
    local id = db.wellFedFood
    if type(id) == "number" and id > 0 and ItemCount(id) > 0 then return id end
    return nil
end

-- Every watched buff that is missing, in list order. Each entry:
-- { name, icon, action, value, label }. action is "spell" (value = spell
-- name), "item" (value = "item:<id>", label = item name) or nil (no click).
-- (This used to stop at the first missing buff, so only one was ever shown.)
local function GetMissingBuffs()
    local db = ns:GetDB().buffReminders
    local _, classFile = UnitClass("player")
    local list = db.classBuffs[classFile] or {}
    local missing = {}

    local have = GetPlayerBuffNames()
    if not have then return missing end

    -- A group is satisfied as soon as any watched member of it is active.
    local groupDone = {}
    for _, name in ipairs(list) do
        local entry = FindEntry(classFile, name)
        if entry and entry.group and IsActive(have, name, entry) then
            groupDone[entry.group] = true
        end
    end

    local groupShown = {}   -- only one reminder per group (one aura, not all of them)
    for _, name in ipairs(list) do
        local entry = FindEntry(classFile, name)
        local skip = false
        if entry then
            skip = (not SpellIsLearned(name)) or (entry.group and groupDone[entry.group]) or false
            if entry.group and groupShown[entry.group] then skip = true end
        end
        if not skip and not IsActive(have, name, entry) then
            local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(name)
            local tex = info and info.iconID or "Interface\\Icons\\INV_Misc_QuestionMark"
            missing[#missing + 1] = { name = name, icon = tex, action = "spell", value = name }
            if entry and entry.group then groupShown[entry.group] = true end
        end
    end

    for _, extra in ipairs(EXTRA_BUFFS) do
        if db[extra.key] and not IsActive(have, extra.name) then
            local buff = { name = extra.name, icon = ExtraIcon(extra) }
            local food = extra.key == "wellFed" and ChosenFood(db)
            if food then
                -- Shows the food you will eat, and clicking eats it.
                buff.icon = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(food)) or buff.icon
                buff.action, buff.value, buff.label = "item", "item:" .. food, ItemName(food)
            end
            missing[#missing + 1] = buff
        end
    end
    return missing
end

-- True if this bag slot's tooltip mentions "well fed" (buff food says it
-- will make you well fed). Tooltips are only read when the food list opens.
local function TooltipSaysWellFed(bag, slot)
    if not (C_TooltipInfo and C_TooltipInfo.GetBagItem) then return false end
    local ok, data = pcall(C_TooltipInfo.GetBagItem, bag, slot)
    if not ok or type(data) ~= "table" or type(data.lines) ~= "table" then return false end
    for _, line in ipairs(data.lines) do
        local text = ns:SafeValue(line.leftText)
        if type(text) == "string" and string.find(string.lower(text), "well fed", 1, true) then
            return true
        end
    end
    return false
end

local CONSUMABLE_CLASS = 0   -- item class ID of consumables (food, drink, potions...)

-- Food in your bags that gives Well Fed, sorted by name. Each: { itemID, name, icon }.
function BuffReminders:GetWellFedFoods()
    local foods, seen = {}, {}
    if not (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemInfo) then
        return foods
    end
    local getInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local id = info and info.itemID
            if id and not seen[id] then
                seen[id] = true
                local classID = getInstant and select(6, getInstant(id))
                if classID == CONSUMABLE_CLASS and TooltipSaysWellFed(bag, slot) then
                    foods[#foods + 1] = { itemID = id, name = info.itemName or ItemName(id), icon = info.iconFileID }
                end
            end
        end
    end
    table.sort(foods, function(a, b) return a.name < b.name end)
    return foods
end

function BuffReminders:GetFoodName(itemID)
    return ItemName(itemID)
end

function BuffReminders:GetFoodIcon(itemID)
    return C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(itemID)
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
    local entry = FindEntry(classFile, name)
    for i = #list, 1, -1 do
        local other = FindEntry(classFile, list[i])
        -- Remove this buff, and when turning it on, any other buff from its
        -- group (you can only keep one aura, one of your blessings, etc.).
        if list[i] == name or (on and entry and entry.group and other and other.group == entry.group) then
            table.remove(list, i)
        end
    end
    if on then
        table.insert(list, name)
    end
end

-- Saved lists from before groups were enforced may hold two buffs from one
-- group; keep only the first of each group.
function BuffReminders:OnInit()
    local db = ns:GetDB().buffReminders
    for classFile, list in pairs(db.classBuffs) do
        local seenGroup = {}
        for i = 1, #list do
            local entry = FindEntry(classFile, list[i])
            if entry and entry.group then
                if seenGroup[entry.group] then
                    list[i] = false
                else
                    seenGroup[entry.group] = true
                end
            end
        end
        for i = #list, 1, -1 do
            if list[i] == false then table.remove(list, i) end
        end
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

-- Space between reminder icons, in pixels.
local ICON_GAP = 8

-- Width of the outline around the icon, in pixels. It is a tinted copy of the icon
-- drawn slightly bigger behind it, so it keeps the icon's rounded corners.
local OUTLINE_THICKNESS = 2
-- How strong the outline color is (1 = the exact Dark UI bar color; the action
-- bars and buff icons use 0.7).
local OUTLINE_STRENGTH = 0.85
-- Outline color when "Darkened Bars" is off (otherwise the Dark UI bar color is used).
local OUTLINE_FALLBACK = { 0.10, 0.10, 0.12 }

local function ApplyOutlineColor(btn)
    local dark = ns:GetDB().darkUI
    local r, g, b = OUTLINE_FALLBACK[1], OUTLINE_FALLBACK[2], OUTLINE_FALLBACK[3]
    if dark and dark.enabled and dark.color then
        r, g, b = dark.color.r * OUTLINE_STRENGTH, dark.color.g * OUTLINE_STRENGTH, dark.color.b * OUTLINE_STRENGTH
    end
    btn.outline:SetVertexColor(r, g, b, 1)
end

-- Recolors every reminder icon's outline. Called when the Dark UI color changes.
-- Only a texture color changes, so this is safe during combat.
function BuffReminders:ApplyOutline()
    for _, btn in ipairs(buttons) do
        ApplyOutlineColor(btn)
    end
end

-- An invisible frame the icons line up on. Shift+dragging any icon moves it.
local function GetAnchor()
    if anchor then return anchor end
    local db = ns:GetDB().buffReminders
    anchor = CreateFrame("Frame", nil, UIParent)
    anchor:SetSize(db.iconSize, db.iconSize)
    anchor:SetPoint(db.point, UIParent, db.relPoint, db.x, db.y)
    anchor:SetMovable(true)
    anchor:SetClampedToScreen(true)
    return anchor
end

-- Makes reminder icon number i (each one casts its own missing buff when clicked).
local function BuildReminderButton(i)
    if buttons[i] then return buttons[i] end
    local db = ns:GetDB().buffReminders

    local btn = CreateFrame("Button", "JackiesForeverSuiteBuffReminder" .. i, GetAnchor(), "SecureActionButtonTemplate")
    btn:SetSize(db.iconSize, db.iconSize)
    btn:EnableMouse(true)
    btn:RegisterForClicks("AnyUp", "AnyDown")
    btn:RegisterForDrag("LeftButton")

    btn:SetAttribute("type", "spell")
    btn:SetAttribute("unit", "player")

    -- Everything you see sits on a plain inner frame, and the pulse animates
    -- that frame. An alpha animation on the button itself would overwrite the
    -- button's alpha every frame, and the button's alpha is the only way to
    -- hide it during combat (see ApplyAlpha).
    local visual = CreateFrame("Frame", nil, btn)
    visual:SetAllPoints()
    btn.visual = visual

    btn.icon = visual:CreateTexture(nil, "ARTWORK")
    btn.icon:SetAllPoints()

    -- Outline: a slightly bigger copy of the icon, tinted dark, drawn behind it.
    -- The icon art has rounded corners, so the outline gets the same rounded shape.
    -- Its color follows the Dark UI bar color (see ApplyOutline).
    local t = OUTLINE_THICKNESS
    btn.outline = visual:CreateTexture(nil, "BACKGROUND", nil, -8)
    btn.outline:SetPoint("TOPLEFT", btn, "TOPLEFT", -t, t)
    btn.outline:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", t, -t)
    btn.outline:SetDesaturated(true)   -- so the tint gives one flat dark color
    ApplyOutlineColor(btn)

    local ag = visual:CreateAnimationGroup()
    ag:SetLooping("BOUNCE")
    local fade = ag:CreateAnimation("Alpha")
    fade:SetFromAlpha(0.35)
    fade:SetToAlpha(0.95)
    fade:SetDuration(0.9)
    ag:Play()

    btn:SetScript("OnDragStart", function()
        if not ns:IsCombatLocked() and IsShiftKeyDown() then
            anchor:StartMoving()
        end
    end)
    btn:SetScript("OnDragStop", function()
        anchor:StopMovingOrSizing()
        local p, _, rp, x, y = anchor:GetPoint()
        local bdb = ns:GetDB().buffReminders
        bdb.point, bdb.relPoint, bdb.x, bdb.y = p, rp, x, y
    end)

    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Missing Buff: " .. (self.missingSpell or ""), 1, 0.82, 0)
        if self.action == "spell" then
            GameTooltip:AddLine("Click to cast on yourself (Shift+Drag to move)", 0.8, 0.8, 0.8)
        elseif self.action == "item" then
            GameTooltip:AddLine("Click to eat " .. (self.actionLabel or "food") .. " (Shift+Drag to move)", 0.8, 0.8, 0.8)
        else
            GameTooltip:AddLine("Shift+Drag to move", 0.8, 0.8, 0.8)
        end
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    btn:Hide()
    buttons[i] = btn
    return btn
end

local function IsDead()
    return UnitIsDeadOrGhost ~= nil and ns:SafeValue(UnitIsDeadOrGhost("player")) == true
end

-- Map IDs of the capital cities, for "Turn Off in Cities". The game's own
-- "resting" flag is not used because it is also on in every inn.
local CITY_MAPS = {
    [1453] = true,   -- Stormwind City
    [1454] = true,   -- Orgrimmar
    [1455] = true,   -- Ironforge
    [1456] = true,   -- Thunder Bluff
    [1457] = true,   -- Darnassus
    [1458] = true,   -- Undercity
}

-- True while the player is in a capital city. If the map can't be read, the
-- answer is no, so reminders are never lost by accident.
local function IsInCity()
    if not (C_Map and C_Map.GetBestMapForUnit) then return false end
    local ok, mapID = pcall(C_Map.GetBestMapForUnit, "player")
    mapID = ok and ns:SafeValue(mapID)
    return mapID and CITY_MAPS[mapID] or false
end

-- Transparency may change during combat (Show and Hide may not). An icon
-- whose buff is no longer missing (put back on mid-fight, or the player died)
-- turns invisible at once; UpdateState hides it for real once combat ends.
-- Reminders that turn invisible during combat (you can't eat in a fight).
local HIDE_IN_COMBAT = { ["Well Fed"] = true }
local inCombat = false   -- set by PLAYER_REGEN_DISABLED / ENABLED below

local function ApplyAlpha(missing)
    local stillMissing = {}
    for _, buff in ipairs(missing) do stillMissing[buff.name] = true end
    for _, btn in ipairs(buttons) do
        local show = btn.missingSpell and stillMissing[btn.missingSpell]
            and not (inCombat and HIDE_IN_COMBAT[btn.missingSpell])
        btn:SetAlpha(show and 1 or 0)
    end
end

function BuffReminders:UpdateState()
    local db = ns:GetDB().buffReminders
    -- No reminders while dead or a ghost, or (if chosen) in a city.
    local missing = {}
    if db.enabled and not IsDead() and not (db.hideInCities and IsInCity()) then
        local ok, list = pcall(GetMissingBuffs)
        if ok and type(list) == "table" then missing = list end
    end

    -- The icons are secure buttons, which can't be shown, hidden or changed
    -- during combat: only their transparency is updated until it ends.
    if ns:IsCombatLocked() then
        pendingUpdate = true
        ApplyAlpha(missing)
        return
    end
    pendingUpdate = false

    -- One icon per missing buff, in a row centered on the anchor.
    local size = db.iconSize
    local total = #missing * size + math.max(0, #missing - 1) * ICON_GAP
    for i, buff in ipairs(missing) do
        local f = BuildReminderButton(i)
        f.missingSpell = buff.name
        f.action, f.actionLabel = buff.action, buff.label
        f.icon:SetTexture(buff.icon)
        f.outline:SetTexture(buff.icon)
        -- Class buffs cast their spell, Well Fed eats the chosen food, the
        -- rest have no click action.
        f:SetAttribute("type", buff.action)
        f:SetAttribute("spell", buff.action == "spell" and buff.value or nil)
        f:SetAttribute("item", buff.action == "item" and buff.value or nil)
        f:ClearAllPoints()
        f:SetPoint("CENTER", GetAnchor(), "CENTER", (i - 1) * (size + ICON_GAP) - total / 2 + size / 2, 0)
        f:Show()
    end
    -- Hide icons left over from buffs that are back up.
    for i = #missing + 1, #buttons do
        buttons[i]:Hide()
    end
    -- After the icons are reassigned, so a reused icon is visible again.
    ApplyAlpha(missing)
end

function BuffReminders:OnEnable()
    self:UpdateState()
end

-- UNIT_AURA can fire many times in a row. The check runs once, a moment after
-- the last one, instead of re-reading every aura each time.
local auraUpdateQueued = false
ns:RegisterEvent("UNIT_AURA", function(_, unit)
    if unit ~= "player" or auraUpdateQueued then return end
    auraUpdateQueued = true
    C_Timer.After(0.15, function()
        auraUpdateQueued = false
        BuffReminders:UpdateState()
    end)
end)

-- Entering or leaving a city. Several of these can fire together, and the map
-- may still be the old one at that instant, so one check runs half a second later.
local zoneUpdateQueued = false
local function OnZoneChange()
    if zoneUpdateQueued then return end
    zoneUpdateQueued = true
    C_Timer.After(0.5, function()
        zoneUpdateQueued = false
        BuffReminders:UpdateState()
    end)
end
ns:RegisterEvent("ZONE_CHANGED_NEW_AREA", OnZoneChange)
ns:RegisterEvent("ZONE_CHANGED", OnZoneChange)
ns:RegisterEvent("ZONE_CHANGED_INDOORS", OnZoneChange)

-- Combat starts: the Well Fed icon turns invisible at once.
ns:RegisterEvent("PLAYER_REGEN_DISABLED", function()
    inCombat = true
    for _, btn in ipairs(buttons) do
        if btn.missingSpell and HIDE_IN_COMBAT[btn.missingSpell] then btn:SetAlpha(0) end
    end
end)

-- Combat ends: always redraw, so an icon hidden for combat comes back.
ns:RegisterEvent("PLAYER_REGEN_ENABLED", function()
    inCombat = false
    BuffReminders:UpdateState()
end)

-- Eating or buying the chosen food changes whether the Well Fed icon can eat it.
ns:RegisterEvent("BAG_UPDATE_DELAYED", function()
    local db = ns:GetDB().buffReminders
    if db.wellFed and (db.wellFedFood or 0) > 0 then
        BuffReminders:UpdateState()
    end
end)

-- Dying, releasing, resurrecting and leaving ghost form.
local function OnLifeChange() BuffReminders:UpdateState() end
ns:RegisterEvent("PLAYER_DEAD", OnLifeChange)
ns:RegisterEvent("PLAYER_ALIVE", OnLifeChange)
ns:RegisterEvent("PLAYER_UNGHOST", OnLifeChange)