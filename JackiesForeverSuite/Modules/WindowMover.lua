local addonName, ns = ...
local WindowMover = {}
ns:RegisterModule("WindowMover", WindowMover)

local MOVABLE_FRAMES = {
    "CharacterFrame", "SpellBookFrame", "PlayerSpellsFrame", "QuestFrame",
    "MerchantFrame", "GossipFrame", "BankFrame", "MailFrame",
    "FriendsFrame", "PVEFrame", "AchievementFrame", "AuctionHouseFrame",
    "ProfessionsFrame", "CommunitiesFrame", "CollectionsJournal",
    "EncounterJournal", "MacroFrame", "InspectFrame",
}

local hooked = {}

local function SaveSessionState(frame)
    local name = frame:GetName()
    if not name then return end
    local p, _, rp, x, y = frame:GetPoint()
    ns.session.windowPositions = ns.session.windowPositions or {}
    ns.session.windowPositions[name] = {
        point = p,
        relPoint = rp,
        x = x,
        y = y,
        scale = frame:GetScale(),
    }
end

local function RestoreSessionState(frame)
    if ns:IsCombatLocked() then return end
    local name = frame:GetName()
    local saved = name and ns.session.windowPositions and ns.session.windowPositions[name]
    if saved then
        if saved.scale then frame:SetScale(saved.scale) end
        if saved.point then
            frame:ClearAllPoints()
            frame:SetPoint(saved.point, UIParent, saved.relPoint, saved.x, saved.y)
        end
    end
end

local function HookWindow(frame)
    if not frame or hooked[frame] then return end
    hooked[frame] = true

    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")

    frame:HookScript("OnDragStart", function(self)
        if not ns:GetDB().windowMover.enabled or ns:IsCombatLocked() then return end
        self:StartMoving()
    end)

    frame:HookScript("OnDragStop", function(self)
        if ns:IsCombatLocked() then return end
        self:StopMovingOrSizing()
        SaveSessionState(self)
    end)

    frame:HookScript("OnMouseWheel", function(self, delta)
        if not ns:GetDB().windowMover.enabled or ns:IsCombatLocked() then return end
        if IsControlKeyDown() then
            local newScale = math.max(0.5, math.min(1.8, self:GetScale() + (delta * 0.05)))
            self:SetScale(newScale)
            SaveSessionState(self)
        end
    end)

    frame:HookScript("OnMouseUp", function(self, button)
        if not ns:GetDB().windowMover.enabled or ns:IsCombatLocked() then return end
        if button == "RightButton" then
            if IsControlKeyDown() then
                self:SetScale(1.0)
                SaveSessionState(self)
            elseif IsShiftKeyDown() then
                local name = self:GetName()
                if name and ns.session.windowPositions then
                    ns.session.windowPositions[name] = nil
                end
                if UpdateUIPanelPositions then
                    UpdateUIPanelPositions(self)
                end
            end
        end
    end)

    frame:HookScript("OnShow", function(self)
        if ns:GetDB().windowMover.enabled then
            RestoreSessionState(self)
        end
    end)
end

function WindowMover:ApplyNoAutoClose()
    if ns:IsCombatLocked() then return end
    local db = ns:GetDB().windowMover
    if not db or not db.enabled or not db.noAutoClose then return end
    if UIPanelWindows then
        for _, name in ipairs(MOVABLE_FRAMES) do
            if UIPanelWindows[name] then
                UIPanelWindows[name].allowOtherPanels = 1
            end
        end
    end
end

function WindowMover:ScanFrames()
    for _, name in ipairs(MOVABLE_FRAMES) do
        if _G[name] then
            HookWindow(_G[name])
        end
    end
    self:ApplyNoAutoClose()
end

function WindowMover:OnEnable()
    self:ScanFrames()
end

ns:RegisterEvent("ADDON_LOADED", function()
    if ns:GetDB() and ns:GetDB().windowMover then
        WindowMover:ScanFrames()
    end
end)