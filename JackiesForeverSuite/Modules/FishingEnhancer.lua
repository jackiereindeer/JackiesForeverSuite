local addonName, ns = ...
local FishingEnhancer = {}
ns:RegisterModule("FishingEnhancer", FishingEnhancer)

-- One key that casts Fishing when idle and interacts with the bobber while the
-- Fishing channel is running. The key only works while fishing is switched on
-- from the /jfs fishing menu. Every action is one real key press: nothing here
-- clicks or reels in for the player.
--
-- Override bindings are owned by one dedicated frame (JFSFishingOwner), so
-- ClearOverrideBindings(owner) hands the key straight back to its normal
-- action (Spacebar jumps again). Insecure code cannot change bindings in
-- combat, so the owner frame is a secure state-driver frame that clears its own
-- bindings the moment combat starts.

local CAST_BUTTON = "JFSFishingCastButton"
local INTERACT_COMMAND = "INTERACTTARGET"
local SOFT_CVAR = "SoftTargetInteract"      -- 3 = soft-target everything, so the bobber can be picked
local SOFT_VALUE = "3"
local FISHING_IDS = { 131474, 7620 }        -- retail id, classic-era id (first one that resolves wins)
local FALLBACK_NAME = "Fishing"

local owner, castButton
local events = CreateFrame("Frame")
local active = false
local bobberOut = false
local fishingName
local cleanupPending = false                -- release work that had to wait for combat to end

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------
local function GetDB()
    local db = ns:GetDB()
    return db and db.fishingEnhancer
end

local function Notify()
    if FishingEnhancer.onChange then FishingEnhancer.onChange() end
end

local function GetFishingName()
    if fishingName then return fishingName end
    if C_Spell and C_Spell.GetSpellInfo then
        for _, id in ipairs(FISHING_IDS) do
            local ok, info = pcall(C_Spell.GetSpellInfo, id)
            if ok and type(info) == "table" and type(info.name) == "string" then
                fishingName = info.name
                return fishingName
            end
        end
    end
    fishingName = FALLBACK_NAME
    return fishingName
end

local function IsFishingKnown()
    if not (C_Spell and C_Spell.GetSpellInfo) then return true end
    return C_Spell.GetSpellInfo(GetFishingName()) ~= nil
end

-- Creates the owner frame and the cast button the first time they are needed.
-- Only called out of combat (Start refuses in combat).
local function EnsureFrames()
    if not owner then
        owner = CreateFrame("Frame", "JFSFishingOwner", UIParent, "SecureHandlerStateTemplate")
        -- The state driver passes the number 1 (it runs tonumber on the value).
        owner:SetAttribute("_onstate-combat", [[
            if newstate == 1 or newstate == "1" then self:ClearBindings() end
        ]])
        RegisterStateDriver(owner, "combat", "[combat] 1; 0")
    end
    if not castButton then
        castButton = CreateFrame("Button", CAST_BUTTON, UIParent, "SecureActionButtonTemplate")
        castButton:RegisterForClicks("AnyUp", "AnyDown")
        castButton:SetAttribute("type", "spell")
    end
    castButton:SetAttribute("spell", GetFishingName())
end

----------------------------------------------------------------------
-- Soft interact CVar (saved before we change it, put back afterwards)
----------------------------------------------------------------------
local function ApplySoftInteract()
    local db = GetDB()
    if not db or not db.softInteract or ns:IsCombatLocked() then return end
    if not GetCVar then return end
    local current = ns:SafeValue(GetCVar(SOFT_CVAR))
    if current == nil then return end
    if db.cvarBackup == nil then db.cvarBackup = current end
    if current ~= SOFT_VALUE then SetCVar(SOFT_CVAR, SOFT_VALUE) end
end

local function RestoreSoftInteract()
    local db = GetDB()
    if not db or db.cvarBackup == nil then return true end
    if ns:IsCombatLocked() then return false end
    if ns:SafeValue(GetCVar(SOFT_CVAR)) == SOFT_VALUE then
        SetCVar(SOFT_CVAR, db.cvarBackup)
    end
    db.cvarBackup = nil
    return true
end

----------------------------------------------------------------------
-- Bindings
----------------------------------------------------------------------
-- Binds the saved key to whichever action fits right now. Out of combat only.
local function ApplyBindings()
    if not owner or ns:IsCombatLocked() then return end
    ClearOverrideBindings(owner)
    local db = GetDB()
    if not active or not db or db.key == "" then return end
    if bobberOut then
        SetOverrideBinding(owner, true, db.key, INTERACT_COMMAND)
    else
        SetOverrideBindingClick(owner, true, db.key, CAST_BUTTON, "LeftButton")
    end
end

local function ReleaseBindings()
    if owner and not ns:IsCombatLocked() then
        ClearOverrideBindings(owner)
        return true
    end
    return owner == nil
end

-- Reads the player's channel and rebinds when the bobber state changed.
local function RefreshBobber(event)
    local out
    if event == "UNIT_SPELLCAST_CHANNEL_STOP" then
        out = false
    else
        local name = UnitChannelInfo and ns:SafeValue((UnitChannelInfo("player")))
        out = (name ~= nil and name == GetFishingName())
    end
    if out == bobberOut then return end
    bobberOut = out
    ApplyBindings()
end

local function Watch(on)
    events:UnregisterAllEvents()
    if not on then return end
    events:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
    events:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
    events:RegisterEvent("PLAYER_REGEN_DISABLED")
end

events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        FishingEnhancer:Stop("combat")
    else
        RefreshBobber(event)
    end
end)

----------------------------------------------------------------------
-- Public API (used by the /jfs fishing window)
----------------------------------------------------------------------
function FishingEnhancer:IsActive() return active end

function FishingEnhancer:GetKey()
    local db = GetDB()
    return db and db.key or ""
end

-- Short readable name for the key box.
function FishingEnhancer:GetKeyText()
    local key = self:GetKey()
    if key == "" then return "Not bound" end
    return (key:gsub("SPACE", "Spacebar"))
end

function FishingEnhancer:SetKey(key)
    local db = GetDB()
    if not db then return end
    db.key = key or ""
    if active then
        if db.key == "" then
            self:Stop()
            return
        end
        ApplyBindings()
    end
    Notify()
end

function FishingEnhancer:Start()
    local db = GetDB()
    if not db or active then return end
    if ns:IsCombatLocked() then
        ns:Print("Can't start fishing in combat.")
        return
    end
    if db.key == "" then
        ns:Print("Set a fishing key first.")
        return
    end
    if not IsFishingKnown() then
        ns:Print("Fishing isn't learned.")
        return
    end
    EnsureFrames()
    active = true
    bobberOut = false
    ApplySoftInteract()
    Watch(true)
    RefreshBobber()
    ApplyBindings()
    Notify()
end

-- Stops fishing and gives the key back. Safe to call at any time; anything
-- that cannot be done in combat is finished when combat ends.
function FishingEnhancer:Stop(reason)
    local was = active
    active = false
    bobberOut = false
    Watch(false)
    local released = ReleaseBindings()
    local restored = RestoreSoftInteract()
    cleanupPending = not (released and restored)
    if was and reason == "combat" then
        ns:Print("Fishing stopped: combat.")
    end
    Notify()
end

-- Clears the key and stops fishing. The key goes back to its normal action.
function FishingEnhancer:ClearKey()
    self:Stop()
    local db = GetDB()
    if db then db.key = "" end
    Notify()
end

----------------------------------------------------------------------
-- Module hooks
----------------------------------------------------------------------
function FishingEnhancer:OnInit()
    -- The module used to be called BetterFishing. Move its saved settings
    -- (key, softInteract, cvarBackup) to the new name once, then drop the old.
    local root = ns:GetDB()
    if root and type(root.betterFishing) == "table" then
        root.fishingEnhancer = root.fishingEnhancer or {}
        for k, v in pairs(root.betterFishing) do
            root.fishingEnhancer[k] = v
        end
        root.betterFishing = nil
    end

    -- Put back a CVar left changed by a crash or a /reload while fishing.
    RestoreSoftInteract()
    ns:RegisterEvent("PLAYER_REGEN_ENABLED", function()
        if cleanupPending and not active then
            local released = ReleaseBindings()
            local restored = RestoreSoftInteract()
            cleanupPending = not (released and restored)
        end
    end)
end

function FishingEnhancer:OnEnable()
    -- Runs after every loading screen. Nothing to redo while fishing is off.
    if not active then RestoreSoftInteract() end
end
