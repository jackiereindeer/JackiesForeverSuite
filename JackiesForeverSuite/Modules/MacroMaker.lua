local addonName, ns = ...
local MacroMaker = {}
ns:RegisterModule("MacroMaker", MacroMaker)

-- Macro names are short in WoW; longer names are cut to this many letters.
local MAX_NAME_LENGTH = 16
-- Put in front of the spell name so our macros are easy to spot and never
-- clash with a macro you made yourself under the plain spell name.
local NAME_PREFIX = "@"
-- The question mark icon tells WoW to show the spell's own icon (with #showtooltip).
local AUTO_ICON = "INV_MISC_QUESTIONMARK"

local function GetMacroLimits()
    local consts = Constants and Constants.MacroConsts
    local maxAccount = (consts and consts.MAX_ACCOUNT_MACROS) or MAX_ACCOUNT_MACROS or 120
    local maxCharacter = (consts and consts.MAX_CHARACTER_MACROS) or MAX_CHARACTER_MACROS or 18
    return maxAccount, maxCharacter
end

-- Every learned spell you can cast on another friendly player, sorted by name.
-- Each entry: { name = "Holy Light", icon = fileID, spellID = number }.
function MacroMaker:GetHelpfulSpells()
    local list, seen = {}, {}
    if not (C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and C_Spell and C_Spell.IsSpellHelpful) then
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
                -- Helpful AND has a range: self-only spells (Seals, Auras) have no
                -- range, so this keeps only spells you can cast on someone else.
                if item and item.itemType == spellType and not item.isPassive and item.spellID
                    and not seen[item.name] and C_Spell.IsSpellHelpful(item.spellID)
                    and (not C_Spell.SpellHasRange or C_Spell.SpellHasRange(item.spellID)) then
                    seen[item.name] = true
                    list[#list + 1] = { name = item.name, icon = item.iconID, spellID = item.spellID }
                end
            end
        end
    end

    table.sort(list, function(a, b) return a.name < b.name end)
    return list
end

-- The text that goes inside the macro: cast on whoever the mouse is over if
-- they're friendly and alive, otherwise on your normal target.
function MacroMaker:GetMacroBody(spellName)
    return "#showtooltip\n/cast [@mouseover,help,nodead][] " .. spellName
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

function MacroMaker:GetMacroName(spellName)
    return CutAtLetterEdge(NAME_PREFIX .. spellName, MAX_NAME_LENGTH)
end

-- Two long spell names can share their first 16 letters ("Greater Blessing of
-- Kings" and "...of Might"), which would make them the same macro name. This
-- finds the name to use: the plain one, or the plain one with a digit on the
-- end. Returns the name and the index of an existing macro for this spell
-- (0 if there is none yet), or nil if every candidate name is taken by other macros.
local function PickMacroName(self, spellName)
    local base = self:GetMacroName(spellName)
    local short = CutAtLetterEdge(base, MAX_NAME_LENGTH - 1)
    for n = 0, 9 do
        local candidate = (n == 0) and base or (short .. n)
        local index = GetMacroIndexByName and GetMacroIndexByName(candidate) or 0
        if not index or index == 0 then
            return candidate, 0
        end
        -- A macro with this name exists: it is ours if it casts this spell.
        local body = GetMacroInfo and select(3, GetMacroInfo(index))
        if not body or string.find(body, spellName, 1, true) then
            return candidate, index
        end
    end
    return nil
end

-- Opens Blizzard's macro window with the given macro selected.
local function OpenMacroWindow(index)
    if not ShowMacroFrame then return end
    ShowMacroFrame()
    local frame = MacroFrame
    if not (frame and frame.SelectMacro) then return end

    local maxAccount = GetMacroLimits()
    if index > maxAccount then
        -- Character macros live on the second tab and are numbered after the account ones.
        if frame.ChangeTab then frame:ChangeTab(2) end
        frame:SelectMacro(index - maxAccount, true)
    else
        frame:SelectMacro(index, true)
    end
end

-- Makes (or reuses) the mouseover macro for a spell, then puts it on the cursor
-- or opens the macro window, depending on the settings.
-- Returns true or false, plus a message to show the player.
function MacroMaker:CreateMouseoverMacro(spellName)
    if not spellName or spellName == "" then
        return false, "Pick a spell first."
    end
    -- WoW does not allow making or picking up macros in combat.
    if ns:IsCombatLocked() then
        return false, "Can't make macros in combat. Try again after the fight."
    end

    local db = ns:GetDB().macroMaker
    local body = self:GetMacroBody(spellName)
    local maxAccount, maxCharacter = GetMacroLimits()

    local name, index = PickMacroName(self, spellName)
    if not name then
        return false, "Too many macros with similar names. Delete one that starts with " .. self:GetMacroName(spellName) .. "."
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

    if db.afterCreate == "window" then
        OpenMacroWindow(index)
    else
        PickupMacro(index)
        message = message .. " It's on your cursor: click an action bar slot to place it."
    end
    return true, message
end
