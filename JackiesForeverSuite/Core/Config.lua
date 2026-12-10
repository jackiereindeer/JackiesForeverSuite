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
        width = 480,
        height = 20,
        fontSize = 11,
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
        blackoutMode = false,
        color = { r = 0.18, g = 0.18, b = 0.22 },
        flatBars = true,
        classPortraits = true,
        hideHotkeys = false,
        hideMacroText = false,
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
        classBuffs = {
            PALADIN = { "Blessing of Might", "Retribution Aura" },
            PRIEST  = { "Power Word: Fortitude", "Divine Spirit" },
            MAGE    = { "Arcane Intellect", "Ice Armor" },
            DRUID   = { "Mark of the Wild", "Thorns" },
            WARRIOR = { "Battle Shout" },
            WARLOCK = { "Demon Armor" },
            SHAMAN  = { "Lightning Shield" },
            HUNTER  = { "Aspect of the Hawk" },
            ROGUE   = {},
        },
    },
    future = {
        swingTimerPlaceholder = false,
        sealTwistPlaceholder = false,
    },
}