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
        lootSparkles = false,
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
        classPortraits = false,    -- class icon instead of the 3D head on player portraits
        hideHotkeys = false,
        hideMacroText = false,
        hideGryphons = false,
        classColorFrames = true,   -- class-colored strip behind the player name
        eliteDragon = "none",      -- dragon on the player frame: "none", "gold" (elite) or "silver" (rare)
    },
    windowMover = {
        enabled = true,
    },
    buffReminders = {
        enabled = true,
        hideInCities = true,    -- "Turn Off in Cities": no reminder icons in the six capital cities
        iconSize = 44,
        point = "CENTER",
        relPoint = "CENTER",
        x = 0,
        y = 120,
        -- Filled in per class from the checkboxes on the Buffs tab. Left empty
        -- here because merging defaults would put removed entries back on reload.
        classBuffs = {},
        wellFed = false,        -- remind when no "Well Fed" buff (any food), every class
        wellFedFood = 0,        -- item ID the Well Fed icon eats when clicked (0 = none)
        wellRested = false,     -- remind when no "Well-Rested" buff (Cozy Sleeping Bag), every class
    },
    swingTimer = {
        darkStyle = true,       -- "Better Swing Timer": off = Blizzard's own look
        style = "dark",         -- "dark" (Dark Blizzard), "classic", "rounded"
        color = { r = 0.68, g = 0.16, b = 0.16 },   -- fill color (deep crimson)
    },
    sealTwister = {
        enabled = true,         -- icon row under the swing timer, one icon per saved Echo
        requireTalent = false,  -- false = test mode: any Paladin, no Retribution or talent check
        glowThreshold = 3,      -- glow once this many Echoes are saved (1 to 3)
        redFlash = false,       -- red, faster pulse instead of the gold one
    },
    sealReminder = {
        enabled = true,         -- in combat: chosen seal's icon mid-screen when missing, faint in its last 5 seconds
        seals = { "Seal of Righteousness" },   -- ordered list; only the first is used until seal twisting orders exist
    },
    dotCalculator = {
        enabled = true,         -- shaded block on target and nameplate health bars
        showSkull = true,       -- skull when the DoTs alone are enough to kill
        opacity = 0.6,          -- 0.1 to 1.0
        color = { r = 0.55, g = 0.15, b = 0.65 },
        ticks = {},             -- learned: spellID -> damage per tick
        intervals = {},         -- learned: spellID -> seconds between ticks
    },
    fishingEnhancer = {
        key = "",               -- saved fishing key ("" = none), e.g. "SPACE"
        softInteract = true,    -- raise SoftTargetInteract while fishing so the bobber can be picked, then restore it
    },
    castBar = {
        enabled = true,         -- our cast bar on, Blizzard's player cast bar off
        unlocked = false,       -- true = sample bar shown and draggable
        style = "classic",      -- "classic", "rounded", "blizzard", "slim"
        showLatency = true,     -- red slit at the end of the bar for your lag
        color = { r = 0.95, g = 0.75, b = 0.15 },   -- fill color (gold)
        point = "CENTER",
        relPoint = "CENTER",
        x = 0,
        y = -180,
    },
    macroMaker = {
        perCharacter = true,    -- true = character macros, false = account macros
        putOnCursor = true,     -- true = pick the macro up after making it, false = leave it in the macro list
        macroType = "mouseover",
        combo = {
            hands = false,      -- /use slot 10
            waist = false,      -- /use slot 6
            trinket1 = false,   -- /use slot 13
            trinket2 = false,   -- /use slot 14
        },
    },
}