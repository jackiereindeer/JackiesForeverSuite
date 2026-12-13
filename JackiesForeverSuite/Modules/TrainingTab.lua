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
local TRIM_H = 14                 -- coral strip with cream scallops under the top bar
local TITLE_INSET = 84            -- clears the round spellbook portrait that sits over the top left
local ROW_GAP = 6
local SECTION_GAP = 18
local ROW_RADIUS = 10
local DOT_MARGIN = 20
-- Dots are made once for the largest spellbook (both pages) and the ones
-- outside the panel's current size are hidden (the book can be half width).
local DOT_AREA_W, DOT_AREA_H = 1600, 1100

-- Colors, shapes and fonts come from the settings window (ns.Style, Core/UI.lua),
-- so this panel matches it. Bucket colors are keys of that color table.
local BUCKETS = {
    { key = "now",   title = "Available Now", color = "redDark" },
    { key = "soon",  title = "Coming Soon",   color = "sidebar" },
    { key = "later", title = "Later",         color = "muted" },
}
-- Coin colors dark enough to read on cream.
local GOLD, SILVER, COPPER = "|cffa8740b", "|cff6e6e78", "|cffa65a32"
local RANK_COLOR = "|cff7a4e43"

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

local function Style() return ns.Style end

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
    if g > 0 then parts[#parts + 1] = GOLD .. g .. "g|r" end
    if s > 0 then parts[#parts + 1] = SILVER .. s .. "s|r" end
    if c > 0 or #parts == 0 then parts[#parts + 1] = COPPER .. c .. "c|r" end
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

-- Section header: a small round candy-stripe dot, then the uppercase title.
local function GetHeader(index)
    local header = headers[index]
    if header then return header end
    local S = Style()
    header = CreateFrame("Frame", nil, content)
    header:SetHeight(HEADER_HEIGHT)
    local dot = CreateFrame("Frame", nil, header)
    dot:SetSize(14, 14)
    dot:SetPoint("LEFT", 2, -2)
    local dotTex = S.StripeTexture(dot, "ARTWORK", 0, 20)
    dotTex:SetAllPoints()
    S.FitStripes(dotTex, 14, 14)
    S.AddMask(dot, dotTex, S.TEX_CIRCLE)
    header.text = header:CreateFontString(nil, "OVERLAY", "JFS_FontSection")
    header.text:SetPoint("LEFT", dot, "RIGHT", 10, 0)
    header.total = header:CreateFontString(nil, "OVERLAY", "JFS_FontSmall")
    header.total:SetPoint("RIGHT", header, "RIGHT", -16, -2)
    header.total:SetJustifyH("RIGHT")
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
    local S = Style()
    row = CreateFrame("Frame", nil, content)
    row:SetHeight(ROW_HEIGHT)
    row:EnableMouse(true)
    -- Rounded cream card with a thin border that turns red on hover.
    S.AddBox(row, S.C.boxFill, S.C.boxEdge, ROW_RADIUS, 1)
    -- Spell icon with rounded corners and a thin dark outline.
    local holder = CreateFrame("Frame", nil, row)
    holder:SetSize(ICON_SIZE, ICON_SIZE)
    holder:SetPoint("LEFT", 8, 0)
    S.RoundRect(holder, { sub = -7, radius = 8, color = S.C.outline })
    row.icon = holder:CreateTexture(nil, "ARTWORK")
    row.icon:SetPoint("TOPLEFT", 2, -2)
    row.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    S.AddMask(holder, row.icon, S.TEX_ROUNDRECT)
    row.cost = row:CreateFontString(nil, "OVERLAY", "JFS_FontBody")
    row.cost:SetPoint("RIGHT", -16, 0)
    row.cost:SetWidth(120)
    row.cost:SetJustifyH("RIGHT")
    row.level = row:CreateFontString(nil, "OVERLAY", "JFS_FontSmall")
    row.level:SetPoint("RIGHT", row.cost, "LEFT", -24, 0)
    row.level:SetWidth(60)
    row.level:SetJustifyH("RIGHT")
    row.name = row:CreateFontString(nil, "OVERLAY", "JFS_FontBody")
    row.name:SetPoint("LEFT", holder, "RIGHT", 12, 0)
    row.name:SetPoint("RIGHT", row.level, "LEFT", -16, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row:SetScript("OnEnter", function(self)
        self.boxFill:SetColor(S.C.track)
        self.boxBorder:SetColor(S.C.red)
        ShowSpellTooltip(self)
    end)
    row:SetScript("OnLeave", function(self)
        self.boxFill:SetColor(S.C.boxFill)
        self.boxBorder:SetColor(S.C.boxEdge)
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
        header.text:SetText(string.upper(bucket.title) .. " (" .. #list .. ")")
        header.text:SetTextColor(Color(Style().C[bucket.color]))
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
            row.name:SetText(spell.name .. (spell.rank and ("  " .. RANK_COLOR .. spell.rank .. "|r") or ""))
            row.level:SetText("Lv " .. spell.level)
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
    panel:SetShown(not panel:IsShown())
end

----------------------------------------------------------------------
-- The spellbook's own spec icons (book.CategoryTabSystem, from the user's
-- /fstack) stay visible and clickable: the panel starts just below them.
-- We only read their position and hook their clicks; nothing of theirs is
-- changed, so the spellbook is not tainted.
----------------------------------------------------------------------
local TABS_GAP = 6
local hookedTabs = {}

-- Distance from the top of the book to just below the spec icons, or 0 if
-- they are missing, hidden or not along the top.
local function TabsOffset()
    local tabs = book and book.CategoryTabSystem
    if not tabs or not tabs:IsShown() then return 0 end
    local top, bottom = book:GetTop(), tabs:GetBottom()
    if not top or not bottom then return 0 end
    bottom = bottom * tabs:GetEffectiveScale() / book:GetEffectiveScale()
    local offset = top - bottom
    if offset <= 0 or offset > (book:GetHeight() or 0) / 2 then return 0 end
    return offset + TABS_GAP
end

local function FitPanel()
    local offset = TabsOffset()
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", book, "TOPLEFT", 0, -offset)
    panel:SetPoint("BOTTOMRIGHT", book, "BOTTOMRIGHT")
    if titleText then
        -- Below the icons the round portrait no longer overlaps the title.
        titleText:ClearAllPoints()
        titleText:SetPoint("LEFT", panel, "TOPLEFT", offset > 0 and PAD + 6 or TITLE_INSET, -TOP_BAR / 2)
    end
end

-- Clicking a spec icon closes our panel, so its page of the book shows.
local function HookCategoryTabs()
    local tabs = book and book.CategoryTabSystem
    if not tabs then return end
    local list = tabs.tabs
    if type(list) ~= "table" then list = { tabs:GetChildren() } end
    for _, tab in ipairs(list) do
        if not hookedTabs[tab] and tab.HookScript then
            hookedTabs[tab] = true
            pcall(tab.HookScript, tab, "OnClick", ClosePanel)
            pcall(tab.HookScript, tab, "OnMouseUp", ClosePanel)
        end
    end
end

-- The tab is a candy button; while the panel is open it turns into a cream
-- pill with dark red text, like the selected page in the settings window.
local function StyleTab(button, active)
    button.activeEdge:SetShown(active)
    button.activeFill:SetShown(active)
    if active then
        button.label:SetTextColor(Color(Style().C.redSel))
    else
        Style().RestyleButton(button, false)
    end
end

local function StyleTabs()
    StyleTab(tabButton, panel:IsShown())
end

-- isActive() says whether this tab's page is the one showing.
local function MakeTab(label, width, onClick, isActive)
    local S = Style()
    local b = S.CreateButton(PlayerSpellsFrame, label, 0, 0, width, 30, onClick)
    b:ClearAllPoints()
    b:SetFrameLevel(book:GetFrameLevel() + 120)
    b.activeEdge = S.Pill(b, { sub = -3, color = S.C.redDark })
    b.activeFill = S.Pill(b, { sub = -2, inset = 2, color = S.C.cream })
    b:SetScript("OnEnter", function(self)
        if not isActive() then S.RestyleButton(self, true) end
    end)
    b:SetScript("OnLeave", function(self) StyleTab(self, isActive()) end)
    return b
end

local function ShowTabs(shown)
    tabButton:SetShown(shown)
end

local function BuildFrames()
    local S = Style()
    local C = S.C
    panel = CreateFrame("Frame", "JFSTrainingPanel", PlayerSpellsFrame)
    panel:SetAllPoints(book)
    -- Registered first, so the panel has its final size before anything else runs on show.
    panel:HookScript("OnShow", function()
        FitPanel()
        HookCategoryTabs()
    end)
    panel:SetFrameLevel(book:GetFrameLevel() + 100)
    panel:EnableMouse(true)          -- clicks do not fall through to the native book
    panel:Hide()
    panel.bg = FlatTexture(panel, "BACKGROUND", C.bg)
    panel.bg:SetAllPoints()
    local dots = S.AddDots(panel, 0, TOP_BAR + TRIM_H, DOT_AREA_W, DOT_AREA_H,
        S.CONTENT_DOTS, S.CONTENT_DOT_ALPHA, DOT_MARGIN)
    local function FitDots()
        local w, h = panel:GetSize()
        w, h = w or 0, h or 0
        for _, dot in ipairs(dots) do
            dot:SetShown(dot.dotX < w - DOT_MARGIN and dot.dotY < h - DOT_MARGIN)
        end
    end
    panel:HookScript("OnSizeChanged", FitDots)
    panel:HookScript("OnShow", FitDots)
    FitDots()

    -- Chocolate top bar, then a coral strip with cream scallops hanging down.
    local bar = FlatTexture(panel, "ARTWORK", C.sidebar)
    bar:SetPoint("TOPLEFT")
    bar:SetPoint("TOPRIGHT")
    bar:SetHeight(TOP_BAR)
    local trim = FlatTexture(panel, "ARTWORK", C.coral)
    trim:SetPoint("TOPLEFT", bar, "BOTTOMLEFT")
    trim:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT")
    trim:SetHeight(TRIM_H)
    local scallops = panel:CreateTexture(nil, "ARTWORK", nil, 1)
    scallops:SetTexture(S.TEX_SCALLOP_H, "REPEAT", "CLAMP")
    scallops:SetVertexColor(Color(C.creamHi))
    scallops:SetAllPoints(trim)
    local function FitScallops()
        local tw = trim:GetWidth() or 0
        scallops:SetTexCoord(0, math.max(tw, 1) / S.SCALLOP_TILE, 0, 1)
    end
    panel:HookScript("OnSizeChanged", FitScallops)
    FitScallops()

    titleText = panel:CreateFontString(nil, "OVERLAY", "JFS_FontBrand")
    titleText:SetPoint("LEFT", bar, "LEFT", TITLE_INSET, 0)
    titleText:SetText("Spells I Can Learn")
    FitPanel()

    discountText = panel:CreateFontString(nil, "OVERLAY", "JFS_FontFooter")
    discountText:SetPoint("RIGHT", bar, "RIGHT", -PAD, 0)

    scroll = CreateFrame("ScrollFrame", nil, panel)
    scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD + 6, -(TOP_BAR + TRIM_H + 16))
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

    panel:HookScript("OnShow", function()
        StyleTabs()
        QueueRefresh()
    end)
    panel:HookScript("OnHide", function()
        StyleTabs()
        GameTooltip:Hide()
    end)

    -- Our tab under the bottom right of the spellbook; it opens and closes the panel.
    tabButton = MakeTab("Spells I Can Learn", 170, TogglePanel, function() return panel:IsShown() end)
    tabButton:SetPoint("TOPRIGHT", PlayerSpellsFrame, "BOTTOMRIGHT", -24, 2)
    StyleTabs()
    ShowTabs(book:IsVisible())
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
        ShowTabs(true)
        if panel:IsShown() then
            FitPanel()
            QueueRefresh()
        end
    end)
    -- The book can switch between one and two pages; the icons may move.
    book:HookScript("OnSizeChanged", function()
        if panel:IsShown() then FitPanel() end
    end)
    book:HookScript("OnHide", function()
        panel:Hide()
        ShowTabs(false)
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
