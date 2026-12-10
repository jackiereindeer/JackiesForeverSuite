local addonName, ns = ...

local mainFrame
local tabs = {}
local panels = {}

local function CreateCheckbox(parent, label, x, y, getter, setter)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetPoint("TOPLEFT", x, y)
    cb.Text:SetText(label)
    cb.Text:SetFontObject("GameFontHighlight")
    cb:SetScript("OnShow", function(self)
        self:SetChecked(getter())
    end)
    cb:SetScript("OnClick", function(self)
        setter(self:GetChecked() and true or false)
    end)
    return cb
end

local function CreateSlider(parent, label, x, y, minVal, maxVal, step, getter, setter)
    local slider = CreateFrame("Slider", nil, parent, "OptionsSliderTemplate")
    slider:SetPoint("TOPLEFT", x, y)
    slider:SetWidth(200)
    slider:SetMinMaxValues(minVal, maxVal)
    slider:SetValueStep(step)
    slider:SetObeyStepOnDrag(true)
    slider.Low:SetText(tostring(minVal))
    slider.High:SetText(tostring(maxVal))

    local function UpdateText(val)
        slider.Text:SetText(string.format("%s: %.1f", label, val))
    end

    slider:SetScript("OnShow", function(self)
        local v = getter()
        self:SetValue(v)
        UpdateText(v)
    end)
    slider:SetScript("OnValueChanged", function(self, value)
        value = math.floor((value / step) + 0.5) * step
        UpdateText(value)
        setter(value)
    end)
    return slider
end

local function CreateButton(parent, text, x, y, w, h, onClick)
    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetPoint("TOPLEFT", x, y)
    btn:SetSize(w, h)
    btn:SetText(text)
    btn:SetScript("OnClick", onClick)
    return btn
end

local function CreateCycleButton(parent, label, x, y, options, getter, setter)
    local lbl = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    lbl:SetPoint("TOPLEFT", x, y)
    lbl:SetText(label)

    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetPoint("LEFT", lbl, "RIGHT", 10, 0)
    btn:SetSize(140, 22)

    local function Refresh()
        local cur = getter()
        for _, opt in ipairs(options) do
            if opt.value == cur then
                btn:SetText(opt.label)
                return
            end
        end
        btn:SetText(tostring(cur))
    end

    btn:SetScript("OnShow", Refresh)
    btn:SetScript("OnClick", function()
        local cur = getter()
        local idx = 1
        for i, opt in ipairs(options) do
            if opt.value == cur then
                idx = (i % #options) + 1
                break
            end
        end
        setter(options[idx].value)
        Refresh()
    end)
    return btn
end

local function SelectTab(index)
    for i, p in ipairs(panels) do
        p:SetShown(i == index)
    end
    for i, t in ipairs(tabs) do
        if i == index then
            t:Disable()
        else
            t:Enable()
        end
    end
end

local function BuildSettingsWindow()
    if mainFrame then return mainFrame end

    mainFrame = CreateFrame("Frame", "JackiesForeverSuiteFrame", UIParent, "BackdropTemplate")
    mainFrame:SetSize(640, 480)
    mainFrame:SetPoint("CENTER")
    mainFrame:SetFrameStrata("DIALOG")
    mainFrame:SetMovable(true)
    mainFrame:EnableMouse(true)
    mainFrame:RegisterForDrag("LeftButton")
    mainFrame:SetScript("OnDragStart", mainFrame.StartMoving)
    mainFrame:SetScript("OnDragStop", mainFrame.StopMovingOrSizing)
    mainFrame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    mainFrame:SetBackdropColor(0.08, 0.08, 0.10, 0.95)
    mainFrame:SetBackdropBorderColor(0.45, 0.30, 0.75, 1)
    mainFrame:Hide()

    local title = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -14)
    title:SetText("|cffb388ffJackiesForeverSuite|r  |cff888888(/reindeer)|r")

    local closeBtn = CreateFrame("Button", nil, mainFrame, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", -4, -4)

    local reloadBtn = CreateButton(mainFrame, "Reload UI", 520, -10, 85, 22, function()
        ReloadUI()
    end)
    reloadBtn:ClearAllPoints()
    reloadBtn:SetPoint("RIGHT", closeBtn, "LEFT", -6, 0)

    local tabNames = { "QoL", "World Map", "Tracker Bar", "Dark UI", "Windows", "Buffs", "Future" }
    for i, name in ipairs(tabNames) do
        local tabBtn = CreateFrame("Button", nil, mainFrame, "UIPanelButtonTemplate")
        tabBtn:SetSize(82, 24)
        tabBtn:SetPoint("TOPLEFT", 14 + (i - 1) * 86, -42)
        tabBtn:SetText(name)
        tabBtn:SetScript("OnClick", function() SelectTab(i) end)
        tabs[i] = tabBtn

        local panel = CreateFrame("Frame", nil, mainFrame, "BackdropTemplate")
        panel:SetPoint("TOPLEFT", 14, -74)
        panel:SetPoint("BOTTOMRIGHT", -14, 14)
        panel:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 10,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
        panel:SetBackdropColor(0.12, 0.12, 0.15, 0.85)
        panel:SetBackdropBorderColor(0.25, 0.25, 0.30, 1)
        panel:Hide()
        panels[i] = panel
    end

    local db = ns:GetDB()

    -- Tab 1: QoL
    do
        local p = panels[1]
        CreateCheckbox(p, "Enable QoL Module", 16, -14,
            function() return db.qol.enabled end,
            function(v) db.qol.enabled = v; if ns.modules.QoL then ns.modules.QoL:ApplyCVars() end end)
        CreateCheckbox(p, "Auto-Sell Grey Junk", 16, -44,
            function() return db.qol.autoSellJunk end,
            function(v) db.qol.autoSellJunk = v end)
        CreateCycleButton(p, "Sell Pause Key:", 240, -50,
            { { label = "Shift", value = "SHIFT" }, { label = "Alt", value = "ALT" } },
            function() return db.qol.sellModifier end,
            function(v) db.qol.sellModifier = v end)
        CreateCycleButton(p, "Auto-Repair Mode:", 16, -80,
            {
                { label = "Guild Bank First", value = "guild_first" },
                { label = "Personal Gold", value = "personal_only" },
                { label = "Disabled", value = "disabled" },
            },
            function() return db.qol.autoRepair end,
            function(v) db.qol.autoRepair = v end)
        CreateCheckbox(p, "Fast Quest Accept / Complete / Skip Gossip", 16, -112,
            function() return db.qol.fastQuest end,
            function(v) db.qol.fastQuest = v end)
        CreateCycleButton(p, "Quest Pause Key:", 360, -118,
            { { label = "Shift", value = "SHIFT" }, { label = "Alt", value = "ALT" } },
            function() return db.qol.questModifier end,
            function(v) db.qol.questModifier = v end)
        CreateCheckbox(p, "Faster Auto-Loot", 16, -142,
            function() return db.qol.fasterAutoLoot end,
            function(v) db.qol.fasterAutoLoot = v end)
        CreateCheckbox(p, "Max Camera Zoom", 16, -172,
            function() return db.qol.maxCameraZoom end,
            function(v) db.qol.maxCameraZoom = v; if ns.modules.QoL then ns.modules.QoL:ApplyCVars() end end)
        CreateSlider(p, "Camera Zoom Factor", 240, -176, 1.0, 2.6, 0.1,
            function() return db.qol.cameraZoomFactor end,
            function(v) db.qol.cameraZoomFactor = v; if ns.modules.QoL then ns.modules.QoL:ApplyCVars() end end)
        CreateCheckbox(p, "Disable Screen Effects (ffxGlow / ffxDeath / ffxNether)", 16, -214,
            function() return db.qol.disableScreenEffects end,
            function(v) db.qol.disableScreenEffects = v; if ns.modules.QoL then ns.modules.QoL:ApplyCVars() end end)
        CreateCheckbox(p, "Disable Drunken Haze (ffxDrunk)", 16, -244,
            function() return db.qol.disableDrunkHaze end,
            function(v) db.qol.disableDrunkHaze = v; if ns.modules.QoL then ns.modules.QoL:ApplyCVars() end end)
        CreateCheckbox(p, "Keep Audio Synced to OS Default Output Device", 16, -274,
            function() return db.qol.keepAudioSynced end,
            function(v) db.qol.keepAudioSynced = v end)
    end

    -- Tab 2: World Map
    do
        local p = panels[2]
        CreateCheckbox(p, "Enable World Map Module", 16, -14,
            function() return db.worldMap.enabled end,
            function(v) db.worldMap.enabled = v; if ns.modules.WorldMap then ns.modules.WorldMap:Refresh() end end)
        CreateCheckbox(p, "Reveal Unexplored Areas & Map Art", 16, -48,
            function() return db.worldMap.revealMap end,
            function(v) db.worldMap.revealMap = v; if ns.modules.WorldMap then ns.modules.WorldMap:Refresh() end end)
        CreateCheckbox(p, "Tint Unexplored Areas", 16, -78,
            function() return db.worldMap.tintUnexplored end,
            function(v) db.worldMap.tintUnexplored = v; if ns.modules.WorldMap then ns.modules.WorldMap:Refresh() end end)
        CreateCheckbox(p, "Show Faction Flight Masters", 16, -112,
            function() return db.worldMap.showFlightMasters end,
            function(v) db.worldMap.showFlightMasters = v; if ns.modules.WorldMap then ns.modules.WorldMap:Refresh() end end)
        CreateCheckbox(p, "Show Boats, Zeppelins & Trams", 16, -142,
            function() return db.worldMap.showTransport end,
            function(v) db.worldMap.showTransport = v; if ns.modules.WorldMap then ns.modules.WorldMap:Refresh() end end)
        CreateCheckbox(p, "Show Dungeons & Raids (Classic + Forever)", 16, -172,
            function() return db.worldMap.showDungeons end,
            function(v) db.worldMap.showDungeons = v; if ns.modules.WorldMap then ns.modules.WorldMap:Refresh() end end)
    end

    -- Tab 3: Tracker Bar
    do
        local p = panels[3]
        CreateCheckbox(p, "Enable Multi-Mode Tracker Bar", 16, -14,
            function() return db.tracker.enabled end,
            function(v) db.tracker.enabled = v; if ns.modules.TrackerBar then ns.modules.TrackerBar:Refresh() end end)
        CreateCheckbox(p, "Lock Bar Position", 240, -14,
            function() return db.tracker.locked end,
            function(v) db.tracker.locked = v; if ns.modules.TrackerBar then ns.modules.TrackerBar:Refresh() end end)
        CreateCycleButton(p, "Tracker Mode:", 16, -52,
            {
                { label = "XP Mode", value = "XP" },
                { label = "Reputation", value = "REP" },
                { label = "Honor (25k)", value = "HONOR" },
                { label = "PvP Rank Points", value = "RANK" },
            },
            function() return db.tracker.mode end,
            function(v) db.tracker.mode = v; if ns.modules.TrackerBar then ns.modules.TrackerBar:Refresh() end end)
        CreateCycleButton(p, "Bar Texture:", 310, -52,
            {
                { label = "Flat", value = "Flat" },
                { label = "Blizzard", value = "Blizzard" },
                { label = "Minimal", value = "Minimal" },
            },
            function() return db.tracker.texture end,
            function(v) db.tracker.texture = v; if ns.modules.TrackerBar then ns.modules.TrackerBar:Refresh() end end)
        CreateSlider(p, "Bar Width", 16, -96, 260, 900, 10,
            function() return db.tracker.width end,
            function(v) db.tracker.width = v; if ns.modules.TrackerBar then ns.modules.TrackerBar:Refresh() end end)
        CreateSlider(p, "Bar Height", 260, -96, 12, 40, 1,
            function() return db.tracker.height end,
            function(v) db.tracker.height = v; if ns.modules.TrackerBar then ns.modules.TrackerBar:Refresh() end end)
        CreateSlider(p, "Font Size", 16, -146, 8, 18, 1,
            function() return db.tracker.fontSize end,
            function(v) db.tracker.fontSize = v; if ns.modules.TrackerBar then ns.modules.TrackerBar:Refresh() end end)
        CreateCycleButton(p, "Font Outline:", 260, -150,
            {
                { label = "Outline", value = "OUTLINE" },
                { label = "Thick", value = "THICKOUTLINE" },
                { label = "None", value = "" },
            },
            function() return db.tracker.fontOutline end,
            function(v) db.tracker.fontOutline = v; if ns.modules.TrackerBar then ns.modules.TrackerBar:Refresh() end end)
        CreateCheckbox(p, "Hide Blizzard Default XP Bar", 16, -190,
            function() return db.tracker.hideBlizzardXP end,
            function(v) db.tracker.hideBlizzardXP = v; if ns.modules.TrackerBar then ns.modules.TrackerBar:Refresh() end end)
        CreateCheckbox(p, "Auto-Hide XP Mode at Max Level", 16, -220,
            function() return db.tracker.autoHideMaxXP end,
            function(v) db.tracker.autoHideMaxXP = v; if ns.modules.TrackerBar then ns.modules.TrackerBar:Refresh() end end)
        CreateCheckbox(p, "Auto-Switch to Honor at Max Level", 16, -250,
            function() return db.tracker.autoSwitchMaxLevel end,
            function(v) db.tracker.autoSwitchMaxLevel = v; if ns.modules.TrackerBar then ns.modules.TrackerBar:Refresh() end end)
        CreateButton(p, "Reset Session Timer", 16, -288, 150, 24, function()
            if ns.modules.TrackerBar then ns.modules.TrackerBar:ResetSession() end
        end)
        CreateButton(p, "Cycle Watched Faction", 180, -288, 160, 24, function()
            if ns.modules.TrackerBar then ns.modules.TrackerBar:CycleFaction() end
        end)
    end

    -- Tab 4: Dark UI
    do
        local p = panels[4]
        CreateCheckbox(p, "Enable SUI Dark UI Module", 16, -14,
            function() return db.darkUI.enabled end,
            function(v) db.darkUI.enabled = v; if ns.modules.DarkUI then ns.modules.DarkUI:ApplyAll() end end)
        CreateCheckbox(p, "Blackout Mode (Pure Dark Preset)", 16, -44,
            function() return db.darkUI.blackoutMode end,
            function(v) db.darkUI.blackoutMode = v; if ns.modules.DarkUI then ns.modules.DarkUI:ApplyAll() end end)
        CreateButton(p, "Pick Dark Tint Color", 16, -80, 155, 24, function()
            local c = db.darkUI.color
            local info = {
                r = c.r, g = c.g, b = c.b,
                swatchFunc = function()
                    local r, g, b = ColorPickerFrame:GetColorRGB()
                    db.darkUI.color = { r = r, g = g, b = b }
                    db.darkUI.blackoutMode = false
                    if ns.modules.DarkUI then ns.modules.DarkUI:ApplyAll() end
                end,
                cancelFunc = function(prev)
                    db.darkUI.color = { r = prev.r, g = prev.g, b = prev.b }
                    if ns.modules.DarkUI then ns.modules.DarkUI:ApplyAll() end
                end,
            }
            ColorPickerFrame:SetupColorPickerAndShow(info)
        end)
        CreateCheckbox(p, "Flat Status Bar Textures (Unit Frames & Castbars)", 16, -120,
            function() return db.darkUI.flatBars end,
            function(v) db.darkUI.flatBars = v; if ns.modules.DarkUI then ns.modules.DarkUI:ApplyAll() end end)
        CreateCheckbox(p, "Class-Colored / Class Icon Player Portraits", 16, -150,
            function() return db.darkUI.classPortraits end,
            function(v) db.darkUI.classPortraits = v; if ns.modules.DarkUI then ns.modules.DarkUI:ApplyAll() end end)
        CreateCheckbox(p, "Hide Action Bar Keybind / Hotkey Text", 16, -180,
            function() return db.darkUI.hideHotkeys end,
            function(v) db.darkUI.hideHotkeys = v; if ns.modules.DarkUI then ns.modules.DarkUI:ApplyActionBarText() end end)
        CreateCheckbox(p, "Hide Action Bar Macro Name Text", 16, -210,
            function() return db.darkUI.hideMacroText end,
            function(v) db.darkUI.hideMacroText = v; if ns.modules.DarkUI then ns.modules.DarkUI:ApplyActionBarText() end end)
    end

    -- Tab 5: Window Mover
    do
        local p = panels[5]
        CreateCheckbox(p, "Enable BlizzMove (Drag & Scale Blizzard Windows)", 16, -14,
            function() return db.windowMover.enabled end,
            function(v) db.windowMover.enabled = v end)
        CreateCheckbox(p, "NoAutoClose (Keep Multiple Panels Open)", 16, -44,
            function() return db.windowMover.noAutoClose end,
            function(v) db.windowMover.noAutoClose = v; if ns.modules.WindowMover then ns.modules.WindowMover:ApplyNoAutoClose() end end)

        local help = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        help:SetPoint("TOPLEFT", 18, -86)
        help:SetWidth(560)
        help:SetJustifyH("LEFT")
        help:SetText(
            "Controls:\n" ..
            "• Drag any supported Blizzard window to move it.\n" ..
            "• Ctrl + Mouse Wheel over a window to scale it.\n" ..
            "• Ctrl + Right-Click to reset scale.\n" ..
            "• Shift + Right-Click to reset position.\n\n" ..
            "Positions persist across /reload and reset on a fresh login."
        )
    end

    -- Tab 6: Buff Reminders
    do
        local p = panels[6]
        CreateCheckbox(p, "Enable Per-Class Missing Buff Reminders", 16, -14,
            function() return db.buffReminders.enabled end,
            function(v) db.buffReminders.enabled = v; if ns.modules.BuffReminders then ns.modules.BuffReminders:UpdateState() end end)

        local _, classFile = UnitClass("player")
        local infoLbl = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        infoLbl:SetPoint("TOPLEFT", 18, -50)
        infoLbl:SetText("Watched Self-Buffs for " .. (classFile or "Player") .. ":")

        local listText = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        listText:SetPoint("TOPLEFT", 18, -74)
        listText:SetWidth(560)
        listText:SetJustifyH("LEFT")

        local function RefreshList()
            local list = db.buffReminders.classBuffs[classFile] or {}
            if #list == 0 then
                listText:SetText("|cff888888(None configured)|r")
            else
                listText:SetText("• " .. table.concat(list, "\n• "))
            end
        end
        p:HookScript("OnShow", RefreshList)

        local editBox = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
        editBox:SetSize(220, 24)
        editBox:SetPoint("TOPLEFT", 20, -230)
        editBox:SetAutoFocus(false)

        CreateButton(p, "Add Buff", 250, -230, 90, 24, function()
            local name = strtrim(editBox:GetText() or "")
            if name ~= "" then
                db.buffReminders.classBuffs[classFile] = db.buffReminders.classBuffs[classFile] or {}
                table.insert(db.buffReminders.classBuffs[classFile], name)
                editBox:SetText("")
                RefreshList()
                if ns.modules.BuffReminders then ns.modules.BuffReminders:UpdateState() end
            end
        end)

        CreateButton(p, "Remove Last", 346, -230, 100, 24, function()
            local list = db.buffReminders.classBuffs[classFile]
            if list and #list > 0 then
                table.remove(list)
                RefreshList()
                if ns.modules.BuffReminders then ns.modules.BuffReminders:UpdateState() end
            end
        end)
    end

    -- Tab 7: Future Hooks
    do
        local p = panels[7]
        local txt = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        txt:SetPoint("TOPLEFT", 18, -20)
        txt:SetWidth(560)
        txt:SetJustifyH("LEFT")
        txt:SetText(
            "Planned Future Modules (Hooks Registered):\n\n" ..
            "1. Weapon Swing Timer Bar (Modules/FutureHooks.lua)\n" ..
            "2. WoW: Forever Paladin Seal Twisting UI (Modules/FutureHooks.lua)\n\n" ..
            "These placeholders are ready for future implementation without touching core files."
        )
    end

    SelectTab(1)
    return mainFrame
end

function ns:ToggleSettings()
    local frame = BuildSettingsWindow()
    if frame:IsShown() then
        frame:Hide()
    else
        frame:Show()
    end
end

SLASH_JACKIESFOREVERSUITE1 = "/reindeer"
SlashCmdList["JACKIESFOREVERSUITE"] = function()
    ns:ToggleSettings()
end

-- Blizzard AddOns Settings Integration
ns:RegisterEvent("PLAYER_LOGIN", function()
    if Settings and Settings.RegisterCanvasLayoutCategory then
        local panel = CreateFrame("Frame")
        local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 16, -16)
        title:SetText("JackiesForeverSuite")

        local desc = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        desc:SetPoint("TOPLEFT", 16, -48)
        desc:SetText("Click below to open the standalone /reindeer configuration window.\nNote: Some UI changes (like Dark UI or Action Bar text) may require a /reload.")

        local btn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        btn:SetPoint("TOPLEFT", 16, -94)
        btn:SetSize(200, 28)
        btn:SetText("Open /reindeer Settings")
        btn:SetScript("OnClick", function()
            ns:ToggleSettings()
        end)

        local category = Settings.RegisterCanvasLayoutCategory(panel, "JackiesForeverSuite")
        Settings.RegisterAddOnCategory(category)
    end
end)