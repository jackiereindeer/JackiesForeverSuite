local addonName, ns = ...
ns.name = addonName
ns.modules = {}
ns.session = {}

local eventFrame = CreateFrame("Frame")
ns.eventFrame = eventFrame

local listeners = {}

function ns:RegisterEvent(event, callback)
    if not listeners[event] then
        listeners[event] = {}
        eventFrame:RegisterEvent(event)
    end
    table.insert(listeners[event], callback)
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    local list = listeners[event]
    if not list then return end
    for _, fn in ipairs(list) do
        fn(event, ...)
    end
end)

function ns:RegisterModule(key, moduleTable)
    ns.modules[key] = moduleTable
end

function ns:GetDB()
    return JackiesForeverSuiteDB
end

function ns:IsCombatLocked()
    return InCombatLockdown and InCombatLockdown()
end

function ns:SafeValue(val)
    if issecretvalue and issecretvalue(val) then
        return nil
    end
    return val
end

function ns:Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff9966ff[JackiesForeverSuite]|r " .. tostring(msg))
end

local function MergeDefaults(target, defaults)
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            if type(target[k]) ~= "table" then
                target[k] = {}
            end
            MergeDefaults(target[k], v)
        elseif target[k] == nil then
            target[k] = v
        end
    end
end

ns:RegisterEvent("ADDON_LOADED", function(_, loadedAddon)
    if loadedAddon ~= addonName then return end

    if type(JackiesForeverSuiteDB) ~= "table" then
        JackiesForeverSuiteDB = {}
    end

    MergeDefaults(JackiesForeverSuiteDB, ns.defaults)

    if type(JackiesForeverSuiteDB._session) ~= "table" then
        JackiesForeverSuiteDB._session = {}
    end
    ns.session = JackiesForeverSuiteDB._session

    for _, mod in pairs(ns.modules) do
        if mod.OnInit then
            mod:OnInit()
        end
    end
end)

ns:RegisterEvent("PLAYER_ENTERING_WORLD", function(_, isInitialLogin, isReloadingUi)
    if isInitialLogin and not isReloadingUi then
        JackiesForeverSuiteDB._session = {
            windowPositions = {},
            sessionStart = GetTime(),
        }
        ns.session = JackiesForeverSuiteDB._session
    elseif not ns.session.sessionStart then
        ns.session.sessionStart = GetTime()
    end

    for _, mod in pairs(ns.modules) do
        if mod.OnEnable then
            mod:OnEnable()
        end
    end
end)