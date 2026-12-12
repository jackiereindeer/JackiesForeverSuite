local addonName, ns = ...
local MacroMaker = {}
ns:RegisterModule("MacroMaker", MacroMaker)

-- Macro names are short in WoW; longer names are cut to this many letters.
local MAX_NAME_LENGTH = 16
-- WoW will not store a macro body longer than this.
local MAX_BODY_LENGTH = 255
-- The question mark icon tells WoW to show the spell's own icon (with #showtooltip).
local AUTO_ICON = "INV_MISC_QUESTIONMARK"

-- Macro types, in the order the page shows them.
-- prefix: put in front of the spell name so our macros are easy to spot and never
--         clash with a macro you made yourself. "@hh" is deliberately not used.
-- filter: which spells the picker lists ("help" = friendly only, nil = every spell).
MacroMaker.TYPES = {
    { key = "mouseover",    label = "Mouseover",    prefix = "@",    filter = "help" },
    { key = "cursor",       label = "Cursor",       prefix = "@c ",  filter = nil },
    { key = "target",       label = "Named Target", prefix = "@t ",  filter = nil },
    { key = "player",       label = "Player",       prefix = "@p ",  filter = nil },
    { key = "startattack",  label = "StartAttack",  prefix = "@sa ", filter = nil },
    { key = "petattack",    label = "PetAttack",    prefix = "@pa ", filter = nil },
    { key = "targettarget", label = "TargetTarget", prefix = "@tt ", filter = nil },
    { key = "helpharm",     label = "Help/Harm",    prefix = "@fh ", filter = nil },
}
local TYPE_BY_KEY = {}
for _, t in ipairs(MacroMaker.TYPES) do TYPE_BY_KEY[t.key] = t end
local COMBO_PREFIX = "@cd "

-- Gear slots the combo window can /use (inventory slot IDs).
MacroMaker.GEAR_SLOTS = {
    { key = "hands",    label = "Hands",     slot = 10 },
    { key = "waist",    label = "Waist",     slot = 6 },
    { key = "trinket1", label = "Trinket 1", slot = 13 },
    { key = "trinket2", label = "Trinket 2", slot = 14 },
}

local function GetMacroLimits()
    local consts = Constants and Constants.MacroConsts
    local maxAccount = (consts and consts.MAX_ACCOUNT_MACROS) or MAX_ACCOUNT_MACROS or 120
    local maxCharacter = (consts and consts.MAX_CHARACTER_MACROS) or MAX_CHARACTER_MACROS or 18
    return maxAccount, maxCharacter
end

----------------------------------------------------------------------
-- Spell list
----------------------------------------------------------------------

-- Every learned, non-passive spell, sorted by name. Each entry:
--   { name, icon, spellID, helpful, harmful, hasRange, ranks }
-- spellID is the highest rank. ranks is nil for a one-rank spell; otherwise a
-- list sorted highest first: { { rank = 4, text = "Rank 4", spellID = n }, ... }
function MacroMaker:GetSpells()
    local list, byName = {}, {}
    if not (C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and C_SpellBook.GetSpellBookItemInfo) then
        return list
    end

    local bank = Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    local spellType = Enum.SpellBookItemType and Enum.SpellBookItemType.Spell

    for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
        local lineInfo = C_SpellBook.GetSpellBookSkillLineInfo(line)
        -- Skip hidden lines and the other specialization's spells.
        if lineInfo and not lineInfo.shouldHide and not lineInfo.offSpecID then
            for slot = lineInfo.itemIndexOffset + 1, lineInfo.itemIndexOffset + lineInfo.numSpellBookItems do
                local item = C_SpellBook.GetSpellBookItemInfo(slot, bank)
                if item and item.itemType == spellType and not item.isPassive and item.spellID and item.name then
                    local entry = byName[item.name]
                    if not entry then
                        entry = { name = item.name, icon = item.iconID, spellID = item.spellID, ranks = {} }
                        byName[item.name] = entry
                        list[#list + 1] = entry
                    end
                    -- subName is the rank text ("Rank 4") on spells that have ranks.
                    local sub = item.subName
                    local number = type(sub) == "string" and tonumber(string.match(sub, "(%d+)"))
                    if number then
                        entry.ranks[#entry.ranks + 1] = { rank = number, text = sub, spellID = item.spellID }
                    end
                end
            end
        end
    end

    for _, entry in ipairs(list) do
        if #entry.ranks > 1 then
            table.sort(entry.ranks, function(a, b) return a.rank > b.rank end)
            entry.spellID = entry.ranks[1].spellID   -- highest rank is the default
        else
            entry.ranks = nil
        end
        if C_Spell then
            if C_Spell.IsSpellHelpful then entry.helpful = C_Spell.IsSpellHelpful(entry.spellID) and true or false end
            if C_Spell.IsSpellHarmful then entry.harmful = C_Spell.IsSpellHarmful(entry.spellID) and true or false end
            if C_Spell.SpellHasRange then entry.hasRange = C_Spell.SpellHasRange(entry.spellID) and true or false end
        end
    end

    table.sort(list, function(a, b) return a.name < b.name end)
    return list
end

-- Cuts a spell list down. mode "help": friendly spells you can cast on someone
-- else (self-only spells like Seals have no range, so they are dropped).
-- mode "harm": hostile spells. Any other mode returns the list unchanged.
function MacroMaker:FilterSpells(spells, mode)
    if mode ~= "help" and mode ~= "harm" then return spells end
    local out = {}
    for _, s in ipairs(spells) do
        if mode == "help" then
            if s.helpful and s.hasRange ~= false then out[#out + 1] = s end
        elseif s.harmful then
            out[#out + 1] = s
        end
    end
    return out
end

-- The spell as it is written in a macro. No rank chosen means the bare name,
-- which WoW casts at your highest rank.
local function CastText(pick)
    if pick.rankText then
        return pick.name .. "(" .. pick.rankText .. ")"
    end
    return pick.name
end
MacroMaker.CastText = function(_, pick) return CastText(pick) end

----------------------------------------------------------------------
-- Targets and global cooldown
----------------------------------------------------------------------

-- Name of the player you are targeting, or nil if you have no player targeted.
-- Cross-realm players get their realm added so the macro finds them.
function MacroMaker:GetTargetName()
    if not (UnitExists("target") and UnitIsPlayer("target")) then return nil end
    local name, realm = UnitName("target")
    if not name then return nil end
    if realm and realm ~= "" then return name .. "-" .. realm end
    return name
end

-- true if the spell is on the global cooldown, false if it is off it,
-- nil if this client gives no way to tell.
function MacroMaker:IsOnGCD(pick)
    local id = pick and pick.spellID
    if not id then return nil end

    local fn = (C_Spell and C_Spell.GetSpellBaseCooldown) or GetSpellBaseCooldown
    if fn then
        -- Returns the spell's own cooldown, then its global cooldown, in milliseconds.
        local ok, _, gcd = pcall(fn, id)
        if ok and type(gcd) == "number" then return gcd > 0 end
    end

    -- Fallback: a spell whose live cooldown is just the short global one.
    if C_Spell and C_Spell.GetSpellCooldown then
        local info = C_Spell.GetSpellCooldown(id)
        local duration = info and ns:SafeValue(info.duration)
        if type(duration) == "number" and duration > 0 then
            return duration <= 2
        end
    end
    return nil
end

----------------------------------------------------------------------
-- Macro text
----------------------------------------------------------------------

-- Builds the macro body. a is the spell pick (helpful spell for Help/Harm), b is
-- the hostile spell pick for Help/Harm only.
-- Returns the body, or nil plus the reason it cannot be built.
function MacroMaker:GetMacroBody(typeKey, a, b)
    if not a then return nil, "Pick a spell first." end
    local spell = CastText(a)

    if typeKey == "mouseover" then
        return "#showtooltip\n/cast [@mouseover,help,nodead][] " .. spell
    elseif typeKey == "cursor" then
        return "#showtooltip\n/cast [@cursor] " .. spell
    elseif typeKey == "target" then
        local who = self:GetTargetName()
        if not who then return nil, "Target a player first." end
        return "#showtooltip\n/cast [@" .. who .. "] " .. spell
    elseif typeKey == "player" then
        return "#showtooltip\n/cast [@player] " .. spell
    elseif typeKey == "startattack" then
        -- #showtooltip is a third line, but without it the button shows a question mark.
        return "#showtooltip\n/startattack\n/cast " .. spell
    elseif typeKey == "petattack" then
        return "#showtooltip\n/petattack\n/cast " .. spell
    elseif typeKey == "targettarget" then
        return "#showtooltip\n/cast [@targettarget] " .. spell
    elseif typeKey == "helpharm" then
        if not b then return nil, "Pick both spells first." end
        return "#showtooltip\n/cast [help,nodead] " .. spell .. "; [harm,nodead] " .. CastText(b)
    end
    return nil, "Unknown macro type."
end

-- Cuts text to at most maxBytes without slicing a multi-byte letter in half
-- (non-English spell names), which would leave broken text.
local function CutAtLetterEdge(text, maxBytes)
    if #text <= maxBytes then return text end
    local cut = maxBytes
    while cut > 0 do
        local nextByte = string.byte(text, cut + 1)
        if nextByte and nextByte >= 128 and nextByte < 192 then
            cut = cut - 1
        else
            break
        end
    end
    return string.sub(text, 1, cut)
end

function MacroMaker:GetMacroName(typeKey, a)
    local t = TYPE_BY_KEY[typeKey]
    local prefix = typeKey == "combo" and COMBO_PREFIX or (t and t.prefix) or "@"
    return CutAtLetterEdge(prefix .. a.name, MAX_NAME_LENGTH)
end

-- Two long spell names can share their first 16 letters, and one spell can have
-- several macros (different ranks or targets). This finds the name to use: the
-- plain one, or the plain one with a digit on the end. A name that already holds
-- the exact same body is reused. Returns the name and the index of the existing
-- macro (0 if none), or nil if every candidate name is taken by different macros.
local function PickMacroName(base, body)
    local short = CutAtLetterEdge(base, MAX_NAME_LENGTH - 1)
    for n = 0, 9 do
        local candidate = (n == 0) and base or (short .. n)
        local index = GetMacroIndexByName and GetMacroIndexByName(candidate) or 0
        if not index or index == 0 then
            return candidate, 0
        end
        local existing = GetMacroInfo and select(3, GetMacroInfo(index))
        if existing == body then
            return candidate, index
        end
    end
    return nil
end

-- Makes (or reuses) a macro with this name and body, then puts it on the cursor,
-- opens the macro window, or leaves it in the list, depending on the settings.
-- Returns true or false, plus a message to show the player.
local function MakeMacro(baseName, body)
    -- WoW does not allow making or picking up macros in combat.
    if ns:IsCombatLocked() then
        return false, "Can't make macros in combat. Try again after the fight."
    end
    if #body > MAX_BODY_LENGTH then
        return false, "Macro is too long (" .. #body .. " of " .. MAX_BODY_LENGTH .. " characters)."
    end

    local db = ns:GetDB().macroMaker
    local maxAccount, maxCharacter = GetMacroLimits()

    local name, index = PickMacroName(baseName, body)
    if not name then
        return false, "Too many macros with similar names. Delete one that starts with " .. baseName .. "."
    end
    local message
    if index and index > 0 then
        message = "Macro " .. name .. " already exists, using it."
    else
        local numAccount, numCharacter = GetNumMacros()
        if db.perCharacter and numCharacter >= maxCharacter then
            return false, "Your character macros are full (" .. maxCharacter .. "). Delete one or switch to Account."
        elseif not db.perCharacter and numAccount >= maxAccount then
            return false, "Your account macros are full (" .. maxAccount .. "). Delete one or switch to Character."
        end

        index = CreateMacro(name, AUTO_ICON, body, db.perCharacter and true or nil)
        if not index or index == 0 then
            return false, "WoW refused to create the macro."
        end
        message = "Created macro " .. name .. "."
    end

    if db.putOnCursor then
        PickupMacro(index)
        message = message .. " It's on your cursor: click an action bar slot to place it."
    else
        message = message .. " It's in your macro list."
    end
    return true, message
end

-- Makes the macro for one of the types above.
function MacroMaker:CreateTypedMacro(typeKey, a, b)
    local body, why = self:GetMacroBody(typeKey, a, b)
    if not body then return false, why end
    return MakeMacro(self:GetMacroName(typeKey, a), body)
end

----------------------------------------------------------------------
-- Cooldown combo
----------------------------------------------------------------------

-- opts: main (spell pick, on the GCD), cooldowns (list of spell picks),
-- gear (list of inventory slot IDs), items (list of item picks from the bags).
-- Everything off the global cooldown goes first, the main spell last.
function MacroMaker:GetComboBody(opts)
    if not opts.main then return nil, "Pick an ability first." end
    local lines = { "#showtooltip " .. CastText(opts.main) }
    for _, pick in ipairs(opts.cooldowns or {}) do
        lines[#lines + 1] = "/cast " .. CastText(pick)
    end
    for _, slot in ipairs(opts.gear or {}) do
        lines[#lines + 1] = "/use " .. slot
    end
    for _, item in ipairs(opts.items or {}) do
        lines[#lines + 1] = "/use " .. item.name
    end
    lines[#lines + 1] = "/cast " .. CastText(opts.main)
    return table.concat(lines, "\n")
end

-- Usable items in your bags (anything with a use effect: potions, food,
-- trinkets, scrolls), sorted by name. Each entry: { name, icon, itemID }.
function MacroMaker:GetBagItems()
    local list, seen = {}, {}
    if not (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemInfo) then
        return list
    end
    local getSpell = (C_Item and C_Item.GetItemSpell) or GetItemSpell
    local lastBag = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
    for bag = 0, lastBag do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local id = info and ns:SafeValue(info.itemID)
            local name = info and ns:SafeValue(info.itemName)
            if id and name and not seen[id] and getSpell and getSpell(id) then
                seen[id] = true
                list[#list + 1] = { name = name, icon = info.iconFileID, itemID = id }
            end
        end
    end
    table.sort(list, function(x, y) return x.name < y.name end)
    return list
end

-- Looks at every spell in the combo. Two spells on the global cooldown cannot
-- both fire from one button press, so the second one never happens.
-- Returns a warning string, or nil if the combo is fine.
function MacroMaker:CheckGCD(opts)
    local gcdNames = {}
    local all = {}
    if opts.main then all[#all + 1] = opts.main end
    for _, pick in ipairs(opts.cooldowns or {}) do all[#all + 1] = pick end
    for _, pick in ipairs(all) do
        if self:IsOnGCD(pick) then gcdNames[#gcdNames + 1] = pick.name end
    end
    if #gcdNames > 1 then
        return table.concat(gcdNames, " and ") .. " are both on the global cooldown. Only the first will cast."
    end
    return nil
end

function MacroMaker:CreateComboMacro(opts)
    local body, why = self:GetComboBody(opts)
    if not body then return false, why end
    return MakeMacro(self:GetMacroName("combo", opts.main), body)
end
