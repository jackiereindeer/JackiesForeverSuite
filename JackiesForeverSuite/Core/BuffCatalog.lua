local addonName, ns = ...

-- Buffs each class can keep up, used by the Buffs tab and BuffReminders.
--
-- name   Exact spell / buff name (English client).
-- alt    Other buff names that count as the same buff (group versions).
-- group  Buffs sharing a group are mutually exclusive (auras, stances, armors,
--        seals...). If any watched member is active, none of them is reminded.
--
-- Only buffs you keep up out of combat belong here. Buffs that are applied and
-- refreshed during combat (seals, Shield Block, Slice and Dice...) are left out.
--
-- A buff you have not learned is never reminded about, so it is safe for this
-- list to include spells from every era.
-- The settings tab fits at most 27 entries per class.

ns.buffCatalog = {
    WARRIOR = {
        { name = "Battle Shout" },
        { name = "Commanding Shout" },
        { name = "Battle Stance", group = "stance" },
        { name = "Defensive Stance", group = "stance" },
        { name = "Berserker Stance", group = "stance" },
    },

    PALADIN = {
        { name = "Blessing of Might", alt = { "Greater Blessing of Might" } },
        { name = "Blessing of Wisdom", alt = { "Greater Blessing of Wisdom" } },
        { name = "Blessing of Kings", alt = { "Greater Blessing of Kings" } },
        { name = "Blessing of Salvation", alt = { "Greater Blessing of Salvation" } },
        { name = "Blessing of Light", alt = { "Greater Blessing of Light" } },
        { name = "Blessing of Sanctuary", alt = { "Greater Blessing of Sanctuary" } },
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
        { name = "Dampen Magic" },
        { name = "Amplify Magic" },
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
