local addonName, ns = ...
local QoL = {}
ns:RegisterModule("QoL", QoL)

local function IsModifierHeld(mod)
    if mod == "ALT" then
        return IsAltKeyDown()
    end
    return IsShiftKeyDown()
end

local function IsRepeatableWithCost()
    local questID = GetQuestID and GetQuestID() or 0
    local isRepeatable = questID > 0 and C_QuestLog and C_QuestLog.IsRepeatableQuest and C_QuestLog.IsRepeatableQuest(questID)
    if not isRepeatable and QuestIsDaily then
        isRepeatable = QuestIsDaily()
    end
    if not isRepeatable then
        return false
    end
    local numItems = GetNumQuestItems and GetNumQuestItems() or 0
    local money = GetQuestMoneyToGet and GetQuestMoneyToGet() or 0
    return (numItems > 0) or (money > 0)
end

function QoL:ApplyCVars()
    local db = ns:GetDB().qol
    if not db or not db.enabled then return end

    if db.maxCameraZoom then
        SetCVar("cameraDistanceMaxZoomFactor", db.cameraZoomFactor or 2.6)
    end
    if db.disableScreenEffects then
        SetCVar("ffxGlow", 0)
        SetCVar("ffxDeath", 0)
        SetCVar("ffxNether", 0)
    else
        SetCVar("ffxGlow", 1)
    end
    if db.disableDrunkHaze then
        SetCVar("ffxDrunk", 0)
    else
        SetCVar("ffxDrunk", 1)
    end
end

function QoL:OnEnable()
    self:ApplyCVars()
end

-- Auto-Sell Junk & Auto-Repair
ns:RegisterEvent("MERCHANT_SHOW", function()
    local db = ns:GetDB().qol
    if not db.enabled then return end

    if db.autoSellJunk and not IsModifierHeld(db.sellModifier) then
        for bag = 0, NUM_BAG_SLOTS or 4 do
            local numSlots = C_Container.GetContainerNumSlots(bag)
            for slot = 1, numSlots do
                local info = C_Container.GetContainerItemInfo(bag, slot)
                if info and info.quality == Enum.ItemQuality.Poor and not info.isLocked and not info.hasNoValue then
                    C_Container.UseContainerItem(bag, slot)
                end
            end
        end
    end

    if db.autoRepair ~= "disabled" and CanMerchantRepair and CanMerchantRepair() then
        local cost, canRepair = GetRepairAllCost()
        if canRepair and cost and cost > 0 then
            if db.autoRepair == "guild_first" and CanGuildBankRepair and CanGuildBankRepair() then
                RepairAllItems(true)
            elseif GetMoney() >= cost then
                RepairAllItems(false)
            end
        end
    end
end)

-- Fast Quest Automation
ns:RegisterEvent("GOSSIP_SHOW", function()
    local db = ns:GetDB().qol
    if not db.enabled or not db.fastQuest or IsModifierHeld(db.questModifier) then return end

    local activeQuests = C_GossipInfo.GetActiveQuests()
    for _, q in ipairs(activeQuests or {}) do
        if q.isComplete then
            C_GossipInfo.SelectActiveQuest(q.questID)
            return
        end
    end

    local availableQuests = C_GossipInfo.GetAvailableQuests()
    for _, q in ipairs(availableQuests or {}) do
        if not q.repeatable then
            C_GossipInfo.SelectAvailableQuest(q.questID)
            return
        end
    end

    local options = C_GossipInfo.GetOptions()
    if options and #options == 1 and #(activeQuests or {}) == 0 and #(availableQuests or {}) == 0 then
        C_GossipInfo.SelectOption(options[1].gossipOptionID)
    end
end)

ns:RegisterEvent("QUEST_GREETING", function()
    local db = ns:GetDB().qol
    if not db.enabled or not db.fastQuest or IsModifierHeld(db.questModifier) then return end

    for i = 1, GetNumActiveQuests() do
        local _, isComplete = GetActiveTitle(i)
        if isComplete then
            SelectActiveQuest(i)
            return
        end
    end
    for i = 1, GetNumAvailableQuests() do
        local isTrivial, frequency, isRepeatable = GetAvailableQuestInfo(i)
        if not isRepeatable then
            SelectAvailableQuest(i)
            return
        end
    end
end)

ns:RegisterEvent("QUEST_DETAIL", function()
    local db = ns:GetDB().qol
    if not db.enabled or not db.fastQuest or IsModifierHeld(db.questModifier) then return end
    AcceptQuest()
end)

ns:RegisterEvent("QUEST_PROGRESS", function()
    local db = ns:GetDB().qol
    if not db.enabled or not db.fastQuest or IsModifierHeld(db.questModifier) then return end
    if IsRepeatableWithCost() then return end
    if IsQuestCompletable() then
        CompleteQuest()
    end
end)

ns:RegisterEvent("QUEST_COMPLETE", function()
    local db = ns:GetDB().qol
    if not db.enabled or not db.fastQuest or IsModifierHeld(db.questModifier) then return end
    if IsRepeatableWithCost() then return end

    local choices = GetNumQuestChoices() or 0
    if choices <= 1 then
        GetQuestReward(choices == 1 and 1 or 0)
    end
end)

-- Faster Auto-Loot
ns:RegisterEvent("LOOT_READY", function(_, autoLoot)
    local db = ns:GetDB().qol
    if not db.enabled or not db.fasterAutoLoot then return end
    if autoLoot or GetCVarBool("autoLootDefault") then
        for i = GetNumLootItems(), 1, -1 do
            LootSlot(i)
        end
    end
end)

-- Keep Audio Synced to OS Default Device
local function SyncAudioDevice()
    local db = ns:GetDB().qol
    if not db or not db.enabled or not db.keepAudioSynced then return end
    if InCinematic and InCinematic() then return end
    if MovieFrame and MovieFrame:IsShown() then return end
    if Sound_GameSystem_RestartSoundSystem then
        Sound_GameSystem_RestartSoundSystem()
    end
end

ns:RegisterEvent("VOICE_CHAT_OUTPUT_DEVICES_UPDATED", SyncAudioDevice)