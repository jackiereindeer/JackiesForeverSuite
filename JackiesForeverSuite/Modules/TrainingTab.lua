local addonName, ns = ...
local TrainingTab = {}
ns:RegisterModule("TrainingTab", TrainingTab)

-- A "Spells I Can Learn" tab for the spellbook. It lists the class trainer spells
-- the player has not learned yet, in three groups by required level, with the
-- cost after the Honored reputation discount.
--
-- Always on, no setting. The panel and the tab are our own plain frames laid
-- over PlayerSpellsFrame.SpellBookFrame. We only read Blizzard's frames and
-- never change them, so nothing here can taint the spellbook. Everything is
-- event driven. There is no OnUpdate loop.
--
-- Spell data lives in Core/TrainingData.lua (see THIRD_PARTY.txt).

local SOON_LEVELS = 2             -- "Coming Soon" reaches this many levels ahead
local HONORED = 6                 -- reaction ID of Honored
local DISCOUNT_PCT = 10
local REFRESH_DELAY = 0.1

local ROW_HEIGHT = 40
local HEADER_HEIGHT = 38
local ICON_SIZE = 30
local SCROLL_STEP = 68

local PAD = 14
local TOP_BAR = 48
local TITLE_INSET = 84            -- clears the round spellbook portrait that sits over the top left
local ROW_GAP = 6
local SECTION_GAP = 18
local FONT_SIZE = 13

-- Palette (same family as the settings window)
local COLOR = {
    bg      = { 0.135, 0.098, 0.078 },
    bar     = { 0.215, 0.140, 0.105 },
    row     = { 0.205, 0.150, 0.118 },
    hover   = { 0.310, 0.210, 0.155 },
    border  = { 0.380, 0.255, 0.190 },
    text    = { 0.980, 0.940, 0.880 },
    muted   = { 0.800, 0.650, 0.520 },
    accent  = { 0.900, 0.500, 0.370 },
    red     = { 0.870, 0.150, 0.200 },
}

local BUCKETS = {
    { key = "now",   title = "Available Now", color = COLOR.accent },
    { key = "soon",  title = "Coming Soon",   color = COLOR.text },
    { key = "later", title = "Later",         color = COLOR.muted },
}

local panel, tabButton, scroll, content, titleText, discountText
local headers, rows = {}, {}
local book
local attached = false
local dirty = true
local pending = false
local levelOverride             -- set by PLAYER_LEVEL_UP, which fires before UnitLevel updates

----------------------------------------------------------------------
-- Small helpers
----------------------------------------------------------------------
local function Color(tbl, a)
    return tbl[1], tbl[2], tbl[3], a or 1
end

local function SetFont(fs, size, flags)
    fs:SetFont(STANDARD_TEXT_FONT, size or FONT_SIZE, flags or "")
end

local function PlayerLevel()
    local level = ns:SafeValue(UnitLevel and UnitLevel("player"))
    if type(level) ~= "number" then level = 1 end
    if levelOverride then
        if levelOverride > level then level = levelOverride else levelOverride = nil end
    end
    return level
end

local function FormatMoney(copper)
    copper = math.floor(tonumber(copper) or 0)
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = "|cffffd700" .. g .. "g|r" end
    if s > 0 then parts[#parts + 1] = "|cffc7c7cf" .. s .. "s|r" end
    if c > 0 or #parts == 0 then parts[#parts + 1] = "|cffeda55f" .. c .. "c|r" end
    return table.concat(parts, " ")
end

----------------------------------------------------------------------
-- Known spells
----------------------------------------------------------------------
local function RawKnown(id)
    local ok, result = pcall(function()
        local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
        if C_SpellBook then
            if C_SpellBook.IsSpellInSpellBook and C_SpellBook.IsSpellInSpellBook(id, bank, false) then return true end
            if C_SpellBook.IsSpellKnown and C_SpellBook.IsSpellKnown(id, bank) then return true end
            return false
        end
        if IsSpellKnown then return IsSpellKnown(id) end
        return false
    end)
    return ok and ns:SafeValue(result) == true
end

-- Builds the lookups for one class: which spell replaces which, and which
-- spells require which. A lower rank counts as learned when a higher rank
-- that needs it is known, even if the spellbook only lists the top rank.
local function BuildLookups(classData)
    local groupOf, requiredBy = {}, {}
    for _, group in ipairs(classData.groups or {}) do
        for index, id in ipairs(group) do
            groupOf[id] = { list = group, index = index }
        end
    end
    for _, spell in ipairs(classData.spells) do
        for _, reqId in ipairs(spell.r or {}) do
            if reqId ~= spell.t then
                requiredBy[reqId] = requiredBy[reqId] or {}
                requiredBy[reqId][#requiredBy[reqId] + 1] = spell.id
            end
        end
    end
    return groupOf, requiredBy
end

local function MakeKnownChecker(groupOf, requiredBy)
    local memo, visiting = {}, {}
    local function known(id)
        if memo[id] ~= nil then return memo[id] end
        if visiting[id] then return false end
        visiting[id] = true
        local result = RawKnown(id)
        if not result and groupOf[id] then
            local group = groupOf[id]
            for index = group.index + 1, #group.list do
                if RawKnown(group.list[index]) then result = true break end
            end
        end
        if not result and requiredBy[id] then
            for _, otherId in ipairs(requiredBy[id]) do
                if known(otherId) then result = true break end
            end
        end
        visiting[id] = nil
        memo[id] = result
        return result
    end
    return known
end

----------------------------------------------------------------------
-- Reputation discount
----------------------------------------------------------------------
local function FactionReaction(factionId)
    local ok, reaction = pcall(function()
        if C_Reputation and C_Reputation.GetFactionDataByID then
            local data = C_Reputation.GetFactionDataByID(factionId)
            if type(data) == "table" then return ns:SafeValue(data.reaction) end
            return nil
        end
        if GetFactionInfoByID then
            local _, _, standing = GetFactionInfoByID(factionId)
            return ns:SafeValue(standing)
        end
    end)
    if ok and type(reaction) == "number" then return reaction end
    return nil
end

-- Best discount over the factions of this class's trainers. Falls back to 0
-- (full price) whenever standing data is missing.
local function BestDiscountPct(class, side)
    local byClass = ns.TrainerFactions and ns.TrainerFactions[class]
    local list = byClass and byClass[side]
    if not list then return 0 end
    for _, factionId in ipairs(list) do
        local reaction = FactionReaction(factionId)
        if reaction and reaction >= HONORED then return DISCOUNT_PCT end
    end
    return 0
end

local function DiscountedCost(cost, pct)
    if pct <= 0 then return cost end
    return math.floor((cost * (100 - pct) + 50) / 100)
end

----------------------------------------------------------------------
-- Spell list
----------------------------------------------------------------------
local function SpellDetails(id)
    local name, icon, rank
    local ok = pcall(function()
        if C_Spell and C_Spell.GetSpellInfo then
            local info = C_Spell.GetSpellInfo(id)
            if type(info) == "table" then
                name, icon = ns:SafeValue(info.name), ns:SafeValue(info.iconID)
            end
        end
        if C_Spell and C_Spell.GetSpellSubtext then
            rank = ns:SafeValue(C_Spell.GetSpellSubtext(id))
        end
    end)
    if not ok or type(name) ~= "string" then
        -- ask the client to load it; SPELL_DATA_LOAD_RESULT refreshes the list
        pcall(function()
            if C_Spell and C_Spell.RequestLoadSpellData then C_Spell.RequestLoadSpellData(id) end
        end)
        return nil
    end
    if type(rank) ~= "string" or rank == "" then rank = nil end
    return name, icon, rank
end

-- Returns { now = {...}, soon = {...}, later = {...} }, and the discount used.
local function BuildLists()
    local lists = { now = {}, soon = {}, later = {} }
    local class = select(2, UnitClass("player"))
    local side = UnitFactionGroup("player")
    local raceId = select(3, UnitRace("player"))
    local classData = ns.TrainingData and class and ns.TrainingData[class]
    if not classData then return lists, 0 end

    local level = PlayerLevel()
    local pct = BestDiscountPct(class, side)
    local groupOf, requiredBy = BuildLookups(classData)
    local known = MakeKnownChecker(groupOf, requiredBy)

    for _, spell in ipairs(classData.spells) do
        local allowed = (spell.f == nil or spell.f == side)
            and (spell.race == nil or spell.race == raceId)
            and (spell.t == nil or known(spell.t))
        if allowed and not known(spell.id) then
            local name, icon, rank = SpellDetails(spell.id)
            if name then
                local bucket = "later"
                if spell.l <= level then
                    bucket = "now"
                elseif spell.l <= level + SOON_LEVELS then
                    bucket = "soon"
                end
                local list = lists[bucket]
                list[#list + 1] = {
                    id = spell.id, name = name, icon = icon, rank = rank, level = spell.l,
                    cost = DiscountedCost(spell.c, pct), baseCost = spell.c,
                }
            end
        end
    end

    for _, list in pairs(lists) do
        table.sort(list, function(a, b)
            if a.level ~= b.level then return a.level < b.level end
            if a.name ~= b.name then return a.name < b.name end
            return a.id < b.id
        end)
    end
    return lists, pct
end

----------------------------------------------------------------------
-- Frames
----------------------------------------------------------------------
local function FlatTexture(parent, layer, color, alpha)
    local tex = parent:CreateTexture(nil, layer or "BACKGROUND")
    tex:SetColorTexture(Color(color, alpha))
    return tex
end

local function Outline(parent, color)
    local edges = {}
    for i = 1, 4 do edges[i] = FlatTexture(parent, "BORDER", color) end
    edges[1]:SetPoint("TOPLEFT"); edges[1]:SetPoint("TOPRIGHT"); edges[1]:SetHeight(1)
    edges[2]:SetPoint("BOTTOMLEFT"); edges[2]:SetPoint("BOTTOMRIGHT"); edges[2]:SetHeight(1)
    edges[3]:SetPoint("TOPLEFT"); edges[3]:SetPoint("BOTTOMLEFT"); edges[3]:SetWidth(1)
    edges[4]:SetPoint("TOPRIGHT"); edges[4]:SetPoint("BOTTOMRIGHT"); edges[4]:SetWidth(1)
end

local function GetHeader(index)
    local header = headers[index]
    if header then return header end
    header = CreateFrame("Frame", nil, content)
    header:SetHeight(HEADER_HEIGHT)
    header.stripe = FlatTexture(header, "ARTWORK", COLOR.red)
    header.stripe:SetPoint("TOPLEFT", 0, -10)
    header.stripe:SetPoint("BOTTOMLEFT", 0, 6)
    header.stripe:SetWidth(3)
    header.text = header:CreateFontString(nil, "OVERLAY")
    SetFont(header.text, 15, "OUTLINE")
    header.text:SetPoint("LEFT", header.stripe, "RIGHT", 10, -2)
    header.total = header:CreateFontString(nil, "OVERLAY")
    SetFont(header.total)
    header.total:SetPoint("RIGHT", header, "RIGHT", -16, -2)
    header.total:SetJustifyH("RIGHT")
    header.line = FlatTexture(header, "ARTWORK", COLOR.border)
    header.line:SetPoint("BOTTOMLEFT", 0, 2)
    header.line:SetPoint("BOTTOMRIGHT", 0, 2)
    header.line:SetHeight(1)
    headers[index] = header
    return header
end

local function ShowSpellTooltip(row)
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    local ok = pcall(function() GameTooltip:SetSpellByID(row.spellId) end)
    if ok then GameTooltip:Show() else GameTooltip:Hide() end
end

local function GetRow(index)
    local row = rows[index]
    if row then return row end
    row = CreateFrame("Frame", nil, content)
    row:SetHeight(ROW_HEIGHT)
    row:EnableMouse(true)
    row.bg = FlatTexture(row, "BACKGROUND", COLOR.row)
    row.bg:SetAllPoints()
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ICON_SIZE, ICON_SIZE)
    row.icon:SetPoint("LEFT", 12, 0)
    row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    row.cost = row:CreateFontString(nil, "OVERLAY")
    SetFont(row.cost)
    row.cost:SetPoint("RIGHT", -16, 0)
    row.cost:SetWidth(120)
    row.cost:SetJustifyH("RIGHT")
    row.level = row:CreateFontString(nil, "OVERLAY")
    SetFont(row.level)
    row.level:SetPoint("RIGHT", row.cost, "LEFT", -24, 0)
    row.level:SetWidth(60)
    row.level:SetJustifyH("RIGHT")
    row.name = row:CreateFontString(nil, "OVERLAY")
    SetFont(row.name)
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 12, 0)
    row.name:SetPoint("RIGHT", row.level, "LEFT", -16, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row:SetScript("OnEnter", function(self)
        self.bg:SetColorTexture(Color(COLOR.hover))
        ShowSpellTooltip(self)
    end)
    row:SetScript("OnLeave", function(self)
        self.bg:SetColorTexture(Color(COLOR.row))
        GameTooltip:Hide()
    end)
    rows[index] = row
    return row
end

local function UpdateScrollRange()
    if not scroll or not content then return end
    local height = scroll:GetHeight() or 0
    local maxScroll = math.max(0, content:GetHeight() - height)
    if scroll:GetVerticalScroll() > maxScroll then scroll:SetVerticalScroll(maxScroll) end
end

local function Render(lists, pct)
    local y = 0
    local rowCount, headerCount = 0, 0
    for _, bucket in ipairs(BUCKETS) do
        local list = lists[bucket.key]
        headerCount = headerCount + 1
        local header = GetHeader(headerCount)
        header:ClearAllPoints()
        header:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
        header:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, -y)
        header.text:SetText(bucket.title .. " (" .. #list .. ")")
        header.text:SetTextColor(Color(bucket.color))
        if bucket.key == "now" then
            local sum = 0
            for _, spell in ipairs(list) do sum = sum + spell.cost end
            header.total:SetText("Total  " .. FormatMoney(sum))
        else
            header.total:SetText("")
        end
        header:Show()
        y = y + HEADER_HEIGHT

        for _, spell in ipairs(list) do
            rowCount = rowCount + 1
            local row = GetRow(rowCount)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
            row:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, -y)
            row.spellId = spell.id
            row.icon:SetTexture(spell.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            row.name:SetText(spell.name .. (spell.rank and ("  |cffcca685" .. spell.rank .. "|r") or ""))
            row.name:SetTextColor(Color(COLOR.text))
            row.level:SetText("Lv " .. spell.level)
            row.level:SetTextColor(Color(COLOR.muted))
            row.cost:SetText(FormatMoney(spell.cost))
            row:Show()
            y = y + ROW_HEIGHT + ROW_GAP
        end
        y = y + SECTION_GAP
    end
    for i = rowCount + 1, #rows do rows[i]:Hide() end
    for i = headerCount + 1, #headers do headers[i]:Hide() end
    content:SetHeight(math.max(y, 1))
    discountText:SetText(pct > 0 and ("Discount " .. pct .. "%") or "")
    UpdateScrollRange()
end

local function Refresh()
    pending = false
    dirty = false
    if not panel or not panel:IsShown() then return end
    local ok, lists, pct = pcall(BuildLists)
    if not ok then
        dirty = true
        local handler = geterrorhandler and geterrorhandler()
        if handler then handler(lists) end
        return
    end
    local rendered, err = pcall(Render, lists, pct)
    if not rendered then
        dirty = true
        local handler = geterrorhandler and geterrorhandler()
        if handler then handler(err) end
    end
end

-- Folds several triggers into one refresh a moment later.
local function QueueRefresh()
    dirty = true
    if not panel or not panel:IsShown() then return end
    if pending then return end
    pending = true
    C_Timer.After(REFRESH_DELAY, function()
        pending = false
        if panel and panel:IsShown() then
            Refresh()
        end
    end)
end

local function ClosePanel()
    if panel then panel:Hide() end
end

local function TogglePanel()
    if not panel then return end
    if panel:IsShown() then
        panel:Hide()
    else
        panel:Show()
    end
end

local function StyleTab(button, active)
    if active then
        button.bg:SetColorTexture(Color(COLOR.accent))
        button.text:SetTextColor(0.135, 0.098, 0.078)
    else
        button.bg:SetColorTexture(Color(COLOR.bar))
        button.text:SetTextColor(Color(COLOR.text))
    end
end

local function BuildFrames()
    panel = CreateFrame("Frame", "JFSTrainingPanel", PlayerSpellsFrame)
    panel:SetAllPoints(book)
    panel:SetFrameLevel(book:GetFrameLevel() + 100)
    panel:EnableMouse(true)          -- clicks do not fall through to the native book
    panel:Hide()
    panel.bg = FlatTexture(panel, "BACKGROUND", COLOR.bg)
    panel.bg:SetAllPoints()
    Outline(panel, COLOR.border)

    local bar = FlatTexture(panel, "ARTWORK", COLOR.bar)
    bar:SetPoint("TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", -1, -1)
    bar:SetHeight(TOP_BAR)

    titleText = panel:CreateFontString(nil, "OVERLAY")
    SetFont(titleText, 17, "OUTLINE")
    titleText:SetPoint("LEFT", bar, "LEFT", TITLE_INSET, 0)
    titleText:SetText("Spells I Can Learn")
    titleText:SetTextColor(Color(COLOR.accent))

    discountText = panel:CreateFontString(nil, "OVERLAY")
    SetFont(discountText, FONT_SIZE)
    discountText:SetPoint("RIGHT", bar, "RIGHT", -PAD, 0)
    discountText:SetTextColor(Color(COLOR.muted))

    local stripeA = FlatTexture(panel, "ARTWORK", COLOR.red)
    stripeA:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, 0)
    stripeA:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, 0)
    stripeA:SetHeight(2)

    scroll = CreateFrame("ScrollFrame", nil, panel)
    scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD + 6, -(TOP_BAR + 16))
    scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -(PAD + 10), PAD + 4)
    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(10, 10)
    scroll:SetScrollChild(content)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnSizeChanged", function(self, width)
        content:SetWidth(width)
        UpdateScrollRange()
    end)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local maxScroll = math.max(0, content:GetHeight() - self:GetHeight())
        local target = self:GetVerticalScroll() - delta * SCROLL_STEP
        if target < 0 then target = 0 elseif target > maxScroll then target = maxScroll end
        self:SetVerticalScroll(target)
    end)

    panel:SetScript("OnShow", function()
        StyleTab(tabButton, true)
        QueueRefresh()
    end)
    panel:SetScript("OnHide", function()
        StyleTab(tabButton, false)
        GameTooltip:Hide()
    end)

    tabButton = CreateFrame("Button", "JFSTrainingTab", PlayerSpellsFrame)
    tabButton:SetSize(150, 26)
    tabButton:SetPoint("TOPRIGHT", PlayerSpellsFrame, "BOTTOMRIGHT", -24, 2)
    tabButton:SetFrameLevel(book:GetFrameLevel() + 120)
    tabButton.bg = FlatTexture(tabButton, "BACKGROUND", COLOR.bar)
    tabButton.bg:SetAllPoints()
    Outline(tabButton, COLOR.border)
    tabButton.text = tabButton:CreateFontString(nil, "OVERLAY")
    SetFont(tabButton.text, 12, "")
    tabButton.text:SetPoint("CENTER")
    tabButton.text:SetText("Spells I Can Learn")
    tabButton:SetScript("OnClick", TogglePanel)
    tabButton:SetScript("OnEnter", function(self)
        if not panel:IsShown() then self.bg:SetColorTexture(Color(COLOR.hover)) end
    end)
    tabButton:SetScript("OnLeave", function(self) StyleTab(self, panel:IsShown()) end)
    StyleTab(tabButton, false)
    tabButton:SetShown(book:IsVisible())
end

----------------------------------------------------------------------
-- Attaching to the spellbook
----------------------------------------------------------------------
local function Attach()
    if attached then return end
    if not PlayerSpellsFrame or not PlayerSpellsFrame.SpellBookFrame then return end
    attached = true
    book = PlayerSpellsFrame.SpellBookFrame
    local ok, err = pcall(BuildFrames)
    if not ok then
        attached = false
        local handler = geterrorhandler and geterrorhandler()
        if handler then handler(err) end
        return
    end
    book:HookScript("OnShow", function()
        tabButton:Show()
        if panel:IsShown() then QueueRefresh() end
    end)
    book:HookScript("OnHide", function()
        panel:Hide()
        tabButton:Hide()
    end)
end

local function WaitForSpellbook()
    if attached then return end
    if PlayerSpellsFrame and PlayerSpellsFrame.SpellBookFrame then
        Attach()
    elseif EventUtil and EventUtil.ContinueOnAddOnLoaded then
        EventUtil.ContinueOnAddOnLoaded("Blizzard_PlayerSpells", Attach)
    end
end

----------------------------------------------------------------------
-- Module
----------------------------------------------------------------------
function TrainingTab:OnInit()
    WaitForSpellbook()

    ns:RegisterEvent("ADDON_LOADED", function(_, loaded)
        if loaded == "Blizzard_PlayerSpells" then Attach() end
    end)
    ns:RegisterEvent("PLAYER_LEVEL_UP", function(_, newLevel)
        if type(newLevel) == "number" then levelOverride = newLevel end
        QueueRefresh()
    end)
    -- Events that may not exist in every client build are registered through pcall.
    local function Soft(event, fn) pcall(ns.RegisterEvent, ns, event, fn) end
    Soft("SPELLS_CHANGED", QueueRefresh)
    Soft("UPDATE_FACTION", QueueRefresh)
    Soft("SPELL_DATA_LOAD_RESULT", QueueRefresh)
end

-- Runs on every loading screen, so it must be safe to repeat.
function TrainingTab:OnEnable()
    WaitForSpellbook()
    QueueRefresh()
end
