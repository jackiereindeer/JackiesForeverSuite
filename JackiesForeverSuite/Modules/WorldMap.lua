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
    },
    [1445] = {
        { x = 0.77, y = 0.17, name = "Alcaz Island Prison (Forever)", level = "48-53", kind = "Dungeon" },
        { x = 0.52, y = 0.77, name = "Onyxia's Lair", size = "40-player", kind = "Raid" },
    },
    [1447] = {
        { x = 0.386, y = 0.332, name = "Blackmaw Hold (Forever)", level = "55-60", kind = "Dungeon" },
    },
    [1449] = { { x = 0.62, y = 0.32, name = "Shaper's Terrace (Forever)", level = "58-60", kind = "Dungeon" } },
    [1436] = { { x = 0.42, y = 0.72, name = "The Deadmines", level = "17-24", kind = "Dungeon" } },
    [1413] = { { x = 0.46, y = 0.36, name = "Wailing Caverns", level = "17-24", kind = "Dungeon" } },
    [1421] = { { x = 0.44, y = 0.67, name = "Shadowfang Keep", level = "22-30", kind = "Dungeon" } },
    [1432] = { { x = 0.24, y = 0.38, name = "Gnomeregan", level = "29-38", kind = "Dungeon" } },
    [1446] = { { x = 0.38, y = 0.20, name = "Zul'Farrak", level = "44-54", kind = "Dungeon" } },
    [1428] = { { x = 0.29, y = 0.35, name = "Blackrock Depths", level = "52-60", kind = "Dungeon" } },
    [1452] = { { x = 0.51, y = 0.47, name = "Barrow Deeps (Forever)", size = "10-player", kind = "Raid" } },
}

-- Mount Hyjal has no map ID I can confirm for this client, so it is matched by
-- name once and merged into DUNGEON_PINS (see ResolveNamedMaps).
local NAMED_MAP_PINS = {
    ["Mount Hyjal"] = {
        { x = 0.89, y = 0.32, name = "Hyjal Summit", size = "20-player", kind = "Raid" },
        { x = 0.70, y = 0.62, name = "Barrow Deeps (Forever)", size = "10-player", kind = "Raid" },
    },
}
local namedMapsResolved = false
local function ResolveNamedMaps()
    if namedMapsResolved then return end
    if not (C_Map and C_Map.GetMapInfo) then return end
    namedMapsResolved = true
    for id = 1, 3000 do
        local ok, info = pcall(C_Map.GetMapInfo, id)
        local name = ok and type(info) == "table" and ns:SafeValue(info.name)
        if name and NAMED_MAP_PINS[name] and not DUNGEON_PINS[id] then
            DUNGEON_PINS[id] = NAMED_MAP_PINS[name]
        end
    end
end

local INSTANCE_PIN_SIZE = 34
local FLIGHT_PIN_SIZE = 22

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

-- Blizzard's own map pins start around frame level 2000. Town icons and quest
-- icons sit in that range, so a pin at the default level is painted over. Our
-- pins go on the first level above Blizzard's super-tracked quest layer (the
-- highest quest layer), so they draw over quest icons. If the manager or that
-- layer is missing in this client, fall back to a fixed high level.
local PIN_LEVEL_LAYER = "PIN_FRAME_LEVEL_SUPER_TRACKED_QUEST"
local PIN_LEVEL_FALLBACK = 4000

local function PinLevel()
    local level
    if WorldMapFrame and WorldMapFrame.GetPinFrameLevelsManager then
        local mgr = WorldMapFrame:GetPinFrameLevelsManager()
        if mgr and mgr.GetValidFrameLevel and mgr.GetFrameLevelRange
            and mgr.definitions and mgr.definitions[PIN_LEVEL_LAYER] then
            local ok, result = pcall(function()
                local range = mgr:GetFrameLevelRange(PIN_LEVEL_LAYER)
                return mgr:GetValidFrameLevel(PIN_LEVEL_LAYER, range) + 1
            end)
            if ok then level = ns:SafeValue(result) end
        end
    end
    return (type(level) == "number" and level > 0) and level or PIN_LEVEL_FALLBACK
end

local function PlacePin(canvas, info)
    local pin = AcquirePin(canvas)
    pin.info = info
    pin:SetFrameLevel(PinLevel())
    pin:SetSize(info.size or 16, info.size or 16)
    pin.tex:SetTexture(info.icon)
    -- Unknown flight paths are dimmed and gray; everything else is full color.
    if info.enemy then
        pin.tex:SetVertexColor(1, 0.45, 0.45, 0.8)
    elseif info.dim then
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
            -- A zone map also returns nodes from the rest of the continent, with
            -- positions outside 0 to 1. Only nodes that sit on this map are drawn.
            local onMap = pos and pos.x and pos.y
                and pos.x >= 0 and pos.x <= 1 and pos.y >= 0 and pos.y <= 1
            if F and onMap then
                local mine = (faction == F.Neutral)
                    or (playerFaction == "Alliance" and faction == F.Alliance)
                    or (playerFaction == "Horde" and faction == F.Horde)
                local unknown = ns:SafeValue(node.isUndiscovered) and true or false
                local factionText = "Neutral"
                if faction == F.Alliance then factionText = "Alliance"
                elseif faction == F.Horde then factionText = "Horde" end
                local status
                if mine then
                    status = unknown and "Unknown Flight Path" or "Known Flight Path"
                else
                    status = "Other Faction"
                end
                PlacePin(canvas, {
                    x = pos.x,
                    y = pos.y,
                    name = ns:SafeValue(node.name) or "Flight Master",
                    subtext = status .. " | " .. factionText,
                    icon = "Interface\\MINIMAP\\Tracking\\FlightMaster",
                    size = FLIGHT_PIN_SIZE,
                    dim = mine and unknown,
                    enemy = not mine,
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
        ResolveNamedMaps()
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
                        size = INSTANCE_PIN_SIZE,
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
                        subtext = d.size and string.format("%s | %s", d.kind, d.size)
                            or string.format("%s | Level %s", d.kind, d.level),
                        icon = d.kind == "Raid" and "Interface\\MINIMAP\\Raid" or "Interface\\MINIMAP\\Dungeon",
                        size = INSTANCE_PIN_SIZE,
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