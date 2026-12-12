local addonName, ns = ...
local WorldMap = {}
ns:RegisterModule("WorldMap", WorldMap)

local TRANSPORT_PINS = {
    [1453] = { { x = 0.63, y = 0.08, name = "Deeprun Tram (to Ironforge)" }, { x = 0.18, y = 0.25, name = "Stormwind Harbor (Boat to Auberdine)" } },
    [1455] = { { x = 0.76, y = 0.51, name = "Deeprun Tram (to Stormwind)" } },
    [1437] = { { x = 0.04, y = 0.57, name = "Menethil Harbor (Boats to Theramore & Auberdine)" } },
    [1439] = { { x = 0.71, y = 0.56, name = "Theramore Isle (Boat to Menethil)" } },
    [1438] = { { x = 0.32, y = 0.43, name = "Auberdine (Boats to Stormwind, Menethil, Rut'theran)" } },
    [1434] = { { x = 0.25, y = 0.73, name = "Booty Bay (Boat to Ratchet)" } },
    [1413] = { { x = 0.63, y = 0.38, name = "Ratchet (Boat to Booty Bay)" } },
    [1411] = { { x = 0.50, y = 0.13, name = "Zeppelin Tower (Undercity & Grom'gol)" } },
    [1420] = { { x = 0.60, y = 0.58, name = "Zeppelin Tower (Orgrimmar & Grom'gol)" } },
    [1416] = { { x = 0.12, y = 0.51, name = "Skyboat (Dalaran <-> Zephras Isle)" } },
    [1456] = { { x = 0.34, y = 0.25, name = "Skyboat (Thunder Bluff <-> Zephras Isle)" } },
}

local DUNGEON_PINS = {
    [1455] = { { x = 0.49, y = 0.50, name = "Hall of Thanes (Forever)", level = "13-18", kind = "Dungeon" } },
    [1420] = {
        { x = 0.61, y = 0.59, name = "Ruins of Lordaeron (Forever)", level = "15-20", kind = "Dungeon" },
        { x = 0.85, y = 0.32, name = "Scarlet Monastery", level = "28-42", kind = "Dungeon" },
    },
    [1437] = { { x = 0.38, y = 0.48, name = "Excavation Site (Forever)", level = "24-29", kind = "Dungeon" } },
    [1416] = { { x = 0.20, y = 0.84, name = "City of Dalaran (Forever)", level = "28-33", kind = "Dungeon" } },
    [1434] = {
        { x = 0.35, y = 0.30, name = "The Drowned City (Forever)", level = "35-40", kind = "Dungeon" },
        { x = 0.53, y = 0.17, name = "Zul'Gurub", level = "60", kind = "Raid" },
    },
    [1445] = {
        { x = 0.77, y = 0.17, name = "Alcaz Island Prison (Forever)", level = "48-53", kind = "Dungeon" },
        { x = 0.52, y = 0.76, name = "Onyxia's Lair", level = "60", kind = "Raid" },
    },
    [1447] = {
        { x = 0.55, y = 0.42, name = "Blackmaw Hold (Forever)", level = "55-60", kind = "Dungeon" },
        { x = 0.57, y = 0.44, name = "Barrow Deeps (Forever 10p)", level = "60", kind = "Raid" },
    },
    [1449] = { { x = 0.62, y = 0.32, name = "Shaper's Terrace (Forever)", level = "58-60", kind = "Dungeon" } },
    [1436] = { { x = 0.42, y = 0.72, name = "The Deadmines", level = "17-24", kind = "Dungeon" } },
    [1413] = { { x = 0.46, y = 0.36, name = "Wailing Caverns", level = "17-24", kind = "Dungeon" } },
    [1421] = { { x = 0.44, y = 0.67, name = "Shadowfang Keep", level = "22-30", kind = "Dungeon" } },
    [1432] = { { x = 0.24, y = 0.38, name = "Gnomeregan", level = "29-38", kind = "Dungeon" } },
    [1446] = { { x = 0.38, y = 0.20, name = "Zul'Farrak", level = "44-54", kind = "Dungeon" } },
    [1428] = { { x = 0.29, y = 0.35, name = "Blackrock Depths / Molten Core", level = "52-60", kind = "Dungeon/Raid" } },
}

local activePins = {}
local pinPool = {}

local function AcquirePin(canvas)
    local pin = table.remove(pinPool)
    if not pin then
        pin = CreateFrame("Frame", nil, canvas)
        pin:EnableMouse(true)
        pin.tex = pin:CreateTexture(nil, "OVERLAY")
        pin.tex:SetAllPoints()
        pin:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.info.name, 1, 1, 1)
            if self.info.subtext then
                GameTooltip:AddLine(self.info.subtext, 0.85, 0.85, 0.85)
            end
            if self.info.extra then
                GameTooltip:AddLine(self.info.extra, 0.6, 0.6, 0.6, true)
            end
            GameTooltip:Show()
        end)
        pin:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
    end
    pin:SetParent(canvas)
    pin:Show()
    table.insert(activePins, pin)
    return pin
end

local function ClearPins()
    for i = #activePins, 1, -1 do
        local pin = table.remove(activePins, i)
        pin:Hide()
        table.insert(pinPool, pin)
    end
end

local function PlacePin(canvas, info)
    local pin = AcquirePin(canvas)
    pin.info = info
    pin:SetSize(info.size or 16, info.size or 16)
    pin.tex:SetTexture(info.icon)
    -- Unknown flight paths are dimmed and gray; everything else is full color.
    if info.dim then
        pin.tex:SetVertexColor(0.5, 0.5, 0.5, 0.75)
    else
        pin.tex:SetVertexColor(1, 1, 1, 1)
    end
    local w, h = canvas:GetSize()
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", canvas, "TOPLEFT", info.x * w, -info.y * h)
end

function WorldMap:ApplyExplorationTint()
    local db = ns:GetDB().worldMap
    if not WorldMapFrame or not WorldMapFrame.ScrollContainer or not WorldMapFrame.ScrollContainer.Child then return end
    local child = WorldMapFrame.ScrollContainer.Child
    if child.TiledMapCanvas then
        for _, region in ipairs({ child.TiledMapCanvas:GetRegions() }) do
            if region.SetVertexColor then
                if db.enabled and db.revealMap and db.tintUnexplored then
                    region:SetVertexColor(0.55, 0.55, 0.65, 1)
                else
                    region:SetVertexColor(1, 1, 1, 1)
                end
            end
        end
    end
end

function WorldMap:Refresh()
    ClearPins()
    if not WorldMapFrame or not WorldMapFrame:IsShown() then return end

    local db = ns:GetDB().worldMap
    if not db or not db.enabled then return end

    local canvas = WorldMapFrame:GetCanvas()
    local mapID = WorldMapFrame:GetMapID()
    if not canvas or not mapID then return end

    local playerFaction = UnitFactionGroup("player")

    if db.showFlightMasters and C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap then
        local F = Enum and Enum.FlightPathFaction
        for _, node in ipairs(C_TaxiMap.GetTaxiNodesForMap(mapID) or {}) do
            local faction = ns:SafeValue(node.faction)
            local pos = ns:SafeValue(node.position)
            local allow = F and (faction == F.Neutral
                or (playerFaction == "Alliance" and faction == F.Alliance)
                or (playerFaction == "Horde" and faction == F.Horde))
            if allow and pos then
                local unknown = ns:SafeValue(node.isUndiscovered) and true or false
                local factionText = "Neutral"
                if F and faction == F.Alliance then factionText = "Alliance"
                elseif F and faction == F.Horde then factionText = "Horde" end
                PlacePin(canvas, {
                    x = pos.x,
                    y = pos.y,
                    name = ns:SafeValue(node.name) or "Flight Master",
                    subtext = (unknown and "Unknown Flight Path" or "Known Flight Path") .. " | " .. factionText,
                    icon = "Interface\\MINIMAP\\Tracking\\FlightMaster",
                    size = 16,
                    dim = unknown,
                })
            end
        end
    end

    if db.showTransport and TRANSPORT_PINS[mapID] then
        for _, t in ipairs(TRANSPORT_PINS[mapID]) do
            PlacePin(canvas, {
                x = t.x,
                y = t.y,
                name = t.name,
                subtext = "Transportation",
                icon = "Interface\\MINIMAP\\Tracking\\None",
                size = 14,
            })
        end
    end

    if db.showDungeons then
        local seen = {}
        if C_EncounterJournal and C_EncounterJournal.GetDungeonEntrancesForMap then
            for _, e in ipairs(C_EncounterJournal.GetDungeonEntrancesForMap(mapID) or {}) do
                local pos = ns:SafeValue(e.position)
                local ename = ns:SafeValue(e.name)
                if pos and ename then
                    seen[ename] = true
                    local desc = ns:SafeValue(e.description)
                    PlacePin(canvas, {
                        x = pos.x,
                        y = pos.y,
                        name = ename,
                        subtext = "Instance Entrance",
                        extra = (desc and desc ~= "") and desc or nil,
                        icon = "Interface\\MINIMAP\\Dungeon",
                        size = 18,
                    })
                end
            end
        end
        if DUNGEON_PINS[mapID] then
            for _, d in ipairs(DUNGEON_PINS[mapID]) do
                if not seen[d.name] then
                    PlacePin(canvas, {
                        x = d.x,
                        y = d.y,
                        name = d.name,
                        subtext = string.format("%s | Level %s", d.kind, d.level),
                        icon = d.kind == "Raid" and "Interface\\MINIMAP\\Raid" or "Interface\\MINIMAP\\Dungeon",
                        size = 18,
                    })
                end
            end
        end
    end

    self:ApplyExplorationTint()
end

-- Several triggers can fire together (map change plus taxi events), so they
-- fold into one refresh a moment later.
local refreshQueued = false
function WorldMap:QueueRefresh()
    if refreshQueued then return end
    refreshQueued = true
    C_Timer.After(0.1, function()
        refreshQueued = false
        WorldMap:Refresh()
    end)
end

function WorldMap:OnInit()
    -- Registered through pcall in case this client lacks an event name.
    for _, event in ipairs({ "TAXIMAP_OPENED", "TAXI_NODE_STATUS_CHANGED" }) do
        pcall(ns.RegisterEvent, ns, event, function() WorldMap:QueueRefresh() end)
    end
end

function WorldMap:OnEnable()
    if not WorldMapFrame or self.initialized then return end
    self.initialized = true
    WorldMapFrame:HookScript("OnHide", ClearPins)
    -- Only hook the method if this client's map frame has it (a missing method
    -- would otherwise be an error every time the addon loads).
    if WorldMapFrame.OnMapChanged then
        hooksecurefunc(WorldMapFrame, "OnMapChanged", function()
            WorldMap:Refresh()
        end)
    end
    WorldMapFrame:HookScript("OnShow", function()
        WorldMap:Refresh()
    end)
end