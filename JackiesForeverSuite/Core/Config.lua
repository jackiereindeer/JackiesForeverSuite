local addonName, ns = ...

ns.defaults = {
    qol = {
        enabled = true,
        autoSellJunk = true,
        sellModifier = "SHIFT", -- "SHIFT" or "ALT"
        autoRepair = "guild_first", -- "guild_first", "personal_only", "disabled"
        fastQuest = true,
        questModifier = "SHIFT", -- "SHIFT" or "ALT"
        fasterAutoLoot = true,
        maxCameraZoom = true,
        cameraZoomFactor = 2.6,
        disableScreenEffects = true,
        disableDrunkHaze = true,
        keepAudioSynced = true,
    },
    worldMap = {
        enabled = true,
        revealMap = true,
        tintUnexplored = true,
        showFlightMasters = true,
        showTransport = true,
        showDungeons = true,
    },
    tracker = {
        enabled = true,
        mode = "XP", -- "XP", "REP", "HONOR", "RANK"
        locked = false,
        layoutVersion = 4, -- bumped when the default size changes; see TrackerBar:OnInit
        width = 640,
        height = 30,
        fontSize = 15,
        fontOutline = "OUTLINE",
        texture = "Flat", -- "Flat", "Blizzard", "Minimal"
        hideBlizzardXP = true,
        autoHideMaxXP = false,
        autoSwitchMaxLevel = false,
        selectedFaction = "",
        point = "BOTTOM",
        relPoint = "BOTTOM",
        x = 0,
        y = 45,
    },
    darkUI = {
        enabled = true,
        color = { r = 0.18, g = 0.18, b = 0.22 },
        flatBars = true,
        classPortraits = true,
        hideHotkeys = false,
        hideMacroText = false,
        hideGryphons = false,
        classColorFrames = true,   -- class-colored strip behind the player name
    },
    windowMover = {
        enabled = true,
        noAutoClose = true,
    },
    buffReminders = {
        enabled = true,
        iconSize = 44,
        point = "CENTER",
        relPoint = "CENTER",
        x = 0,
        y = 120,
        -- Filled in per class from the checkboxes on the Buffs tab. Left empty
        -- here because merging defaults would put removed entries back on reload.
        classBuffs = {},
    },
    swingTimer = {
        darkStyle = true,       -- dark bar with a soft red fill on Blizzard's swing timer
    },
    macroMaker = {
        perCharacter = true,    -- true = character macros, false = account macros
        afterCreate = "cursor", -- "cursor" (pick it up) or "window" (open the macro window)
    },
    future = {
        swingTimerPlaceholder = false,
        sealTwistPlaceholder = false,
    },
}