local addonName, ns = ...

-- Buffs each class can keep up, used by the Buffs tab and BuffReminders.
--
-- name   Exact spell / buff name (English client).
-- alt    Other buff names that count as the same buff (group versions).
-- group  Buffs sharing a group can't be kept up together by you (auras, stances,
--        armors, your own blessings...). The Buffs tab only lets you check one
--        per group: checking another unchecks the first.
--
-- Only buffs you keep up out of combat belong here. Buffs that are applied and
-- refreshed during combat (seals, Shield Block, Slice and Dice...) are left out.
--
-- A buff you have not learned is never reminded about, so it is safe for this
-- list to include spells from every era.
-- The settings tab fits at most 27 entries per class.

-- Paladin seals offered by the Seal Reminder (Swing Timer page). Unlearned
-- seals are never reminded about.
ns.paladinSeals = {
    "Seal of Righteousness",
    "Seal of the Crusader",
    "Seal of Command",
    "Seal of Wisdom",
    "Seal of Light",
    "Seal of Justice",
    "Seal of Martyrdom",
}

ns.buffCatalog = {
    WARRIOR = {
        { name = "Battle Shout" },
        { name = "Commanding Shout" },
        { name = "Battle Stance", group = "stance" },
        { name = "Defensive Stance", group = "stance" },
        { name = "Berserker Stance", group = "stance" },
    },

    PALADIN = {
        -- One paladin can only keep one of their blessings on a target.
        { name = "Blessing of Might", alt = { "Greater Blessing of Might" }, group = "blessing" },
        { name = "Blessing of Wisdom", alt = { "Greater Blessing of Wisdom" }, group = "blessing" },
        { name = "Blessing of Kings", alt = { "Greater Blessing of Kings" }, group = "blessing" },
        { name = "Blessing of Salvation", alt = { "Greater Blessing of Salvation" }, group = "blessing" },
        { name = "Blessing of Light", alt = { "Greater Blessing of Light" }, group = "blessing" },
        { name = "Blessing of Sanctuary", alt = { "Greater Blessing of Sanctuary" }, group = "blessing" },
        { name = "Devotion Aura", group = "aura" },
        { name = "Retribution Aura", group = "aura" },
        { name = "Concentration Aura", group = "aura" },
        { name = "Sanctity Aura", group = "aura" },
        { name = "Shadow Resistance Aura", group = "aura" },
        { name = "Frost Resistance Aura", group = "aura" },
        { name = "Fire Resistance Aura", group = "aura" },
        { name = "Crusader Aura", group = "aura" },
        { name = "Righteous Fury" },
    },

    PRIEST = {
        { name = "Power Word: Fortitude", alt = { "Prayer of Fortitude" } },
        { name = "Divine Spirit", alt = { "Prayer of Spirit" } },
        { name = "Shadow Protection", alt = { "Prayer of Shadow Protection" } },
        { name = "Inner Fire" },
        { name = "Shadowform" },
        { name = "Vampiric Embrace" },
    },

    MAGE = {
        { name = "Arcane Intellect", alt = { "Arcane Brilliance" } },
        { name = "Frost Armor", group = "armor" },
        { name = "Ice Armor", group = "armor" },
        { name = "Mage Armor", group = "armor" },
        { name = "Molten Armor", group = "armor" },
        -- Dampen and Amplify Magic replace each other.
        { name = "Dampen Magic", group = "magic" },
        { name = "Amplify Magic", group = "magic" },
    },

    DRUID = {
        { name = "Mark of the Wild", alt = { "Gift of the Wild" } },
        { name = "Thorns" },
        { name = "Omen of Clarity" },
        { name = "Bear Form", group = "form" },
        { name = "Dire Bear Form", group = "form" },
        { name = "Cat Form", group = "form" },
        { name = "Moonkin Form", group = "form" },
        { name = "Tree of Life", group = "form" },
    },

    HUNTER = {
        { name = "Aspect of the Hawk", group = "aspect" },
        { name = "Aspect of the Monkey", group = "aspect" },
        { name = "Aspect of the Cheetah", group = "aspect" },
        { name = "Aspect of the Pack", group = "aspect" },
        { name = "Aspect of the Wild", group = "aspect" },
        { name = "Aspect of the Beast", group = "aspect" },
        { name = "Aspect of the Viper", group = "aspect" },
        { name = "Aspect of the Dragonhawk", group = "aspect" },
        { name = "Trueshot Aura" },
    },

    WARLOCK = {
        { name = "Demon Skin", group = "armor" },
        { name = "Demon Armor", group = "armor" },
        { name = "Fel Armor", group = "armor" },
        { name = "Unending Breath" },
        { name = "Soul Link" },
    },

    SHAMAN = {
        { name = "Lightning Shield", group = "shield" },
        { name = "Water Shield", group = "shield" },
    },

    DEATHKNIGHT = {
        { name = "Horn of Winter" },
        { name = "Blood Presence", group = "presence" },
        { name = "Frost Presence", group = "presence" },
        { name = "Unholy Presence", group = "presence" },
    },
}
