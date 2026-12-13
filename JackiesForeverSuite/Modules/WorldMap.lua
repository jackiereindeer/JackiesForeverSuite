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
    [1455] = { { x = 0.435, y = 0.52, name = "Hall of Thanes (Forever)", level = "13-18", kind = "Dungeon" } },
    [1420] = {
        { x = 0.634, y = 0.674, name = "Ruins of Lordaeron (Forever)", level = "15-20", kind = "Dungeon" },
        { x = 0.848, y = 0.3037, name = "Scarlet Monastery: Graveyard", level = "26-36", kind = "Dungeon" },
        { x = 0.8535, y = 0.3239, name = "Scarlet Monastery: Library", level = "29-39", kind = "Dungeon" },
        { x = 0.826, y = 0.338, name = "Scarlet Monastery: Armory and Cathedral", level = "32-45", kind = "Dungeon" },
    },
    [1437] = { { x = 0.477, y = 0.562, name = "Excavation Site (Forever)", level = "24-29", kind = "Dungeon" } },
    [1416] = { { x = 0.085, y = 0.593, name = "City of Dalaran (Forever)", level = "28-33", kind = "Dungeon" } },
    [1434] = {
        { x = 0.214, y = 0.279, name = "The Drowned City (Forever)", level = "35-40", kind = "Dungeon" },
    },
    [1445] = {
        { x = 0.753, y = 0.141, name = "Alcaz Island Prison (Forever)", level = "48-53", kind = "Dungeon" },
        { x = 0.52, y = 0.77, name = "Onyxia's Lair", size = "40-player", kind = "Raid" },
    },
    [1447] = {
        { x = 0.386, y = 0.332, name = "Blackmaw Hold (Forever)", level = "55-60", kind = "Dungeon" },
    },
    [1449] = { { x = 0.481, y = 0.061, name = "Shaper's Terrace (Forever)", level = "58-60", kind = "Dungeon" } },
    [1436] = { { x = 0.425, y = 0.717, name = "The Deadmines", level = "17-24", kind = "Dungeon" } },
    [1413] = {
        { x = 0.460, y = 0.364, name = "Wailing Caverns", level = "17-24", kind = "Dungeon" },
        { x = 0.429, y = 0.902, name = "Razorfen Kraul", level = "29-38", kind = "Dungeon" },
        { x = 0.500, y = 0.920, name = "Razorfen Downs", level = "37-46", kind = "Dungeon" },
    },
    [1421] = { { x = 0.448, y = 0.678, name = "Shadowfang Keep", level = "22-30", kind = "Dungeon" } },
    [1426] = { { x = 0.243, y = 0.398, name = "Gnomeregan", level = "29-38", kind = "Dungeon" } },
    [1446] = { { x = 0.387, y = 0.200, name = "Zul'Farrak", level = "44-54", kind = "Dungeon" } },
    [1428] = { { x = 0.29, y = 0.35, name = "Blackrock Depths", level = "52-60", kind = "Dungeon" } },
    [1427] = { { x = 0.348, y = 0.840, name = "Blackrock Depths and Blackrock Spire", level = "52-60", kind = "Dungeon" } },
    [1418] = { { x = 0.443, y = 0.120, name = "Uldaman", level = "41-51", kind = "Dungeon" } },
    [1422] = { { x = 0.697, y = 0.732, name = "Scholomance", level = "58-60", kind = "Dungeon" } },
    [1423] = {
        { x = 0.277, y = 0.104, name = "Stratholme: Living", level = "58-60", kind = "Dungeon" },
        { x = 0.416, y = 0.171, name = "Stratholme: Undead", level = "58-60", kind = "Dungeon" },
    },
    [1435] = { { x = 0.695, y = 0.535, name = "Sunken Temple", level = "50-60", kind = "Dungeon" } },
    [1440] = { { x = 0.145, y = 0.142, name = "Blackfathom Deeps", level = "24-32", kind = "Dungeon" } },
    [1443] = { { x = 0.291, y = 0.625, name = "Maraudon", level = "46-55", kind = "Dungeon" } },
    [1444] = { { x = 0.590, y = 0.450, name = "Dire Maul", level = "55-60", kind = "Dungeon" } },
    [1453] = { { x = 0.524, y = 0.700, name = "The Stockade", level = "24-32", kind = "Dungeon" } },
    [1454] = { { x = 0.526, y = 0.490, name = "Ragefire Chasm", level = "13-18", kind = "Dungeon" } },
    [2548] = { { x = 0.375, y = 0.373, name = "Krol'dok Stronghold (Forever)", level = "40-47", kind = "Dungeon" } },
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

local pinLevel = PIN_LEVEL_FALLBACK   -- worked out once per Refresh

local function PlacePin(canvas, info)
    local pin = AcquirePin(canvas)
    pin.info = info
    pin:SetFrameLevel(pinLevel)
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

----------------------------------------------------------------------
-- Unexplored area reveal
-- The client only lists the overlays you have explored, so the full list per
-- zone comes from ns.mapOverlays (Core/MapOverlayData.lua, generated from the
-- client's own map tables). Overlays that are not explored are drawn on one
-- frame of ours on the map canvas, tinted dark when "Tint Unexplored" is on.
-- Blizzard draws the explored ones; we never touch those.
----------------------------------------------------------------------
local REVEAL_TILE = 256
local REVEAL_TINT = { 0.5, 0.5, 0.58 }
local revealHost
local revealTex = {}
local revealCount = 0

local function ClearReveal()
    for i = 1, revealCount do
        revealTex[i]:Hide()
    end
    revealCount = 0
    if revealHost then revealHost:Hide() end
end

-- The set of overlays the client reports as explored, keyed by position and size.
local function ExploredSet(mapID)
    local set = {}
    local X = C_MapExplorationInfo
    if not (X and X.GetExploredMapTextures) then return set end
    local ok, list = pcall(X.GetExploredMapTextures, mapID)
    if not ok or type(list) ~= "table" then return set end
    for _, e in ipairs(list) do
        local ox, oy = ns:SafeValue(e.offsetX), ns:SafeValue(e.offsetY)
        local w, h = ns:SafeValue(e.textureWidth), ns:SafeValue(e.textureHeight)
        if ox and oy and w and h then
            set[ox .. ":" .. oy .. ":" .. w .. ":" .. h] = true
        end
    end
    return set
end

-- Same level Blizzard uses for its own explored overlays, so ours sit with them
-- under every pin.
local function RevealLevel()
    local level
    if WorldMapFrame and WorldMapFrame.GetPinFrameLevelsManager then
        local mgr = WorldMapFrame:GetPinFrameLevelsManager()
        if mgr and mgr.GetValidFrameLevel and mgr.definitions
            and mgr.definitions["PIN_FRAME_LEVEL_MAP_EXPLORATION"] then
            local ok, result = pcall(mgr.GetValidFrameLevel, mgr, "PIN_FRAME_LEVEL_MAP_EXPLORATION", 1)
            if ok then level = ns:SafeValue(result) end
        end
    end
    return (type(level) == "number" and level > 0) and level or 1900
end

local function NextPow2(n)
    local p = 16
    while p < n do p = p * 2 end
    return p
end

function WorldMap:ApplyReveal(canvas, mapID, tint)
    ClearReveal()
    local data = ns.mapOverlays
    if not (data and C_Map and C_Map.GetMapArtID and C_Map.GetMapArtLayers) then return end
    local artID = ns:SafeValue(C_Map.GetMapArtID(mapID))
    local overlays = artID and data[artID]
    if not overlays then return end

    local ok, layers = pcall(C_Map.GetMapArtLayers, mapID)
    local layer = ok and type(layers) == "table" and layers[1] or nil
    if not layer or layer.tileWidth ~= REVEAL_TILE or layer.tileHeight ~= REVEAL_TILE then return end

    if not revealHost then
        revealHost = CreateFrame("Frame", nil, canvas)
    end
    revealHost:SetParent(canvas)
    revealHost:ClearAllPoints()
    revealHost:SetPoint("TOPLEFT", canvas, "TOPLEFT", 0, 0)
    revealHost:SetSize(canvas:GetWidth(), canvas:GetHeight())
    revealHost:SetFrameLevel(RevealLevel())

    local r, g, b = 1, 1, 1
    if tint then r, g, b = REVEAL_TINT[1], REVEAL_TINT[2], REVEAL_TINT[3] end

    local explored = ExploredSet(mapID)
    for _, o in ipairs(overlays) do
        local w, h, ox, oy = o[1], o[2], o[3], o[4]
        if not explored[ox .. ":" .. oy .. ":" .. w .. ":" .. h] then
            local cols = math.ceil(w / REVEAL_TILE)
            local rows = math.ceil(h / REVEAL_TILE)
            for row = 1, rows do
                local pixH = REVEAL_TILE
                local fileH = REVEAL_TILE
                if row == rows then
                    pixH = h % REVEAL_TILE
                    if pixH == 0 then pixH = REVEAL_TILE end
                    fileH = NextPow2(pixH)
                end
                for col = 1, cols do
                    local pixW = REVEAL_TILE
                    local fileW = REVEAL_TILE
                    if col == cols then
                        pixW = w % REVEAL_TILE
                        if pixW == 0 then pixW = REVEAL_TILE end
                        fileW = NextPow2(pixW)
                    end
                    local fileID = o[4 + (row - 1) * cols + col]
                    if fileID then
                        revealCount = revealCount + 1
                        local t = revealTex[revealCount]
                        if not t then
                            t = revealHost:CreateTexture(nil, "ARTWORK", nil, 0)
                            revealTex[revealCount] = t
                        end
                        t:SetTexture(fileID, nil, nil, "TRILINEAR")
                        t:SetTexCoord(0, pixW / fileW, 0, pixH / fileH)
                        t:SetSize(pixW, pixH)
                        t:ClearAllPoints()
                        t:SetPoint("TOPLEFT", revealHost, "TOPLEFT",
                            ox + REVEAL_TILE * (col - 1), -(oy + REVEAL_TILE * (row - 1)))
                        t:SetVertexColor(r, g, b, 1)
                        t:Show()
                    end
                end
            end
        end
    end
    revealHost:SetShown(revealCount > 0)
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
    ClearReveal()
    if not WorldMapFrame or not WorldMapFrame:IsShown() then return end

    local db = ns:GetDB().worldMap
    if not db or not db.enabled then return end

    local canvas = WorldMapFrame:GetCanvas()
    local mapID = WorldMapFrame:GetMapID()
    if not canvas or not mapID then return end

    if db.revealMap then
        self:ApplyReveal(canvas, mapID, db.tintUnexplored)
    end

    pinLevel = PinLevel()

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
            local mine = F and ((faction == F.Neutral)
                or (playerFaction == "Alliance" and faction == F.Alliance)
                or (playerFaction == "Horde" and faction == F.Horde))
            -- Other-faction flight masters are not drawn at all (the user's choice).
            if onMap and mine then
                local unknown = ns:SafeValue(node.isUndiscovered) and true or false
                local factionText = "Neutral"
                if faction == F.Alliance then factionText = "Alliance"
                elseif faction == F.Horde then factionText = "Horde" end
                PlacePin(canvas, {
                    x = pos.x,
                    y = pos.y,
                    name = ns:SafeValue(node.name) or "Flight Master",
                    subtext = (unknown and "Unknown Flight Path" or "Known Flight Path") .. " | " .. factionText,
                    icon = "Interface\\MINIMAP\\Tracking\\FlightMaster",
                    size = FLIGHT_PIN_SIZE,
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
                        subtext = (d.size and string.format("%s | %s", d.kind, d.size))
                            or (d.level and string.format("%s | Level %s", d.kind, d.level))
                            or d.kind,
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
    for _, event in ipairs({ "TAXIMAP_OPENED", "TAXI_NODE_STATUS_CHANGED", "MAP_EXPLORATION_UPDATED" }) do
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