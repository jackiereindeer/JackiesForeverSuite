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

-- Runs fn, and if it errors, reports the error the normal way (BugSack shows it)
-- instead of letting it stop everything that runs after it. One broken module
-- or event handler no longer takes the rest of the addon down with it.
local function SafeRun(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then
        local handler = geterrorhandler and geterrorhandler()
        if handler then handler(err) end
    end
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    local list = listeners[event]
    if not list then return end
    for _, fn in ipairs(list) do
        SafeRun(fn, event, ...)
    end
end)

-- Modules are kept in the order they register (the .toc load order), so they
-- always start up in the same order.
local moduleOrder = {}

function ns:RegisterModule(key, moduleTable)
    if not ns.modules[key] then
        moduleOrder[#moduleOrder + 1] = moduleTable
    end
    ns.modules[key] = moduleTable
end

-- Calls a method (like OnInit) on every module, in order, with errors contained.
local function CallOnModules(methodName)
    for _, mod in ipairs(moduleOrder) do
        local method = mod[methodName]
        if method then
            SafeRun(method, mod)
        end
    end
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
    -- E6805E is the coral accent of the settings window (0.90, 0.50, 0.37).
    DEFAULT_CHAT_FRAME:AddMessage("|cffE6805E[JackiesForeverSuite]|r " .. tostring(msg))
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
    JackiesForeverSuiteDB.future = nil   -- old placeholder settings, no longer used

    if type(JackiesForeverSuiteDB._session) ~= "table" then
        JackiesForeverSuiteDB._session = {}
    end
    ns.session = JackiesForeverSuiteDB._session

    CallOnModules("OnInit")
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

    CallOnModules("OnEnable")
end)