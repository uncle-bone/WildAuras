-- WildAuras - class module: Hunter preset plus a generic spellbook preset for every class.
local _, WA = ...
local W = WA.Widgets
local C = WA.Colors
local M = WA.Media
local U = WA.Util
local R = WA.Runtime
local data = WA.HunterData
do
    local ok, token = pcall(UnitClass, "player")
    token = ok and select and select(2, UnitClass("player")) or nil
    if WA.ClassData and token and WA.ClassData[token] then
        data = WA.ClassData[token]
        if WA.HunterData then WA.HunterData = data end
    end
end

local module = {
    id = "hunter",
    class = "HUNTER",
    title = "Hunter",
    icon = data.icon,
    available = true,
    enabled = false,
    data = data,
    specKey = "bm",
    specName = "Marksmanship",
    generic = false,
    classToken = "HUNTER",
}
WA.module = module
WA.Hunter = module
WA.Host:RegisterModule(module)

local SPEC_NAMES = { "Beast Mastery", "Marksmanship", "Survival" }
local SPEC_NAMES_BY_CLASS = {
    WARRIOR = { "Arms", "Fury", "Protection" },
    PALADIN = { "Holy", "Protection", "Retribution" },
    HUNTER = SPEC_NAMES,
    ROGUE = { "Assassination", "Combat", "Subtlety" },
    PRIEST = { "Discipline", "Holy", "Shadow" },
    SHAMAN = { "Elemental", "Enhancement", "Restoration" },
    MAGE = { "Arcane", "Fire", "Frost" },
    WARLOCK = { "Affliction", "Demonology", "Destruction" },
    DRUID = { "Balance", "Feral Combat", "Restoration" },
}
-- Specs shown in the Class HUD picker. All classes list every talent-tree spec.
-- Druid splits Feral into two choices that both use Feral Combat rules (index 2).
local SPEC_CHOICES = {}
for token, names in pairs(SPEC_NAMES_BY_CLASS) do
    if token ~= "DRUID" then
        local list = {}
        for i, name in ipairs(names) do
            list[#list + 1] = { key = (name:lower():gsub("[^%w]", "")), name = name, index = i }
        end
        SPEC_CHOICES[token] = list
    end
end
SPEC_CHOICES.DRUID = {
    { key = "balance", name = "Balance", index = 1 },
    { key = "feralbear", name = "Feral (Bear)", index = 2 },
    { key = "feralcat", name = "Feral (Cat)", index = 2 },
    { key = "restoration", name = "Restoration", index = 3 },
}
-- Known talent spells used to detect the spec when GetSpecialization is not available.
local SPEC_SIGNATURES = {
    WARRIOR = { { 12294, 21551, 21552, 21553 }, { 23881, 23892, 23893, 23894 }, { 23922, 23923, 23924, 23925 } },
    PALADIN = { { 1310911, 1311590, 1311595 }, { 20925, 20927, 20928 }, { 1310735 } },
    HUNTER = { { 19574 }, { 1310687, 1310785, 1310786 }, { 1310533 } },
    ROGUE = { { 1310703 }, { 13750 }, { 1310721 } },
    PRIEST = { { 10060 }, { 401859, 1240826, 1240827 }, { 15473 } },
    SHAMAN = { { 408490, 1238299, 1238300 }, { 425336 }, { 408521, 1239242, 1239243 } },
    MAGE = { { 12042 }, { 11129 }, { 11426, 13031, 13032, 13033 } },
    WARLOCK = { { 1316697 }, { 425464 }, { 412758, 1293812, 1293813 } },
    DRUID = { { 24858 }, { 417141 }, { 408120, 1238214, 1238215 } },
}
local BUFF_POOL = 16
local ITEM_POOL = 16
local BUFF_GAP = 2
local BAR_GAP = 4
local RES_W, RES_H = 260, 34
local COMBO_ROW_H = 14
local COMBO_MAX_PIPS = 5
local CAST_W, CAST_H = 260, 28
local TARGET_CAST_W, TARGET_CAST_H = 260, 24
local PET_W, PET_H = 288, 24
local COOLDOWN_EXTRA_FIELDS = { "baseCooldown", "defensiveCd", "defensive", "healer" }
local CLICK_KEYS = { main = true, cooldown = true, healing = true, aspects = true, ranged = true, totems = true }
local EDIT_GROUPS = { "main", "cooldown", "healing", "aspects", "totems", "ranged" }
local MAIN_DEBUFF_IDS = { [1978] = true, [3043] = true, [3044] = true, [3045] = true }
do
    for _, cat in ipairs(data.debuffs or {}) do
        for _, id in ipairs(cat.ids or {}) do MAIN_DEBUFF_IDS[id] = true end
    end
end
-- Racial active abilities for the cooldown bar. The list follows the Forever client
-- spell families, including class-specific Priest racial spells and both Skyborne races.
-- Unknown spells (wrong race or class) are hidden by the normal known-spell check.
local RACIAL_DEFS = {
    HUMAN = {
        { name = "Will to Survive", spells = { 1259718 }, lookup = { "Will to Survive" } },
        { name = "Perception", spells = { 20600 }, lookup = { "Perception" } },
        { name = "Feedback", spells = { 19275, 19274, 19273, 19271, 13896 }, lookup = { "Feedback" }, classes = { PRIEST = true } },
        { name = "Divine Grace", spells = { 1277378, 1277377, 1277376, 1277374, 1277372, 1277371, 1277370 }, lookup = { "Divine Grace" }, classes = { PRIEST = true } },
    },
    DWARF = {
        { name = "Stoneform", spells = { 20594 }, lookup = { "Stoneform" } },
        { name = "Find Treasure", spells = { 2481 }, lookup = { "Find Treasure" } },
        { name = "Desperate Prayer", spells = { 19243, 19242, 19241, 19240, 19238, 19236, 13908 }, lookup = { "Desperate Prayer" }, classes = { PRIEST = true } },
        { name = "Chastise", spells = { 1277335, 1277334, 1277333, 1277332, 1277331 }, lookup = { "Chastise" }, classes = { PRIEST = true } },
    },
    NIGHTELF = {
        { name = "Elune's Light", spells = { 1259799 }, lookup = { "Elune's Light" } },
        { name = "Shadowmeld", spells = { 20580 }, lookup = { "Shadowmeld" } },
        { name = "Starshards", spells = { 19305, 19304, 19303, 19302, 19299, 19296, 10797 }, lookup = { "Starshards" }, classes = { PRIEST = true } },
        { name = "Elune's Grace", spells = { 2651, 19293 }, lookup = { "Elune's Grace" }, classes = { PRIEST = true } },
    },
    GNOME = {
        { name = "Escape Artist", spells = { 20589 }, lookup = { "Escape Artist" } },
        { name = "Eureka!", spells = { 1259812, 1259813, 1259817, 1259821, 1259823 }, lookup = { "Eureka!" } },
        { name = "Confounding Flash", spells = { 1277455 }, lookup = { "Confounding Flash" }, classes = { PRIEST = true } },
        { name = "Contingency Plan", spells = { 1277640, 1277639, 1277638, 1277634, 1277462 }, lookup = { "Contingency Plan" }, classes = { PRIEST = true } },
    },
    ORC = {
        { name = "Blood Fury", spells = { 20572 }, lookup = { "Blood Fury" } },
        { name = "Shatter Curse", spells = { 1299026 }, lookup = { "Shatter Curse" } },
    },
    SCOURGE = {
        { name = "Will of the Forsaken", spells = { 7744 }, lookup = { "Will of the Forsaken" } },
        { name = "Cannibalize", spells = { 20577 }, lookup = { "Cannibalize" } },
        { name = "Touch of Weakness", spells = { 19266, 19265, 19264, 19262, 19261, 2652 }, lookup = { "Touch of Weakness" }, classes = { PRIEST = true } },
        { name = "Dark Sacrifice", spells = { 1277328, 1277327, 1277326, 1277325, 1277324 }, lookup = { "Dark Sacrifice" }, classes = { PRIEST = true } },
    },
    TAUREN = {
        { name = "War Stomp", spells = { 20549 }, lookup = { "War Stomp" } },
        { name = "Cultivation", spells = { 1312643, 20552 }, lookup = { "Cultivation" } },
    },
    TROLL = {
        { name = "Berserking", spells = { 20554 }, lookup = { "Berserking" } },
        { name = "Rapid Regeneration", spells = { 1260270 }, lookup = { "Rapid Regeneration" } },
        { name = "Hex of Weakness", spells = { 19285, 19284, 19283, 19282, 19281, 9035 }, lookup = { "Hex of Weakness" }, classes = { PRIEST = true } },
        { name = "Shadowguard", spells = { 19312, 19311, 19310, 19309, 19308, 18137 }, lookup = { "Shadowguard" }, classes = { PRIEST = true } },
    },
    SKYBORNE_HIGHORDER = {
        { name = "Walk on Air", spells = { 1259416 }, lookup = { "Walk on Air" } },
        { name = "Read Leyline", spells = { 1259705 }, lookup = { "Read Leyline" } },
    },
    SKYBORNE_WINDSHAPER = {
        { name = "Walk on Air", spells = { 1259416 }, lookup = { "Walk on Air" } },
        { name = "Skysight", spells = { 1259686 }, lookup = { "Skysight" } },
    },
    SKYBORNE = {
        { name = "Walk on Air", spells = { 1259416 }, lookup = { "Walk on Air" } },
        { name = "Read Leyline", spells = { 1259705 }, lookup = { "Read Leyline" } },
        { name = "Skysight", spells = { 1259686 }, lookup = { "Skysight" } },
    },
}
local RACE_ALIASES = {
    HUMAN = "HUMAN", DWARF = "DWARF", NIGHTELF = "NIGHTELF", GNOME = "GNOME", ORC = "ORC",
    SCOURGE = "SCOURGE", UNDEAD = "SCOURGE", TAUREN = "TAUREN", TROLL = "TROLL",
    SKYBORNE = "SKYBORNE", SKYBORNEHIGHORDER = "SKYBORNE_HIGHORDER", SKYBORNEWINDSHAPER = "SKYBORNE_WINDSHAPER",
    HIGHORDER = "SKYBORNE_HIGHORDER", WINDSHAPER = "SKYBORNE_WINDSHAPER",
}
local function CurrentRaceToken()
    if not UnitRace then return nil end
    local ok, _, token, raceID = pcall(UnitRace, "player")
    if not ok or type(token) ~= "string" then return nil end
    local key = token:upper():gsub("[^A-Z]", "")
    if key == "SKYBORNE" then
        local id = tonumber(raceID)
        if id == 95 then return "SKYBORNE_HIGHORDER" end
        if id == 96 then return "SKYBORNE_WINDSHAPER" end
        return "SKYBORNE"
    end
    local mapped = RACE_ALIASES[key]
    if mapped == "SKYBORNE" then return "SKYBORNE" end
    return mapped
end

local SWING_W = 240
local SWING_QUEUE_IDS = {
    heroic = { [78] = true, [284] = true, [285] = true, [1608] = true, [11564] = true, [11565] = true, [11566] = true, [11567] = true, [25286] = true, [29707] = true, [30324] = true },
    cleave = { [845] = true, [7369] = true, [11608] = true, [11609] = true, [20569] = true, [25231] = true, [47519] = true, [47520] = true },
    maul = { [6807] = true, [6808] = true, [6809] = true, [8972] = true, [9745] = true, [9880] = true, [9881] = true },
    raptor = { [2973] = true, [14260] = true, [14261] = true, [14262] = true, [14263] = true, [14264] = true, [14265] = true, [14266] = true },
}
local SWING_CLASS_QUEUE = {
    WARRIOR = { heroic = true, cleave = true },
    DRUID = { maul = true },
    HUNTER = { raptor = true },
}
local SWING_QUEUE_COLORS = {
    heroic = { 0.90, 0.55, 0.10 },
    cleave = { 0.15, 0.80, 0.25 },
    maul = { 0.72, 0.45, 0.45 },
    raptor = { 0.55, 0.85, 0.35 },
}
local SWING_QUEUE_LABELS = { heroic = "HS", cleave = "CLEAVE", maul = "MAUL", raptor = "RAPTOR" }
local SWING_SHIELD_NAMES = { ["shield block"] = true }
local SWING_SLICE_NAMES = { ["slice and dice"] = true }
local DRUID_FORM_IDS = { [1] = "cat", [2] = "caster", [3] = "travel", [4] = "aquatic", [5] = "bear", [8] = "bear", [31] = "moonkin" }
local DRUID_FORM_INDEX = { [1] = "bear", [2] = "aquatic", [3] = "cat", [4] = "travel", [5] = "moonkin", [6] = "caster" }
local DRUID_FORM_SLOTS = {
    ["Bear Form"] = "bear", ["Dire Bear Form"] = "bear", ["Cat Form"] = "cat",
    ["Travel Form"] = "travel", ["Aquatic Form"] = "aquatic", ["Moonkin Form"] = "moonkin",
}
local DRUID_BEAR_SPELLS = {
    ["Growl"] = true, ["Maul"] = true, ["Primal Bite"] = true, ["Lacerate"] = true, ["Enrage"] = true,
    ["Feral Charge (Bear)"] = true, ["Bash"] = true, ["Challenging Roar"] = true, ["Frenzied Regeneration"] = true,
    ["Demoralizing Roar"] = true, ["Swipe"] = true,
}
local DRUID_CAT_SPELLS = {
    ["Shred"] = true, ["Rake"] = true, ["Rip"] = true, ["Feral Charge (Cat)"] = true, ["Dash"] = true,
    ["Prowl"] = true, ["Tiger's Fury"] = true, ["Cower"] = true, ["Ferocious Bite"] = true, ["Claw"] = true, ["Ravage"] = true,
}
local DRUID_TRAVEL_SPELLS = { ["Dash"] = true }
local DRUID_ANY_SPELLS = {
    ["Faerie Fire"] = true, ["Innervate"] = true, ["Rebirth"] = true, ["Faerie Fire (Feral)"] = true,
    ["Mark of the Wild"] = true, ["Gift of the Wild"] = true, ["Thorns"] = true,
    ["Bear Form"] = true, ["Dire Bear Form"] = true, ["Cat Form"] = true, ["Travel Form"] = true,
    ["Aquatic Form"] = true, ["Moonkin Form"] = true,
}
-- Druid shapeshift spells. The cost of one shapeshift sets the mana bar lines
-- and the count of shifts left before the player runs out of mana.
local DRUID_SHIFT_SPELL_IDS = { 5487, 9634, 9631, 768, 783, 1066, 24858 }
local DRUID_SHIFT_NAMES = {
    [5487] = "Bear Form", [9634] = "Dire Bear Form", [9631] = "Dire Bear Form", [768] = "Cat Form", [783] = "Travel Form",
    [1066] = "Aquatic Form", [24858] = "Moonkin Form",
}
-- Shapeshift costs are a share of base mana: 35% for bear and cat forms,
-- 13% for travel, aquatic and moonkin forms.
local DRUID_SHIFT_COST_PCT = {
    [5487] = 35, [9634] = 35, [9631] = 35, [768] = 35,
    [783] = 13, [1066] = 13, [24858] = 13,
}
local DRUID_FORM_ID_SPELLS = { [1] = 768, [3] = 783, [4] = 1066, [5] = 5487, [8] = 9631, [31] = 24858 }
local SHIFT_LINE_POOL = 24
local DRUID_MANA_BAR_H = 15

local ASPECT_DEFS = {
    { name = "Aspect of the Hawk", spells = { 13165 }, lookup = { "Aspect of the Hawk" } },
    { name = "Aspect of the Monkey", spells = { 13163 }, lookup = { "Aspect of the Monkey" } },
    { name = "Aspect of the Cheetah", spells = { 5118 }, lookup = { "Aspect of the Cheetah" } },
    { name = "Aspect of the Pack", spells = { 13159 }, lookup = { "Aspect of the Pack" } },
    { name = "Aspect of the Beast", spells = { 13161 }, lookup = { "Aspect of the Beast" } },
    { name = "Aspect of the Wild", spells = { 20043 }, lookup = { "Aspect of the Wild" } },
    { name = "Aspect of the Viper", spells = { 415423 }, lookup = { "Aspect of the Viper" } },
}
local RANGED_DEFS = {
    { name = "Auto Shot", spells = { 75 }, lookup = { "Auto Shot", "Shoot" }, width = 40, height = 36 },
}
local SHOOT_DEFS = {
    { name = "Shoot", spells = { 5019 }, lookup = { "Shoot", "Wand" }, width = 40, height = 36 },
}
-- Shaman totem bar: one icon per totem spell type. Each slot picks your
-- highest known rank of that totem.
local TOTEM_DEFS = {
    { name = "Earthbind Totem", spells = { 2484 }, lookup = { "Earthbind Totem" } },
    { name = "Stoneclaw Totem", spells = { 5730 }, lookup = { "Stoneclaw Totem" } },
    { name = "Stoneskin Totem", spells = { 8071 }, lookup = { "Stoneskin Totem" } },
    { name = "Strength of Earth Totem", spells = { 8075 }, lookup = { "Strength of Earth Totem" } },
    { name = "Healing Stream Totem", spells = { 5394 }, lookup = { "Healing Stream Totem" } },
    { name = "Mana Spring Totem", spells = { 5675 }, lookup = { "Mana Spring Totem" } },
    { name = "Disease Cleansing Totem", spells = { 8170 }, lookup = { "Disease Cleansing Totem" } },
    { name = "Tremor Totem", spells = { 8143 }, lookup = { "Tremor Totem" } },
    { name = "Grounding Totem", spells = { 8177 }, lookup = { "Grounding Totem" } },
    { name = "Windfury Totem", spells = { 8512 }, lookup = { "Windfury Totem" } },
    { name = "Grace of Air Totem", spells = { 8835 }, lookup = { "Grace of Air Totem" } },
    { name = "Mana Tide Totem", spells = { 16190 }, lookup = { "Mana Tide Totem" }, specs = { [3] = true } },
    { name = "Searing Totem", spells = { 2075 }, lookup = { "Searing Totem" } },
}
-- Per-class bar for stances, forms, aspects and self buffs you keep active.
local STANCE_DEFS = {
    HUNTER = { label = "Aspects Bar", desc = "Hunter aspects. The active aspect glows gold.", defs = ASPECT_DEFS },
    PALADIN = { label = "Auras, Seals & Blessings Bar", desc = "Paladin auras, seals, self blessings and Righteous Fury. The active aura, seal or blessing glows gold.", defs = {
        { name = "Devotion Aura", spells = { 465, 10290, 643, 10291, 1032, 10292, 10293 }, lookup = { "Devotion Aura" } },
        { name = "Retribution Aura", spells = { 7294, 10298, 10299, 10300, 10301 }, lookup = { "Retribution Aura" } },
        { name = "Concentration Aura", spells = { 19746 }, lookup = { "Concentration Aura" } },
        { name = "Shadow Resistance Aura", spells = { 19876, 19895, 19896 }, lookup = { "Shadow Resistance Aura" } },
        { name = "Frost Resistance Aura", spells = { 19888, 19897, 19898 }, lookup = { "Frost Resistance Aura" } },
        { name = "Fire Resistance Aura", spells = { 19891, 19899, 19900 }, lookup = { "Fire Resistance Aura" } },
        { name = "Righteous Fury", spells = { 25780 }, lookup = { "Righteous Fury" } },
        { name = "Seal of Righteousness", spells = { 20154 }, lookup = { "Seal of Righteousness" } },
        { name = "Seal of the Crusader", spells = { 20162 }, lookup = { "Seal of the Crusader" } },
        { name = "Seal of Justice", spells = { 20164 }, lookup = { "Seal of Justice" } },
        { name = "Seal of Light", spells = { 20165 }, lookup = { "Seal of Light" } },
        { name = "Seal of Wisdom", spells = { 20166 }, lookup = { "Seal of Wisdom" } },
        { name = "Seal of Command", spells = { 20375 }, lookup = { "Seal of Command" } },
        { name = "Blessing of Might", spells = { 19740 }, lookup = { "Blessing of Might" } },
        { name = "Blessing of Wisdom", spells = { 19742 }, lookup = { "Blessing of Wisdom" } },
        { name = "Blessing of Kings", spells = { 20217 }, lookup = { "Blessing of Kings" } },
        { name = "Blessing of Sacrifice", spells = { 6940 }, lookup = { "Blessing of Sacrifice" } },
    } },
    DRUID = { label = "Forms Bar", desc = "Druid shapeshift forms. The active form glows gold.", defs = {
        { name = "Bear Form", spells = { 5487 }, lookup = { "Bear Form" } },
        { name = "Dire Bear Form", spells = { 9631 }, lookup = { "Dire Bear Form" } },
        { name = "Cat Form", spells = { 768 }, lookup = { "Cat Form" } },
        { name = "Travel Form", spells = { 783 }, lookup = { "Travel Form" } },
        { name = "Aquatic Form", spells = { 1066 }, lookup = { "Aquatic Form" } },
        { name = "Moonkin Form", spells = { 24858 }, lookup = { "Moonkin Form" }, specs = { [1] = true } },
    } },
    WARLOCK = { label = "Armor Bar", desc = "Warlock armor spells such as Demon Armor and Demon Skin. The active armor glows gold.", defs = {
        { name = "Demon Skin", spells = { 687, 696 }, lookup = { "Demon Skin" } },
        { name = "Demon Armor", spells = { 706, 1086, 11733, 11734, 11735 }, lookup = { "Demon Armor" } },
        { name = "Soul Link", spells = { 19028 }, lookup = { "Soul Link" }, specs = { [2] = true } },
    } },
    WARRIOR = { label = "Stances Bar", desc = "Warrior stances. The active stance glows gold.", defs = {
        { name = "Battle Stance", spells = { 2457 }, lookup = { "Battle Stance" } },
        { name = "Defensive Stance", spells = { 71 }, lookup = { "Defensive Stance" } },
        { name = "Berserker Stance", spells = { 2458 }, lookup = { "Berserker Stance" } },
    } },
    PRIEST = { label = "Self Buffs Bar", desc = "Priest self buffs to keep active. Active buffs glow gold.", defs = {
        { name = "Inner Fire", spells = { 588 }, lookup = { "Inner Fire" } },
        { name = "Power Word: Fortitude", spells = { 1243 }, lookup = { "Power Word: Fortitude" } },
        { name = "Shadow Protection", spells = { 976 }, lookup = { "Shadow Protection" } },
        { name = "Shadowform", spells = { 15473 }, lookup = { "Shadowform" }, specs = { [3] = true } },
    } },
    SHAMAN = { label = "Shields & Imbues Bar", desc = "Shaman shields and weapon imbues. The active shield or imbue glows gold.", defs = {
        { name = "Lightning Shield", spells = { 324 }, lookup = { "Lightning Shield" } },
        { name = "Water Shield", spells = { 408510 }, lookup = { "Water Shield" } },
        { name = "Rockbiter Weapon", spells = { 8017 }, lookup = { "Rockbiter Weapon" } },
        { name = "Flametongue Weapon", spells = { 8024 }, lookup = { "Flametongue Weapon" } },
        { name = "Frostbrand Weapon", spells = { 8033 }, lookup = { "Frostbrand Weapon" } },
        { name = "Windfury Weapon", spells = { 8232 }, lookup = { "Windfury Weapon" } },
    } },
    MAGE = { label = "Armor Bar", desc = "Mage armor spells. The active armor glows gold.", defs = {
        { name = "Frost Armor", spells = { 168, 7300, 7301 }, lookup = { "Frost Armor" } },
        { name = "Ice Armor", spells = { 7302, 7320, 10219, 10220 }, lookup = { "Ice Armor" } },
        { name = "Mage Armor", spells = { 6117, 22782, 22783 }, lookup = { "Mage Armor" } },
    } },
    ROGUE = { label = "Poisons & Buffs Bar", desc = "Rogue poisons and abilities to keep active. Active poisons and buffs glow gold.", defs = {
        { name = "Slice and Dice", spells = { 6774 }, lookup = { "Slice and Dice" } },
        { name = "Stealth", spells = { 1784 }, lookup = { "Stealth" } },
        { name = "Deadly Poison", spells = { 2823 }, lookup = { "Deadly Poison" } },
        { name = "Instant Poison", spells = { 8679 }, lookup = { "Instant Poison" } },
        { name = "Wound Poison", spells = { 13219 }, lookup = { "Wound Poison" } },
        { name = "Crippling Poison", spells = { 3408 }, lookup = { "Crippling Poison" } },
        { name = "Mind-numbing Poison", spells = { 5761 }, lookup = { "Mind-numbing Poison" } },
    } },
}

local function StanceInfo(token)
    return STANCE_DEFS[token or module.classToken] or STANCE_DEFS.HUNTER
end

-- Per-form and per-stance Main Bars --------------------------------------------
local WARRIOR_MAIN_KEYS = { "mainBattle", "mainDefensive", "mainBerserker" }
local WARRIOR_MAIN_VARIANTS = { mainBattle = "battle", mainDefensive = "defensive", mainBerserker = "berserker" }
local WARRIOR_MAIN_BY_VARIANT = { battle = "mainBattle", defensive = "mainDefensive", berserker = "mainBerserker" }
local DRUID_MAIN_KEYS = { "mainCaster", "mainBear", "mainCat", "mainTravel", "mainAquatic", "mainMoonkin" }
local DRUID_MAIN_VARIANTS = { mainCaster = "caster", mainBear = "bear", mainCat = "cat", mainTravel = "travel", mainAquatic = "aquatic", mainMoonkin = "moonkin" }
local DRUID_MAIN_BY_VARIANT = { caster = "mainCaster", bear = "mainBear", cat = "mainCat", travel = "mainTravel", aquatic = "mainAquatic", moonkin = "mainMoonkin" }
local MAIN_BAR_TITLES = {
    mainBattle = "Main Bar - Battle Stance",
    mainDefensive = "Main Bar - Defensive Stance",
    mainBerserker = "Main Bar - Berserker Stance",
    mainCaster = "Main Bar - Caster Form",
    mainBear = "Main Bar - Bear Form",
    mainCat = "Main Bar - Cat Form",
    mainTravel = "Main Bar - Travel Form",
    mainAquatic = "Main Bar - Aquatic Form",
    mainMoonkin = "Main Bar - Moonkin Form",
}

-- Secure visibility rules for click-to-cast across form and stance main bars.
-- All form buttons are made before combat; the client shows only the active list.
local WARRIOR_STANCE_NUMBER = { battle = 1, defensive = 2, berserker = 3 }
local DRUID_FORM_NUMBER = { bear = 1, aquatic = 2, cat = 3, travel = 4, moonkin = 5 }
local function MainClickVisibility(token, variant)
    if token == "WARRIOR" then
        local number = WARRIOR_STANCE_NUMBER[variant]
        if number then return "[stance:" .. tostring(number) .. "] show; hide" end
    elseif token == "DRUID" then
        if variant == "caster" then
            return "[form:1] hide; [form:2] hide; [form:3] hide; [form:4] hide; [form:5] hide; show"
        end
        local number = DRUID_FORM_NUMBER[variant]
        if number then return "[form:" .. tostring(number) .. "] show; hide" end
    end
    return nil
end

-- Abilities that are never cast in a given Warrior stance. The lists are
-- editable, so a player can still add or remove any spell on each stance bar.
local WARRIOR_STANCE_EXCLUDE = {
    battle = {
        ["Taunt"] = true, ["Revenge"] = true, ["Shield Block"] = true, ["Shield Slam"] = true, ["Shield Wall"] = true,
        ["Disarm"] = true, ["Berserker Rage"] = true, ["Pummel"] = true, ["Intercept"] = true, ["Recklessness"] = true,
        ["Whirlwind"] = true, ["Bloodthirst"] = true, ["Death Wish"] = true,
    },
    defensive = {
        ["Charge"] = true, ["Overpower"] = true, ["Sweeping Strikes"] = true, ["Mortal Strike"] = true,
        ["Retaliation"] = true, ["Mocking Blow"] = true, ["Spearing Strike"] = true, ["Berserker Rage"] = true,
        ["Pummel"] = true, ["Intercept"] = true, ["Recklessness"] = true, ["Whirlwind"] = true,
        ["Bloodthirst"] = true, ["Death Wish"] = true,
    },
    berserker = {
        ["Charge"] = true, ["Overpower"] = true, ["Sweeping Strikes"] = true, ["Mortal Strike"] = true,
        ["Retaliation"] = true, ["Mocking Blow"] = true, ["Spearing Strike"] = true, ["Taunt"] = true,
        ["Revenge"] = true, ["Shield Block"] = true, ["Shield Slam"] = true, ["Shield Wall"] = true, ["Disarm"] = true,
    },
}

-- Explicit alternate versions for slots whose names do not list every version.
local SLOT_VARIANTS = {
    WARLOCK = {
        ["Curses"] = {
            { key = "weakness", name = "Curse of Weakness", spells = { 702, 11708 }, lookup = { "Curse of Weakness" } },
            { key = "elements", name = "Curse of the Elements", spells = { 1311680 }, lookup = { "Curse of the Elements", "Curse of Elements" } },
            { key = "recklessness", name = "Curse of Recklessness", spells = { 11717 }, lookup = { "Curse of Recklessness" } },
            { key = "tongues", name = "Curse of Tongues", spells = { 11719 }, lookup = { "Curse of Tongues" } },
            { key = "exhaustion", name = "Curse of Exhaustion", spells = { 18223 }, lookup = { "Curse of Exhaustion" } },
            { key = "idiocy", name = "Curse of Idiocy", spells = { 1010 }, lookup = { "Curse of Idiocy" } },
        },
        ["Banes"] = {
            { key = "agony", name = "Bane of Agony", spells = { 11713 }, lookup = { "Bane of Agony" } },
            { key = "doom", name = "Bane of Doom", spells = { 603 }, lookup = { "Bane of Doom" } },
            { key = "havoc", name = "Bane of Havoc", spells = { 1225228 }, lookup = { "Bane of Havoc" } },
        },
    },
    MAGE = {
        ["Polymorph"] = {
            { key = "polymorph", name = "Polymorph", spells = { 118, 12824, 12825, 12826 }, lookup = { "Polymorph" } },
            { key = "turtle", name = "Polymorph: Turtle", spells = { 28271 }, lookup = { "Polymorph" }, exact = true },
            { key = "pig", name = "Polymorph: Pig", spells = { 28272 }, lookup = { "Polymorph" }, exact = true },
            { key = "cow", name = "Polymorph: Cow", spells = { 28270 }, lookup = { "Polymorph" }, exact = true },
        },
    },
}

-- Known class abilities fill the Main Bar by default. Non-ability spellbook
-- entries (passives, weapon skills, professions and recipes) are skipped.
local AUTO_EXCLUDE_NAMES = {
    ["attack"] = true, ["auto attack"] = true, ["block"] = true, ["dodge"] = true, ["parry"] = true,
    ["defense"] = true, ["dual wield"] = true, ["shoot"] = true, ["throw"] = true, ["auto shot"] = true,
    ["alchemy"] = true, ["blacksmithing"] = true, ["enchanting"] = true, ["engineering"] = true,
    ["herbalism"] = true, ["leatherworking"] = true, ["mining"] = true, ["skinning"] = true,
    ["tailoring"] = true, ["cooking"] = true, ["first aid"] = true, ["fishing"] = true, ["riding"] = true,
    ["smelting"] = true, ["disenchant"] = true, ["prospecting"] = true, ["milling"] = true,
    ["pick lock"] = true, ["pick pocket"] = true, ["detect traps"] = true, ["disarm trap"] = true,
    ["lockpicking"] = true, ["find herbs"] = true, ["find minerals"] = true, ["find treasure"] = true,
    ["basic campfire"] = true, ["cooking fire"] = true, ["jewelcrafting"] = true, ["inscription"] = true,
    ["archaeology"] = true,
}
local AUTO_EXCLUDE_LINES = {
    ["professions"] = true, ["profession"] = true, ["secondary skills"] = true,
    ["alchemy"] = true, ["blacksmithing"] = true, ["enchanting"] = true, ["engineering"] = true,
    ["herbalism"] = true, ["leatherworking"] = true, ["mining"] = true, ["skinning"] = true,
    ["tailoring"] = true, ["cooking"] = true, ["first aid"] = true, ["fishing"] = true,
    ["jewelcrafting"] = true, ["inscription"] = true, ["archaeology"] = true,
}
local AUTO_EXCLUDE_SUFFIXES = { "proficiency", "specialization" }

local function AutoSpellAllowed(entry)
    if type(entry) ~= "table" or not entry.id or not entry.name then return false end
    local low = tostring(entry.name):lower()
    if AUTO_EXCLUDE_NAMES[low] then return false end
    if low:find("^find ") then return false end
    for _, suffix in ipairs(AUTO_EXCLUDE_SUFFIXES) do
        if #low >= #suffix and low:sub(-#suffix) == suffix then return false end
    end
    if type(entry.line) == "string" then
        local lineLow = entry.line:lower()
        if AUTO_EXCLUDE_LINES[lineLow] or lineLow:find("profession", 1, true) then return false end
    end
    if IsPassiveSpell then
        local ok, passive = pcall(IsPassiveSpell, entry.id)
        if ok and passive == true then return false end
    end
    if C_Spell and C_Spell.IsSpellPassive then
        local ok, passive = pcall(C_Spell.IsSpellPassive, entry.id)
        if ok and passive == true then return false end
    end
    if GetSpellTradeSkillLink then
        local ok, link = pcall(GetSpellTradeSkillLink, entry.id)
        if ok and link and link ~= "" then return false end
    end
    return true
end

local function DruidFormAllowsByKey(form, defName)
    if not defName then return true end
    if DRUID_ANY_SPELLS[defName] then return true end
    if form == "bear" then return DRUID_BEAR_SPELLS[defName] == true end
    if form == "cat" then return DRUID_CAT_SPELLS[defName] == true end
    if form == "travel" or form == "aquatic" then
        return DRUID_TRAVEL_SPELLS[defName] == true
            or (not DRUID_BEAR_SPELLS[defName] and not DRUID_CAT_SPELLS[defName])
    end
    return not DRUID_BEAR_SPELLS[defName] and not DRUID_CAT_SPELLS[defName] and not DRUID_TRAVEL_SPELLS[defName]
end

-- Per-class Healing Bar. Every known heal shows here, in every form. Cooldown
-- heals stay on the Cooldown Bar through the bar priority filter.
local HEAL_DEFS = {
    DRUID = {
        { name = "Healing Touch", spells = { 5185 }, lookup = { "Healing Touch" } },
        { name = "Regrowth", spells = { 8936 }, lookup = { "Regrowth" } },
        { name = "Rejuvenation", spells = { 774 }, lookup = { "Rejuvenation" } },
        { name = "Swiftmend", spells = { 18562 }, lookup = { "Swiftmend" } },
        { name = "Wild Growth", spells = { 48438 }, lookup = { "Wild Growth" } },
        { name = "Lifebloom", spells = { 33763 }, lookup = { "Lifebloom" } },
        { name = "Nourish", spells = { 50464 }, lookup = { "Nourish" } },
        { name = "Tranquility", spells = { 740 }, lookup = { "Tranquility" } },
    },
    PRIEST = {
        { name = "Renew", spells = { 139 }, lookup = { "Renew" } },
        { name = "Flash Heal", spells = { 2061 }, lookup = { "Flash Heal" } },
        { name = "Greater Heal", spells = { 2060 }, lookup = { "Greater Heal" } },
        { name = "Prayer of Healing", spells = { 596 }, lookup = { "Prayer of Healing" } },
        { name = "Prayer of Mending", spells = { 33076 }, lookup = { "Prayer of Mending" } },
        { name = "Penance", spells = { 47540 }, lookup = { "Penance" } },
        { name = "Circle of Healing", spells = { 34861 }, lookup = { "Circle of Healing" } },
        { name = "Binding Heal", spells = { 32546 }, lookup = { "Binding Heal" } },
        { name = "Holy Nova", spells = { 15237 }, lookup = { "Holy Nova" } },
    },
    PALADIN = {
        { name = "Holy Light", spells = { 635 }, lookup = { "Holy Light" } },
        { name = "Flash of Light", spells = { 19750 }, lookup = { "Flash of Light" } },
        { name = "Holy Shock", spells = { 20473 }, lookup = { "Holy Shock" } },
        { name = "Light's Vigil", spells = { 1310911 }, lookup = { "Light's Vigil" } },
    },
    SHAMAN = {
        { name = "Healing Wave", spells = { 331 }, lookup = { "Healing Wave" } },
        { name = "Chain Heal", spells = { 1064 }, lookup = { "Chain Heal" } },
        { name = "Lesser Healing Wave", spells = { 8004 }, lookup = { "Lesser Healing Wave" } },
        { name = "Riptide", spells = { 61295 }, lookup = { "Riptide" } },
        { name = "Earth Shield", spells = { 974 }, lookup = { "Earth Shield" } },
    },
    WARLOCK = {
        { name = "Drain Life", spells = { 689 }, lookup = { "Drain Life" } },
        { name = "Siphon Life", spells = { 18265 }, lookup = { "Siphon Life" } },
        { name = "Health Funnel", spells = { 755 }, lookup = { "Health Funnel" } },
    },
    HUNTER = {
        { name = "Mend Pet", spells = { 136 }, lookup = { "Mend Pet" } },
    },
}

function module:GroupLabel(key)
    if MAIN_BAR_TITLES[key] then return MAIN_BAR_TITLES[key] end
    if key == "aspects" then return StanceInfo().label end
    if key == "totems" then return "Totem Bar" end
    return WA.GROUP_LABELS[key] or key
end

local function GroupEnabled(key)
    local groups = WA.profile and WA.profile.groups
    return groups == nil or groups[key] ~= false
end

local BAR_TEXT_DEFS = {
    { key = "cast", label = "Cast Bar text", desc = "Spell name and time left." },
    { key = "resource", label = "Health & Mana text", desc = "Current and maximum values." },
    { key = "swing", label = "Swing Timer text", desc = "Time left, Ready, and MOVE / CAST / STOP hints." },
}
local BAR_TEXT_COLORS = {
    { "White", { 1, 1, 1 } },
    { "Black", { 0.05, 0.05, 0.05 } },
    { "Gold", { 0.96, 0.78, 0.42 } },
    { "Blue", { 0.31, 0.71, 1 } },
    { "Green", { 0.40, 0.87, 0.62 } },
    { "Red", { 0.96, 0.42, 0.42 } },
}
local DEFAULT_CAST_FRAMES = { "PlayerCastingBarFrame", "CastingBarFrame" }

function module:BarText(key)
    local bt = WA.profile and WA.profile.barText and WA.profile.barText[key]
    local show = true
    local color = { 1, 1, 1 }
    if type(bt) == "table" then
        if bt.show == false then show = false end
        local c = bt.color
        if type(c) == "table" and tonumber(c[1]) and tonumber(c[2]) and tonumber(c[3]) then
            color = { tonumber(c[1]), tonumber(c[2]), tonumber(c[3]) }
        end
    end
    return show, color
end

function module:SetBarTextShow(key, on)
    WA.profile.barText = WA.profile.barText or {}
    WA.profile.barText[key] = WA.profile.barText[key] or {}
    WA.profile.barText[key].show = on == true
    self:ApplyBarText()
end

function module:SetBarTextColor(key, color)
    if type(color) ~= "table" then return end
    WA.profile.barText = WA.profile.barText or {}
    WA.profile.barText[key] = WA.profile.barText[key] or {}
    WA.profile.barText[key].color = { color[1] or 1, color[2] or 1, color[3] or 1 }
    self:ApplyBarText()
end

function module:ApplyBarText()
    local function paint(fs, show, color)
        if not fs then return end
        if show then pcall(fs.Show, fs) else pcall(fs.Hide, fs) end
        pcall(fs.SetTextColor, fs, color[1], color[2], color[3], 1)
    end
    local show, color = self:BarText("cast")
    if self.cast then
        paint(self.cast.nameText, show, color)
        paint(self.cast.time, show, color)
    end
    show, color = self:BarText("resource")
    if self.resource then
        paint(self.resource.hpText, show, color)
        paint(self.resource.resText, show, color)
    end
    show, color = self:BarText("swing")
    local sl = self.SwingLook and self:SwingLook() or nil
    if self.swing then
        for _, b in ipairs({ self.swing.ranged, self.swing.main, self.swing.off }) do
            if b then
                paint(b.time, show and (not sl or sl.text), color)
                paint(b.tag, show and (not sl or (sl.text and sl.tags)), color)
            end
        end
    end
end

-- Cast bar, target cast bar and swing timer presets and look options.
local CAST_PRESETS = {
    { key = "slim", label = "Slim", desc = "Thin 16 px bar with a small icon", look = { width = 260, height = 16, icon = true, iconSize = 12, textSize = 11, fillAlpha = 0.85, bgAlpha = 0.85 } },
    { key = "compact", label = "Compact", desc = "Short 20 px bar", look = { width = 240, height = 20, icon = true, iconSize = 16, textSize = 11.5, fillAlpha = 0.85, bgAlpha = 0.85 } },
    { key = "classic", label = "Classic", desc = "28 px bar with a full icon", look = { width = 260, height = 28, icon = true, iconSize = 24, textSize = 12.5, fillAlpha = 0.85, bgAlpha = 0.85 } },
    { key = "bold", label = "Bold", desc = "Large 36 px bar and text", look = { width = 300, height = 36, icon = true, iconSize = 30, textSize = 15, fillAlpha = 0.9, bgAlpha = 0.9 } },
    { key = "minimal", label = "Minimal", desc = "Text only, no spell icon", look = { width = 220, height = 16, icon = false, iconSize = 12, textSize = 11, fillAlpha = 0.8, bgAlpha = 0.6 } },
    { key = "wide", label = "Wide", desc = "Long 24 px bar", look = { width = 340, height = 24, icon = true, iconSize = 20, textSize = 13, fillAlpha = 0.85, bgAlpha = 0.85 } },
}
local TARGET_PRESETS = {
    { key = "slim", label = "Slim", desc = "Thin 14 px bar", look = { width = 260, height = 14, icon = true, iconSize = 10, textSize = 10, fillAlpha = 0.88, bgAlpha = 0.88 } },
    { key = "compact", label = "Compact", desc = "Short 18 px bar", look = { width = 240, height = 18, icon = true, iconSize = 14, textSize = 11, fillAlpha = 0.88, bgAlpha = 0.88 } },
    { key = "classic", label = "Classic", desc = "24 px bar with a full icon", look = { width = 260, height = 24, icon = true, iconSize = 20, textSize = 12, fillAlpha = 0.88, bgAlpha = 0.88 } },
    { key = "bold", label = "Bold", desc = "Large 32 px bar and text", look = { width = 300, height = 32, icon = true, iconSize = 26, textSize = 14, fillAlpha = 0.9, bgAlpha = 0.9 } },
    { key = "minimal", label = "Minimal", desc = "Text only, no spell icon", look = { width = 220, height = 14, icon = false, iconSize = 10, textSize = 10, fillAlpha = 0.8, bgAlpha = 0.6 } },
    { key = "wide", label = "Wide", desc = "Long 20 px bar", look = { width = 340, height = 20, icon = true, iconSize = 16, textSize = 12, fillAlpha = 0.88, bgAlpha = 0.88 } },
}
local SWING_PRESETS = {
    { key = "classic", label = "Classic", desc = "24 / 18 / 14 px bars", look = { width = 240, rangedHeight = 24, mainHeight = 18, offHeight = 14, textSize = 12, icon = true, tags = true } },
    { key = "slim", label = "Slim", desc = "Thin 16 / 12 / 10 px bars", look = { width = 220, rangedHeight = 16, mainHeight = 12, offHeight = 10, textSize = 10, icon = true, tags = true } },
    { key = "compact", label = "Compact", desc = "20 / 15 / 12 px bars", look = { width = 240, rangedHeight = 20, mainHeight = 15, offHeight = 12, textSize = 11, icon = true, tags = true } },
    { key = "bold", label = "Bold", desc = "Large 30 / 24 / 18 px bars", look = { width = 300, rangedHeight = 30, mainHeight = 24, offHeight = 18, textSize = 14, icon = true, tags = true } },
    { key = "minimal", label = "Minimal", desc = "Small text only bars", look = { width = 200, rangedHeight = 14, mainHeight = 10, offHeight = 8, textSize = 9, icon = false, tags = false } },
    { key = "wide", label = "Wide", desc = "Long 24 / 18 / 14 px bars", look = { width = 340, rangedHeight = 24, mainHeight = 18, offHeight = 14, textSize = 12, icon = true, tags = true } },
}

local function LookNumber(v, fallback, lo, hi)
    local n = tonumber(v) or fallback
    if n < lo then n = lo elseif n > hi then n = hi end
    return n
end
local function LookColor(c, fallback)
    if type(c) == "table" and tonumber(c[1]) and tonumber(c[2]) and tonumber(c[3]) then
        return { LookNumber(c[1], fallback[1], 0, 1), LookNumber(c[2], fallback[2], 0, 1), LookNumber(c[3], fallback[3], 0, 1) }
    end
    return { fallback[1], fallback[2], fallback[3] }
end
local function CopyLookValue(v)
    if type(v) == "table" then
        local out = {}
        for i = 1, #v do out[i] = v[i] end
        return out
    end
    return v
end
local function FindLookPreset(list, key)
    for _, p in ipairs(list) do
        if p.key == key then return p end
    end
    return nil
end
local function ApplyLookPreset(profileStyleKey, profileLookKey, list, key)
    if not WA.profile then return false end
    local p = FindLookPreset(list, key)
    if not p then return false end
    WA.profile[profileStyleKey] = p.key
    WA.profile[profileLookKey] = WA.profile[profileLookKey] or {}
    for k, v in pairs(p.look) do WA.profile[profileLookKey][k] = CopyLookValue(v) end
    return true
end
function module:CastLook()
    local src = (WA.profile and type(WA.profile.castLook) == "table") and WA.profile.castLook or {}
    return {
        width = LookNumber(src.width, 260, 140, 520),
        height = LookNumber(src.height, 16, 8, 64),
        icon = src.icon ~= false,
        iconSize = LookNumber(src.iconSize, 12, 6, 60),
        textSize = LookNumber(src.textSize, 11, 7, 24),
        opacity = LookNumber(src.opacity, 1, 0.2, 1),
        fillAlpha = LookNumber(src.fillAlpha, 0.85, 0.1, 1),
        bgAlpha = LookNumber(src.bgAlpha, 0.85, 0, 1),
        color = LookColor(src.color, { 0.25, 0.52, 0.95 }),
        channelColor = LookColor(src.channelColor, { 0.56, 0.42, 0.95 }),
        bgColor = LookColor(src.bgColor, { 0.03, 0.045, 0.065 }),
    }
end
function module:TargetLook()
    local src = (WA.profile and type(WA.profile.targetLook) == "table") and WA.profile.targetLook or {}
    return {
        width = LookNumber(src.width, 260, 140, 520),
        height = LookNumber(src.height, 14, 8, 64),
        icon = src.icon ~= false,
        iconSize = LookNumber(src.iconSize, 10, 6, 60),
        textSize = LookNumber(src.textSize, 10, 7, 24),
        opacity = LookNumber(src.opacity, 1, 0.2, 1),
        fillAlpha = LookNumber(src.fillAlpha, 0.88, 0.1, 1),
        bgAlpha = LookNumber(src.bgAlpha, 0.88, 0, 1),
        color = LookColor(src.color, { 0.95, 0.62, 0.25 }),
        uninterruptibleColor = LookColor(src.uninterruptibleColor, { 0.78, 0.24, 0.24 }),
        channelColor = LookColor(src.channelColor, { 0.56, 0.42, 0.95 }),
        bgColor = LookColor(src.bgColor, { 0.03, 0.045, 0.065 }),
    }
end
function module:SwingLook()
    local src = (WA.profile and type(WA.profile.swingLook) == "table") and WA.profile.swingLook or {}
    return {
        width = LookNumber(src.width, 240, 160, 420),
        rangedHeight = LookNumber(src.rangedHeight, 24, 10, 48),
        mainHeight = LookNumber(src.mainHeight, 18, 8, 40),
        offHeight = LookNumber(src.offHeight, 14, 6, 32),
        textSize = LookNumber(src.textSize, 12, 8, 20),
        opacity = LookNumber(src.opacity, 1, 0.2, 1),
        readyAlpha = LookNumber(src.readyAlpha, 0.75, 0.2, 1),
        stopWindow = LookNumber(src.stopWindow, 0.5, 0.2, 1),
        icon = src.icon ~= false,
        text = src.text ~= false,
        tags = src.tags ~= false,
        color = LookColor(src.color, { 0.96, 0.78, 0.42 }),
    }
end
function module:GetCastStyle()
    local st = WA.profile and WA.profile.castStyle
    return FindLookPreset(CAST_PRESETS, st) and st or "custom"
end
function module:GetTargetStyle()
    local st = WA.profile and WA.profile.targetStyle
    return FindLookPreset(TARGET_PRESETS, st) and st or "custom"
end
function module:GetSwingPreset()
    local st = WA.profile and WA.profile.swingPreset
    return FindLookPreset(SWING_PRESETS, st) and st or "custom"
end
function module:SetCastPreset(key)
    if not ApplyLookPreset("castStyle", "castLook", CAST_PRESETS, key) then return false end
    self._reflowCast = true
    self:ApplyCastLook()
    return true
end
function module:SetTargetPreset(key)
    if not ApplyLookPreset("targetStyle", "targetLook", TARGET_PRESETS, key) then return false end
    self._reflowTarget = true
    self:ApplyTargetCastLook()
    return true
end
function module:SetSwingPreset(key)
    if not ApplyLookPreset("swingPreset", "swingLook", SWING_PRESETS, key) then return false end
    self:ApplySwingLook()
    self:UpdateSwingBars()
    if R then
        R:RequestRefresh()
        if R.RefreshNow then R:RefreshNow() end
    end
    return true
end
function module:SetCastOption(key, value)
    if not WA.profile then return end
    WA.profile.castLook = WA.profile.castLook or {}
    WA.profile.castLook[key] = CopyLookValue(value)
    WA.profile.castStyle = "custom"
    self._reflowCast = true
    self:ApplyCastLook()
end
function module:SetTargetOption(key, value)
    if not WA.profile then return end
    WA.profile.targetLook = WA.profile.targetLook or {}
    WA.profile.targetLook[key] = CopyLookValue(value)
    WA.profile.targetStyle = "custom"
    self._reflowTarget = true
    self:ApplyTargetCastLook()
end
function module:SetSwingOption(key, value)
    if not WA.profile then return end
    WA.profile.swingLook = WA.profile.swingLook or {}
    WA.profile.swingLook[key] = CopyLookValue(value)
    WA.profile.swingPreset = "custom"
    self:ApplySwingLook()
    self:UpdateSwingBars()
    if R then
        R:RequestRefresh()
        if R.RefreshNow then R:RefreshNow() end
    end
end

-- Hide the default player cast bar while our cast bar group is on.
local function SyncDefaultCastBar()
    local hide = module.enabled == true and GroupEnabled("cast")
    for _, name in ipairs(DEFAULT_CAST_FRAMES) do
        local fr = _G[name]
        if fr then
            if fr.HookScript and not fr._waCastHooked then
                fr._waCastHooked = true
                pcall(fr.HookScript, fr, "OnShow", function(self)
                    if WA.module and WA.module.enabled and GroupEnabled("cast") then
                        pcall(self.SetAlpha, self, 0)
                        if self.SetScale then pcall(self.SetScale, self, 0.01) end
                    end
                end)
            end
            if hide then
                if fr._waCastHidden ~= true then
                    fr._waCastHidden = true
                    pcall(fr.SetAlpha, fr, 0)
                    if fr.SetScale then pcall(fr.SetScale, fr, 0.01) end
                end
            elseif fr._waCastHidden then
                fr._waCastHidden = false
                pcall(fr.SetAlpha, fr, 1)
                if fr.SetScale then pcall(fr.SetScale, fr, 1) end
            end
        end
    end
end

local function PlayerKnowsSpell(id)
    local api = (C_SpellBook and C_SpellBook.IsSpellKnown) or IsPlayerSpell or IsSpellKnown
    if not api then return false end
    local ok, known = pcall(api, id)
    if not ok then return false end
    if issecretvalue and issecretvalue(known) then return false end
    return known == true
end

-- Some Forever clients return a wrong specialization index. Talent points spent in
-- each tab are the reliable source, so check them before GetSpecialization.
local function TalentTabSpec(classToken)
    local names = SPEC_NAMES_BY_CLASS[classToken] or SPEC_NAMES
    if GetTalentTabInfo and GetNumTalentTabs then
        local okN, count = pcall(GetNumTalentTabs)
        count = okN and tonumber(count) or nil
        if count and count > 0 then
            local group
            if GetActiveTalentGroup then
                local okG, g = pcall(GetActiveTalentGroup)
                if okG and tonumber(g) then group = tonumber(g) end
            end
            local bestIndex, bestPoints, bestName, total = nil, 0, nil, 0
            for i = 1, count do
                local ok, a, b, c = pcall(GetTalentTabInfo, i, false, false, group)
                if ok then
                    local nm, pts
                    if type(a) == "table" then
                        nm = type(a.name) == "string" and a.name or nil
                        pts = tonumber(a.pointsSpent)
                    else
                        nm = type(a) == "string" and a or nil
                        pts = tonumber(c)
                        if pts == nil then pts = tonumber(b) end
                    end
                    if pts and pts >= 0 then
                        total = total + pts
                        if pts > bestPoints then bestIndex, bestPoints, bestName = i, pts, nm end
                    end
                end
            end
            if bestIndex and total > 0 then
                return bestIndex, names[bestIndex] or bestName or ("Spec " .. tostring(bestIndex))
            end
        end
    end
    if GetNumTalents and GetTalentInfo then
        local tabs = 3
        if GetNumTalentTabs then
            local okN, n = pcall(GetNumTalentTabs)
            if okN and tonumber(n) and tonumber(n) > 0 then tabs = tonumber(n) end
        end
        local bestIndex, bestPoints, total = nil, 0, 0
        for i = 1, tabs do
            local okC, count = pcall(GetNumTalents, i)
            count = okC and tonumber(count) or 0
            local pts = 0
            for j = 1, count do
                local okT, _, _, _, _, rank = pcall(GetTalentInfo, i, j)
                if okT then pts = pts + (tonumber(rank) or 0) end
            end
            total = total + pts
            if pts > bestPoints then bestIndex, bestPoints = i, pts end
        end
        if bestIndex and total > 0 then
            return bestIndex, names[bestIndex] or ("Spec " .. tostring(bestIndex))
        end
    end
    return nil, nil
end

local function SpecializationAPI(classToken, names)
    if GetSpecialization then
        local ok, index = pcall(GetSpecialization)
        index = ok and tonumber(index) or nil
        if index and index >= 1 then
            local name = names and names[index]
            if not name and GetSpecializationInfo then
                local okI, _, clientName = pcall(GetSpecializationInfo, index)
                if okI and type(clientName) == "string" and clientName ~= "" then name = clientName end
            end
            return index, name or ("Spec " .. tostring(index))
        end
    end
    return nil, nil
end

local function DetectSpecNow(classToken)
    local names = SPEC_NAMES_BY_CLASS[classToken] or SPEC_NAMES
    local idx, nm = TalentTabSpec(classToken)
    if idx then return idx, nm or names[idx] or ("Spec " .. tostring(idx)) end
    -- A known final talent is stronger proof than GetSpecialization: some
    -- Forever clients return a wrong index (for example Balance for Feral).
    local sigs = SPEC_SIGNATURES[classToken]
    if sigs then
        for i, list in ipairs(sigs) do
            for _, sid in ipairs(list) do
                if PlayerKnowsSpell(sid) then return i, names[i] or ("Spec " .. tostring(i)) end
            end
        end
    end
    idx, nm = SpecializationAPI(classToken, names)
    if idx then return idx, nm end
    return nil, nil
end

-- Spec detection reads talent tabs and spell signatures. The result is cached
-- for two seconds so a 10 Hz refresh does not repeat those calls.
local specCache = {}
local SPEC_CACHE_SECONDS = 2
local function DetectSpec(classToken)
    local now = (GetTime and GetTime()) or 0
    local cached = specCache[classToken]
    if cached and (now - cached.at) < SPEC_CACHE_SECONDS then return cached.idx, cached.name end
    local idx, nm = DetectSpecNow(classToken)
    if idx then
        specCache[classToken] = { at = now, idx = idx, name = nm }
    else
        specCache[classToken] = nil
    end
    return idx, nm
end

function module:InvalidateSpecCache()
    specCache = {}
end

local function PlayerClassToken()
    if not UnitClass then return nil end
    local ok, _, token = pcall(UnitClass, "player")
    token = ok and U.Str(token) or nil
    return token and token:upper() or nil
end

local function SpecChoice(classToken, key)
    local choices = SPEC_CHOICES[classToken]
    if not choices or type(key) ~= "string" then return nil end
    for _, choice in ipairs(choices) do
        if choice.key == key then return choice end
    end
    return nil
end

local function ManualSpecChoice(classToken)
    local profile = WA.profile
    if type(profile) ~= "table" then return nil end
    local key = profile.specOverride
    if type(key) ~= "string" then return nil end
    local playerClass = PlayerClassToken()
    if playerClass then
        if classToken ~= playerClass then return nil end
    elseif classToken ~= module.classToken then
        return nil
    end
    return SpecChoice(classToken, key)
end

local function ResolveSpec(classToken)
    classToken = classToken or module.classToken
    local manual = ManualSpecChoice(classToken)
    if manual then return manual.index, manual.name, manual.key end
    local idx, nm = DetectSpec(classToken)
    if idx then return idx, nm end
    return nil, nil
end

local function CurrentSpecIndex()
    local idx = ResolveSpec(module.classToken)
    return idx or 1
end

local function CurrentSpecName(index)
    local resolved, resolvedName = ResolveSpec(module.classToken)
    if index == nil then index = resolved or 1 end
    if resolved and index == resolved and resolvedName then return resolvedName end
    local names = SPEC_NAMES_BY_CLASS[module.classToken] or SPEC_NAMES
    if names[index] then return names[index] end
    if GetSpecializationInfo then
        local ok, id, name = pcall(GetSpecializationInfo, index)
        if ok and type(name) == "string" and name ~= "" then return name end
    end
    return names[1] or "Marksmanship"
end

-- Spec for any player class, also before the module enables for that class.
function module:SpecForClass(classToken)
    classToken = classToken or module.classToken
    local idx, nm = ResolveSpec(classToken)
    if idx then return idx, nm end
    return nil, nil
end

function module:SpecChoices()
    local classToken = PlayerClassToken() or self.classToken
    return SPEC_CHOICES[classToken] or {}
end

function module:SpecOverrideKey()
    local choice = ManualSpecChoice(PlayerClassToken() or self.classToken)
    return choice and choice.key or nil
end

function module:AutoSpec()
    local classToken = PlayerClassToken() or self.classToken
    local idx, nm = DetectSpec(classToken)
    if idx then return idx, nm end
    return nil, nil
end

function module:SetSpecOverride(key)
    if type(WA.profile) ~= "table" then return end
    local classToken = PlayerClassToken() or self.classToken
    local choice = key and key ~= "auto" and SpecChoice(classToken, key) or nil
    WA.profile.specOverride = choice and choice.key or ""
    if WA.UpdateCharMeta then pcall(WA.UpdateCharMeta, WA) end
    if R then
        R:RequestFullRefresh()
        if R.RefreshNow then R:RefreshNow() end
    elseif self.enabled then
        self:UpdateAll()
    end
    if WA.Click and WA.Click.Refresh then WA.Click:Refresh() end
    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
    if choice then
        WA:Print("Class HUD spec set to " .. choice.name .. ".")
    else
        WA:Print("Class HUD spec set to automatic scan.")
    end
end

-- Bar edits (per character) ---------------------------------------------------
local function Edits(key)
    local bars = WA.profile.bars
    if type(bars) ~= "table" then bars = {}; WA.profile.bars = bars end
    local e = bars[key]
    if type(e) ~= "table" then e = {}; bars[key] = e end
    if type(e.removed) ~= "table" then e.removed = {} end
    if type(e.added) ~= "table" then e.added = {} end
    if type(e.choice) ~= "table" then e.choice = {} end
    return e
end

local function PeekEdits(key)
    local bars = WA.profile and WA.profile.bars
    local e = type(bars) == "table" and bars[key] or nil
    return type(e) == "table" and e or nil
end

local function AllNames(key)
    local names, seen = {}, {}
    local function collect(list)
        for _, def in ipairs(list or {}) do
            if def.name and not seen[def.name] then seen[def.name] = true; names[#names + 1] = def.name end
        end
    end
    return names, seen, collect
end

function module:FullOrder(key)
    local edits = Edits(key)
    local base = self:BaseDefs(key, "bm")
    local all, seen = {}, {}
    local function addName(n)
        if n and not seen[n] then seen[n] = true; all[#all + 1] = n end
    end
    for _, def in ipairs(base) do addName(def.name) end
    if key == "main" then
        for _, def in ipairs(self:BaseDefs("main", "sv")) do addName(def.name) end
    end
    for _, a in ipairs(edits.added) do addName(a.name) end
    local ordered, used = {}, {}
    for _, n in ipairs(edits.order or {}) do
        if seen[n] and not used[n] then used[n] = true; ordered[#ordered + 1] = n end
    end
    for _, n in ipairs(all) do
        if not used[n] then used[n] = true; ordered[#ordered + 1] = n end
    end
    return ordered
end

local NormDefName, DefKeys, AutoKnownDefsFor

local function MainVariantForKey(key, variant)
    if key == "main" then
        if module.classToken == "WARRIOR" then return "battle" end
        if module.classToken == "DRUID" then
            if variant == "bear" or variant == "cat" or variant == "travel" or variant == "aquatic" or variant == "moonkin" or variant == "caster" then
                return variant
            end
            return "caster"
        end
        return variant or "bm"
    end
    if module.classToken == "WARRIOR" and WARRIOR_MAIN_VARIANTS[key] then return WARRIOR_MAIN_VARIANTS[key] end
    if module.classToken == "DRUID" and DRUID_MAIN_VARIANTS[key] then return DRUID_MAIN_VARIANTS[key] end
    return nil
end

local function MainEditKeysForClass()
    if module.classToken == "WARRIOR" then return WARRIOR_MAIN_KEYS end
    if module.classToken == "DRUID" then return DRUID_MAIN_KEYS end
    return { "main" }
end

local function SlotVariants(def)
    if type(def) ~= "table" then return nil end
    if type(def.variants) == "table" and #def.variants > 0 then return def.variants end
    local lookups = def.lookup or {}
    local spells = def.spells or {}
    if #lookups > 1 and #spells == #lookups then
        local out = {}
        for i, n in ipairs(lookups) do
            out[#out + 1] = { key = tostring(n), name = tostring(n), spells = { spells[i] }, lookup = { n } }
        end
        return out
    end
    return nil
end

local function ApplySlotVariants(def)
    if type(def) ~= "table" then return def end
    local overrides = SLOT_VARIANTS[module.classToken]
    local variants = def.variants or (overrides and overrides[def.name])
    if type(variants) ~= "table" or #variants == 0 then return def end
    if def._variantsClass == module.classToken and def._variantsRef == variants then return def end
    local spells, seen = {}, {}
    local lookup, lseen = {}, {}
    for _, v in ipairs(variants) do
        for _, id in ipairs(v.spells or {}) do
            if not seen[id] then seen[id] = true; spells[#spells + 1] = id end
        end
        for _, n in ipairs(v.lookup or { v.name }) do
            if n and not lseen[n] then lseen[n] = true; lookup[#lookup + 1] = n end
        end
    end
    def.variants = variants
    def.spells = spells
    def.lookup = lookup
    def._variantsClass = module.classToken
    def._variantsRef = variants
    return def
end

local function VariantResolveSpell(variant, showAll)
    if type(variant) ~= "table" then return nil end
    local spells = variant.spells or {}
    if showAll then return spells[1] end
    if variant.exact then
        for _, id in ipairs(spells) do
            if U.IsSpellKnownExact and U.IsSpellKnownExact(id) then return id end
        end
        return nil
    end
    for _, id in ipairs(spells) do
        local known = U.FindKnownSpell(id, variant.lookup or (variant.name and { variant.name } or nil))
        if known then return known end
    end
    return nil
end

local function GenericMainDefs()
    local out = {}
    for _, e in ipairs(U.SpellbookList()) do
        if AutoSpellAllowed(e) then
            out[#out + 1] = { name = e.name, spells = { e.id }, lookup = { e.name }, icon = e.icon, width = 34, height = 32, autoKnown = true }
        end
    end
    return out
end

-- One combined cooldown bar: the class cooldown list plus every class extra
-- (base cooldowns, defensive cooldowns, defensive abilities and healer cooldowns).
-- Duplicate names and duplicate spell IDs are removed.
function module:MergedCooldownDefs()
    local out, seenName, seenSpell = {}, {}, {}
    local function add(def)
        if type(def) ~= "table" or not def.name or def.name == "" then return end
        local key = tostring(def.name):lower()
        if seenName[key] then return end
        for _, id in ipairs(def.spells or {}) do
            if seenSpell[id] then return end
        end
        seenName[key] = true
        for _, id in ipairs(def.spells or {}) do seenSpell[id] = true end
        out[#out + 1] = {
            name = def.name, spells = def.spells, lookup = def.lookup or { def.name },
            width = def.width or 32, height = def.height or 30,
        }
    end
    local base = (data and data.cooldown) or {}
    if #base == 0 and self.classToken == "HUNTER" and WA.HunterData then base = WA.HunterData.cooldown or {} end
    for _, def in ipairs(base) do add(def) end
    local ex = WA.ClassExtra and WA.ClassExtra[self.classToken]
    if ex then
        for _, field in ipairs(COOLDOWN_EXTRA_FIELDS) do
            for _, e in ipairs(ex[field] or {}) do
                add({ name = e.name, spells = e.spells, lookup = e.lookup or { e.name }, width = 32, height = 30 })
            end
        end
    end
    local race = CurrentRaceToken()
    if race then
        for _, def in ipairs(RACIAL_DEFS[race] or {}) do
            if not def.classes or (self.classToken and def.classes[self.classToken]) then
                add({ name = def.name, spells = def.spells, lookup = def.lookup or { def.name }, width = 32, height = 30 })
            end
        end
    end
    return out
end

local function HunterMainDefs(variant)
    local main = (data and data.main) or {}
    local bm = main.bm or {}
    local sv = main.survival or {}
    local first, second = bm, sv
    if variant == "sv" then first, second = sv, bm end
    local out, seen = {}, {}
    local function add(def)
        if type(def) == "table" and def.name and not seen[def.name] then
            seen[def.name] = true
            out[#out + 1] = ApplySlotVariants(def)
        end
    end
    for _, def in ipairs(first) do add(def) end
    for _, def in ipairs(second) do add(def) end
    return out
end

local function WarriorStanceDefsFor(variant)
    local main = (data and data.main and data.main.bm) or {}
    local cooldown = module:MergedCooldownDefs()
    local pool, seen = {}, {}
    local function add(def)
        if type(def) == "table" and def.name and not seen[def.name] then
            seen[def.name] = true
            pool[#pool + 1] = ApplySlotVariants(def)
        end
    end
    for _, def in ipairs(main) do add(def) end
    for _, def in ipairs(cooldown) do add(def) end
    local exclude = WARRIOR_STANCE_EXCLUDE[variant] or {}
    local out = {}
    for _, def in ipairs(pool) do
        if not exclude[def.name] then out[#out + 1] = def end
    end
    return out
end

local function DruidMainDefs(variant)
    local main = (data and data.main and data.main.bm) or {}
    local out = {}
    local form = variant or "caster"
    for _, def in ipairs(main) do
        if type(def) == "table" and def.name and DruidFormAllowsByKey(form, def.name) then
            out[#out + 1] = ApplySlotVariants(def)
        end
    end
    return out
end

-- Static per-bar spell lists before known-spell filling and duplicate filtering.
function module:StaticRawBaseDefs(key, variant)
    if self.generic then
        if key == "main" then
            if variant == "sv" then return {} end
            if data and data.main and data.main.bm and #data.main.bm > 0 then
                local out = {}
                for _, def in ipairs(data.main.bm) do out[#out + 1] = ApplySlotVariants(def) end
                return out
            end
            return GenericMainDefs()
        elseif key == "cooldown" then
            return self:MergedCooldownDefs()
        end
        return {}
    end
    local mainVariant = MainVariantForKey(key, variant)
    if mainVariant then
        if self.classToken == "WARRIOR" then return WarriorStanceDefsFor(mainVariant) end
        if self.classToken == "DRUID" then return DruidMainDefs(mainVariant) end
        if self.classToken == "HUNTER" then return HunterMainDefs(mainVariant) end
        local raw = (mainVariant == "sv") and ((data and data.main and data.main.survival) or {}) or ((data and data.main and data.main.bm) or {})
        local out = {}
        for _, def in ipairs(raw) do out[#out + 1] = ApplySlotVariants(def) end
        return out
    end
    if key == "cooldown" then
        return self:MergedCooldownDefs()
    elseif key == "healing" then
        return HEAL_DEFS[self.classToken] or {}
    elseif key == "aspects" then
        return StanceInfo().defs or {}
    elseif key == "totems" then
        if self.classToken == "SHAMAN" then return TOTEM_DEFS end
        return {}
    elseif key == "ranged" then
        return self.classToken == "HUNTER" and RANGED_DEFS or SHOOT_DEFS
    end
    return {}
end

function module:RawBaseDefs(key, variant)
    local out = {}
    for _, def in ipairs(self:StaticRawBaseDefs(key, variant)) do out[#out + 1] = def end
    if not self.generic then
        local mainVariant = MainVariantForKey(key, variant)
        if mainVariant then
            local seen = {}
            for _, def in ipairs(out) do seen[def.name] = true end
            for _, def in ipairs(AutoKnownDefsFor(mainVariant)) do
                if not seen[def.name] then seen[def.name] = true; out[#out + 1] = def end
            end
        end
    end
    return out
end

NormDefName = function(n)
    if type(n) ~= "string" then return nil end
    n = n:lower():gsub("^%s+", ""):gsub("%s+$", "")
    local prev
    repeat
        prev = n
        n = n:gsub("%s*%[[^%]]*%]%s*$", ""):gsub("%s+$", "")
    until n == prev
    if n == "" then return nil end
    return n
end

DefKeys = function(def)
    local keys, seen = {}, {}
    local function add(k)
        if k and k ~= "" and not seen[k] then seen[k] = true; keys[#keys + 1] = k end
    end
    if type(def) ~= "table" then return keys end
    for _, id in ipairs(def.spells or {}) do
        if type(id) == "number" then add("id:" .. tostring(id)) end
    end
    local function addName(n)
        local norm = NormDefName(n)
        if norm then add("name:" .. norm) end
    end
    addName(def.name)
    for _, n in ipairs(def.lookup or {}) do addName(n) end
    if type(def.name) == "string" then
        for part in def.name:gmatch("[^/]+") do addName(part) end
    end
    for _, v in ipairs(def.variants or {}) do
        addName(v.name)
        for _, n in ipairs(v.lookup or {}) do addName(n) end
        for _, id in ipairs(v.spells or {}) do
            if type(id) == "number" then add("id:" .. tostring(id)) end
        end
    end
    return keys
end

AutoKnownDefsFor = function(variant)
    if module.generic then return {} end
    local book = U.SpellbookList and U.SpellbookList() or {}
    local epoch = U.SpellBookEpoch and U.SpellBookEpoch() or 0
    local cache = module._autoKnownCache
    if not (cache and cache.epoch == epoch and cache.token == module.classToken) then
        local represented = {}
        local function addDefs(defs)
            for _, def in ipairs(defs or {}) do
                for _, k in ipairs(DefKeys(def)) do represented[k] = true end
            end
        end
        for _, key in ipairs({ "cooldown", "healing", "aspects", "totems", "ranged" }) do
            addDefs(module:StaticRawBaseDefs(key, "bm"))
        end
        for _, key in ipairs(MainEditKeysForClass()) do
            addDefs(module:StaticRawBaseDefs(key, "bm"))
        end
        for _, list in pairs(RACIAL_DEFS) do addDefs(list) end
        local defs = {}
        for _, entry in ipairs(book) do
            if AutoSpellAllowed(entry) then
                local nameNorm = "name:" .. (NormDefName(entry.name) or "")
                local idKey = "id:" .. tostring(entry.id)
                if not represented[nameNorm] and not represented[idKey] then
                    defs[#defs + 1] = {
                        name = entry.name, spells = { entry.id }, lookup = { entry.name }, icon = entry.icon,
                        width = 34, height = 32, autoKnown = true,
                    }
                end
            end
        end
        cache = { epoch = epoch, token = module.classToken, defs = defs }
        module._autoKnownCache = cache
    end
    local out = {}
    local variantLow = tostring(variant or "")
    local exclude = nil
    if module.classToken == "WARRIOR" then exclude = WARRIOR_STANCE_EXCLUDE[variantLow] end
    for _, def in ipairs(cache.defs) do
        local include = true
        if module.classToken == "DRUID" then
            include = DruidFormAllowsByKey(variantLow ~= "" and variantLow or "caster", def.name)
        elseif exclude and exclude[def.name] then
            include = false
        end
        if include then out[#out + 1] = def end
    end
    return out
end

-- Bar priority for automatic spells: a spell lives on its most specialized bar only.
-- Totems > Cooldown > Healing > Stances/Aspects > Main.
local BAR_PRIORITY = { "totems", "cooldown", "healing", "aspects", "main" }

function module:BaseDefs(key, variant)
    local raw = self:RawBaseDefs(key, variant)
    if not raw or #raw == 0 then return raw or {} end
    local priorityKey = key
    if key ~= "main" and MainVariantForKey(key) then priorityKey = "main" end
    local blockers = nil
    for _, highKey in ipairs(BAR_PRIORITY) do
        if highKey == priorityKey then break end
        local highVariant = (highKey == "main") and variant or "bm"
        local highEdits = PeekEdits(highKey)
        local highRemoved = highEdits and highEdits.removed or nil
        for _, def in ipairs(self:RawBaseDefs(highKey, highVariant)) do
            if not (highRemoved and highRemoved[def.name]) then
                local keys = DefKeys(def)
                if #keys > 0 then
                    blockers = blockers or {}
                    for _, k in ipairs(keys) do blockers[k] = true end
                end
            end
        end
    end
    if not blockers then return raw end
    local out = {}
    for _, def in ipairs(raw) do
        local dup = false
        for _, k in ipairs(DefKeys(def)) do
            if blockers[k] then dup = true; break end
        end
        if not dup then out[#out + 1] = def end
    end
    return out
end

function module:BuildDefs(key, variant)
    local base = self:BaseDefs(key, variant)
    local edits = Edits(key)
    local byName = {}
    for _, def in ipairs(base) do byName[def.name] = def end
    for _, add in ipairs(edits.added) do
        byName[add.name] = byName[add.name] or {
            name = add.name, spells = { add.id }, lookup = { add.name },
            width = (key == "ranged") and 40 or 34,
            height = (key == "ranged") and 36 or 32,
            added = true,
        }
    end
    local out = {}
    local used = {}
    local order = self:FullOrder(key)
    for _, n in ipairs(order) do
        local def = byName[n]
        if def and not edits.removed[n] then
            local keys = DefKeys(def)
            local dup = false
            for _, k in ipairs(keys) do if used[k] then dup = true; break end end
            if not dup then
                for _, k in ipairs(keys) do used[k] = true end
                out[#out + 1] = def
            end
        end
    end
    return out
end

-- Setup ----------------------------------------------------------------------
local function MakeSlot(groupFrame, def, groupKey, editKey)
    local scale = (module.BarScale and module:BarScale(groupKey)) or 1
    local width = math.floor((def.width or 34) * scale + 0.5)
    local height = math.floor((def.height or 32) * scale + 0.5)
    local slot = R:CreateIcon(groupFrame, { width = width, height = height, group = groupKey })
    slot.name = def.name
    slot.spells = def.spells
    slot.lookup = def.lookup
    slot.groupKey = groupKey
    slot.editKey = editKey or groupKey
    slot.isAdded = def.added == true
    slot.specs = def.specs
    slot.variants = SlotVariants(def)
    slot.fallbackIcon = def.icon or def.fallbackIcon
    slot.autoKnown = def.autoKnown == true
    local edits = PeekEdits(slot.editKey)
    slot.choiceKey = edits and edits.choice and edits.choice[def.name] or nil
    return slot
end

local function ReadCastInfo(channel)
    local info
    if channel then
        if not UnitChannelInfo then return nil end
        local ok, name, text, texture, startMS, endMS, _, _, spellID = pcall(UnitChannelInfo, "player")
        if not ok then return nil end
        info = { name = name, texture = texture, startMS = startMS, endMS = endMS, spellID = spellID }
    else
        if not UnitCastingInfo then return nil end
        local ok, name, text, texture, startMS, endMS, _, _, _, spellID = pcall(UnitCastingInfo, "player")
        if not ok then return nil end
        info = { name = name, texture = texture, startMS = startMS, endMS = endMS, spellID = spellID }
    end
    local name = U.Str(info.name)
    if not name then return nil end
    return name, U.TextureValue(info.texture), U.Number(info.startMS), U.Number(info.endMS), U.Number(info.spellID)
end

local COMBO_TEXT_COLOR = { 0.98, 0.82, 0.35 }
local COMBO_PIP_ON = { 0.98, 0.82, 0.35, 1 }
local COMBO_PIP_OFF = { 0.10, 0.14, 0.20, 0.95 }
local COMBO_PIP_BG = { 0.20, 0.26, 0.34, 0.95 }

function module:BuildResourceBar()
    local f = self.groups.resource
    f:SetSize(RES_W, RES_H)
    local function makeBar()
        local sb = CreateFrame("StatusBar", nil, f)
        sb:SetStatusBarTexture(M.white)
        sb:SetMinMaxValues(0, 1)
        sb:SetValue(0)
        local bg = sb:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(sb)
        bg:SetTexture(M.white)
        bg:SetVertexColor(0.03, 0.045, 0.065, 0.9)
        local txt = W.FS(sb, "bodySemi", 11.5, C.white, "", "OUTLINE")
        txt:SetPoint("CENTER", 0, 0)
        txt:SetWidth(RES_W - 12)
        txt:SetWordWrap(false)
        txt:SetJustifyH("CENTER")
        return sb, txt
    end
    local hpBar, hpText = makeBar()
    hpBar:SetStatusBarColor(0.24, 0.72, 0.42, 1)
    local resBar, resText = makeBar()
    resBar:SetStatusBarColor(0.25, 0.52, 0.95, 1)
    local manaBar, manaText = makeBar()
    manaBar:SetStatusBarColor(0.25, 0.52, 0.95, 1)
    manaBar:Hide()
    local function makeShiftLines(sb)
        local lines = {}
        for i = 1, SHIFT_LINE_POOL do
            local line = sb:CreateTexture(nil, "OVERLAY")
            line:SetTexture(M.white)
            line:SetVertexColor(1, 1, 1, 0.88)
            line:SetSize(2, 13)
            if line.SetDrawLayer then pcall(line.SetDrawLayer, line, "OVERLAY", 7) end
            line:Hide()
            lines[i] = line
        end
        return lines
    end
    -- Combo points sit in their own row above the bars, so the power bar
    -- toggle cannot hide them. Pips show the count and the text shows N CP.
    local comboFrame = CreateFrame("Frame", nil, f)
    comboFrame:SetSize(RES_W - 4, 12)
    comboFrame:SetPoint("TOPLEFT", 2, -2)
    if comboFrame.SetFrameLevel then comboFrame:SetFrameLevel((f:GetFrameLevel() or 1) + 6) end
    local comboInner = CreateFrame("Frame", nil, comboFrame)
    comboInner:SetSize(108, 12)
    comboInner:SetPoint("CENTER", comboFrame, "CENTER", 0, 0)
    local comboPips = {}
    for i = 1, COMBO_MAX_PIPS do
        local pipBg = comboInner:CreateTexture(nil, "BACKGROUND")
        pipBg:SetTexture(M.white)
        pipBg:SetSize(12, 12)
        pipBg:SetPoint("LEFT", comboInner, "LEFT", (i - 1) * 14, 0)
        pipBg:SetVertexColor(COMBO_PIP_BG[1], COMBO_PIP_BG[2], COMBO_PIP_BG[3], COMBO_PIP_BG[4])
        local pip = comboInner:CreateTexture(nil, "ARTWORK")
        pip:SetTexture(M.white)
        pip:SetSize(10, 10)
        pip:SetPoint("CENTER", pipBg, "CENTER", 0, 0)
        pip:SetVertexColor(COMBO_PIP_OFF[1], COMBO_PIP_OFF[2], COMBO_PIP_OFF[3], COMBO_PIP_OFF[4])
        comboPips[i] = pip
    end
    local comboText = W.FS(comboInner, "displaySemi", 12, COMBO_TEXT_COLOR, "", "OUTLINE")
    comboText:SetPoint("LEFT", comboInner, "LEFT", 76, 0)
    comboText:SetJustifyH("LEFT")
    comboText:SetWordWrap(false)
    if comboText.SetDrawLayer then comboText:SetDrawLayer("OVERLAY", 7) end
    comboFrame:Hide()
    self.resource = {
        hpBar = hpBar, hpText = hpText, resBar = resBar, resText = resText,
        manaBar = manaBar, manaText = manaText,
        comboFrame = comboFrame, comboPips = comboPips, comboText = comboText,
        shiftLines = makeShiftLines(resBar), manaShiftLines = makeShiftLines(manaBar),
    }
end

function module:BuildPetBar()
    local f = self.groups.pet
    f:SetSize(PET_W, PET_H)
    local box = CreateFrame("Frame", nil, f)
    box:SetAllPoints(f)
    local bg = box:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(box)
    bg:SetTexture(M.white)
    bg:SetVertexColor(0.03, 0.045, 0.065, 0.88)
    local bar = CreateFrame("StatusBar", nil, box)
    bar:SetPoint("TOPLEFT", 2, -2)
    bar:SetPoint("BOTTOMRIGHT", -90, 2)
    bar:SetStatusBarTexture(M.white)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(1)
    bar:SetStatusBarColor(0.24, 0.72, 0.42, 0.85)
    local text = W.FS(box, "bodySemi", 11.5, C.white, "", "OUTLINE")
    text:SetPoint("CENTER", bar, "CENTER", 0, 0)
    text:SetWidth(PET_W - 100)
    text:SetWordWrap(false)
    text:SetJustifyH("CENTER")
    if text.SetDrawLayer then text:SetDrawLayer("OVERLAY", 5) end
    box:Hide()
    local actionSlots = {}
    self.petInfo = { box = box, bar = bar, text = text, actionSlots = actionSlots }
    local cmdDefs = {
        { cmd = "/petattack", label = "ATK", name = "Pet: Attack" },
        { cmd = "/petfollow", label = "FOL", name = "Pet: Follow" },
        { cmd = "/petstay", label = "STAY", name = "Pet: Stay" },
        { cmd = "/petpassive", label = "PAS", name = "Pet: Passive" },
    }
    for i, c in ipairs(cmdDefs) do
        local btn = CreateFrame("Frame", nil, box)
        btn:SetSize(20, PET_H - 4)
        btn:SetPoint("TOPRIGHT", box, "TOPRIGHT", -2 - (i - 1) * 21, -2)
        if btn.SetFrameLevel and box.GetFrameLevel then btn:SetFrameLevel((box:GetFrameLevel() or 1) + 1) end
        local abg = btn:CreateTexture(nil, "BACKGROUND")
        abg:SetAllPoints(btn)
        abg:SetTexture(M.white)
        abg:SetVertexColor(0.10, 0.14, 0.20, 0.95)
        local lab = W.FS(btn, "bodySemi", 9, C.white, c.label, "OUTLINE")
        lab:SetPoint("CENTER", 0, 0)
        btn:Hide()
        local slot = { frame = btn, shown = false, clickMacro = c.cmd, name = c.name, groupKey = "pet", w = 20, h = PET_H - 4 }
        actionSlots[i] = slot
        if WA.Click then WA.Click:Register(slot, "pet") end
    end
end

function module:ShowPetActions(on)
    local pet = self.petInfo
    if not pet or not pet.actionSlots then return end
    if pet.actionsShown == on then return end
    pet.actionsShown = on
    for _, slot in ipairs(pet.actionSlots) do
        slot.shown = on
        if on then slot.frame:Show() else slot.frame:Hide() end
        if WA.Click then WA.Click:UpdateSlotVisibility(slot, on) end
    end
end

function module:UpdatePet()
    local pet = self.petInfo
    if not pet then return end
    local show = module.enabled and self.groups and GroupEnabled("pet")
    if show and UnitExists then
        local okE, exists = pcall(UnitExists, "pet")
        if okE and U.Truthy(exists) == false then show = false end
    end
    if not show then
        module:ShowPetActions(false)
        if pet.box:IsShown() then pet.box:Hide() end
        return
    end
    local nm
    if UnitName then
        local okN, n = pcall(UnitName, "pet")
        nm = okN and U.Str(n) or nil
    end
    local hp, hpMax, pw, pwMax
    if UnitHealth then local ok, v = pcall(UnitHealth, "pet"); hp = ok and U.Number(v) or nil end
    if UnitHealthMax then local ok, v = pcall(UnitHealthMax, "pet"); hpMax = ok and U.Number(v) or nil end
    if UnitPower then local ok, v = pcall(UnitPower, "pet"); pw = ok and U.Number(v) or 0 end
    if UnitPowerMax then local ok, v = pcall(UnitPowerMax, "pet"); pwMax = ok and U.Number(v) or 0 end
    local pct = (hp and hpMax and hpMax > 0) and (hp / hpMax) or 1
    pet.bar:SetValue(math.max(0, math.min(1, pct)))
    local bits = { nm or "Pet", string.format("%d%%", math.floor(pct * 100 + 0.5)) }
    if pwMax and pwMax > 0 then bits[#bits + 1] = string.format("%d/%d", math.floor((pw or 0) + 0.5), math.floor(pwMax + 0.5)) end
    U.FitText(pet.text, table.concat(bits, "  "), PET_W - 100)
    if not pet.box:IsShown() then pet.box:Show() end
    module:ShowPetActions(true)
end

function module:BuildCastBar()
    local f = self.groups.cast
    f:SetSize(CAST_W, CAST_H)
    local box = CreateFrame("Frame", nil, f)
    box:SetAllPoints(f)
    local bg = box:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(box)
    bg:SetTexture(M.white)
    bg:SetVertexColor(0.03, 0.045, 0.065, 0.85)
    local fill = box:CreateTexture(nil, "ARTWORK", nil, 0)
    fill:SetTexture(M.white)
    fill:SetVertexColor(0.25, 0.52, 0.95, 0.78)
    fill:SetPoint("LEFT", box, "LEFT", 0, 0)
    fill:SetSize(0, CAST_H)
    local icon = box:CreateTexture(nil, "OVERLAY", nil, 2)
    icon:SetSize(CAST_H - 4, CAST_H - 4)
    icon:SetPoint("LEFT", 2, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local name = W.FS(box, "bodySemi", 12.5, C.white, "", "OUTLINE")
    name:SetPoint("LEFT", icon, "RIGHT", 7, 0)
    name:SetWidth(CAST_W - 108)
    name:SetWordWrap(false)
    if name.SetDrawLayer then name:SetDrawLayer("OVERLAY", 5) end
    local time = W.FS(box, "displaySemi", 12.5, C.white, "", "OUTLINE")
    time:SetPoint("RIGHT", -8, 0)
    time:SetWidth(54)
    time:SetWordWrap(false)
    time:SetJustifyH("RIGHT")
    if time.SetDrawLayer then time:SetDrawLayer("OVERLAY", 5) end
    box:Hide()
    self.cast = { box = box, bg = bg, fill = fill, icon = icon, nameText = name, time = time, active = false, start = 0, dur = 1, channel = false, fallbackName = "", fallbackTex = nil }
    self:ApplyCastLook()
    local ticker = CreateFrame("Frame", nil, UIParent)
    self.cast.ticker = ticker
    local acc = 0
    ticker:SetScript("OnUpdate", function(_, elapsed)
        if not module.enabled then return end
        acc = acc + elapsed
        if acc >= 0.1 then
            acc = 0
            module:PollCast()
        end
        module:UpdateCast()
    end)
end

function module:PaintCastFill(c)
    if not c or not c.fill then return end
    local look = c.look or self:CastLook()
    local col = (c.active and c.channel) and look.channelColor or look.color
    c.fill:SetVertexColor(col[1], col[2], col[3], look.fillAlpha)
end

function module:ApplyCastLook()
    local c = self.cast
    if not c then return end
    local look = self:CastLook()
    c.look = look
    if self.groups and self.groups.cast then self.groups.cast:SetSize(look.width, look.height) end
    if c.box and c.box.SetAlpha then c.box:SetAlpha(look.opacity) end
    if c.bg then c.bg:SetVertexColor(look.bgColor[1], look.bgColor[2], look.bgColor[3], look.bgAlpha) end
    if c.fill then c.fill:SetSize(0, look.height) end
    if c.icon then
        c.icon:ClearAllPoints()
        c.icon:SetPoint("LEFT", 2, 0)
        c.icon:SetSize(look.iconSize, look.iconSize)
        c.icon:SetShown(look.icon)
    end
    if c.nameText then
        c.nameText:ClearAllPoints()
        if look.icon then c.nameText:SetPoint("LEFT", c.icon, "RIGHT", 5, 0) else c.nameText:SetPoint("LEFT", 8, 0) end
        c.nameText:SetWidth(math.max(20, look.width - 108))
        if c.nameText.SetFont then pcall(c.nameText.SetFont, c.nameText, M.fonts.bodySemi or M.fonts.body, look.textSize, "OUTLINE") end
    end
    if c.time then
        c.time:SetWidth(54)
        if c.time.SetFont then pcall(c.time.SetFont, c.time, M.fonts.displaySemi or M.fonts.body, look.textSize, "OUTLINE") end
    end
    self:PaintCastFill(c)
    if self.groups and self.groups.cast and self.groups.cast:IsShown() then
        WA.Anchors:SetBounds("cast", look.width, look.height, self._reflowCast == true)
    end
    self._reflowCast = false
    c._shownName = nil
    if c.active then self:UpdateCast() end
    self:ApplyBarText()
end

function module:UpdateCast()
    local c = self.cast
    if not c then return end
    if not c.active then
        if c.box:IsShown() then c.box:Hide() end
        return
    end
    local now = GetTime()
    local rem = c.start + c.dur - now
    if rem <= 0 then
        c.active = false
        c.box:Hide()
        return
    end
    if not c.box:IsShown() then c.box:Show() end
    local look = c.look or self:CastLook()
    local pct = math.max(0, math.min(1, rem / c.dur))
    if not c.channel then pct = 1 - pct end
    c.fill:SetWidth(math.max(0, pct) * look.width)
    if c._shownName ~= c.name then
        c._shownName = c.name
        U.FitText(c.nameText, c.name or "", math.max(20, look.width - 108))
    end
    if not c._textAt or now - c._textAt >= 0.05 then
        c._textAt = now
        local text = U.FormatDuration(rem)
        if c._shownTime ~= text then c._shownTime = text; c.time:SetText(text) end
    end
    if c.iconTex and c._shownIcon ~= c.iconTex then c._shownIcon = c.iconTex; c.icon:SetTexture(c.iconTex) end
end

function module:StartCast(channel, fallbackSpell)
    local name, tex, startMS, endMS, spellID = ReadCastInfo(channel)
    if not name then
        name = U.SpellName(fallbackSpell)
        if not name then return end
        tex = U.SpellTexture(fallbackSpell)
        spellID = fallbackSpell
        startMS, endMS = nil, nil
    end
    local c = self.cast
    if not c then return end
    local nowMS = (GetTime and GetTime() * 1000) or 0
    local dur = 2.5
    local start = GetTime()
    if startMS and endMS and endMS > startMS then
        dur = (endMS - startMS) / 1000
        start = GetTime() - math.max(0, (nowMS - startMS) / 1000)
    end
    c.active = true
    c.channel = channel
    c.start = start
    c.dur = math.max(0.1, dur)
    c.name = name
    c.iconTex = tex or (spellID and U.SpellTexture(spellID)) or 134400
    self:PaintCastFill(c)
    self:UpdateCast()
end

function module:StopCast()
    local c = self.cast
    if not c then return end
    c.active = false
    if c.box:IsShown() then c.box:Hide() end
end

local function ReadUnitCast(unit)
    if not unit then return nil end
    if UnitExists then
        local okE, ex = pcall(UnitExists, unit)
        if okE and U.Bool(ex) == false then return nil end
    end
    if UnitCastingInfo then
        local ok, name, _, tex, st, en, _, _, notInt = pcall(UnitCastingInfo, unit)
        name = ok and U.Str(name) or nil
        st, en = U.Number(st), U.Number(en)
        if name and st and en and en > st then
            return name, U.TextureValue(tex), st, en, false, U.Bool(notInt) == true
        end
    end
    if UnitChannelInfo then
        local ok, name, _, tex, st, en, _, notInt = pcall(UnitChannelInfo, unit)
        name = ok and U.Str(name) or nil
        st, en = U.Number(st), U.Number(en)
        if name and st and en and en > st then
            return name, U.TextureValue(tex), st, en, true, U.Bool(notInt) == true
        end
    end
    return nil
end

function module:BuildTargetCastBar()
    local f = self.groups.targetcast
    f:SetSize(TARGET_CAST_W, TARGET_CAST_H)
    local box = CreateFrame("Frame", nil, f)
    box:SetAllPoints(f)
    local bg = box:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(box)
    bg:SetTexture(M.white)
    bg:SetVertexColor(0.03, 0.045, 0.065, 0.88)
    local fill = box:CreateTexture(nil, "ARTWORK", nil, 0)
    fill:SetTexture(M.white)
    fill:SetVertexColor(0.95, 0.62, 0.25, 0.88)
    fill:SetPoint("LEFT", box, "LEFT", 0, 0)
    fill:SetSize(0, TARGET_CAST_H)
    local icon = box:CreateTexture(nil, "OVERLAY", nil, 2)
    icon:SetSize(TARGET_CAST_H - 4, TARGET_CAST_H - 4)
    icon:SetPoint("LEFT", 2, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local name = W.FS(box, "bodySemi", 12, C.white, "", "OUTLINE")
    name:SetPoint("LEFT", icon, "RIGHT", 6, 0)
    name:SetWidth(TARGET_CAST_W - 96)
    name:SetWordWrap(false)
    if name.SetDrawLayer then name:SetDrawLayer("OVERLAY", 5) end
    local time = W.FS(box, "displaySemi", 12, C.white, "", "OUTLINE")
    time:SetPoint("RIGHT", -8, 0)
    time:SetWidth(50)
    time:SetWordWrap(false)
    time:SetJustifyH("RIGHT")
    if time.SetDrawLayer then time:SetDrawLayer("OVERLAY", 5) end
    box:Hide()
    self.targetCast = { box = box, bg = bg, fill = fill, icon = icon, nameText = name, time = time, active = false, start = 0, dur = 1, channel = false, notInt = false, key = nil }
    self:ApplyTargetCastLook()
    local ticker = CreateFrame("Frame", nil, UIParent)
    self.targetCast.ticker = ticker
    local acc = 0
    ticker:SetScript("OnUpdate", function(_, elapsed)
        if not module.enabled then return end
        acc = acc + elapsed
        if acc >= 0.1 then acc = 0; module:PollTargetCast() end
        module:UpdateTargetCast()
    end)
end

function module:PollTargetCast()
    local tc = self.targetCast
    if not tc then return end
    if not module.enabled or not self.groups or not GroupEnabled("targetcast") then
        tc.active = false
        if tc.box:IsShown() then tc.box:Hide() end
        return
    end
    local name, tex, startMS, endMS, channel, notInt = ReadUnitCast("target")
    if not name then
        tc.active = false
        tc.key = nil
        if tc.box:IsShown() then tc.box:Hide() end
        return
    end
    local now = GetTime()
    local dur = math.max(0.1, (endMS - startMS) / 1000)
    local key = name .. "|" .. tostring(channel)
    if tc.active and tc.key == key and math.abs(dur - tc.dur) < 0.2 then
        tc.start = now - math.max(0, (now * 1000 - startMS) / 1000)
        tc.dur = dur
    else
        tc.key = key
        tc.active = true
        tc.channel = channel
        tc.dur = dur
        tc.start = now - math.max(0, (now * 1000 - startMS) / 1000)
        tc.name = name
        tc.iconTex = tex or 134400
    end
    tc.notInt = notInt == true
    self:PaintTargetCastFill(tc)
    self:UpdateTargetCast()
end

function module:PaintTargetCastFill(tc)
    if not tc or not tc.fill then return end
    local look = tc.look or self:TargetLook()
    local col = look.color
    if tc.channel then col = look.channelColor elseif tc.notInt then col = look.uninterruptibleColor end
    tc.fill:SetVertexColor(col[1], col[2], col[3], look.fillAlpha)
end

function module:ApplyTargetCastLook()
    local tc = self.targetCast
    if not tc then return end
    local look = self:TargetLook()
    tc.look = look
    if self.groups and self.groups.targetcast then self.groups.targetcast:SetSize(look.width, look.height) end
    if tc.box and tc.box.SetAlpha then tc.box:SetAlpha(look.opacity) end
    if tc.bg then tc.bg:SetVertexColor(look.bgColor[1], look.bgColor[2], look.bgColor[3], look.bgAlpha) end
    if tc.fill then tc.fill:SetSize(0, look.height) end
    if tc.icon then
        tc.icon:ClearAllPoints()
        tc.icon:SetPoint("LEFT", 2, 0)
        tc.icon:SetSize(look.iconSize, look.iconSize)
        tc.icon:SetShown(look.icon)
    end
    if tc.nameText then
        tc.nameText:ClearAllPoints()
        if look.icon then tc.nameText:SetPoint("LEFT", tc.icon, "RIGHT", 5, 0) else tc.nameText:SetPoint("LEFT", 8, 0) end
        tc.nameText:SetWidth(math.max(20, look.width - 96))
        if tc.nameText.SetFont then pcall(tc.nameText.SetFont, tc.nameText, M.fonts.bodySemi or M.fonts.body, look.textSize, "OUTLINE") end
    end
    if tc.time then
        tc.time:SetWidth(50)
        if tc.time.SetFont then pcall(tc.time.SetFont, tc.time, M.fonts.displaySemi or M.fonts.body, look.textSize, "OUTLINE") end
    end
    self:PaintTargetCastFill(tc)
    if self.groups and self.groups.targetcast and self.groups.targetcast:IsShown() then
        WA.Anchors:SetBounds("targetcast", look.width, look.height, self._reflowTarget == true)
    end
    self._reflowTarget = false
    tc._shownName = nil
    if tc.active then self:UpdateTargetCast() end
end

function module:UpdateTargetCast()
    local tc = self.targetCast
    if not tc then return end
    if not module.enabled or not self.groups or not GroupEnabled("targetcast") or not tc.active then
        if tc.box:IsShown() then tc.box:Hide() end
        return
    end
    local now = GetTime()
    local rem = tc.start + tc.dur - now
    if rem <= 0 then
        tc.active = false
        if tc.box:IsShown() then tc.box:Hide() end
        return
    end
    if not tc.box:IsShown() then tc.box:Show() end
    local look = tc.look or self:TargetLook()
    local pct = math.max(0, math.min(1, rem / tc.dur))
    if not tc.channel then pct = 1 - pct end
    tc.fill:SetWidth(math.max(0, pct) * look.width)
    if tc._shownName ~= tc.name then
        tc._shownName = tc.name
        U.FitText(tc.nameText, tc.name or "", math.max(20, look.width - 96))
    end
    if not tc._textAt or now - tc._textAt >= 0.05 then
        tc._textAt = now
        local text = U.FormatDuration(rem)
        if tc._shownTime ~= text then tc._shownTime = text; tc.time:SetText(text) end
    end
    if tc.iconTex and tc._shownIcon ~= tc.iconTex then tc._shownIcon = tc.iconTex; tc.icon:SetTexture(tc.iconTex) end
end

-- Poll UnitCastingInfo / UnitChannelInfo so tradeskill casts (Skinning, gathering, opening) also show.
function module:PollCast()
    if not self.enabled or not self.groups or not GroupEnabled("cast") then return end
    local c = self.cast
    if not c then return end
    local name, tex, startMS, endMS, spellID = ReadCastInfo(false)
    local channel = false
    if not name then
        name, tex, startMS, endMS, spellID = ReadCastInfo(true)
        channel = true
    end
    if not name then return end
    if c.active and c.name == name and c.channel == channel then
        if startMS and endMS and endMS > startMS then
            local now = GetTime()
            local dur = (endMS - startMS) / 1000
            if math.abs(dur - c.dur) > 0.05 then c.dur = math.max(0.1, dur) end
            c.start = now - math.max(0, (now * 1000 - startMS) / 1000)
        end
        return
    end
    self:StartCast(channel, nil)
end

local function CastEventHandler(event, unit, spellID)
    if unit ~= "player" then return end
    if event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_DELAYED" then
        module:StartCast(false, spellID)
    elseif event == "UNIT_SPELLCAST_CHANNEL_START" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
        module:StartCast(true, spellID)
    elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_FAILED_QUIET"
        or event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_CHANNEL_STOP" then
        module:StopCast()
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        local name = U.SpellName(spellID)
        if spellID == 75 or spellID == 5019 or name == "Auto Shot" or name == "Shoot" then
            local speed = 2.4
            if UnitRangedDamage then
                local ok, s = pcall(UnitRangedDamage, "player")
                local v = ok and U.Number(s) or nil
                if v and v >= 0.5 and v <= 6 then speed = v end
            end
            module:StartSwing(speed)
        end
    end
end

function module:EnsureSwingBar(slot)
    -- Kept for compatibility: ranged swings use the swing timer bars now.
end

function module:StartSwing(speed)
    -- Kept for compatibility: the shot timer comes from PLAYER_SWING.
end

local function QueueKindFor(id, token)
    local allowed = SWING_CLASS_QUEUE[token]
    if not allowed or not id then return nil end
    for kind, list in pairs(SWING_QUEUE_IDS) do
        if allowed[kind] and list[id] then return kind end
    end
    local n = U.SpellName(id)
    if n then
        n = n:lower()
        if n == "heroic strike" and allowed.heroic then return "heroic" end
        if n == "cleave" and allowed.cleave then return "cleave" end
        if n == "maul" and allowed.maul then return "maul" end
        if n == "raptor strike" and allowed.raptor then return "raptor" end
    end
    return nil
end

local function AuraRemainingByName(names)
    local map = U.GetAuraMap("player", "HELPFUL")
    local now = GetTime()
    for _, entries in pairs(map) do
        for _, aura in ipairs(entries) do
            local nm = aura.name and tostring(aura.name):lower() or nil
            if nm and names[nm] then
                local rem = (aura.expirationTime and aura.expirationTime > 0) and (aura.expirationTime - now) or 0
                if rem > 0 then
                    local dur = (aura.duration and aura.duration > 0) and aura.duration or rem
                    return rem, dur
                end
            end
        end
    end
    return 0, 0
end

local function MakeSwingBar(parent, look, height)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(look.width, height)
    local bar = CreateFrame("StatusBar", nil, f)
    bar:SetAllPoints(f)
    bar:SetStatusBarTexture(M.white)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)
    bar:SetStatusBarColor(look.color[1], look.color[2], look.color[3], 0.9)
    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(bar)
    bg:SetTexture(M.white)
    bg:SetVertexColor(0.04, 0.06, 0.09, 0.85)
    local stop = bar:CreateTexture(nil, "OVERLAY", nil, 1)
    stop:SetTexture(M.white)
    stop:SetVertexColor(0.96, 0.30, 0.30, 0.45)
    stop:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
    stop:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)
    stop:SetWidth(0)
    stop:Hide()
    local icon = bar:CreateTexture(nil, "OVERLAY", nil, 2)
    icon:SetSize(math.max(6, height - 4), math.max(6, height - 4))
    icon:SetPoint("LEFT", 2, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetShown(look.icon)
    local time = W.FS(bar, "bodySemi", look.textSize, C.white, "", "OUTLINE")
    time:SetPoint("CENTER", 0, 0)
    time:SetWidth(math.max(40, look.width - 110))
    time:SetWordWrap(false)
    time:SetJustifyH("CENTER")
    if time.SetDrawLayer then time:SetDrawLayer("OVERLAY", 5) end
    local tag = W.FS(bar, "displaySemi", look.textSize + 0.5, C.text, "", "OUTLINE")
    tag:SetPoint("RIGHT", -8, 0)
    tag:SetWidth(72)
    tag:SetWordWrap(false)
    tag:SetJustifyH("RIGHT")
    if tag.SetDrawLayer then tag:SetDrawLayer("OVERLAY", 5) end
    local zone = bar:CreateTexture(nil, "OVERLAY", nil, 2)
    zone:SetTexture(M.white)
    zone:Hide()
    return { frame = f, bar = bar, bg = bg, icon = icon, time = time, tag = tag, stop = stop, width = look.width, height = height, zone = zone }
end

function module:ApplySwingLook()
    local sw = self.swing
    if not sw then return end
    local look = self:SwingLook()
    sw.look = look
    local function style(b, height)
        if not b then return end
        b.width, b.height = look.width, height
        b.frame:SetSize(look.width, height)
        local ic = math.max(6, height - 4)
        b.icon:ClearAllPoints()
        b.icon:SetPoint("LEFT", 2, 0)
        b.icon:SetSize(ic, ic)
        b.icon:SetShown(look.icon)
        b.time:SetWidth(math.max(40, look.width - 110))
        if b.time.SetFont then pcall(b.time.SetFont, b.time, M.fonts.bodySemi or M.fonts.body, look.textSize, "OUTLINE") end
        b.tag:SetWidth(72)
        b.tag:ClearAllPoints()
        b.tag:SetPoint("RIGHT", -8, 0)
        if b.tag.SetFont then pcall(b.tag.SetFont, b.tag, M.fonts.displaySemi or M.fonts.body, look.textSize + 0.5, "OUTLINE") end
    end
    style(sw.ranged, look.rangedHeight)
    style(sw.main, look.mainHeight)
    style(sw.off, look.offHeight)
    sw.off.frame:ClearAllPoints()
    sw.off.frame:SetPoint("TOP", sw.main.frame, "BOTTOM", 0, -2)
    if sw.helper and sw.helper.bar then sw.helper.bar:SetSize(look.width, 5) end
    self:ApplyBarText()
end

function module:BuildSwingBars()
    if self.swing then return end
    local sw = { timers = {}, range = {} }
    local look = self:SwingLook()
    sw.ranged = MakeSwingBar(self.groups.ranged, look, look.rangedHeight)
    sw.ranged.frame:SetPoint("CENTER", self.groups.ranged, "CENTER", 0, 0)
    local rangedSpell = (self.classToken == "HUNTER") and 75 or 5019
    sw.ranged.icon:SetTexture(U.SpellTexture(rangedSpell) or U.SpellTexture(1978) or 132204)
    sw.main = MakeSwingBar(self.groups.melee, look, look.mainHeight)
    sw.main.frame:SetPoint("TOP", self.groups.melee, "TOP", 0, 0)
    sw.off = MakeSwingBar(self.groups.melee, look, look.offHeight)
    sw.off.frame:SetPoint("TOP", sw.main.frame, "BOTTOM", 0, -2)
    sw.off.frame:Hide()
    sw.ranged.label = "SHOT"
    sw.main.label = "MAIN"
    sw.off.label = "OFF"
    sw.queued = nil
    local hbar = CreateFrame("StatusBar", nil, self.groups.melee)
    hbar:SetStatusBarTexture(M.white)
    hbar:SetMinMaxValues(0, 1)
    hbar:SetValue(0)
    hbar:SetSize(look.width, 5)
    hbar:Hide()
    sw.helper = { bar = hbar, kind = nil, shown = false }
    sw.rangeTicker = 0
    self.swing = sw
    self:ApplySwingLook()
    R:AddEvent("PLAYER_SWING")
    R:AddEvent("PLAYER_SWING_RANGE_UPDATE")
    R:AddEvent("PLAYER_TARGET_CHANGED")
    R:AddEvent("WEAPON_SLOT_CHANGED")
    R:AddEvent("PLAYER_DEAD")
    R:AddEvent("PLAYER_ENTERING_WORLD")
    R:AddEvent("UNIT_SPELLCAST_SENT")
    R:AddEvent("UNIT_SPELLCAST_FAILED")
    R:AddEvent("UNIT_SPELLCAST_INTERRUPTED")
    R:AddEvent("UNIT_SPELLCAST_FAILED_QUIET")
    if C_SwingTimer and C_SwingTimer.EnableRangeCheck then
        for st in pairs({ [0] = true, [1] = true, [2] = true }) do pcall(C_SwingTimer.EnableRangeCheck, st, true) end
    end
    R:Hook(function(event, a1, a2, a3, a4)
        local now = GetTime()
        if event == "PLAYER_SWING" then
            local dur = U.Number(a1)
            local st = U.Number(a2)
            if not dur or not st then return end
            if dur <= 0.2 or dur > 20 or dur ~= dur then return end
            sw.timers[st] = { start = now, dur = dur, ends = now + dur }
            if st == 0 and sw.queued then sw.queued = nil end
        elseif event == "PLAYER_SWING_RANGE_UPDATE" or event == "PLAYER_TARGET_CHANGED" then
            if event == "PLAYER_TARGET_CHANGED" then sw.queued = nil end
            if C_SwingTimer and C_SwingTimer.IsTargetWithinSwingRange then
                for st in pairs({ [0] = true, [1] = true, [2] = true }) do
                    local ok, inRange = pcall(C_SwingTimer.IsTargetWithinSwingRange, st)
                    if ok and type(inRange) == "boolean" and not U.IsSecret(inRange) then sw.range[st] = inRange else sw.range[st] = nil end
                end
            end
        elseif event == "PLAYER_DEAD" then
            for k in pairs(sw.timers) do sw.timers[k] = nil end
        elseif event == "PLAYER_ENTERING_WORLD" or event == "WEAPON_SLOT_CHANGED" then
            for k in pairs(sw.timers) do sw.timers[k] = nil end
            if GetInventoryItemTexture then
                local mh = GetInventoryItemTexture("player", 16)
                sw.main.icon:SetTexture(U.TextureValue(mh) or 132400)
                local oh = GetInventoryItemTexture("player", 17)
                sw.off.icon:SetTexture(U.TextureValue(oh) or 132400)
            end
        elseif event == "UNIT_SPELLCAST_SENT" then
            if a1 == "player" then
                local id = U.Number(a4) or U.Number(a3)
                local q = QueueKindFor(id, module.classToken)
                if q then sw.queued = q end
            end
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" or event == "UNIT_SPELLCAST_FAILED"
            or event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_FAILED_QUIET" then
            if a1 == "player" then
                local id = U.Number(a3) or U.Number(a2)
                local q = QueueKindFor(id, module.classToken)
                if q and sw.queued == q then sw.queued = nil end
            end
        end
    end)
    local ticker = CreateFrame("Frame", nil, UIParent)
    sw.ticker = ticker
    ticker:SetScript("OnUpdate", function(_, elapsed)
        sw.rangeTicker = (sw.rangeTicker or 0) + elapsed
        if sw.rangeTicker < 0.03 then return end
        sw.rangeTicker = 0
        module:UpdateSwingBars()
    end)
    local mh = GetInventoryItemTexture and GetInventoryItemTexture("player", 16)
    sw.main.icon:SetTexture(U.TextureValue(mh) or 132400)
    local oh = GetInventoryItemTexture and GetInventoryItemTexture("player", 17)
    if U.TextureValue(oh) and sw.off then sw.off.icon:SetTexture(U.TextureValue(oh)) end
end

function module:MaxPreview()
    return WA.profile and WA.profile.hud and WA.profile.hud.previewMax == true
end

function module:DruidFormKey()
    if self.classToken ~= "DRUID" then return nil end
    local id, idx
    if GetShapeshiftFormID then
        local ok, v = pcall(GetShapeshiftFormID)
        if ok then id = U.Number(v) end
    end
    if GetShapeshiftForm then
        local ok, v = pcall(GetShapeshiftForm)
        if ok then idx = U.Number(v) end
    end
    if id and DRUID_FORM_IDS[id] then return DRUID_FORM_IDS[id] end
    if idx and idx > 0 then return DRUID_FORM_INDEX[idx] or "caster" end
    -- An unknown non-zero form ID must not be treated as travel form.
    return "caster"
end

function module:DruidFormAllows(defName, formOverride)
    if self.classToken ~= "DRUID" or not defName then return true end
    return DruidFormAllowsByKey(formOverride or self:DruidFormKey(), defName)
end

function module:WarriorStanceKey()
    if self.classToken ~= "WARRIOR" then return nil end
    if GetShapeshiftForm then
        local ok, value = pcall(GetShapeshiftForm)
        local index = ok and U.Number(value) or nil
        if index and index > 0 then
            local forms = { [1] = "battle", [2] = "defensive", [3] = "berserker" }
            if forms[index] then return forms[index] end
        end
    end
    if GetShapeshiftFormID then
        local ok, value = pcall(GetShapeshiftFormID)
        local id = ok and U.Number(value) or nil
        local forms = { [17] = "battle", [18] = "defensive", [19] = "berserker", [2457] = "battle", [71] = "defensive", [2458] = "berserker" }
        if id and forms[id] then return forms[id] end
    end
    if U.GetAuraMap then
        local ok, map = pcall(U.GetAuraMap, "player", "HELPFUL")
        if ok and type(map) == "table" then
            local names = { ["Battle Stance"] = "battle", ["Defensive Stance"] = "defensive", ["Berserker Stance"] = "berserker" }
            for _, entries in pairs(map) do
                for _, aura in ipairs(entries or {}) do
                    local name = U.Str(aura and aura.name)
                    if name and names[name] then return names[name] end
                end
            end
        end
    end
    return "battle"
end

function module:ActiveMainVariant()
    if self.classToken == "WARRIOR" and not self.generic then return self:WarriorStanceKey() or "battle" end
    if self.classToken == "DRUID" and not self.generic then return self:DruidFormKey() or "caster" end
    if self.classToken == "HUNTER" and not self.generic then return self.specKey == "survival" and "sv" or "bm" end
    return "bm"
end

function module:ActiveMainEditKey()
    local variant = self:ActiveMainVariant()
    if self.classToken == "WARRIOR" then return WARRIOR_MAIN_BY_VARIANT[variant] or "mainBattle" end
    if self.classToken == "DRUID" then return DRUID_MAIN_BY_VARIANT[variant] or "mainCaster" end
    return "main"
end

function module:ActiveMainList()
    if self.classToken == "WARRIOR" or self.classToken == "DRUID" then
        local variant = self:ActiveMainVariant()
        return (self.mainLists and self.mainLists[variant]) or self.mainNormal or {}
    end
    if self.classToken == "HUNTER" and self.specKey == "survival" then return self.mainSurvival or self.mainNormal or {} end
    return self.mainNormal or {}
end

function module:SetMaxPreview(on)
    on = on == true
    WA.profile.hud = WA.profile.hud or {}
    WA.profile.hud.previewMax = on
    WA:Print(on and "Level 60 preview on. Every class pack slot shows for layout." or "Level 60 preview off. Only known spells show.")
    -- Hold reflow for the preview refresh so the sample sizes never move anchors.
    local anchors = WA.Anchors
    local guard = anchors and anchors.BeginSuppressReflow and anchors.EndSuppressReflow
    if guard then anchors:BeginSuppressReflow() end
    local ok, err = pcall(function()
        if R then
            R:RequestRefresh()
            if R.RefreshNow then R:RefreshNow() end
        end
        if self.enabled then self:UpdateAll() end
    end)
    if guard then anchors:EndSuppressReflow() end
    if not ok then error(err, 0) end
    if WA.Click and WA.Click.Refresh then WA.Click:Refresh() end
    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
end

local VERTICAL_KEYS = { "main", "cooldown", "healing", "aspects", "totems", "buffs", "consumables" }

local function BarFrameKey(key)
    if MAIN_BAR_TITLES[key] then return "main" end
    return key
end

function module:BarTitle(key)
    if MAIN_BAR_TITLES[key] then return MAIN_BAR_TITLES[key] end
    return self:GroupLabel(key)
end

function module:BarVertical(key)
    key = BarFrameKey(key)
    local v = WA.profile and WA.profile.verticalBars
    if type(v) == "table" and v[key] ~= nil then return v[key] == true end
    -- Old global setting from a previous version applies until a bar gets its own choice.
    if WA.profile and WA.profile.vertical == true then return true end
    return false
end

local function CombatEditBlocked()
    if InCombatLockdown and InCombatLockdown() then
        WA:Print("Bar edits are not available in combat. Try again after combat ends.")
        return true
    end
    return false
end

function module:SetBarVertical(key, on)
    if CombatEditBlocked() then return end
    on = on == true
    local frameKey = BarFrameKey(key)
    WA.profile.verticalBars = WA.profile.verticalBars or {}
    WA.profile.verticalBars[frameKey] = on
    WA:Print(self:GroupLabel(frameKey) .. (on and " now stacks vertically." or " now runs horizontally."))
    if R then
        R:RequestRefresh()
        if R.RefreshNow then R:RefreshNow() end
    end
    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
end

function module:BarScale(key)
    key = BarFrameKey(key)
    local scales = WA.profile and WA.profile.barScales
    local value = type(scales) == "table" and tonumber(scales[key]) or nil
    if not value then return 1 end
    return math.max(0.6, math.min(1.6, value))
end

function module:SetBarScale(key, delta)
    if CombatEditBlocked() then return end
    local frameKey = BarFrameKey(key)
    local current = self:BarScale(frameKey)
    local step = tonumber(delta) or 0.1
    local nextScale = math.floor((current + step) * 100 + 0.5) / 100
    nextScale = math.max(0.6, math.min(1.6, nextScale))
    WA.profile.barScales = WA.profile.barScales or {}
    if math.abs(nextScale - 1) < 0.005 then
        WA.profile.barScales[frameKey] = nil
    else
        WA.profile.barScales[frameKey] = nextScale
    end
    WA:Print(self:GroupLabel(frameKey) .. " icon size set to " .. tostring(math.floor(nextScale * 100 + 0.5)) .. "%.")
    self:RebuildSpellBars()
    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
end

function module:BarTooltips()
    local hud = WA.profile and WA.profile.hud
    return not (hud and hud.barTooltips == false)
end

function module:SetBarTooltips(on)
    WA.profile.hud = WA.profile.hud or {}
    WA.profile.hud.barTooltips = on == true
    if not on then U.HideTooltip() end
    if R then
        R:RequestRefresh()
        if R.RefreshNow then R:RefreshNow() end
    end
    if WA.Click then WA.Click:RefreshClickState() end
    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
end

function module:SetAllVertical(on)
    if CombatEditBlocked() then return end
    on = on == true
    WA.profile.verticalBars = WA.profile.verticalBars or {}
    for _, key in ipairs(VERTICAL_KEYS) do WA.profile.verticalBars[key] = on end
    WA:Print(on and "All icon bars now stack vertically." or "All icon bars now run horizontally.")
    if R then
        R:RequestRefresh()
        if R.RefreshNow then R:RefreshNow() end
    end
    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
end

function module:SwingOpt(key)
    local o = WA.profile and WA.profile.swingOpts
    if type(o) == "table" and o[key] ~= nil then return o[key] == true end
    return true
end

function module:SetSwingOpt(key, on)
    on = on == true
    WA.profile.swingOpts = WA.profile.swingOpts or {}
    WA.profile.swingOpts[key] = on
    self:UpdateSwingBars()
    if R then
        R:RequestRefresh()
        if R.RefreshNow then R:RefreshNow() end
    end
    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
end

function module:GetSwingStyle()
    local st = WA.profile and WA.profile.swingStyle
    if st == "move" or st == "cast" then return st end
    return "basic"
end

function module:SetSwingStyle(style)
    if style ~= "move" and style ~= "cast" then style = "basic" end
    WA.profile.swingStyle = style
    self:UpdateSwingBars()
    R:RequestRefresh()
end

function module:UpdateSwingBars()
    local sw = self.swing
    if not sw then return end
    local now = GetTime()
    local style = self:GetSwingStyle()
    local look = self:SwingLook()
    local base = look.color
    local classToken = module.classToken
    local queueOpt = module:SwingOpt("queue") and SWING_CLASS_QUEUE[classToken] ~= nil
    local function paint(b, t, kind)
        if not b then return end
        local left = (t and t.ends) and (t.ends - now) or 0
        local active = t and left > 0 and left <= t.dur + 0.5
        if b.zone then b.zone:Hide() end
        if active then
            local frac = 1 - math.max(0, math.min(1, left / t.dur))
            b.bar:SetValue(frac)
            U.FitText(b.time, string.format("%.1f", left), math.max(40, b.width - 110))
            b.frame:SetAlpha(look.opacity)
            local tag, color = b.label or "", nil
            if kind == "ranged" and style ~= "basic" then
                local stop = look.stopWindow
                b.stop:SetWidth(math.max(0, math.min(1, stop / t.dur)) * b.width)
                b.stop:Show()
                if left <= stop then
                    tag = "STOP"; color = { 0.96, 0.36, 0.36, 0.9 }
                elseif style == "move" then
                    tag = "MOVE"; color = { 0.40, 0.87, 0.62, 0.9 }
                else
                    tag = "CAST"; color = { 0.96, 0.78, 0.42, 0.9 }
                end
            else
                b.stop:Hide()
            end
            if kind == "main" and classToken == "WARRIOR" and module:SwingOpt("slam") then
                local z = math.min(0.1, t.dur * 0.5)
                if z > 0 then
                    local zw = math.max(2, z / t.dur * b.width)
                    b.zone:ClearAllPoints()
                    b.zone:SetPoint("TOPLEFT", b.bar, "TOPRIGHT", -zw, 0)
                    b.zone:SetPoint("BOTTOMRIGHT", b.bar, "BOTTOMRIGHT", 0, 0)
                    b.zone:SetVertexColor(0.90, 0.15, 0.05, 0.9)
                    b.zone:Show()
                    if left <= 0.1 and not sw.queued then
                        tag = "SLAM"; color = { 0.90, 0.15, 0.05, 0.95 }
                    end
                end
            end
            if queueOpt and sw.queued and (kind == "main" or kind == "off") then
                local qc = SWING_QUEUE_COLORS[sw.queued]
                if qc then
                    tag = SWING_QUEUE_LABELS[sw.queued] or tag
                    color = { qc[1], qc[2], qc[3], 0.9 }
                end
            end
            if color then
                U.FitText(b.tag, tag, 72)
                b.tag:SetTextColor(color[1], color[2], color[3], 1)
                b.bar:SetStatusBarColor(color[1], color[2], color[3], color[4] or 0.9)
            else
                U.FitText(b.tag, tag, 72)
                b.tag:SetTextColor(base[1], base[2], base[3], 1)
                b.bar:SetStatusBarColor(base[1], base[2], base[3], 0.9)
            end
        else
            b.bar:SetValue(0)
            U.FitText(b.time, "Ready", math.max(40, b.width - 110))
            b.stop:Hide()
            U.FitText(b.tag, b.label or "", 72)
            b.tag:SetTextColor(base[1], base[2], base[3], 1)
            b.bar:SetStatusBarColor(base[1], base[2], base[3], 0.9)
            b.frame:SetAlpha(look.opacity * look.readyAlpha)
        end
    end
    paint(sw.ranged, sw.timers[2], "ranged")
    paint(sw.main, sw.timers[0], "main")
    local hasOff = module:SwingOpt("off") and sw.timers[1] ~= nil
    if hasOff ~= sw.off.frame:IsShown() then
        sw.off.frame:SetShown(hasOff)
        R:RequestRefresh()
    end
    if hasOff then paint(sw.off, sw.timers[1], "off") end
    local helper = sw.helper
    if helper then
        local kind, names
        if classToken == "WARRIOR" and module:SwingOpt("shield") then kind, names = "shield", SWING_SHIELD_NAMES
        elseif classToken == "ROGUE" and module:SwingOpt("slice") then kind, names = "slice", SWING_SLICE_NAMES end
        local rem, dur = 0, 0
        if kind then rem, dur = AuraRemainingByName(names) end
        if kind and rem > 0 and dur > 0 then
            local bar = helper.bar
            bar:SetMinMaxValues(0, dur)
            bar:SetValue(math.min(rem, dur))
            if kind == "shield" then
                bar:SetStatusBarColor(0.20, 0.55, 1.0, 0.9)
                bar:SetAlpha(1)
            else
                bar:SetStatusBarColor(0.95, 0.82, 0.22, 0.95)
                bar:SetAlpha(rem <= 4 and (0.55 + 0.45 * math.abs(math.sin(now * 6))) or 1)
            end
            bar:ClearAllPoints()
            if hasOff then bar:SetPoint("TOP", sw.off.frame, "BOTTOM", 0, -3)
            else bar:SetPoint("TOP", sw.main.frame, "BOTTOM", 0, -3) end
            bar:Show()
            helper.kind = kind
            if not helper.shown then helper.shown = true; R:RequestRefresh() end
        else
            helper.kind = nil
            helper.bar:Hide()
            if helper.shown then helper.shown = false; R:RequestRefresh() end
        end
    end
    local range = sw.range
    if range[2] == false then sw.ranged.frame:SetAlpha(0.4 * look.opacity) end
    if range[0] == false and sw.timers[0] then sw.main.frame:SetAlpha(0.4 * look.opacity) end
end

function module:CreateDisplays()
    if self.groups then return end
    local groups = {}
    for _, key in ipairs(WA.GROUPS) do
        local frame = R:CreateGroupFrame(key)
        groups[key] = frame
        WA.Anchors:RegisterGroup(key, frame, self:GroupLabel(key):upper())
        WA.Anchors:SetGroupEnabled(key, GroupEnabled(key) and (key ~= "totems" or self.classToken == "SHAMAN"))
    end
    self.groups = groups

    -- Aura icon pools
    self.buffSlots = {}
    for i = 1, BUFF_POOL do
        local slot = R:CreateIcon(groups.buffs, { width = 29, height = 25, group = "buffs", isAura = true })
        slot.frame:Hide()
        slot.shown = false
        self.buffSlots[i] = slot
    end
    self.itemSlots = {}
    for i = 1, ITEM_POOL do
        local slot = R:CreateIcon(groups.consumables, { width = 32, height = 30, group = "consumables" })
        slot.frame:Hide()
        slot.shown = false
        slot.isItem = true
        self.itemSlots[i] = slot
        if WA.Click then WA.Click:Register(slot, "consumables") end
    end
    self.buffIndex = {}
    for _, cat in ipairs(data.buffs) do self.buffIndex[cat.key] = cat end

    self:BuildResourceBar()
    self:BuildSwingBars()
    self:BuildCastBar()
    self:BuildTargetCastBar()
    self:BuildPetBar()
    self:ApplyBarText()

    if not self._hooked then
        self._hooked = true
        for _, ev in ipairs({
            "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_FAILED_QUIET", "UNIT_SPELLCAST_INTERRUPTED",
            "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_CHANNEL_UPDATE",
            "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_SUCCEEDED", "PLAYER_TARGET_CHANGED",
            "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE",
        }) do R:AddEvent(ev) end
        R:Hook(function(event, a1, a2)
            if event:find("^UNIT_SPELLCAST_") then
                CastEventHandler(event, a1, U.Number(a3) or U.Number(a2))
                if a1 == "target" then module:PollTargetCast() end
            elseif event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" then
                local id = U.Number(a1)
                if id then
                    module.overlaySpells = module.overlaySpells or {}
                    module.overlaySpells[id] = true
                end
            elseif event == "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" then
                local id = U.Number(a1)
                if id then
                    if module.overlaySpells then module.overlaySpells[id] = nil end
                else
                    module.overlaySpells = nil
                end
            end
        end)
    end

    self:RebuildSpellBars()
end

function module:RebuildSpellBars()
    if self._rebuilding or not self.groups then return end
    self._rebuilding = true
    local oldLists = { self.mainNormal or {}, self.mainSurvival or {}, self.cooldownSlots or {}, self.healSlots or {}, self.aspectSlots or {}, self.totemSlots or {}, self.rangedSlots or {} }
    if type(self.mainLists) == "table" then
        for _, list in pairs(self.mainLists) do oldLists[#oldLists + 1] = list end
    end
    local cleaned = {}
    for _, list in ipairs(oldLists) do
        for _, slot in ipairs(list) do
            if not cleaned[slot] then
                cleaned[slot] = true
                if WA.Click and WA.Click.Unregister then WA.Click:Unregister(slot) end
                R:SetSlotVisible(slot, false)
                slot.clickSpell = nil
            end
        end
    end
    -- Free the replaced frames and drop them from the runtime list.
    for slot in pairs(cleaned) do R:ReleaseSlot(slot) end
    R:CompactSlots()
    module._barGen = (module._barGen or 0) + 1
    -- Move Main Bar edits from older profiles to each stance and form list once.
    if not self.generic and (self.classToken == "WARRIOR" or self.classToken == "DRUID") then
        local legacy = PeekEdits("main")
        local bars = WA.profile and WA.profile.bars
        if type(legacy) == "table" and type(bars) == "table" then
            local keys = self.classToken == "WARRIOR" and WARRIOR_MAIN_KEYS or DRUID_MAIN_KEYS
            for _, editKey in ipairs(keys) do
                if type(bars[editKey]) ~= "table" then
                    local copy = { removed = {}, added = {}, choice = {} }
                    if type(legacy.order) == "table" then
                        copy.order = {}
                        for i, n in ipairs(legacy.order) do copy.order[i] = n end
                    end
                    for n, v in pairs(legacy.removed or {}) do if v then copy.removed[n] = true end end
                    for i, a in ipairs(legacy.added or {}) do copy.added[i] = { id = a.id, name = a.name } end
                    for n, v in pairs(legacy.choice or {}) do copy.choice[n] = v end
                    bars[editKey] = copy
                end
            end
        end
    end
    local function build(key, frameKey, clickKey, rawVariant)
        local out = {}
        local visibility = (clickKey == "main" and key ~= "main") and MainClickVisibility(self.classToken, rawVariant) or nil
        for _, def in ipairs(self:BuildDefs(key, rawVariant)) do
            local slot = MakeSlot(self.groups[frameKey or key], def, clickKey or key, key)
            slot.variant = rawVariant
            if visibility then slot.clickStateDriver = visibility end
            out[#out + 1] = slot
            if CLICK_KEYS[clickKey or key] and WA.Click and WA.Click.Register then
                WA.Click:Register(slot, clickKey or key, visibility and { visibility = visibility } or nil)
            end
        end
        return out
    end
    self.mainLists = {}
    if self.classToken == "WARRIOR" and not self.generic then
        for _, key in ipairs(WARRIOR_MAIN_KEYS) do
            local variant = WARRIOR_MAIN_VARIANTS[key]
            local list = build(key, "main", "main", variant)
            self.mainLists[variant] = list
            self[key] = list
        end
        self.mainNormal = self.mainLists.battle or {}
        self.mainSurvival = {}
    elseif self.classToken == "DRUID" and not self.generic then
        for _, key in ipairs(DRUID_MAIN_KEYS) do
            local variant = DRUID_MAIN_VARIANTS[key]
            local list = build(key, "main", "main", variant)
            self.mainLists[variant] = list
            self[key] = list
        end
        self.mainNormal = self.mainLists.caster or {}
        self.mainSurvival = {}
    else
        self.mainNormal = build("main", "main", "main", "bm")
        self.mainSurvival = self.generic and {} or build("main", "main", "main", "sv")
        self.mainLists.bm = self.mainNormal
        self.mainLists.sv = self.mainSurvival
    end
    self.cooldownSlots = build("cooldown")
    self.healSlots = build("healing")
    self.aspectSlots = build("aspects")
    self.totemSlots = build("totems")
    self.rangedSlots = build("ranged")
    if #self.rangedSlots > 0 then self:EnsureSwingBar(self.rangedSlots[1]) end
    -- New frames need fresh anchors: slot widths can match the old layout after a reorder.
    module._layoutSig = {}
    self._rebuilding = false
    self._spellbookEpoch = U.SpellBookEpoch and U.SpellBookEpoch() or 0
    if self.enabled then
        self:UpdateAll()
        if WA.Click then WA.Click:RequestRebuild() end
    end
end

-- Bar editing API -------------------------------------------------------------
function module:AddSpell(groupKey, text)
    if CombatEditBlocked() then return false, "Bar edits are not available in combat." end
    text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return false, "Type a spell name or spell ID first." end
    local id, name
    local num = tonumber(text)
    if num and num > 0 then
        id = math.floor(num)
        name = U.SpellName(id)
    else
        local byId, byName = U.FindSpellIdByName(text)
        if byId then id = byId; name = byName end
    end
    if not id then return false, "Spell not found. Type a spell name you know or a spell ID." end
    name = name or ("Spell " .. tostring(id))
    local edits = Edits(groupKey)
    for _, def in ipairs(self:BaseDefs(groupKey, "bm")) do
        if def.name == name then return false, name .. " is already on this bar." end
        for _, sid in ipairs(def.spells or {}) do
            if sid == id then return false, name .. " is already on this bar." end
        end
    end
    for _, a in ipairs(edits.added) do
        if a.id == id or a.name == name then return false, name .. " is already on this bar." end
    end
    edits.removed[name] = nil
    edits.added[#edits.added + 1] = { id = id, name = name }
    self:RebuildSpellBars()
    return true, "Added " .. name .. " to " .. self:GroupLabel(groupKey) .. "."
end

function module:AddSpellByID(groupKey, id)
    if CombatEditBlocked() then return false, "Bar edits are not available in combat." end
    id = tonumber(id)
    if not id or id <= 0 then return false, "That is not a spell." end
    id = math.floor(id)
    local name = U.SpellName(id) or ("Spell " .. tostring(id))
    local edits = Edits(groupKey)
    for _, def in ipairs(self:BaseDefs(groupKey, "bm")) do
        if def.name == name then return false, name .. " is already on this bar." end
        for _, sid in ipairs(def.spells or {}) do
            if sid == id then return false, name .. " is already on this bar." end
        end
    end
    for _, a in ipairs(edits.added) do
        if a.id == id or a.name == name then return false, name .. " is already on this bar." end
    end
    edits.removed[name] = nil
    edits.added[#edits.added + 1] = { id = id, name = name }
    self:RebuildSpellBars()
    return true, "Added " .. name .. " to " .. self:GroupLabel(groupKey) .. "."
end

function module:MoveSlot(groupKey, fromName, toName)
    if CombatEditBlocked() then return end
    if not fromName or not toName or fromName == toName then return end
    local order = self:FullOrder(groupKey)
    local fromIndex, toIndex
    for i, n in ipairs(order) do
        if n == fromName then fromIndex = i end
        if n == toName then toIndex = i end
    end
    if not fromIndex or not toIndex then return end
    table.remove(order, fromIndex)
    local insertAt = #order + 1
    for i, n in ipairs(order) do if n == toName then insertAt = i; break end end
    if fromIndex < toIndex then insertAt = insertAt + 1 end
    table.insert(order, math.min(insertAt, #order + 1), fromName)
    local edits = Edits(groupKey)
    edits.order = order
    self:RebuildSpellBars()
end

function module:MoveSlotStep(groupKey, name, delta)
    if CombatEditBlocked() then return false end
    if not name then return false end
    local step = delta < 0 and -1 or 1
    local variant = (groupKey == "main" and self.specKey == "survival") and "sv" or "bm"
    local current = self:BuildDefs(groupKey, variant)
    local pos
    for i, def in ipairs(current) do
        if def.name == name then pos = i; break end
    end
    if not pos then return false end
    local other = current[pos + step]
    if not other then return false end
    local order = self:FullOrder(groupKey)
    local a, b
    for i, n in ipairs(order) do
        if n == name then a = i end
        if n == other.name then b = i end
    end
    if not a or not b then return false end
    order[a], order[b] = order[b], order[a]
    Edits(groupKey).order = order
    self:RebuildSpellBars()
    return true
end

function module:RemoveSlot(groupKey, name)
    if CombatEditBlocked() then return end
    local edits = Edits(groupKey)
    edits.removed[name] = true
    self:RebuildSpellBars()
end

function module:RestoreSlot(groupKey, name)
    if CombatEditBlocked() then return end
    local edits = Edits(groupKey)
    edits.removed[name] = nil
    self:RebuildSpellBars()
end

function module:DeleteAdded(groupKey, name)
    if CombatEditBlocked() then return end
    local edits = Edits(groupKey)
    for i = #edits.added, 1, -1 do
        if edits.added[i].name == name then table.remove(edits.added, i) end
    end
    edits.removed[name] = nil
    self:RebuildSpellBars()
end

function module:ResetBar(groupKey)
    WA.profile.bars[groupKey] = { removed = {}, added = {}, choice = {} }
    self:RebuildSpellBars()
end

-- Spell version selection ------------------------------------------------------
function module:FindBarDef(groupKey, name)
    if not name then return nil end
    for _, def in ipairs(self:BaseDefs(groupKey, "bm")) do
        if def.name == name then return def end
    end
    local edits = PeekEdits(groupKey)
    for _, add in ipairs(edits and edits.added or {}) do
        if add.name == name then
            return {
                name = add.name, spells = { add.id }, lookup = { add.name },
                width = (groupKey == "ranged") and 40 or 34,
                height = (groupKey == "ranged") and 36 or 32, added = true,
            }
        end
    end
    return nil
end

function module:AvailableSlotVariants(def)
    local variants = SlotVariants(def)
    if not variants or #variants < 2 then return nil end
    local known = {}
    for _, variant in ipairs(variants) do
        if VariantResolveSpell(variant, false) then known[#known + 1] = variant end
    end
    if #known > 0 then return known end
    return variants
end

function module:CurrentSlotVariant(groupKey, def)
    local variants = SlotVariants(def)
    if not variants or #variants == 0 then return nil end
    local edits = PeekEdits(groupKey)
    local key = edits and edits.choice and edits.choice[def.name]
    if key then
        for _, variant in ipairs(variants) do
            if variant.key == key then return variant end
        end
    end
    for _, variant in ipairs(variants) do
        if VariantResolveSpell(variant, false) then return variant end
    end
    return variants[1]
end

function module:SlotVariantLabel(variant)
    if type(variant) ~= "table" then return nil end
    return variant.name or (variant.spells and U.SpellName(variant.spells[1])) or variant.key
end

function module:CycleSlotVariant(groupKey, name, delta)
    if CombatEditBlocked() then return false end
    local def = self:FindBarDef(groupKey, name)
    local list = def and self:AvailableSlotVariants(def)
    if not list or #list < 2 then return false end
    local current = self:CurrentSlotVariant(groupKey, def)
    local index = 1
    for i, variant in ipairs(list) do
        if current and variant.key == current.key then index = i; break end
    end
    local step = (tonumber(delta) or 1) < 0 and -1 or 1
    local nextIndex = ((index - 1 + step) % #list) + 1
    local chosen = list[nextIndex]
    Edits(groupKey).choice[name] = chosen.key
    self:RebuildSpellBars()
    return true, self:SlotVariantLabel(chosen)
end

function module:SetSlotVariant(groupKey, name, variantKey)
    if CombatEditBlocked() then return end
    if variantKey == nil or variantKey == "" then
        Edits(groupKey).choice[name] = nil
    else
        Edits(groupKey).choice[name] = variantKey
    end
    self:RebuildSpellBars()
end

-- Slot update ----------------------------------------------------------------
local function HideSpellSlot(slot)
    R:SetSlotVisible(slot, false)
    if slot.shown ~= false then return end
    slot.clickSpell = nil
    R:SetSlotActive(slot, false)
end

-- Auras in combat --------------------------------------------------------------
-- The client can make aura names, spell IDs and timers secret in combat. Keep a
-- readable snapshot from out of combat and use cast memory to track changes.
local AURA_SNAP_COMBOS = { { "player", "HELPFUL" }, { "player", "HARMFUL" }, { "target", "HARMFUL" }, { "target", "HELPFUL" }, { "pet", "HELPFUL" } }

-- The current target's name and GUID, when the client lets addons read them.
local function TargetIdentity()
    local name, guid
    if UnitName then
        local ok, n = pcall(UnitName, "target")
        if ok then name = U.Str(n) end
    end
    if UnitGUID then
        local ok, g = pcall(UnitGUID, "target")
        if ok then guid = U.Str(g) end
    end
    return name, guid
end

-- In instances the client makes enemy names and GUIDs secret. Use the target's
-- nameplate frame as a stable key there. The frame is a plain UI object that
-- stays the same for one mob while its nameplate is visible.
function module:TargetPlateKey(frame)
    if frame == nil or U.IsSecret(frame) then return nil end
    if issecrettable and issecrettable(frame) then return nil end
    self._targetPlateKeys = self._targetPlateKeys or setmetatable({}, { __mode = "k" })
    local plateKeys = self._targetPlateKeys
    local ok, key = pcall(rawget, plateKeys, frame)
    if not ok then return nil end
    if key then return key end
    local id = (self._nextTargetPlateKey or 0) + 1
    key = "p:" .. tostring(id)
    local saved = pcall(rawset, plateKeys, frame, key)
    if not saved then return nil end
    self._nextTargetPlateKey = id
    return key
end

-- A stable key for the current target: GUID first, then nameplate frame, then
-- name. The nameplate separates same-name mobs when names are readable but
-- GUIDs are not. It keeps each target's debuff timers apart when tabbing.
local function CurrentTargetKey(name, guid)
    if guid then return "g:" .. guid end
    if C_NamePlate and C_NamePlate.GetNamePlateForUnit then
        local ok, frame = pcall(C_NamePlate.GetNamePlateForUnit, "target")
        if ok and frame ~= nil then
            local key = module:TargetPlateKey(frame)
            if key then return key end
        end
    end
    if name then return "n:" .. name end
    return nil
end

-- A nameplate frame goes back to the client's pool when its unit is removed.
-- Drop its saved timers so a recycled frame does not keep another mob's auras.
function module:ReleaseTargetPlate(frame)
    if frame == nil or not self._targetPlateKeys then return end
    local ok, key = pcall(rawget, self._targetPlateKeys, frame)
    if not ok or not key then return end
    local currentKey = CurrentTargetKey(TargetIdentity())
    pcall(rawset, self._targetPlateKeys, frame, nil)
    if self._targetSnaps then self._targetSnaps[key] = nil end
    if self._debuffByGuid then self._debuffByGuid[key] = nil end
    if currentKey == key then
        if self._auraSnap then
            self._auraSnap["target|HARMFUL"] = {}
            self._auraSnap["target|HELPFUL"] = {}
        end
        if self._snapIndex then
            self._snapIndex["target|HARMFUL"] = nil
            self._snapIndex["target|HELPFUL"] = nil
        end
    end
end

-- Remember which frame belongs to each nameplate token. The removal event can
-- arrive after the client has already detached the frame from the token.
function module:RememberTargetPlate(unitToken)
    if not unitToken then return end
    local frame
    if C_NamePlate and C_NamePlate.GetNamePlateForUnit then
        local ok, live = pcall(C_NamePlate.GetNamePlateForUnit, unitToken)
        if ok then frame = live end
    end
    if frame == nil then return end
    self._targetPlateFrames = self._targetPlateFrames or {}
    self._targetPlateFrames[unitToken] = frame
    -- A pooled frame can still hold an old unit's key if no removal cleanup ran.
    self:ReleaseTargetPlate(frame)
end

function module:ReleaseTargetPlateToken(unitToken)
    if not unitToken then return end
    local frame = self._targetPlateFrames and self._targetPlateFrames[unitToken] or nil
    if C_NamePlate and C_NamePlate.GetNamePlateForUnit then
        local ok, live = pcall(C_NamePlate.GetNamePlateForUnit, unitToken)
        if ok and live ~= nil then frame = live end
    end
    if self._targetPlateFrames then self._targetPlateFrames[unitToken] = nil end
    if frame ~= nil then self:ReleaseTargetPlate(frame) end
end

-- Readable target auras, kept per target key. In combat the client can hide
-- target auras, so tabbing back to a target seen before restores its last
-- readable snapshot. Expired auras drop out in the normal liveness checks.
function module:StoreTargetSnapshot(guid, filter, snap, index)
    if not guid or not filter then return end
    self._targetSnaps = self._targetSnaps or {}
    local entry = self._targetSnaps[guid]
    local isNew = entry == nil
    if isNew then
        entry = {}
        self._targetSnaps[guid] = entry
    end
    entry[filter] = { snap = snap, index = index }
    entry.t = GetTime()
    if isNew then
        -- Keep the cache small: drop the oldest other target when it holds too many.
        local count, dropGuid, oldestT = 0, nil, nil
        for g, e in pairs(self._targetSnaps) do
            count = count + 1
            if g ~= guid then
                local t = e.t or 0
                if not oldestT or t < oldestT then oldestT = t; dropGuid = g end
            end
        end
        if count > 64 and dropGuid then self._targetSnaps[dropGuid] = nil end
    end
end

function module:RestoreTargetSnapshots(guid)
    self._auraSnap = self._auraSnap or {}
    self._snapIndex = self._snapIndex or {}
    local entry = guid and self._targetSnaps and self._targetSnaps[guid] or nil
    for _, filter in ipairs({ "HARMFUL", "HELPFUL" }) do
        local key = "target|" .. filter
        local stored = entry and entry[filter] or nil
        if stored then
            self._auraSnap[key] = stored.snap
            self._snapIndex[key] = stored.index
        else
            self._auraSnap[key] = {}
            self._snapIndex[key] = nil
        end
    end
end

function module:UpdateAuraSnapshots()
    self._auraSnap = self._auraSnap or {}
    self._spellNames = self._spellNames or {}
    self._harmfulNames = self._harmfulNames or {}
    self._helpfulNames = self._helpfulNames or {}
    local inCombat = (InCombatLockdown and InCombatLockdown()) and true or false
    if not self._primedSpellNames and not inCombat then
        for _, cat in ipairs((data and data.buffs) or {}) do
            if not cat.auto then
                for _, id in ipairs(U.ExpandSpellIds(cat.ids or {})) do
                    local nm = U.SpellName(id)
                    if nm then self._spellNames[id] = nm end
                    U.SpellTexture(id)
                end
            end
        end
        -- Prime spell names for class bars, cooldowns and target debuff lists so
        -- automatic aura matching can work in combat without tooltip calls.
        for _, variant in pairs((data and data.main) or {}) do
            if type(variant) == "table" then
                for _, def in ipairs(variant) do
                    for _, id in ipairs(def.spells or {}) do
                        local nm = U.SpellName(id)
                        if nm then self._spellNames[id] = nm end
                        U.SpellTexture(id)
                    end
                end
            end
        end
        for _, def in ipairs((data and data.cooldown) or {}) do
            for _, id in ipairs(def.spells or {}) do
                local nm = U.SpellName(id)
                if nm then self._spellNames[id] = nm end
                U.SpellTexture(id)
            end
        end
        for _, cat in ipairs((data and data.debuffs) or {}) do
            for _, id in ipairs(U.ExpandSpellIds(cat.ids or {})) do
                local nm = U.SpellName(id)
                if nm then self._spellNames[id] = nm end
                U.SpellTexture(id)
            end
        end
        self._primedSpellNames = true
        if self.AutoIndexFor then
            self:AutoIndexFor("player", "HELPFUL")
        end
    end
    local hasTarget = U.HasTarget()
    local targetKey = CurrentTargetKey(TargetIdentity())
    local snapNow = GetTime()
    self._snapIndex = self._snapIndex or {}
    for _, pair in ipairs(AURA_SNAP_COMBOS) do
        local unit, filter = pair[1], pair[2]
        if unit ~= "target" or hasTarget then
            local snap, byId, byName = {}, {}, {}
            -- One cached read per unit and filter. The same map feeds the target
            -- and buff lookups for the rest of this refresh pass.
            local map = U.GetAuraMap(unit, filter)
            for id, entries in pairs(map) do
                for _, aura in ipairs(entries) do
                    local sid = aura.spellId or id
                    if sid then
                        snap[#snap + 1] = aura
                        if not byId[sid] then byId[sid] = aura end
                        if aura.name then
                            self._spellNames[sid] = aura.name
                            local low = aura.name:lower()
                            local prev = byName[low]
                            if not prev then
                                byName[low] = aura
                            elseif prev.expirationTime and prev.expirationTime > 0 and prev.expirationTime <= snapNow then
                                -- Prefer a live aura over an expired one with the same name.
                                local aexp = aura.expirationTime
                                if not aexp or aexp <= 0 or aexp > snapNow then byName[low] = aura end
                            end
                        end
                    end
                end
            end
            if unit == "target" and filter == "HARMFUL" then
                for low in pairs(byName) do self._harmfulNames[low] = true end
            elseif unit == "player" and filter == "HELPFUL" then
                for low in pairs(byName) do self._helpfulNames[low] = true end
            end
            local key = unit .. "|" .. filter
            local old = self._auraSnap[key]
            if inCombat and #snap == 0 and old and #old > 0 then
                -- Combat can return an empty aura list. Keep the readable
                -- pre-combat snapshot; its expiry check drops old buffs.
            else
                self._auraSnap[key] = snap
                self._snapIndex[key] = { byId = byId, byName = byName }
                -- Out of combat every read is exact. In combat an empty read can
                -- mean the client hides target auras, so it must not wipe the
                -- last readable snapshot of that target.
                if unit == "target" and targetKey and (not inCombat or #snap > 0) then
                    self:StoreTargetSnapshot(targetKey, filter, snap, self._snapIndex[key])
                end
            end
        end
    end
end

function module:GetSnapshotAura(unit, filter, id, names)
    local key = tostring(unit) .. "|" .. tostring(filter)
    local snap = self._auraSnap and self._auraSnap[key]
    if not snap then return nil end
    local now = GetTime()
    local idx = self._snapIndex and self._snapIndex[key]
    local found
    if idx then
        if id ~= nil then
            found = idx.byId[id]
            if not found then
                local wantedName = self._spellNames and self._spellNames[id]
                if wantedName then found = idx.byName[wantedName:lower()] end
            end
        elseif names then
            for nm in pairs(names) do
                found = idx.byName[nm]
                if found then break end
            end
        end
        if found and found.expirationTime and found.expirationTime > 0 and found.expirationTime <= now then
            -- The indexed aura expired; look for a live aura with the same ID or name.
            local dead = found
            found = nil
            local deadName = dead.name and dead.name:lower() or nil
            for _, a in ipairs(snap) do
                local aLive = (not a.expirationTime or a.expirationTime <= 0 or a.expirationTime > now)
                if aLive then
                    local an = a.name and a.name:lower() or nil
                    if id ~= nil and a.spellId == id then found = a; break end
                    if deadName and an == deadName then found = a; break end
                    if id == nil and names and an and names[an] then found = a; break end
                end
            end
        end
    else
        local wantedName = id and self._spellNames and self._spellNames[id] or nil
        if wantedName then wantedName = wantedName:lower() end
        for _, a in ipairs(snap) do
            local live = (not a.expirationTime or a.expirationTime <= 0 or a.expirationTime > now)
            if live then
                local nm = a.name and a.name:lower() or nil
                local match = (id ~= nil and a.spellId == id)
                    or (wantedName ~= nil and nm ~= nil and nm == wantedName)
                    or (id == nil and names ~= nil and nm ~= nil and names[nm] == true)
                if match then found = a; break end
            end
        end
    end
    if found and (not found.expirationTime or found.expirationTime <= 0 or found.expirationTime > now) then
        -- Use the snapshot's own spell ID: a name match for one tracked
        -- rank must not relabel the aura with another tracked spell.
        return {
            spellId = found.spellId or id, snapshotSpellId = found.spellId, name = found.name, icon = found.icon,
            expirationTime = found.expirationTime or 0, duration = found.duration or 0,
            stacks = found.stacks or 1, sourceUnit = found.sourceUnit, isHelpful = found.isHelpful, synthetic = true,
        }
    end
    return nil
end

local function IsAspectActive(slot)
    if module.classToken == "DRUID" then
        local want = DRUID_FORM_SLOTS[slot.name]
        if want and want == module:DruidFormKey() then return true end
    end
    local map = U.GetAuraMap("player", "HELPFUL")
    local names = {}
    for _, n in ipairs(slot.lookup or {}) do names[tostring(n):lower()] = true end
    if slot.clickName then names[tostring(slot.clickName):lower()] = true end
    local ids = {}
    for _, id in ipairs(slot.spells or {}) do
        ids[#ids + 1] = id
        local nm = U.SpellName(id)
        if nm then names[nm:lower()] = true end
    end
    for _, id in ipairs(U.ExpandSpellIds(ids)) do
        if map[id] then return true end
    end
    for _, entries in pairs(map) do
        for _, aura in ipairs(entries) do
            local nm = U.Str(aura.name)
            if nm and names[nm:lower()] then return true end
        end
    end
    if (InCombatLockdown and InCombatLockdown()) or U.AuraFieldsSecret("player", "HELPFUL") then
        for _, id in ipairs(ids) do
            local mem = module.buffMemory and module.buffMemory[id]
            if mem and GetTime() < mem.exp then return true end
            if module:GetSnapshotAura("player", "HELPFUL", id, names) then return true end
        end
    end
    return false
end

local function DebuffNameMatches(lowAura, names)
    if not lowAura then return false end
    if names[lowAura] then return true end
    -- "Judgement" also matches "Judgement of Wisdom"; "Faerie Fire" matches "Faerie Fire (Feral)".
    for cand in pairs(names) do
        if #lowAura > #cand and lowAura:sub(1, #cand) == cand then
            local ch = lowAura:sub(#cand + 1, #cand + 1)
            if ch == " " or ch == "(" or ch == ":" then return true end
        end
    end
    return false
end

-- Target debuff memory, kept per target key. In combat the client hides
-- target auras, so a cast is the only sign that a debuff is up. Each target
-- keeps its own timers: tabbing to another target shows that target's debuffs
-- and the old timers come back when you tab back.
function module:DebuffBucket(guid, create)
    if guid then
        self._debuffByGuid = self._debuffByGuid or {}
        local bucket = self._debuffByGuid[guid]
        if not bucket and create then
            bucket = { byId = {}, byName = {} }
            self._debuffByGuid[guid] = bucket
        end
        return bucket
    end
    if not self._debuffUnknown and create then
        self._debuffUnknown = { byId = {}, byName = {} }
    end
    return self._debuffUnknown
end

function module:TargetDebuffMemory(id, nameLower, guid)
    local specific = self:DebuffBucket(guid)
    local mem
    if specific then
        mem = id and specific.byId[id] or nil
        if not mem and nameLower then mem = specific.byName[nameLower] end
    end
    if not mem and self._debuffUnknown and self._debuffUnknown ~= specific then
        mem = id and self._debuffUnknown.byId[id] or nil
        if not mem and nameLower then mem = self._debuffUnknown.byName[nameLower] end
    end
    return mem
end

function module:PruneDebuffMemory(now)
    now = now or GetTime()
    local function prune(bucket)
        if not bucket then return false end
        local any = false
        for id, mem in pairs(bucket.byId) do
            if not mem.exp or mem.exp <= now then bucket.byId[id] = nil else any = true end
        end
        for nm, mem in pairs(bucket.byName) do
            if not mem.exp or mem.exp <= now then bucket.byName[nm] = nil else any = true end
        end
        return any
    end
    if self._debuffByGuid then
        for guid, bucket in pairs(self._debuffByGuid) do
            if not prune(bucket) then self._debuffByGuid[guid] = nil end
        end
    end
    prune(self._debuffUnknown)
end

function module:TargetDebuff(id, extraNames, altIds)
    if not U.HasTarget() then return nil end
    local now = GetTime()
    if self.ResolvePendingCasts then self:ResolvePendingCasts(now) end
    local map = U.GetAuraMap("target", "HARMFUL")
    local ids, idSet = {}, {}
    local function addId(x)
        x = tonumber(x)
        if x and x > 0 and not idSet[x] then idSet[x] = true; ids[#ids + 1] = x end
    end
    local function addSpell(x)
        if not x then return end
        addId(x)
        for _, rid in ipairs(U.ExpandSpellIds({ x })) do addId(rid) end
    end
    addSpell(id)
    for _, x in ipairs(altIds or {}) do addSpell(x) end
    local names = {}
    local function addName(nm)
        if type(nm) ~= "string" or nm == "" then return end
        nm = nm:gsub("%s*%[[^%]]*%]%s*$", "")
        if nm ~= "" then names[nm:lower()] = true end
    end
    for k, v in pairs(extraNames or {}) do
        if type(k) == "string" and v then addName(k) end
        if type(v) == "string" then addName(v) end
    end
    for _, rid in ipairs(ids) do
        addName((self._spellNames and self._spellNames[rid]) or U.SpellName(rid))
    end
    local function matches(a)
        local sid = U.Number(a.spellId)
        if sid and idSet[sid] then return true end
        local nm = U.Str(a.name)
        return nm ~= nil and DebuffNameMatches(nm:lower(), names)
    end
    local function timed(a)
        return a and a.expirationTime and a.expirationTime > now and a.duration and a.duration > 0
    end
    for _, entries in pairs(map) do
        for _, a in ipairs(entries) do
            if matches(a) and timed(a) then
                local nm = U.Str(a.name) or U.SpellName(id)
                if nm then
                    self._harmfulNames = self._harmfulNames or {}
                    self._harmfulNames[nm:lower()] = true
                end
                return a
            end
        end
    end
    -- In combat the client can hide target auras. Use the readable snapshot and cast memory.
    -- Pick the live timer that ends last, so a fresh cast replaces an older snapshot.
    local best
    local snap = self._auraSnap and self._auraSnap["target|HARMFUL"]
    if snap then
        for _, a in ipairs(snap) do
            if matches(a) and timed(a) then
                if not best or (a.expirationTime or 0) > (best.expirationTime or 0) then
                    best = {
                        spellId = a.spellId or id, snapshotSpellId = a.spellId, name = a.name, icon = a.icon,
                        expirationTime = a.expirationTime, duration = a.duration,
                        stacks = a.stacks or 1, sourceUnit = a.sourceUnit, isHelpful = a.isHelpful, synthetic = true,
                    }
                end
            end
        end
    end
    local targetKey = CurrentTargetKey(TargetIdentity())
    local function fromMemory(mem, rid)
        if mem and mem.exp and now < mem.exp and (not best or mem.exp > (best.expirationTime or 0)) then
            local useId = rid or id
            return {
                spellId = useId, expirationTime = mem.exp, duration = mem.dur, stacks = 1, synthetic = true,
                name = (self._spellNames and self._spellNames[useId]) or U.SpellName(useId),
            }
        end
        return nil
    end
    for _, rid in ipairs(ids) do
        local found = fromMemory(self:TargetDebuffMemory(rid, nil, targetKey), rid)
        if found then best = found end
    end
    for nm in pairs(names) do
        local found = fromMemory(self:TargetDebuffMemory(nil, nm, targetKey), nil)
        if found then best = found end
    end
    return best
end

function module:SelfBuff(id, extraNames, altIds)
    local now = GetTime()
    if self.ResolvePendingCasts then self:ResolvePendingCasts(now) end
    local ids, idSet = {}, {}
    local function addId(x)
        x = tonumber(x)
        if x and x > 0 and not idSet[x] then idSet[x] = true; ids[#ids + 1] = x end
    end
    local function addSpell(x)
        if not x then return end
        addId(x)
        for _, rid in ipairs(U.ExpandSpellIds({ x })) do addId(rid) end
    end
    addSpell(id)
    for _, x in ipairs(altIds or {}) do addSpell(x) end
    local names = {}
    local function addName(nm)
        if type(nm) ~= "string" or nm == "" then return end
        nm = nm:gsub("%s*%[[^%]]*%]%s*$", "")
        if nm ~= "" then names[nm:lower()] = true end
    end
    for k, v in pairs(extraNames or {}) do
        if type(k) == "string" and v then addName(k) end
        if type(v) == "string" then addName(v) end
    end
    for _, rid in ipairs(ids) do
        addName((self._spellNames and self._spellNames[rid]) or U.SpellName(rid))
    end
    local function matches(a)
        local sid = U.Number(a.spellId)
        if sid and idSet[sid] then return true end
        local nm = U.Str(a.name)
        return nm ~= nil and DebuffNameMatches(nm:lower(), names)
    end
    local function timed(a)
        return a and a.expirationTime and a.expirationTime > now and a.duration and a.duration > 0
    end
    local units = { "player" }
    local okPet, petExists = pcall(UnitExists, "pet")
    if okPet and U.Truthy(petExists) == true then units[#units + 1] = "pet" end
    if U.HasTarget and U.HasTarget() then units[#units + 1] = "target" end
    -- Readable auras first: a heal cast on another player must not show a self timer.
    for _, unit in ipairs(units) do
        local map = U.GetAuraMap(unit, "HELPFUL")
        for _, entries in pairs(map) do
            for _, a in ipairs(entries) do
                if matches(a) and timed(a) then return a end
            end
        end
    end
    for _, unit in ipairs(units) do
        local snap = self._auraSnap and self._auraSnap[unit .. "|HELPFUL"]
        if snap then
            for _, a in ipairs(snap) do
                if matches(a) and timed(a) then
                    return {
                        spellId = a.spellId or id, snapshotSpellId = a.spellId, name = a.name, icon = a.icon,
                        expirationTime = a.expirationTime, duration = a.duration,
                        stacks = a.stacks or 1, sourceUnit = a.sourceUnit, isHelpful = a.isHelpful, synthetic = true,
                    }
                end
            end
        end
    end
    local secretNow = (InCombatLockdown and InCombatLockdown()) or U.AuraFieldsSecret("player", "HELPFUL")
    if secretNow then
        local function fromMemory(mem, rid)
            if mem and now < mem.exp then
                local useId = rid or id
                return {
                    spellId = useId, expirationTime = mem.exp, duration = mem.dur, stacks = 1, synthetic = true,
                    name = (self._spellNames and self._spellNames[useId]) or U.SpellName(useId),
                }
            end
        end
        if self.buffMemory then
            for _, rid in ipairs(ids) do
                local found = fromMemory(self.buffMemory[rid], rid)
                if found then return found end
            end
        end
        if self.buffMemoryName then
            for nm in pairs(names) do
                local found = fromMemory(self.buffMemoryName[nm], nil)
                if found then return found end
            end
        end
    end
    return nil
end

function module:HookDebuffMemory()
    if self._debuffHooked then return end
    self._debuffHooked = true
    self._debuffByGuid = self._debuffByGuid or {}
    self._debuffUnknown = self._debuffUnknown or { byId = {}, byName = {} }
    self.buffMemory = self.buffMemory or {}
    self.buffMemoryName = self.buffMemoryName or {}
    self.pendingCasts = self.pendingCasts or {}
    self.castTargets = self.castTargets or {}
    self.lastCastTarget = nil
    self.targetChangeSeq = self.targetChangeSeq or 0
    self._targetSnaps = self._targetSnaps or {}
    self._targetPlateFrames = self._targetPlateFrames or {}
    R:AddEvent("UNIT_SPELLCAST_SUCCEEDED")
    R:AddEvent("UNIT_SPELLCAST_SENT")
    R:AddEvent("UNIT_AURA")
    R:AddEvent("NAME_PLATE_UNIT_ADDED")
    R:AddEvent("NAME_PLATE_UNIT_REMOVED")
    local buffIdsCache, buffIdsCacheClass
    local function trackedBuffIds()
        local cacheKey = tostring(module.classToken or "") .. ":" .. tostring(U.SpellBookEpoch and U.SpellBookEpoch() or 0) .. ":" .. tostring(module._barGen or 0)
        if buffIdsCache and buffIdsCacheClass == cacheKey then return buffIdsCache end
        local out, seen = {}, {}
        local function add(id)
            id = tonumber(id)
            if id and not seen[id] then seen[id] = true; out[#out + 1] = id end
        end
        for _, cat in ipairs(data.buffs or {}) do
            if not cat.auto and (cat.unit or "player") == "player" then
                for _, id in ipairs(cat.ids or {}) do add(id) end
            end
        end
        local autoIdx = module.AutoIndexFor and module:AutoIndexFor("player", "HELPFUL")
        if autoIdx then
            -- Add automatic player buff candidates that are not already target
            -- debuff candidates. Shared main-bar IDs keep their existing cast
            -- classification through U.IsHarmfulSpell.
            local harmful = {}
            for id in pairs(MAIN_DEBUFF_IDS) do harmful[id] = true end
            for _, cat in ipairs(data.debuffs or {}) do
                for _, id in ipairs(cat.ids or {}) do id = tonumber(id); if id then harmful[id] = true end end
            end
            for _, variant in pairs(data.main or {}) do
                if type(variant) == "table" then
                    for _, def in ipairs(variant) do
                        for _, id in ipairs(def.spells or {}) do id = tonumber(id); if id then harmful[id] = true end end
                    end
                end
            end
            for _, id in ipairs(autoIdx.ids or {}) do
                id = tonumber(id)
                if id and not harmful[id] then add(id) end
            end
        end
        for _, def in ipairs(HEAL_DEFS[module.classToken] or {}) do
            for _, id in ipairs(def.spells or {}) do add(id) end
        end
        for _, slot in ipairs(module.healSlots or {}) do
            for _, id in ipairs(slot.spells or {}) do add(id) end
        end
        buffIdsCache, buffIdsCacheClass = out, cacheKey
        return out
    end
    -- Every main bar spell can put a debuff on the target, not only the class
    -- pack debuff list. Track harmful casts and readable target auras by ID and name.
    local trackedCache, trackedCacheKey
    local function trackedDebuffIds()
        local cacheKey = tostring(module.classToken or "") .. ":" .. tostring(U.SpellBookEpoch and U.SpellBookEpoch() or 0) .. ":" .. tostring(module._barGen or 0)
        if trackedCache and trackedCacheKey == cacheKey then return trackedCache end
        local out, seen = {}, {}
        local function add(id)
            id = tonumber(id)
            if id and not seen[id] then seen[id] = true; out[#out + 1] = id end
        end
        for id in pairs(MAIN_DEBUFF_IDS) do add(id) end
        for _, cat in ipairs((data and data.debuffs) or {}) do
            for _, id in ipairs(cat.ids or {}) do add(id) end
        end
        for _, cat in ipairs((data and data.buffs) or {}) do
            if cat.unit == "target" and cat.filter == "HARMFUL" then
                for _, id in ipairs(cat.ids or {}) do add(id) end
            end
        end
        for _, variant in pairs((data and data.main) or {}) do
            if type(variant) == "table" then
                for _, def in ipairs(variant) do
                    for _, id in ipairs(def.spells or {}) do add(id) end
                end
            end
        end
        local lists = { module.mainNormal or {}, module.mainSurvival or {} }
        if type(module.mainLists) == "table" then
            for _, list in pairs(module.mainLists) do lists[#lists + 1] = list end
        end
        for _, list in ipairs(lists) do
            for _, slot in ipairs(list) do
                for _, id in ipairs(slot.spells or {}) do add(id) end
            end
        end
        trackedCache, trackedCacheKey = out, cacheKey
        return out
    end
    self._warmDone = self._warmDone or {}
    -- Cache names, icons and durations for the tracked spells and every known
    -- spell, so a cast of any rank or override ID can still be timed in combat
    -- when the client hides spell data. Build the list once per spellbook and
    -- warm a few spell tooltips on each refresh: one large tooltip burst causes
    -- a long frame freeze and allocates several MB in a single frame.
    function module:PrepareCastMemory()
        local done = self._warmDone
        local queue, seen = {}, {}
        local function push(id)
            if id and not done[id] and not seen[id] then
                seen[id] = true
                queue[#queue + 1] = id
            end
        end
        for _, id in ipairs(U.ExpandSpellIds(trackedDebuffIds())) do push(id) end
        for _, id in ipairs(U.ExpandSpellIds(trackedBuffIds())) do push(id) end
        for _, e in ipairs((U.SpellbookList and U.SpellbookList()) or {}) do
            if e.id then push(e.id) end
        end
        self._warmQueue = queue
        self._warmPos = 1
    end
    function module:PrewarmStep(limit)
        if InCombatLockdown and InCombatLockdown() then return end
        local queue = self._warmQueue
        if not queue then return end
        local done = self._warmDone
        local pos = self._warmPos or 1
        local stop = math.min(#queue, pos + (limit or 8) - 1)
        for i = pos, stop do
            local id = queue[i]
            if id then
                local nm = U.SpellName(id)
                -- Item IDs have no spell name and no duration: skip the tooltip read.
                local dur = nm and U.SpellDuration(id) or nil
                local tex = U.SpellTexture(id)
                -- Keep unresolved IDs for the next spellbook scan.
                if nm or dur or tex then done[id] = true end
            end
        end
        self._warmPos = stop + 1
        if self._warmPos > #queue then self._warmQueue = nil end
    end
    self._prewarmEpoch = nil
    local function startMemory(unit, id, castId, castName, harmful, targetGuid, durOverride)
        local now = GetTime()
        local dur = durOverride or (castId and U.SpellDuration(castId) or nil)
        if not dur or dur <= 0 then dur = U.SpellDuration(id) end
        if not dur or dur <= 0 or dur > 86400 then return end
        local nm = castName or U.SpellName(castId) or U.SpellName(id)
            or (module._spellNames and module._spellNames[id])
        local nameKey = nm and nm:lower() or nil
        if unit == "target" then
            -- Only harmful spells put a debuff on the target. A self buff cast in
            -- combat must not show a countdown on the Main Bar.
            if harmful == false then return end
            -- The cast remembers the target key it was aimed at, before the
            -- player could tab to another target.
            local guid = targetGuid
            if not guid and not U.HasTarget() then return end
            local bucket = module:DebuffBucket(guid, true)
            local mem = { exp = now + dur, dur = dur }
            bucket.byId[id] = mem
            if castId and castId ~= id then bucket.byId[castId] = mem end
            if nameKey then bucket.byName[nameKey] = mem end
            module:PruneDebuffMemory(now)
        else
            local mem = { exp = now + dur, dur = dur }
            module.buffMemory[id] = mem
            if castId and castId ~= id then module.buffMemory[castId] = mem end
            if nameKey then module.buffMemoryName[nameKey] = mem end
        end
    end
    local function stalePending(p)
        -- Without a readable GUID, a target cast cannot be tied to the old
        -- target after the player tabs away.
        return p.unit == "target" and not p.targetGuid and (p.seq or 0) ~= (module.targetChangeSeq or 0)
    end
    local function resolvePending(unitFilter, now, maxAge)
        local list = module.pendingCasts
        if not list or #list == 0 then return end
        local keep = {}
        for _, p in ipairs(list) do
            local age = now - p.t
            if p.unit == unitFilter and age <= maxAge then
                if not stalePending(p) then
                    startMemory(p.unit, p.id, p.castId, p.castName, p.harmful, p.targetGuid)
                end
            elseif age <= 1.5 then
                keep[#keep + 1] = p
            end
        end
        module.pendingCasts = keep
    end
    local function checkAuraChange(unit)
        local now = GetTime()
        module.auraChangedAt = module.auraChangedAt or {}
        module.auraChangedAt[unit] = now
        resolvePending(unit, now, 1.0)
    end
    -- Safety net: if no aura event arrived, start the timer after 0.8 seconds.
    function module:ResolvePendingCasts(now)
        local list = self.pendingCasts
        if not list or #list == 0 then return end
        now = now or GetTime()
        local keep = {}
        for _, p in ipairs(list) do
            local age = now - p.t
            if age >= 0.8 then
                if age <= 2.0 and not stalePending(p) then
                    startMemory(p.unit, p.id, p.castId, p.castName, p.harmful, p.targetGuid)
                end
            else
                keep[#keep + 1] = p
            end
        end
        self.pendingCasts = keep
    end
    local function UnitNamePlain(unit)
        if not UnitName then return nil end
        local ok, v = pcall(UnitName, unit)
        return ok and U.Str(v) or nil
    end
    local function IsSelfOrPetTarget(targetName)
        if not targetName then return true end
        local pname = UnitNamePlain("player")
        if pname and (targetName == pname or targetName == "player"
            or targetName:sub(1, #pname + 1) == pname .. " ") then return true end
        local petName = UnitNamePlain("pet")
        if petName and (targetName == petName or targetName == "pet"
            or targetName:sub(1, #petName + 1) == petName .. " ") then return true end
        return false
    end
    R:Hook(function(event, a1, a2, a3, a4)
        if event == "UNIT_SPELLCAST_SENT" then
            local cunit = U.Str(a1)
            if cunit ~= nil and cunit ~= "player" then return end
            local now = GetTime()
            local targetName = U.Str(a2)
            local castGUID = U.Str(a3)
            local sid = U.Number(a4) or U.Number(a3)
            -- Capture the target GUID at cast start. Tab-targeting right after a
            -- cast must not move its debuff timer to the next target.
            local currentName, currentGuid = TargetIdentity()
            local currentKey = CurrentTargetKey(currentName, currentGuid)
            local onCurrentTarget = targetName == nil or currentName == nil or targetName == currentName
            if not onCurrentTarget and targetName and currentName then
                local prefix = currentName .. " "
                if targetName:sub(1, #prefix) == prefix then onCurrentTarget = true end
            end
            local targetGuid = onCurrentTarget and currentKey or nil
            local seq = module.targetChangeSeq or 0
            if castGUID then
                module.castTargets[castGUID] = { name = targetName, spellId = sid, t = now, guid = targetGuid, seq = seq }
                for guid, info in pairs(module.castTargets) do
                    if now - (info.t or 0) > 5 then module.castTargets[guid] = nil end
                end
            end
            module.lastCastTarget = { name = targetName, spellId = sid, t = now, guid = targetGuid, seq = seq }
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            local cunit = U.Str(a1)
            if cunit ~= nil and cunit ~= "player" then return end
            local castGUID = U.Str(a2)
            local sid = U.Number(a3) or U.Number(a2)
            if sid then
                local now = GetTime()
                local name = U.SpellName(sid)
                local lowName = name and name:lower() or nil
                local knownHarm = lowName and module._harmfulNames and module._harmfulNames[lowName] or false
                local knownHelp = lowName and module._helpfulNames and module._helpfulNames[lowName] or false
                local tidD = U.MatchTrackedId(sid, trackedDebuffIds())
                local tidB = U.MatchTrackedId(sid, trackedBuffIds())
                local harmful = U.IsHarmfulSpell(sid)
                if harmful == nil and tidD then harmful = U.IsHarmfulSpell(tidD) end
                if knownHarm then harmful = true elseif knownHelp and harmful == nil then harmful = false end
                local unitKey, tid
                if tidD and tidB then
                    if harmful == true then unitKey, tid = "target", tidD else unitKey, tid = "player", tidB end
                elseif tidB then
                    unitKey, tid = "player", tidB
                elseif tidD then
                    -- A helpful Main Bar spell (Mark of the Wild) must go to player
                    -- buff memory; a harmful one goes to the target.
                    if harmful == false then unitKey, tid = "player", tidD else unitKey, tid = "target", tidD end
                elseif harmful == true then
                    -- Harmful cast not matched by name or ID: keep it by cast ID so
                    -- the Main Bar slot can still find its timer.
                    unitKey, tid = "target", sid
                end
                if tid then
                    local castTarget
                    if castGUID and module.castTargets[castGUID] then
                        castTarget = module.castTargets[castGUID]
                        module.castTargets[castGUID] = nil
                    elseif module.lastCastTarget and now - (module.lastCastTarget.t or 0) <= 1.0
                        and (module.lastCastTarget.spellId == nil or module.lastCastTarget.spellId == sid) then
                        castTarget = module.lastCastTarget
                    end
                    local targetName = castTarget and castTarget.name or nil
                    local targetGuid = castTarget and castTarget.guid or nil
                    -- A helpful spell cast on another player must not start a self timer.
                    if unitKey == "player" and harmful ~= true and not IsSelfOrPetTarget(targetName) then
                        tid = nil
                    end
                    if tid then
                        local entry = { id = tid, unit = unitKey, t = now, castId = sid, castName = name, harmful = harmful,
                            targetGuid = targetGuid, seq = module.targetChangeSeq or 0 }
                        -- The cast started before a target switch and the client
                        -- hides GUIDs: it belongs to the old target, not this one.
                        local movedWithoutGuid = unitKey == "target" and not targetGuid and castTarget
                            and castTarget.seq ~= nil and castTarget.seq ~= (module.targetChangeSeq or 0)
                        if not movedWithoutGuid then
                            local ch = module.auraChangedAt and module.auraChangedAt[unitKey]
                            if ch and now - ch <= 0.6 then
                                startMemory(unitKey, tid, sid, name, harmful, targetGuid)
                            else
                                local list = module.pendingCasts
                                list[#list + 1] = entry
                                if #list > 8 then table.remove(list, 1) end
                            end
                            -- Searing Pain applies the Demonic Brand proc. Remember the
                            -- brand on the same target for combat when aura fields hide.
                            if module.classToken == "WARLOCK" and unitKey == "target" and name
                                and name == U.SpellName(5676)
                                and U.FindKnownSpell(1293695, { "Demonic Brand" }) then
                                startMemory("target", 1293696, 1293696, "Demonic Brand", true, targetGuid, 10)
                            end
                        end
                    end
                end
            end
        elseif event == "UNIT_AURA" then
            -- In combat Forever can hide the unit token. A hidden token means the
            -- change may be on the player or the target, so check both.
            local u = U.Str(a1)
            if u == nil then
                checkAuraChange("target")
                checkAuraChange("player")
            elseif u == "target" or u == "player" then
                checkAuraChange(u)
            end
        elseif event == "NAME_PLATE_UNIT_ADDED" then
            module:RememberTargetPlate(U.Str(a1))
        elseif event == "NAME_PLATE_UNIT_REMOVED" then
            module:ReleaseTargetPlateToken(U.Str(a1))
        elseif event == "PLAYER_TARGET_CHANGED" then
            module.targetChangeSeq = (module.targetChangeSeq or 0) + 1
            -- Timers for other targets stay in their GUID buckets. Only the
            -- memory saved without a readable GUID can belong to the old target.
            module._debuffUnknown = { byId = {}, byName = {} }
            local targetKey = CurrentTargetKey(TargetIdentity())
            module:RestoreTargetSnapshots(targetKey)
            module:PruneDebuffMemory(GetTime())
        end
    end)
end

local function ResolveSlotSpell(slot, test)
    local variants = slot.variants
    if (not slot.spells or #slot.spells == 0) and (not variants or #variants == 0) then return nil end
    local preview = (not test) and module:MaxPreview()
    local showAll = test or preview
    local chosen
    if variants and #variants > 0 then
        if showAll then
            chosen = (variants[1].spells and variants[1].spells[1]) or (slot.spells and slot.spells[1])
        else
            local wanted
            if slot.choiceKey then
                for _, variant in ipairs(variants) do
                    if variant.key == slot.choiceKey then wanted = variant; break end
                end
            end
            if wanted then chosen = VariantResolveSpell(wanted, false) end
            if not chosen then
                for _, variant in ipairs(variants) do
                    chosen = VariantResolveSpell(variant, false)
                    if chosen then break end
                end
            end
        end
    elseif not slot.spells or #slot.spells == 0 then
        chosen = nil
    elseif showAll then
        chosen = slot.spells[1]
    else
        if slot.lastUsed then
            for _, id in ipairs(slot.spells) do
                if id == slot.lastUsed then
                    chosen = U.FindKnownSpell(id, slot.lookup)
                    if chosen then break end
                end
            end
        end
        if not chosen then
            for _, id in ipairs(slot.spells) do
                local knownId = U.FindKnownSpell(id, slot.lookup)
                if knownId then chosen = knownId; break end
            end
        end
    end
    return chosen, preview
end

local function PrimeSlotClick(slot, test)
    local chosen, preview = ResolveSlotSpell(slot, test)
    if preview then chosen = nil end
    local name = chosen and U.SpellInfo(chosen) or nil
    if not name and chosen and slot.lookup then
        name = slot.lookup[1]
        if name then name = name:gsub("%s*%[[^%]]*%]%s*$", "") end
    end
    if not chosen then name = nil end
    local changed = false
    if slot.clickSpell ~= chosen then slot.clickSpell = chosen; changed = true end
    if slot.clickName ~= name then slot.clickName = name; changed = true end
    return changed
end

local function UpdateSpellSlot(slot, test)
    local chosen, preview = ResolveSlotSpell(slot, test)
    local variants = slot.variants
    if (not slot.spells or #slot.spells == 0) and (not variants or #variants == 0) then
        R:SetSlotVisible(slot, false)
        slot.currentSpell = nil
        return
    end
    if not chosen then
        HideSpellSlot(slot)
        slot.tooltipSpell = nil
        slot.currentSpell = nil
        return
    end
    slot.currentSpell = chosen
    local dataName, icon = U.SpellInfo(chosen)
    if not icon then icon = slot.fallbackIcon end
    local name = dataName
    if not name and slot.lookup then
        name = slot.lookup[1]
        if name then name = name:gsub("%s*%[[^%]]*%]%s*$", "") end
    end
    if not dataName and name and U.SpellIdByName then
        -- The stored spell ID has no client data. Find the real ID by its name so
        -- the slot shows the right icon and click-to-cast can cast it.
        local realId = U.SpellIdByName(name)
        if realId and realId ~= chosen then
            local realName, realIcon = U.SpellInfo(realId)
            if realName or realIcon then
                chosen = realId
                slot.currentSpell = chosen
                dataName, icon = realName, realIcon or icon
                if not icon then icon = slot.fallbackIcon end
            end
        end
    end
    if not icon and name then icon = U.SpellTexture(name) end
    if not dataName and not icon then
        -- The client has no name and no icon for this spell ID. Hide the ghost
        -- slot instead of showing a red question mark on the bar.
        HideSpellSlot(slot)
        slot.tooltipSpell = nil
        slot.currentSpell = nil
        return
    end
    slot.tooltipSpell = chosen
    slot.tooltipTitle = nil
    slot.tooltipDesc = nil
    if preview then
        if slot.clickSpell ~= nil then
            slot.clickSpell = nil
            if WA.Click then WA.Click:RequestRebuild() end
        end
        slot.clickName = name
    elseif slot.clickSpell ~= chosen then
        slot.clickSpell = chosen
        slot.clickName = name
        if WA.Click then WA.Click:RequestRebuild() end
    else
        slot.clickName = name
    end
    R:SetSlotVisible(slot, true)

    local start, dur, _, remaining, _, cdObj = U.Cooldown(chosen, name)
    if test then
        if slot.groupKey ~= "aspects" and slot.groupKey ~= "ranged" and (slot.testIndex or 0) % 3 == 1 then
            R:SetSlotCooldown(slot, GetTime(), 9)
        else
            R:SetSlotCooldown(slot, 0, 0)
        end
    elseif preview then
        slot.debuffOnTarget = false
        R:SetSlotCooldown(slot, 0, 0)
        remaining = 0
        start, dur, cdObj = 0, 0, nil
    else
        local targetAura, selfAura = nil, nil
        if chosen then
            if slot.groupKey == "main" then
                -- Track only the spell version shown on this slot, not every variant.
                targetAura = module:TargetDebuff(chosen)
            end
            if slot.groupKey == "main" or slot.groupKey == "healing" or slot.groupKey == "cooldown" then
                selfAura = module:SelfBuff(chosen, { [slot.name] = true })
            end
        end
        if targetAura and targetAura.expirationTime and targetAura.duration and targetAura.duration > 0 then
            R:SetSlotCooldown(slot, targetAura.expirationTime - targetAura.duration, targetAura.duration)
            slot.debuffOnTarget = true
            remaining = 0
        elseif selfAura and selfAura.expirationTime and selfAura.duration and selfAura.duration > 0 then
            R:SetSlotCooldown(slot, selfAura.expirationTime - selfAura.duration, selfAura.duration)
            slot.debuffOnTarget = false
            remaining = 0
        elseif cdObj then
            slot.debuffOnTarget = false
            if not R:SetSlotCooldownObject(slot, cdObj) then R:SetSlotCooldown(slot, 0, 0) end
            remaining = 1
        elseif dur and dur > 1.5 then
            slot.debuffOnTarget = false
            R:SetSlotCooldown(slot, start, dur)
        else
            slot.debuffOnTarget = false
            R:SetSlotCooldown(slot, 0, 0)
        end
    end
    local charges, maxCharges
    if not preview then
        charges, maxCharges = U.Charges(chosen, name)
    end
    R:SetSlotStack(slot, charges, maxCharges)

    local tint
    local active = false
    if slot.groupKey == "aspects" then
        if test then
            active = true
        elseif IsAspectActive(slot) then
            active = true
            module.lastActiveAspect = slot.name
        elseif (InCombatLockdown and InCombatLockdown()) and module.lastActiveAspect == slot.name and module.classToken ~= "DRUID" then
            -- Aura data can be hidden in combat. Keep the last known stance lit.
            active = true
        elseif module.lastActiveAspect == slot.name then
            module.lastActiveAspect = nil
        end
    end
    local noPower = false
    if not test and not preview and not active then
        local short = U.NotEnoughResource(chosen, name)
        local _, noMana = U.IsUsable(chosen, name)
        local inRange = U.HasTarget() and U.InRange(chosen, name)
        if inRange == false then
            tint = C.redTint
        elseif short or noMana == true then
            tint = C.blueTint
            noPower = true
        end
    end
    R:SetSlotIcon(slot, icon, tint)
    local desat = (not test) and ((remaining > 0 and slot.groupKey ~= "aspects") or noPower)
    R:SetSlotDesaturated(slot, desat)
    R:SetSlotActive(slot, active)
end

local function LayoutRow(slots, groupFrame, key, centerY)
    local vertical = module:BarVertical(key)
    local total = 0
    local count = 0
    local maxH = 0
    local maxW = 0
    local sig = key .. "|" .. (vertical and "v" or "h") .. "|" .. tostring(centerY or 0) .. "|"
    for _, slot in ipairs(slots) do
        if slot.shown then
            count = count + 1
            total = total + (vertical and slot.h or slot.w)
            if slot.h > maxH then maxH = slot.h end
            if slot.w > maxW then maxW = slot.w end
            -- Form and stance bars use separate frames that often have the same
            -- sizes. Include the slot identity so a newly shown bar is positioned
            -- instead of reusing another bar's cached layout.
            sig = sig .. tostring(slot.uid or "slot") .. ":" .. tostring(slot.w) .. "x" .. tostring(slot.h) .. ","
        end
    end
    if module._layoutSig and module._layoutSig[key] == sig then return end
    if count == 0 then
        module._layoutSig = module._layoutSig or {}
        module._layoutSig[key] = sig
        WA.Anchors:SetBounds(key, 24, 24, true)
        return
    end
    module._layoutSig = module._layoutSig or {}
    module._layoutSig[key] = sig
    total = total + (count - 1) * BAR_GAP
    if vertical then
        local topY = (centerY or 0) + total / 2
        for _, slot in ipairs(slots) do
            if slot.shown then
                slot.frame:ClearAllPoints()
                slot.frame:SetPoint("TOPLEFT", groupFrame, "CENTER", -slot.w / 2, topY)
                topY = topY - slot.h - BAR_GAP
            end
        end
        WA.Anchors:SetBounds(key, maxW, total, true)
    else
        local x = -total / 2
        for _, slot in ipairs(slots) do
            if slot.shown then
                slot.frame:ClearAllPoints()
                slot.frame:SetPoint("TOPLEFT", groupFrame, "CENTER", x, (centerY or 0) + maxH / 2)
                x = x + slot.w + BAR_GAP
            end
        end
        WA.Anchors:SetBounds(key, total, maxH, true)
    end
end

-- Screen positions for secure click buttons of every stance and form list.
-- Inactive lists are not shown, so their button positions come from the same
-- row math as LayoutRow without showing the icon frames.
function module:UpdateMainClickRects()
    if not (WA.Click and WA.Click.Refresh) then return end
    local anchor = WA.profile and WA.profile.anchors and WA.profile.anchors.main
    if not anchor then return end
    local group = self.groups and self.groups.main
    if not group then return end
    local scale = (group.GetScale and group:GetScale()) or 1
    if scale == 0 then scale = 1 end
    local vertical = self:BarVertical("main")
    local changed = false
    for _, list in pairs(self.mainLists or {}) do
        local count, total, maxH = 0, 0, 0
        for _, slot in ipairs(list) do
            if slot.clickSpell then
                count = count + 1
                total = total + (vertical and slot.h or slot.w)
                if slot.h > maxH then maxH = slot.h end
            end
        end
        total = total + math.max(0, count - 1) * BAR_GAP
        local x = -total / 2
        local topY = vertical and (total / 2) or (maxH / 2)
        for _, slot in ipairs(list) do
            if slot.clickSpell then
                local cx, cy
                if vertical then
                    cx, cy = 0, topY - slot.h / 2
                    topY = topY - slot.h - BAR_GAP
                else
                    cx, cy = x + slot.w / 2, topY - slot.h / 2
                    x = x + slot.w + BAR_GAP
                end
                local rect = {
                    x = anchor.x + cx * scale,
                    y = anchor.y + cy * scale,
                    w = slot.w * scale,
                    h = slot.h * scale,
                }
                local old = slot.clickRect
                if not old or old.x ~= rect.x or old.y ~= rect.y or old.w ~= rect.w or old.h ~= rect.h then
                    slot.clickRect = rect
                    changed = true
                end
            elseif slot.clickRect then
                slot.clickRect = nil
                changed = true
            end
        end
    end
    if changed then WA.Click:Refresh() end
end

-- Aura groups ----------------------------------------------------------------
local function AuraFilterFor(cat)
    if cat.filter == "HARMFUL" then return "HARMFUL" end
    return cat.filter or "HELPFUL"
end

local function AuraEarlier(a, b)
    local ea = (a.expirationTime and a.expirationTime > 0) and a.expirationTime or math.huge
    local eb = (b.expirationTime and b.expirationTime > 0) and b.expirationTime or math.huge
    if ea ~= eb then return ea < eb end
    return (a.spellId or 0) < (b.spellId or 0)
end

local function GatherCategoryAuras(cat, test)
    local unit = cat.unit or "player"
    local filter = AuraFilterFor(cat)
    local map = U.GetAuraMap(unit, filter)
    local out, seen = {}, {}
    local epoch = U.SpellBookEpoch()
    local inCombatNow = (InCombatLockdown and InCombatLockdown()) and true or false
    local idList, nameOf
    if cat._expanded and cat._expandedEpoch == epoch and cat._nameOf
        and (not cat._nameMapPartial or inCombatNow) then
        idList = cat._expanded
        nameOf = cat._nameOf
    else
        -- Names and known ranks are fixed per spellbook. Build them once, not
        -- on every refresh: buff lists hold hundreds of item IDs with no name.
        -- In combat build the map from saved names only, so a shapeshift does
        -- not read a tooltip for every nameless ID; finish it after combat.
        idList = U.ExpandSpellIds(cat.ids)
        nameOf = {}
        for _, id in ipairs(idList) do
            local nm = (module._spellNames and module._spellNames[id]) or (not inCombatNow and U.SpellName(id)) or nil
            if nm then nameOf[id] = nm end
        end
        cat._expanded = idList
        cat._expandedEpoch = epoch
        cat._nameMapPartial = inCombatNow
        cat._nameOf = nameOf
    end
    -- Name match on the raw aura list (fields can be secret in combat).
    -- The raw list is indexed once per refresh by lower name and spell name.
    local rawIndex, rawScanned = nil, false
    local function RawMatch(want, fallbackId)
        if not want then return nil end
        if not rawScanned then
            rawScanned = true
            local rawList = U.GetRawAuras(unit, filter)
            if type(rawList) == "table" then
                rawIndex = {}
                for _, raw in ipairs(rawList) do
                    if type(raw) == "table" then
                        local nm = U.Str(raw.name)
                        if nm then
                            local low = nm:lower()
                            if not rawIndex[low] then rawIndex[low] = raw end
                        end
                        local rid = nil
                        if not U.IsSecret(raw.spellId) then rid = U.Number(raw.spellId) end
                        if rid then
                            local sname = U.SpellName(rid)
                            if type(sname) == "string" then
                                local low = sname:lower()
                                if not rawIndex[low] then rawIndex[low] = raw end
                            end
                        end
                    end
                end
            end
        end
        local raw = rawIndex and rawIndex[want:lower()]
        if not raw then return nil end
        local exp = U.Number(raw.expirationTime) or 0
        local dur = U.Number(raw.duration) or 0
        local durObj = nil
        if exp <= 0 and dur <= 0 and C_UnitAuras and C_UnitAuras.GetAuraDuration then
            local inst = U.Number(raw.auraInstanceID)
            if inst then
                local okD, o = pcall(C_UnitAuras.GetAuraDuration, unit, inst)
                if okD and o then durObj = o end
            end
        end
        local rid = nil
        if not U.IsSecret(raw.spellId) then rid = U.Number(raw.spellId) end
        return { {
            spellId = rid or fallbackId,
            expirationTime = exp,
            duration = dur,
            durationObject = durObj,
            stacks = U.Number(raw.applications) or 1,
            icon = U.TextureValue(raw.icon),
            sourceUnit = U.Str(raw.sourceUnit),
            name = U.Str(raw.name) or want,
        } }
    end
    local secretNow = inCombatNow or U.AuraFieldsSecret(unit, filter)
    local now = GetTime()
    local hasTarget = (unit ~= "target") or U.HasTarget()
    local targetGuid
    if unit == "target" then
        targetGuid = CurrentTargetKey(TargetIdentity())
    end
    for _, id in ipairs(idList) do
        local entries = map[id]
        local nmId = (module._spellNames and module._spellNames[id]) or nameOf[id]
        -- Item IDs in buff lists have no name and no tracked ID. Skip every
        -- lookup for them; only a live aura map entry can match.
        if not entries and nmId then
            entries = RawMatch(nmId, id)
        end
        if not entries and secretNow then
            if unit == "target" then
                local mem = module:TargetDebuffMemory(id, nmId and nmId:lower() or nil, targetGuid)
                if mem and mem.exp and now < mem.exp and U.HasTarget() then
                    entries = { { spellId = id, expirationTime = mem.exp, duration = mem.dur, stacks = 1, synthetic = true, name = (module._spellNames and module._spellNames[id]) or nmId } }
                    -- A live readable snapshot can outlast an older cast timer.
                    local snapAura = module:GetSnapshotAura(unit, filter, id, nil)
                    if snapAura and snapAura.expirationTime and snapAura.expirationTime > mem.exp then
                        entries = { snapAura }
                    end
                end
            elseif unit == "player" then
                -- Cast memory covers buffs cast in combat when the client hides aura data.
                local mem = module.buffMemory and module.buffMemory[id]
                if not mem and nmId and module.buffMemoryName then
                    mem = module.buffMemoryName[nmId:lower()]
                end
                if mem and now < mem.exp then
                    entries = { { spellId = id, expirationTime = mem.exp, duration = mem.dur, stacks = 1, synthetic = true, name = (module._spellNames and module._spellNames[id]) or nmId } }
                end
            end
        end
        if not entries and secretNow and hasTarget then
            local snap = module:GetSnapshotAura(unit, filter, id, nil)
            if snap then entries = { snap } end
        end
        if entries then
            for _, aura in ipairs(entries) do
                local allow = true
                if cat.source == "player" and not aura.synthetic then
                    local src = U.Str(aura.sourceUnit)
                    if src and src ~= "player" and src ~= "pet" then allow = false end
                end
                if allow then
                    local nm = U.Str(aura.name)
                    local key = (nm or ("id:" .. tostring(aura.spellId))) .. "|" .. tostring(aura.expirationTime or 0)
                    if not seen[key] then
                        seen[key] = true
                        out[#out + 1] = aura
                    end
                end
            end
        end
    end
    if #out > 1 then table.sort(out, AuraEarlier) end
    local limit = math.min(cat.max or 8, #out)
    local result = {}
    for i = 1, limit do result[i] = out[i] end
    if test and #result == 0 then
        for i = 1, math.min(2, #cat.ids) do
            local id = cat.ids[i]
            result[#result + 1] = {
                spellId = id,
                icon = U.SpellTexture(id),
                duration = 15,
                expirationTime = GetTime() + 6 + i * 2,
                stacks = i,
                name = U.SpellName(id),
            }
        end
    end
    return result
end

-- Automatic aura matching ----------------------------------------------------
-- Class Abilities matches active player buffs and procs against the spellbook,
-- class bar spells, heals and class aura names. New ranks and missing spell IDs
-- show up without a hand-written list.
function module:AutoSpellName(id, inCombatNow)
    local nm = self._spellNames and self._spellNames[id]
    if not nm and not inCombatNow then
        nm = U.SpellName(id)
        if nm and self._spellNames then self._spellNames[id] = nm end
    end
    return nm
end

function module:AutoIndexFor(unit, filter)
    local epoch = U.SpellBookEpoch()
    local inCombatNow = (InCombatLockdown and InCombatLockdown()) and true or false
    local cacheKey = tostring(self.classToken or "?") .. "|" .. tostring(unit) .. "|" .. tostring(filter)
    self._autoIndex = self._autoIndex or {}
    local cached = self._autoIndex[cacheKey]
    if cached and cached.epoch == epoch and (not cached.partial or inCombatNow) then return cached end
    local idx = {
        epoch = epoch, partial = inCombatNow,
        ids = {}, idSet = {}, names = {}, nameCache = {},
        blockIds = {}, blockNames = {}, nameOf = {},
    }
    local function cleanName(name)
        if type(name) ~= "string" then return nil end
        name = name:gsub("^%s+", ""):gsub("%s+$", "")
        return name ~= "" and name or nil
    end
    local function addName(name)
        name = cleanName(name)
        if name then idx.names[name:lower()] = true end
    end
    local function addId(id)
        id = tonumber(id)
        if not id or id <= 0 or id ~= math.floor(id) or idx.idSet[id] then return end
        idx.idSet[id] = true
        idx.ids[#idx.ids + 1] = id
        local nm = self:AutoSpellName(id, inCombatNow)
        if nm then
            idx.nameOf[id] = nm
            addName(nm)
        end
    end
    local function addDef(def)
        if type(def) ~= "table" then return end
        for _, id in ipairs(def.spells or {}) do addId(id) end
        for _, nm in ipairs(def.lookup or {}) do addName(nm) end
        if type(def.name) == "string" then addName((def.name:gsub("%s*%[.-%]%s*$", ""))) end
    end
    local function addDefs(defs)
        for _, def in ipairs(defs or {}) do addDef(def) end
    end
    -- Known spells in the spellbook.
    if not inCombatNow and U.SpellbookList then
        for _, e in ipairs(U.SpellbookList() or {}) do
            if e.id then addId(e.id) end
            addName(e.name)
        end
    end
    if data then
        if type(data.main) == "table" then
            local any = false
            for _, v in pairs(data.main) do
                if type(v) == "table" then any = true; addDefs(v) end
            end
            if not any then addDefs(data.main) end
        end
        addDefs(data.cooldown)
        for _, def in ipairs(HEAL_DEFS[self.classToken] or {}) do addDef(def) end
        -- Auras owned by fixed categories stay on those categories, so hiding
        -- a fixed category still hides its auras and the auto row does not
        -- repeat icons.
        for _, cat in ipairs(data.buffs or {}) do
            if not cat.auto and (cat.unit or "player") == unit and AuraFilterFor(cat) == filter then
                for _, id in ipairs(cat.ids or {}) do
                    id = tonumber(id)
                    if id then idx.blockIds[id] = true end
                end
                for _, id in ipairs(cat.ids or {}) do
                    local nm = self._spellNames and self._spellNames[id]
                    if type(nm) == "string" and nm ~= "" then idx.blockNames[nm:lower()] = true end
                end
            end
        end
    end
    self._autoIndex[cacheKey] = idx
    return idx
end

function module:AutoNameMatches(idx, nm)
    if type(nm) ~= "string" or nm == "" then return false end
    local low = nm:lower()
    local hit = idx.nameCache[low]
    if hit ~= nil then return hit end
    hit = idx.names[low] == true
    if not hit then
        for cand in pairs(idx.names) do
            if #low > #cand and low:sub(1, #cand) == cand then
                local ch = low:sub(#cand + 1, #cand + 1)
                if ch == " " or ch == "(" or ch == ":" then hit = true; break end
            end
        end
    end
    idx.nameCache[low] = hit
    return hit
end

function module:AutoAuraBlocked(idx, spellId, name)
    if spellId and idx.blockIds[spellId] then return true end
    if type(name) == "string" and idx.blockNames[name:lower()] then return true end
    return false
end

function module:GatherAutoAuras(cat, test)
    local unit = cat.unit or "player"
    local filter = AuraFilterFor(cat)
    local idx = self:AutoIndexFor(unit, filter)
    local out, seen = {}, {}
    local now = GetTime()
    local inCombatNow = (InCombatLockdown and InCombatLockdown()) and true or false
    local secretNow = inCombatNow or U.AuraFieldsSecret(unit, filter)
    local function addAura(aura)
        if type(aura) ~= "table" then return end
        local sid = U.Number(aura.spellId)
        local nm = U.Str(aura.name)
        if not ((sid and idx.idSet[sid]) or self:AutoNameMatches(idx, nm)) then return end
        if self:AutoAuraBlocked(idx, sid, nm) then return end
        local exp = U.Number(aura.expirationTime) or 0
        if exp > 0 and exp <= now then return end
        local key = (nm or ("id:" .. tostring(sid))) .. "|" .. tostring(aura.expirationTime or 0)
        if not seen[key] then
            seen[key] = true
            out[#out + 1] = aura
        end
    end
    -- Readable auras.
    local map = U.GetAuraMap(unit, filter)
    for _, entries in pairs(map) do
        for _, aura in ipairs(entries) do addAura(aura) end
    end
    -- Combat snapshot and cast/target memory when aura fields are secret.
    if secretNow then
        local snap = self._auraSnap and self._auraSnap[unit .. "|" .. filter]
        if snap then for _, aura in ipairs(snap) do addAura(aura) end end
        local function addMemory(id, mem)
            if not mem or not mem.exp or now >= mem.exp then return end
            local nm = idx.nameOf[id] or (self._spellNames and self._spellNames[id])
            local dur = mem.dur or 0
            if dur <= 0 then dur = math.max(0.1, mem.exp - now) end
            addAura({ spellId = id, expirationTime = mem.exp, duration = dur, stacks = 1, synthetic = true, name = nm })
        end
        local function memoryForId(id)
            local nm = idx.nameOf[id]
            if unit == "player" then
                local mem = self.buffMemory and self.buffMemory[id]
                if not mem and nm and self.buffMemoryName then mem = self.buffMemoryName[nm:lower()] end
                addMemory(id, mem)
            end
        end
        for _, id in ipairs(idx.ids) do memoryForId(id) end
    end
    if #out > 1 then table.sort(out, AuraEarlier) end
    local limit = math.min(cat.max or 8, #out)
    local result = {}
    for i = 1, limit do result[i] = out[i] end
    if test and #result == 0 then
        for _, id in ipairs(idx.ids) do
            result[#result + 1] = {
                spellId = id,
                icon = U.SpellTexture(id),
                duration = 15,
                expirationTime = now + 6 + #result * 2,
                stacks = #result,
                name = idx.nameOf[id] or U.SpellName(id),
            }
            if #result >= 2 then break end
        end
    end
    return result
end

local function DisplayAuraSlot(slot, aura, test)
    if not aura then
        R:SetSlotVisible(slot, false)
        slot.aura = nil
        return
    end
    local icon = U.TextureValue(aura.icon) or U.SpellTexture(aura.spellId)
    R:SetSlotIcon(slot, icon)
    slot.tooltipSpell = aura.spellId
    slot.tooltipItem = nil
    slot.tooltipTitle = nil
    slot.aura = aura
    R:SetSlotVisible(slot, true)
    if aura.expirationTime and aura.expirationTime > 0 and aura.duration and aura.duration > 0 then
        slot.cdObject = nil
        local start = aura.expirationTime - aura.duration
        local text = U.FormatDuration(math.max(0, aura.expirationTime - GetTime()))
        if R.SetSlotTimerText then R:SetSlotTimerText(slot, text) else slot.timer:SetText(text) end
        if R.ApplySlotCooldown then
            R:ApplySlotCooldown(slot, start, aura.duration)
        elseif slot.cooldown and slot.cooldown.SetCooldown then
            pcall(slot.cooldown.SetCooldown, slot.cooldown, start, aura.duration)
        end
        slot.cdEnd = 0
    elseif aura.durationObject and R.SetSlotCooldownObject and R:SetSlotCooldownObject(slot, aura.durationObject) then
        slot.cdEnd = 0
    else
        if R.ApplySlotCooldown then
            R:ApplySlotCooldown(slot, 0, 0)
        elseif slot._cdKey ~= "" and slot.cooldown and slot.cooldown.SetCooldown then
            slot._cdKey = ""
            pcall(slot.cooldown.SetCooldown, slot.cooldown, 0, 0)
        end
        if R.SetSlotTimerText then R:SetSlotTimerText(slot, "") else slot.timer:SetText("") end
    end
    R:SetSlotStack(slot, aura.stacks)
    R:SetSlotDesaturated(slot, false)
end

local function LayoutAuras(slots, groupFrame, key, width, height, gap)
    local vertical = module:BarVertical(key)
    local total = 0
    local count = 0
    local maxW = 0
    for _, slot in ipairs(slots) do
        if slot.shown then
            count = count + 1
            total = total + (vertical and slot.h or slot.w)
            if slot.w > maxW then maxW = slot.w end
        end
    end
    if count == 0 then
        WA.Anchors:SetBounds(key, 24, 24, true)
        return
    end
    total = total + (count - 1) * gap
    if vertical then
        local topY = total / 2
        for _, slot in ipairs(slots) do
            if slot.shown then
                slot.frame:ClearAllPoints()
                slot.frame:SetPoint("TOPLEFT", groupFrame, "CENTER", -slot.w / 2, topY)
                topY = topY - slot.h - gap
            end
        end
        WA.Anchors:SetBounds(key, maxW, total, true)
    else
        local x = -total / 2
        for _, slot in ipairs(slots) do
            if slot.shown then
                slot.frame:ClearAllPoints()
                slot.frame:SetPoint("TOPLEFT", groupFrame, "CENTER", x, height / 2)
                x = x + slot.w + gap
            end
        end
        WA.Anchors:SetBounds(key, total, height, true)
    end
end

local function BuffSettings()
    WA.profile.buffs = WA.profile.buffs or {}
    local b = WA.profile.buffs
    if type(b.hidden) ~= "table" then b.hidden = {} end
    if type(b.hiddenAuras) ~= "table" then b.hiddenAuras = {} end
    if type(b.watched) ~= "table" then b.watched = {} end
    return b
end

local function ResolveAuraValue(text)
    text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return nil, nil end
    local num = tonumber(text)
    if num and num > 0 then
        num = math.floor(num)
        return num, U.SpellName(num) or ("Spell " .. tostring(num))
    end
    local byId, byName = U.FindSpellIdByName(text)
    if byId then return byId, byName or text end
    return nil, nil
end

local function GatherWatchedName(name, kind, test)
    local unit = (kind == "debuff") and "target" or "player"
    local filter = (kind == "debuff") and "HARMFUL" or "HELPFUL"
    local map = U.GetAuraMap(unit, filter)
    local want = tostring(name or ""):lower()
    local out, seen = {}, {}
    for id, entries in pairs(map) do
        for _, aura in ipairs(entries) do
            local nm = U.Str(aura.name) or U.SpellName(id)
            if nm and nm:lower() == want then
                local key = nm .. "|" .. tostring(aura.expirationTime or 0)
                if not seen[key] then seen[key] = true; out[#out + 1] = aura end
            end
        end
    end
    if #out > 1 then table.sort(out, AuraEarlier) end
    if #out == 0 and ((InCombatLockdown and InCombatLockdown()) or U.AuraFieldsSecret(unit, filter)) then
        if unit ~= "target" or U.HasTarget() then
            local snap = module:GetSnapshotAura(unit, filter, nil, { [want] = true })
            if snap then out[1] = snap end
            if unit == "target" and module.TargetDebuffMemory then
                local targetKey = CurrentTargetKey(TargetIdentity())
                local mem = module:TargetDebuffMemory(nil, want, targetKey)
                if mem and mem.exp and GetTime() < mem.exp and (not snap or mem.exp > (snap.expirationTime or 0)) then
                    local sid = U.FindSpellIdByName and U.FindSpellIdByName(name) or nil
                    out[1] = {
                        spellId = sid or 0, expirationTime = mem.exp, duration = mem.dur, stacks = 1,
                        synthetic = true, name = name, icon = U.SpellTexture(sid or name),
                    }
                end
            end
        end
    end
    if #out > 1 then out = { out[1] } end
    if test and #out == 0 then
        out[1] = { spellId = 0, duration = 15, expirationTime = GetTime() + 8, stacks = 1, name = name }
    end
    return out
end

local function AuraBlocked(aura, hiddenList)
    if not hiddenList or #hiddenList == 0 then return false end
    local nm = U.Str(aura.name)
    local nmLower = nm and nm:lower() or nil
    local id = U.Number(aura.spellId)
    for _, v in ipairs(hiddenList) do
        local num = tonumber(v)
        if num and id and num == id then return true end
        if nmLower and type(v) == "string" then
            local vl = v:lower()
            if vl == nmLower then return true end
            local vnum = tonumber(v)
            if vnum and U.SpellName(vnum) and U.SpellName(vnum):lower() == nmLower then return true end
        end
    end
    return false
end

function module:AddWatchedAura(text, kind)
    local b = BuffSettings()
    local value = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if value == "" then return false, "Type a buff or debuff name or spell ID first." end
    local id, name = ResolveAuraValue(value)
    kind = (kind == "debuff") and "debuff" or "buff"
    local token = id and tostring(id) or ("name:" .. value:lower())
    local label = name or value
    for _, w in ipairs(b.watched) do
        if tostring(w.value) == token and w.kind == kind then
            return false, tostring(w.name or label) .. " is already watched as a " .. kind .. "."
        end
    end
    b.watched[#b.watched + 1] = { value = token, name = label, kind = kind }
    R:RequestRefresh()
    return true, "Watching " .. kind .. ": " .. tostring(label) .. "."
end

function module:RemoveWatchedAura(index)
    local b = BuffSettings()
    local w = b.watched[tonumber(index) or 0]
    if not w then return false end
    table.remove(b.watched, tonumber(index))
    R:RequestRefresh()
    return true, "Stopped watching " .. tostring(w.name or w.value) .. "."
end

function module:AddHiddenAura(text)
    local b = BuffSettings()
    local value = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if value == "" then return false, "Type a buff or debuff name or spell ID first." end
    local id, name = ResolveAuraValue(value)
    local token = id and tostring(id) or value:lower()
    for _, v in ipairs(b.hiddenAuras) do
        if tostring(v):lower() == token:lower() then return false, tostring(name or value) .. " is already hidden." end
    end
    b.hiddenAuras[#b.hiddenAuras + 1] = token
    R:RequestRefresh()
    return true, "Hidden on Buffs & Procs: " .. tostring(name or value) .. "."
end

function module:RemoveHiddenAura(index)
    local b = BuffSettings()
    local i = tonumber(index) or 0
    if not b.hiddenAuras[i] then return false end
    local v = b.hiddenAuras[i]
    table.remove(b.hiddenAuras, i)
    R:RequestRefresh()
    local nm = tonumber(v) and U.SpellName(tonumber(v)) or tostring(v)
    return true, "Shown again on Buffs & Procs: " .. tostring(nm) .. "."
end

function module:UpdateBuffs(test)
    for _, slot in ipairs(self.buffSlots) do slot._used = false end
    local idx = 0
    local bset = BuffSettings()
    local hiddenCats = bset.hidden
    local hiddenAuras = bset.hiddenAuras
    local collected = {}
    local seen = {}
    local catList = (data and data.buffs) or {}
    for _, cat in ipairs(catList) do
        if not hiddenCats[cat.key] then
            local auras = cat.auto and self:GatherAutoAuras(cat, test) or GatherCategoryAuras(cat, test)
            for _, aura in ipairs(auras) do
                if not AuraBlocked(aura, hiddenAuras) then
                    local key = U.Str(aura.name) or ("id:" .. tostring(aura.spellId))
                    if not seen[key] then
                        seen[key] = true
                        collected[#collected + 1] = aura
                    end
                end
            end
        end
    end
    self._watchCats = self._watchCats or {}
    for _, w in ipairs(bset.watched) do
        local id = tonumber(w.value)
        if not id then
            local wname = w.name
            if type(wname) ~= "string" or wname == "" then wname = tostring(w.value or ""):gsub("^name:", "") end
            local kind = (w.kind == "debuff") and "debuff" or "buff"
            for _, aura in ipairs(GatherWatchedName(wname, kind, test)) do
                if not AuraBlocked(aura, hiddenAuras) then
                    local key = U.Str(aura.name) or tostring(wname)
                    if not seen[key] then
                        seen[key] = true
                        collected[#collected + 1] = aura
                    end
                end
            end
        elseif id then
            local kind = (w.kind == "debuff") and "debuff" or "buff"
            local cacheKey = kind .. ":" .. tostring(id)
            local wcat = self._watchCats[cacheKey]
            if not wcat then
                wcat = {
                    key = "watched_" .. cacheKey, label = "Watched",
                    unit = (kind == "debuff") and "target" or "player",
                    filter = (kind == "debuff") and "HARMFUL" or "HELPFUL",
                    ids = { id }, max = 1,
                }
                self._watchCats[cacheKey] = wcat
            end
            for _, aura in ipairs(GatherCategoryAuras(wcat, test)) do
                if not AuraBlocked(aura, hiddenAuras) then
                    local key = U.Str(aura.name) or ("id:" .. tostring(aura.spellId))
                    if not seen[key] then
                        seen[key] = true
                        collected[#collected + 1] = aura
                    end
                end
            end
        end
    end
    for _, aura in ipairs(collected) do
        idx = idx + 1
        local slot = self.buffSlots[idx]
        if not slot then break end
        DisplayAuraSlot(slot, aura, test)
        slot._used = true
    end
    for _, slot in ipairs(self.buffSlots) do
        if not slot._used then
            if slot.shown then DisplayAuraSlot(slot, nil) end
            slot.aura = nil
        end
    end
    LayoutAuras(self.buffSlots, self.groups.buffs, "buffs", 29, 25, BUFF_GAP)
end

function module:StanceDefs()
    return self:BaseDefs("aspects", "bm")
end

function module:SpecIndex()
    return CurrentSpecIndex()
end

function module:SpecName()
    return CurrentSpecName(CurrentSpecIndex())
end

function module:ClassName()
    return (self.data and self.data.name) or self.classToken or "Character"
end

function module:MissingStance()
    if module.classToken == "DRUID" then return nil end
    local stance = StanceInfo()
    for _, def in ipairs(stance.defs or {}) do
        local defs = (type(def.variants) == "table" and #def.variants > 0) and def.variants or { def }
        for _, item in ipairs(defs) do
            local slot = { name = def.name, lookup = item.lookup or def.lookup, spells = item.spells or def.spells }
            if not IsAspectActive(slot) then return item end
        end
    end
    return nil
end

local function GetProcAuras(test)
    local out, seen = {}, {}
    if not module.generic and data and data.buffs then
        local map = U.GetAuraMap("player", "HELPFUL")
        local now = GetTime()
        local epoch = U.SpellBookEpoch()
        local secretNow = (InCombatLockdown and InCombatLockdown()) or U.AuraFieldsSecret("player", "HELPFUL")
        for ci, cat in ipairs(data.buffs) do
            if ci <= 2 and not cat.auto and (cat.unit or "player") == "player" and cat.ids then
                local ids
                if cat._expanded and cat._expandedEpoch == epoch then
                    ids = cat._expanded
                else
                    ids = U.ExpandSpellIds(cat.ids)
                    cat._expanded = ids
                    cat._expandedEpoch = epoch
                end
                for _, id in ipairs(ids) do
                    local entries = map[id]
                    if not entries and secretNow then
                        local snap = module:GetSnapshotAura("player", "HELPFUL", id, nil)
                        if snap then entries = { snap } end
                        if not entries then
                            local nm = module._spellNames and module._spellNames[id]
                            local mem = module.buffMemory and module.buffMemory[id]
                            if not mem and nm and module.buffMemoryName then mem = module.buffMemoryName[nm:lower()] end
                            if mem and now < mem.exp then
                                entries = { { spellId = id, expirationTime = mem.exp, duration = mem.dur, stacks = 1, synthetic = true,
                                    name = nm or U.SpellName(id) } }
                            end
                        end
                    end
                    if entries then
                        for _, aura in ipairs(entries) do
                            local rem = (aura.expirationTime and aura.expirationTime > 0) and (aura.expirationTime - now) or 0
                            local dur = (aura.duration and aura.duration > 0) and aura.duration or rem
                            local sid = aura.spellId or id
                            if rem > 0 and not seen[sid] then
                                seen[sid] = true
                                out[#out + 1] = {
                                    id = sid,
                                    icon = U.TextureValue(aura.icon) or U.SpellTexture(sid) or M.hunter,
                                    name = U.Str(aura.name) or U.SpellName(sid) or "Proc",
                                    rem = rem,
                                    dur = math.max(dur, 0.1),
                                }
                            end
                        end
                    end
                end
            end
        end
    end
    if #out > 1 then table.sort(out, function(a, b) return a.rem < b.rem end) end
    if test and #out == 0 then
        local cat = data and data.buffs and data.buffs[1]
        local id = cat and cat.ids and cat.ids[1] or 3045
        out[1] = { id = id, icon = U.SpellTexture(id) or M.hunter, name = U.SpellName(id) or "Sample proc", rem = 3.5, dur = 6, sample = true }
    end
    return out
end

function module:UpdateProcGlow(test)
    local enabled = module.enabled and GroupEnabled("procglow")
    local active = {}
    if enabled then
        for _, a in ipairs(GetProcAuras(test)) do
            if a.id then active[a.id] = true end
        end
        for id in pairs(module.overlaySpells or {}) do active[id] = true end
    end
    local lists = { self.cooldownSlots, self.healSlots, self.aspectSlots }
    if type(self.mainLists) == "table" then
        for _, list in pairs(self.mainLists) do lists[#lists + 1] = list end
    else
        lists[#lists + 1] = self.mainNormal
        lists[#lists + 1] = self.mainSurvival
    end
    for _, list in ipairs(lists) do
        for _, slot in ipairs(list or {}) do
            local on = false
            if enabled and slot.frame and slot.frame:IsShown() then
                for _, id in ipairs(slot.spells or {}) do
                    if active[id] then on = true; break end
                end
            end
            R:SetSlotProcGlow(slot, on)
        end
    end
end

-- Items bar ------------------------------------------------------------------
-- Expanded tracked item library. Each entry is { itemID, itemName }. Categories
-- group ranks of the same item type so the bar stays compact and shows the total.
local ITEM_CATEGORIES = {
    health_potion = { label = "Health Potions", items = {
        { 13446, "Major Healing Potion" }, { 3928, "Superior Healing Potion" }, { 1710, "Greater Healing Potion" },
        { 929, "Healing Potion" }, { 858, "Lesser Healing Potion" }, { 118, "Minor Healing Potion" },
        { 18839, "Combat Healing Potion" },
    } },
    mana_potion = { label = "Mana Potions", items = {
        { 13444, "Major Mana Potion" }, { 13443, "Superior Mana Potion" }, { 6149, "Greater Mana Potion" },
        { 3827, "Mana Potion" }, { 3385, "Lesser Mana Potion" }, { 2455, "Minor Mana Potion" },
        { 18841, "Combat Mana Potion" },
    } },
    bandage = { label = "Bandages", items = {
        { 14530, "Heavy Runecloth Bandage" }, { 14529, "Runecloth Bandage" }, { 8545, "Heavy Mageweave Bandage" },
        { 8544, "Mageweave Bandage" }, { 6451, "Heavy Silk Bandage" }, { 6450, "Silk Bandage" },
        { 3531, "Heavy Wool Bandage" }, { 3530, "Wool Bandage" }, { 2581, "Heavy Linen Bandage" }, { 1251, "Linen Bandage" },
    } },
    protection = { label = "Protection Potions", items = {
        { 13461, "Greater Arcane Protection Potion" }, { 13459, "Greater Shadow Protection Potion" },
        { 13457, "Greater Fire Protection Potion" }, { 13456, "Greater Frost Protection Potion" },
        { 13458, "Greater Nature Protection Potion" }, { 13460, "Greater Holy Protection Potion" },
        { 6048, "Shadow Protection Potion" }, { 6049, "Fire Protection Potion" }, { 6050, "Frost Protection Potion" },
        { 6051, "Holy Protection Potion" }, { 6052, "Nature Protection Potion" },
    } },
    combat = { label = "Combat Potions", items = {
        { 5634, "Free Action Potion" }, { 3387, "Limited Invulnerability Potion" },
        { 20008, "Living Action Potion" }, { 20002, "Greater Dreamless Sleep Potion" }, { 12190, "Dreamless Sleep Potion" },
    } },
    flask = { label = "Flasks", items = {
        { 13512, "Flask of Supreme Power" }, { 13510, "Flask of the Titans" }, { 13511, "Flask of Distilled Wisdom" },
        { 13513, "Flask of Chromatic Resistance" }, { 13506, "Flask of Petrification" },
    } },
    elixir = { label = "Elixirs", items = {
        { 13452, "Elixir of the Mongoose" }, { 13454, "Greater Arcane Elixir" }, { 20007, "Mageblood Elixir" },
        { 20004, "Major Troll's Blood Elixir" }, { 3826, "Troll's Blood Elixir" },
    } },
    rune = { label = "Runes & Restoratives", items = {
        { 12662, "Demonic Rune" }, { 20520, "Dark Rune" }, { 11952, "Night Dragon's Breath" },
    } },
    food = { label = "Food", items = {
        { 13928, "Grilled Squid" }, { 2681, "Roasted Boar Meat" }, { 2287, "Haunch of Meat" }, { 117, "Tough Jerky" },
    } },
    water = { label = "Water", items = {
        { 8766, "Morning Glory Dew" }, { 1205, "Melon Juice" }, { 1179, "Ice Cold Milk" }, { 159, "Refreshing Spring Water" },
    } },
    conjured_water = { label = "Conjured Water", items = {
        { 8079, "Conjured Crystal Water" }, { 8078, "Conjured Sparkling Water" }, { 8077, "Conjured Mineral Water" },
        { 3772, "Conjured Spring Water" }, { 2136, "Conjured Purified Water" }, { 2288, "Conjured Fresh Water" }, { 5350, "Conjured Water" },
    } },
    conjured_food = { label = "Conjured Food", items = {
        { 22895, "Conjured Cinnamon Roll" }, { 8076, "Conjured Sweet Roll" }, { 8075, "Conjured Sourdough" },
        { 1487, "Conjured Pumpernickel" }, { 1114, "Conjured Rye" }, { 1113, "Conjured Bread" }, { 5349, "Conjured Muffin" },
    } },
    tea = { label = "Thistle Tea", items = { { 7676, "Thistle Tea" } } },
    healthstone = { label = "Healthstone", items = {
        { 19013, "Master Healthstone" }, { 19012, "Major Healthstone" }, { 9421, "Major Healthstone" },
        { 19011, "Great Healthstone" }, { 19010, "Great Healthstone" }, { 5510, "Great Healthstone" },
        { 19009, "Greater Healthstone" }, { 19008, "Greater Healthstone" }, { 5509, "Greater Healthstone" },
        { 19007, "Lesser Healthstone" }, { 19006, "Lesser Healthstone" }, { 5511, "Lesser Healthstone" },
        { 19005, "Minor Healthstone" }, { 19004, "Minor Healthstone" }, { 5512, "Minor Healthstone" },
    } },
    soulstone = { label = "Soulstone", items = {
        { 16896, "Major Soulstone" }, { 16895, "Greater Soulstone" }, { 16893, "Soulstone" }, { 16892, "Lesser Soulstone" }, { 5232, "Minor Soulstone" },
    } },
    mana_gem = { label = "Mana Gem", items = {
        { 8008, "Mana Ruby" }, { 8007, "Mana Citrine" }, { 5513, "Mana Jade" }, { 5514, "Mana Agate" },
    } },
}

local function CategoryIds(catKey)
    local ids = {}
    local cat = ITEM_CATEGORIES[catKey]
    for _, item in ipairs(cat and cat.items or {}) do ids[#ids + 1] = item[1] end
    return ids
end

local function FindLibraryItemByName(raw)
    local query = tostring(raw or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if query == "" then return nil end
    local partial
    for _, cat in pairs(ITEM_CATEGORIES) do
        for _, item in ipairs(cat.items or {}) do
            local nm = item[2]:lower()
            if nm == query then return item[1], item[2] end
            if not partial and nm:find(query, 1, true) then partial = { item[1], item[2] } end
        end
    end
    if partial then return partial[1], partial[2] end
    return nil
end

local function ItemDef(key, name, ids, opts)
    local d = opts or {}
    d.key = key
    d.name = name
    d.ids = ids
    return d
end

local function ItemCatDef(key)
    local cat = ITEM_CATEGORIES[key]
    if not cat then return nil end
    return ItemDef(key, cat.label, CategoryIds(key), { items = cat.items })
end

local function EnsureItemConfig()
    local prof = WA.profile
    if type(prof) ~= "table" then return nil end
    if type(prof.items) ~= "table" then prof.items = {} end
    if type(prof.items.custom) ~= "table" then prof.items.custom = {} end
    return prof.items
end

function module:ItemDefs()
    local token = self.classToken or "HUNTER"
    local defs = {}
    local function addCat(key)
        local def = ItemCatDef(key)
        if def then defs[#defs + 1] = def end
    end
    if token == "WARLOCK" then
        defs[#defs + 1] = ItemDef("shards", "Soul Shard", { 6265 }, { keep = true })
        addCat("healthstone"); addCat("soulstone")
    elseif token == "MAGE" then
        addCat("mana_gem"); addCat("conjured_water"); addCat("conjured_food")
    elseif token == "HUNTER" then
        defs[#defs + 1] = ItemDef("ammo", "Ammo", { 2512 }, { ammo = true })
    end
    local common = { "health_potion", "mana_potion", "bandage", "combat", "protection", "flask", "elixir", "rune", "food", "water" }
    for _, key in ipairs(common) do addCat(key) end
    if token == "ROGUE" or token == "DRUID" then addCat("tea") end
    local config = EnsureItemConfig()
    local custom = config and config.custom or {}
    for i, e in ipairs(custom) do
        local id = tonumber(e.id)
        if id and id > 0 then
            id = math.floor(id)
            local name = (type(e.name) == "string" and e.name ~= "" and e.name) or U.ItemName(id) or ("Item #" .. tostring(id))
            defs[#defs + 1] = ItemDef("custom:" .. tostring(id) .. ":" .. tostring(i), name, { id }, { keep = true, custom = true, added = true })
        end
    end
    return defs
end

function module:BuiltinItemLines()
    local lines = {}
    for _, def in ipairs(self:ItemDefs()) do
        if not def.custom then
            if def.ammo then
                lines[#lines + 1] = "Ammo: your equipped ammo slot."
            elseif def.items and #def.items > 0 then
                local names = {}
                for _, item in ipairs(def.items) do names[#names + 1] = item[2] end
                lines[#lines + 1] = tostring(def.name) .. ": " .. table.concat(names, ", ") .. "."
            elseif def.keep then
                lines[#lines + 1] = tostring(def.name) .. ": class item with a bag count (shows at 0)."
            else
                lines[#lines + 1] = tostring(def.name) .. "."
            end
        end
    end
    return lines
end

function module:AddTrackedItem(raw)
    local config = EnsureItemConfig()
    if not config then return false, "No character profile is loaded." end
    raw = tostring(raw or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if raw == "" then return false, "Type an item name or item ID first." end
    local id, name
    local num = tonumber(raw)
    if num then
        id = math.floor(num)
        if id <= 0 then return false, "Item ID must be a positive number." end
        local apiName = U.ItemName(id)
        if not apiName and not U.ItemIcon(id) then return false, "No item found for ID " .. tostring(id) .. "." end
        name = apiName or ("Item #" .. tostring(id))
    else
        local foundId, foundName = FindLibraryItemByName(raw)
        if not foundId then
            return false, "Item not found. Type an item ID from the game or a name from the tracked list."
        end
        id, name = foundId, foundName
    end
    for _, e in ipairs(config.custom) do
        if tonumber(e.id) == id or (type(e.name) == "string" and type(name) == "string" and e.name:lower() == name:lower()) then
            return false, name .. " is already tracked."
        end
    end
    config.custom[#config.custom + 1] = { id = id, name = name }
    self._itemCacheDirty = true
    if R then R:RequestRefresh(); if R.RefreshNow then R:RefreshNow() end end
    if WA.Click then WA.Click:RequestRebuild() end
    return true, "Tracking " .. name .. " in Items & Consumables."
end

function module:RemoveTrackedItem(index)
    local config = EnsureItemConfig()
    if not config or type(index) ~= "number" then return false, "Nothing to remove." end
    local e = config.custom[index]
    if not e then return false, "Nothing to remove." end
    table.remove(config.custom, index)
    self._itemCacheDirty = true
    if R then R:RequestRefresh(); if R.RefreshNow then R:RefreshNow() end end
    if WA.Click then WA.Click:RequestRebuild() end
    return true, "Removed " .. tostring(e.name or e.id) .. " from Items & Consumables."
end

function module:TrackedItemNames()
    local config = EnsureItemConfig()
    local names = {}
    for _, cat in pairs(ITEM_CATEGORIES) do
        for _, item in ipairs(cat.items or {}) do names[#names + 1] = item[2] end
    end
    for _, e in ipairs(config and config.custom or {}) do
        if type(e.name) == "string" and e.name ~= "" then names[#names + 1] = e.name end
    end
    table.sort(names)
    return names
end

local function ReadItemInfo(def)
    local total, best = 0, nil
    if def.ammo then
        local slot = INVSLOT_AMMO or 0
        local okI, id = pcall(GetInventoryItemID, "player", slot)
        local okC, n = pcall(GetInventoryItemCount, "player", slot)
        id = okI and U.Number(id) or nil
        n = okC and U.Number(n) or 0
        if id then total, best = n, id end
    else
        for _, id in ipairs(def.ids or {}) do
            local n = U.ItemCount(id)
            if n > 0 then
                total = total + n
                best = best or id
            end
        end
    end
    return total, best
end

local function ShortCount(n)
    if n >= 10000 then return tostring(math.floor(n / 1000)) .. "k" end
    if n >= 1000 then
        local k = math.floor(n / 100) / 10
        return (k == math.floor(k) and "%dk" or "%.1fk"):format(k)
    end
    return tostring(n)
end

function module:UpdateItems(test)
    if not self.itemSlots or not self.groups.consumables then return end
    local now = GetTime()
    if not self._itemCache or self._itemCacheDirty or self._itemCacheTest ~= test or now - (self._itemCacheTime or 0) >= 0.5 then
        local cache = {}
        for _, def in ipairs(self:ItemDefs()) do
            local total, best = ReadItemInfo(def)
            local show = total > 0 or def.keep == true
            if test and not show then
                total = math.max(3, 1)
                best = def.ids and def.ids[1] or nil
                show = true
            end
            cache[#cache + 1] = { def = def, total = total, best = best, show = show }
        end
        self._itemCache = cache
        self._itemCacheTime = now
        self._itemCacheTest = test
        self._itemCacheDirty = false
    end
    local idx = 0
    local clickDirty = false
    local function ensureItemSlot(n)
        local s = self.itemSlots[n]
        if not s then
            s = R:CreateIcon(self.groups.consumables, { width = 32, height = 30, group = "consumables" })
            s.frame:Hide()
            s.shown = false
            s.isItem = true
            self.itemSlots[n] = s
            if WA.Click then WA.Click:Register(s, "consumables") end
        end
        return s
    end
    for _, entry in ipairs(self._itemCache) do
        if entry.show then
            idx = idx + 1
            local slot = ensureItemSlot(idx)
            if slot then
                local def = entry.def
                local displayId = entry.best or (def.ids and def.ids[1])
                R:SetSlotIcon(slot, U.ItemIcon(displayId))
                slot.tooltipItem = displayId
                slot.tooltipSpell = nil
                slot.tooltipTitle = nil
                slot.tooltipDesc = nil
                local newClick = (entry.total > 0) and displayId or nil
                if slot.clickItem ~= newClick then slot.clickItem = newClick; clickDirty = true end
                R:SetSlotVisible(slot, true)
                if entry.total > 0 then
                    slot.stack:SetText(ShortCount(entry.total))
                else
                    slot.stack:SetText(def.keep and "0" or "")
                end
                local start, dur = U.ItemCooldown(displayId)
                if start and dur then
                    R:SetSlotCooldown(slot, start, dur)
                    R:SetSlotDesaturated(slot, false)
                else
                    R:SetSlotCooldown(slot, 0, 0)
                    R:SetSlotDesaturated(slot, entry.total <= 0)
                end
                R:SetSlotActive(slot, false)
            end
        end
    end
    for i = idx + 1, #self.itemSlots do
        local slot = self.itemSlots[i]
        R:SetSlotVisible(slot, false)
        slot.tooltipItem = nil
        if slot.clickItem then slot.clickItem = nil; clickDirty = true end
    end
    LayoutRow(self.itemSlots, self.groups.consumables, "consumables")
    if clickDirty and WA.Click then WA.Click:RequestRebuild() end
end

-- Resource bar ---------------------------------------------------------------
local POWER_LABELS = { [0] = "Mana", [1] = "Rage", [2] = "Focus", [3] = "Energy", [6] = "Runic Power", [8] = "Lunar Power", [11] = "Maelstrom", [13] = "Insanity", [17] = "Fury" }
local POWER_COLORS = {
    [0] = { 0.25, 0.52, 0.95 }, [1] = { 0.85, 0.25, 0.25 }, [2] = { 0.85, 0.55, 0.25 },
    [3] = { 0.95, 0.85, 0.25 }, [6] = { 0.15, 0.78, 0.85 }, [8] = { 0.35, 0.55, 0.95 },
    [11] = { 0.20, 0.65, 0.95 }, [13] = { 0.55, 0.25, 0.75 }, [17] = { 0.80, 0.15, 0.20 },
}

function module:ResourcePart(part)
    local res = WA.profile and WA.profile.resource or {}
    return res[part] ~= false
end

function module:ComboPointsOn()
    if self.classToken == "ROGUE" then return true end
    if self.classToken == "DRUID" then
        if WA.IsEditMode and WA:IsEditMode() then return true end
        if self.DruidFormKey then return self:DruidFormKey() == "cat" end
    end
    return false
end

function module:ResourceHeight(hpOn, powerOn, ptype)
    local h = (hpOn and powerOn) and RES_H or 18
    if powerOn and self.classToken == "DRUID" and (ptype or 0) ~= 0 then
        h = h + DRUID_MANA_BAR_H
    end
    if self:ComboPointsOn() then h = h + COMBO_ROW_H end
    return h
end

function module:SetResourcePart(part, on)
    WA.profile.resource = WA.profile.resource or {}
    WA.profile.resource[part] = on == true
    if R then R:RequestRefresh(); if R.RefreshNow then R:RefreshNow() end end
end

-- The client can return health and power as secret values. Keep them intact
-- and pass them straight to the bar and text widgets, which accept secrets.
local function NumOrSecret(v)
    if U.IsSecret(v) then return v end
    if type(v) == "number" and v == v then return v end
    return nil
end

local function AnySecret(...)
    for i = 1, select("#", ...) do
        if U.IsSecret((select(i, ...))) then return true end
    end
    return false
end

local function ReadHP()
    local ok, v = pcall(UnitHealth, "player")
    local n = ok and NumOrSecret(v) or nil
    if n ~= nil then
        local okM, m = pcall(UnitHealthMax, "player")
        local mx = okM and NumOrSecret(m) or nil
        if mx ~= nil then return n, mx, nil end
    end
    if UnitHealthPercent then
        local curve = CurveConstants and CurveConstants.ScaleTo100
        local attempts = curve and { { "player", true, curve }, { "player", false, curve } } or { { "player", true }, { "player", false } }
        for _, args in ipairs(attempts) do
            local ok2, p = pcall(UnitHealthPercent, args[1], args[2], args[3])
            local pn = ok2 and NumOrSecret(p) or nil
            if pn ~= nil then
                if not U.IsSecret(pn) and pn <= 1 then pn = pn * 100 end
                return nil, nil, pn
            end
        end
    end
    return nil, nil, nil
end

local function ReadPower(ptype)
    local ok, v = pcall(UnitPower, "player", ptype)
    local n = ok and NumOrSecret(v) or nil
    if n ~= nil then
        local okM, m = pcall(UnitPowerMax, "player", ptype)
        local mx = okM and NumOrSecret(m) or nil
        if mx ~= nil then return n, mx, nil end
    end
    local ok2, v2 = pcall(UnitPower, "player", ptype, true)
    local n2 = ok2 and NumOrSecret(v2) or nil
    if n2 ~= nil then
        local okM2, m2 = pcall(UnitPowerMax, "player", ptype, true)
        local mx2 = okM2 and NumOrSecret(m2) or nil
        if mx2 ~= nil then return n2, mx2, nil end
    end
    if UnitPowerPercent then
        local curve = CurveConstants and CurveConstants.ScaleTo100
        local attempts = curve and { { "player", ptype, false, curve }, { "player", ptype, true, curve } } or { { "player", ptype, false }, { "player", ptype, true } }
        for _, args in ipairs(attempts) do
            local ok3, p = pcall(UnitPowerPercent, args[1], args[2], args[3], args[4])
            local pn = ok3 and NumOrSecret(p) or nil
            if pn ~= nil then
                if not U.IsSecret(pn) and pn <= 1 then pn = pn * 100 end
                return nil, nil, pn
            end
        end
    end
    return nil, nil, nil
end

local function ApplyPercentBar(bar, txt, pct)
    if pct == nil then return end
    if U.IsSecret(pct) then
        pcall(bar.SetMinMaxValues, bar, 0, 100)
        pcall(bar.SetValue, bar, pct)
        local okTxt = pcall(function()
            local s = tostring(pct) .. "%"
            txt:SetText(s)
        end)
        if not okTxt then pcall(txt.SetText, txt, "") end
        return
    end
    pct = math.max(0, math.min(100, pct))
    pcall(bar.SetMinMaxValues, bar, 0, 100)
    pcall(bar.SetValue, bar, pct)
    pcall(txt.SetText, txt, string.format("%.0f%%", pct))
end

local function RawValue(fn, ...)
    if not fn then return nil end
    local ok, v = pcall(fn, ...)
    if not ok then return nil end
    return v
end

local function CurrentComboPoints()
    local cpType = (Enum and Enum.PowerType and Enum.PowerType.ComboPoints) or 4
    local best, secretValue
    local function take(value)
        if U.IsSecret(value) then
            if secretValue == nil then secretValue = value end
            return
        end
        local n = U.Number(value)
        if n and (not best or n > best) then best = n end
    end
    take(RawValue(UnitPower, "player", cpType))
    if cpType ~= 4 then take(RawValue(UnitPower, "player", 4)) end
    take(RawValue(UnitPower, "player", cpType, true))
    if C_Spell and C_Spell.GetComboPoints then take(RawValue(C_Spell.GetComboPoints)) end
    if GetComboPoints then
        take(RawValue(GetComboPoints, "player", "target"))
        take(RawValue(GetComboPoints, "player"))
        take(RawValue(GetComboPoints))
    end
    if best and best > 0 then return best, false end
    if secretValue ~= nil then return secretValue, true end
    return best or 0, false
end

local function healthPct()
    local curve = CurveConstants and CurveConstants.ScaleTo100
    if not curve or not UnitHealthPercent then return nil end
    for _, pred in ipairs({ false, true }) do
        local ok, v = pcall(UnitHealthPercent, "player", pred, curve)
        local n = ok and NumOrSecret(v) or nil
        if n ~= nil then return n end
    end
    return nil
end

local function powerPct(ptype)
    local curve = CurveConstants and CurveConstants.ScaleTo100
    if not curve or not UnitPowerPercent then return nil end
    local ok, v = pcall(UnitPowerPercent, "player", ptype, false, curve)
    return ok and NumOrSecret(v) or nil
end

local function ApplyStatusBar(bar, txt, cur, max, pct)
    if cur == nil or max == nil then
        pcall(bar.SetValue, bar, 0)
        pcall(txt.SetText, txt, "")
        return
    end
    pcall(bar.SetMinMaxValues, bar, 0, max)
    pcall(bar.SetValue, bar, cur)
    if AnySecret(cur, max, pct) then
        -- Secret values cannot use string.format. Concatenate the secret text
        -- form instead; the client shows the real numbers to the player.
        local ok = pcall(function()
            local s = tostring(cur) .. " / " .. tostring(max)
            if pct ~= nil and not AnySecret(pct) then s = s .. string.format("  (%.0f%%)", pct) end
            txt:SetText(s)
        end)
        if not ok then pcall(txt.SetText, txt, "") end
        return
    end
    local ok = false
    if pct ~= nil then ok = pcall(txt.SetFormattedText, txt, "%d / %d  (%.0f%%)", cur, max, pct) end
    if not ok then ok = pcall(txt.SetFormattedText, txt, "%d / %d", cur, max) end
    if not ok then ok = pcall(txt.SetText, txt, cur) end
    if not ok then pcall(txt.SetText, txt, "") end
end

local function SpellManaCost(spellID, fallbackName)
    if not spellID and not fallbackName then return nil end
    local ok, amount = pcall(U.ManaCost, spellID, fallbackName)
    return ok and amount or nil
end

local function DruidFormSpellID()
    local index
    if GetShapeshiftForm then
        local ok, value = pcall(GetShapeshiftForm)
        if ok then index = U.Number(value) end
    end
    if index and index > 0 then
        local spellID
        if GetShapeshiftFormInfo then
            local ok, _, _, _, sid = pcall(GetShapeshiftFormInfo, index)
            if ok then spellID = U.Number(sid) end
        end
        if spellID and spellID > 0 then return spellID end
    end
    if GetShapeshiftFormID then
        local ok, id = pcall(GetShapeshiftFormID)
        id = ok and U.Number(id) or nil
        if id and id > 0 then return DRUID_FORM_ID_SPELLS[id] end
    end
    return nil
end

local function DruidShapeshiftCost()
    local function Done(value)
        if value then module._druidShiftCost = value end
        return value
    end
    local function PercentCost(id)
        local pct = id and DRUID_SHIFT_COST_PCT[id] or nil
        if not pct then return nil end
        local max = (U.CostPowerMax and U.CostPowerMax(0)) or nil
        if not max then
            local ok, v = pcall(UnitPowerMax, "player", 0)
            max = ok and U.Number(v) or nil
        end
        if not max or max <= 0 then
            local ok2, v2 = pcall(UnitPowerMax, "player", 0, true)
            max = ok2 and U.Number(v2) or nil
        end
        if max and max > 0 then return max * pct / 100 end
        return nil
    end
    local spellID = DruidFormSpellID()
    local cost = spellID and SpellManaCost(spellID, DRUID_SHIFT_NAMES[spellID]) or nil
    if cost then return Done(cost) end
    local known, any
    for _, id in ipairs(DRUID_SHIFT_SPELL_IDS) do
        local current = SpellManaCost(id, DRUID_SHIFT_NAMES[id])
        if current then
            any = any or current
            if PlayerKnowsSpell(id) then known = current; break end
        end
    end
    if known or any then return Done(known or any) end
    if spellID then
        local pctCost = PercentCost(spellID)
        if pctCost then return Done(pctCost) end
    end
    for _, id in ipairs(DRUID_SHIFT_SPELL_IDS) do
        if PlayerKnowsSpell(id) then
            local pctCost = PercentCost(id)
            if pctCost then return Done(pctCost) end
        end
    end
    return Done(PercentCost(5487) or PercentCost(768)) or module._druidShiftCost
end

local function ShiftLabel(shifts)
    if shifts == nil then return nil end
    shifts = math.max(0, math.floor(shifts))
    if shifts == 1 then return "1 shift left" end
    return tostring(shifts) .. " shifts left"
end

local function UpdateShiftLines(bar, lines, cost, max, width, height)
    if not lines then return end
    for i, line in ipairs(lines) do
        local amount = (cost and max and cost > 0 and max > 0) and (cost * i) or nil
        local x = amount and (amount / max) * width or nil
        if x and amount < max and x > 2 and x < width - 2 then
            line:ClearAllPoints()
            line:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", x, 0)
            line:SetSize(2, height or 13)
            line:Show()
        else
            line:Hide()
        end
    end
end

function module:ResourceExtraText(shifts)
    local parts = {}
    local token = self.classToken
    if token == "WARLOCK" then
        local shards = 0
        if GetItemCount then
            local ok, v = pcall(GetItemCount, 6265)
            if ok then shards = U.Number(v) or 0 end
        end
        if shards and shards > 0 then parts[#parts + 1] = tostring(shards) .. " shards" end
    end
    local label = ShiftLabel(shifts)
    if label then parts[#parts + 1] = label end
    if #parts == 0 then return nil end
    return table.concat(parts, "  ")
end

local function PlainPowerMax(powerMax, ptype)
    ptype = ptype or 0
    module._powerMaxCache = module._powerMaxCache or {}
    local function Keep(n)
        if n and n > 0 then module._powerMaxCache[ptype] = n; return n end
    end
    local n = Keep(U.Number(powerMax))
    if n then return n end
    if UnitPowerMax then
        local ok, v = pcall(UnitPowerMax, "player", ptype)
        n = Keep(ok and U.Number(v) or nil)
        if n then return n end
        local ok2, v2 = pcall(UnitPowerMax, "player", ptype, true)
        n = Keep(ok2 and U.Number(v2) or nil)
        if n then return n end
    end
    return module._powerMaxCache[ptype]
end

local function ShiftInfo(power, powerMax, cost, pct)
    local cur, max = U.Number(power), PlainPowerMax(powerMax, 0)
    if not cur and pct ~= nil and not U.IsSecret(pct) and type(pct) == "number" and max and max > 0 then
        cur = max * math.max(0, math.min(100, pct)) / 100
    end
    if not cur or not max or max <= 0 or not cost or cost <= 0 then return nil, nil end
    return math.floor(cur / cost), cost
end

function module:UpdateResource()
    local r = self.resource
    if not r then return end
    local hpOn, powerOn = self:ResourcePart("health"), self:ResourcePart("power")
    local both = hpOn and powerOn
    local barW = RES_W - 4
    local ptype = powerOn and (U.Number(RawValue(UnitPowerType, "player")) or 0) or 0
    local power, powerMax, powerPctOnly
    if powerOn then
        power, powerMax, powerPctOnly = ReadPower(ptype)
    end
    local druid = self.classToken == "DRUID"
    local showFormMana = druid and powerOn and ptype ~= 0
    local comboOn = self:ComboPointsOn()
    local comboH = comboOn and COMBO_ROW_H or 0
    local frameH = self:ResourceHeight(hpOn, powerOn, ptype)
    self.groups.resource:SetSize(RES_W, frameH)
    if WA.Anchors and WA.Anchors.SetBounds then WA.Anchors:SetBounds("resource", RES_W, frameH, true) end
    if both then
        r.hpBar:ClearAllPoints(); r.hpBar:SetPoint("TOPLEFT", 2, -(2 + comboH)); r.hpBar:SetSize(barW, 15)
        r.resBar:ClearAllPoints(); r.resBar:SetPoint("TOPLEFT", 2, -(19 + comboH)); r.resBar:SetSize(barW, 13)
    elseif hpOn then
        r.hpBar:ClearAllPoints(); r.hpBar:SetPoint("TOPLEFT", 2, -(2 + comboH)); r.hpBar:SetSize(barW, 14)
    elseif powerOn then
        r.resBar:ClearAllPoints(); r.resBar:SetPoint("TOPLEFT", 2, -(2 + comboH)); r.resBar:SetSize(barW, 14)
    end
    if r.comboFrame then r.comboFrame:SetShown(comboOn) end
    r.hpBar:SetShown(hpOn); r.hpText:SetShown(hpOn)
    r.resBar:SetShown(powerOn); r.resText:SetShown(powerOn)
    if r.manaBar then
        if druid then
            if showFormMana then
                r.manaBar:ClearAllPoints()
                r.manaBar:SetPoint("TOPLEFT", 2, -((both and 34 or 18) + comboH))
                r.manaBar:SetSize(barW, 13)
            end
            r.manaBar:SetShown(showFormMana)
            r.manaText:SetShown(showFormMana)
        elseif r.manaBar:IsShown() then
            r.manaBar:Hide(); r.manaText:Hide()
        end
    end
    if hpOn then
        local hp, hpMax, hpPctOnly = ReadHP()
        if hp and hpMax then
            ApplyStatusBar(r.hpBar, r.hpText, hp, hpMax, healthPct())
        elseif hpPctOnly then
            ApplyPercentBar(r.hpBar, r.hpText, hpPctOnly)
        end
        U.FitText(r.hpText, r.hpText:GetText(), RES_W - 12)
    end
    if powerOn then
        local shiftCost, shifts
        if druid and ptype == 0 then
            shiftCost = DruidShapeshiftCost()
            shifts = ShiftInfo(power, powerMax, shiftCost, powerPct(0))
            if not shifts then shiftCost = nil end
        end
        local powerColor = POWER_COLORS[ptype] or { 0.25, 0.52, 0.95 }
        pcall(r.resBar.SetStatusBarColor, r.resBar, powerColor[1], powerColor[2], powerColor[3], 1)
        if power and powerMax then
            ApplyStatusBar(r.resBar, r.resText, power, powerMax, ptype == 0 and powerPct(0) or nil)
        elseif powerPctOnly then
            ApplyPercentBar(r.resBar, r.resText, powerPctOnly)
        end
        local extra = self:ResourceExtraText(ptype == 0 and shifts or nil)
        if extra then
            local txt = r.resText:GetText()
            if not U.IsSecret(txt) then
                pcall(r.resText.SetText, r.resText, (txt and tostring(txt) or "") .. "  " .. extra)
            end
        end
        U.FitText(r.resText, r.resText:GetText(), RES_W - 12)
        if druid then
            UpdateShiftLines(r.resBar, r.shiftLines, ptype == 0 and shiftCost or nil, PlainPowerMax(powerMax, ptype), barW, both and 13 or 14)
        end
        local powerNum = U.Number(power)
        if ptype == 0 and powerNum then
            if self.lastMana and powerNum < self.lastMana - 0.5 then self.manaSpendAt = GetTime() end
            self.lastMana = powerNum
            if self.manaSpendAt and GetTime() - self.manaSpendAt > 5 then self.manaSpendAt = nil end
        elseif ptype ~= 0 then
            self.lastMana = nil
            self.manaSpendAt = nil
        end
    end
    if showFormMana and r.manaBar then
        local mana, manaMax, manaPctOnly = ReadPower(0)
        local cost = DruidShapeshiftCost()
        local formManaPct = powerPct(0)
        local formShifts = ShiftInfo(mana, manaMax, cost, formManaPct or manaPctOnly)
        if not formShifts then cost = nil end
        if mana and manaMax then
            ApplyStatusBar(r.manaBar, r.manaText, mana, manaMax, powerPct(0))
        elseif manaPctOnly then
            ApplyPercentBar(r.manaBar, r.manaText, manaPctOnly)
        end
        local label = ShiftLabel(formShifts)
        if label then
            local txt = r.manaText:GetText()
            if not U.IsSecret(txt) then
                pcall(r.manaText.SetText, r.manaText, (txt and tostring(txt) or "") .. "  " .. label)
            end
        end
        U.FitText(r.manaText, r.manaText:GetText(), RES_W - 12)
        UpdateShiftLines(r.manaBar, r.manaShiftLines, cost, PlainPowerMax(manaMax, 0), barW, 13)
    end
    local comboText = r.comboText
    if comboText then
        if comboOn then
            local cp, cpSecret = CurrentComboPoints()
            if cpSecret then
                local ok = pcall(function() comboText:SetText(tostring(cp) .. " CP") end)
                if not ok then ok = pcall(comboText.SetText, comboText, cp) end
                if not ok then pcall(comboText.SetText, comboText, "") end
            else
                local want = tostring(cp or 0) .. " CP"
                local current = comboText:GetText()
                if U.IsSecret(current) or current ~= want then comboText:SetText(want) end
            end
            if not comboText:IsShown() then comboText:Show() end
            if not cpSecret and r.comboPips then
                local count = math.floor(tonumber(cp) or 0)
                if count < 0 then count = 0 end
                if count > COMBO_MAX_PIPS then count = COMBO_MAX_PIPS end
                if r._comboPips ~= count then
                    r._comboPips = count
                    for i, pip in ipairs(r.comboPips) do
                        local c = (i <= count) and COMBO_PIP_ON or COMBO_PIP_OFF
                        pip:SetVertexColor(c[1], c[2], c[3], c[4])
                    end
                end
            end
        end
    end
end

-- Full update ----------------------------------------------------------------
function module:UpdateAll()
    if not self.enabled then return end
    if self._rebuilding then return end
    if not self.generic and (U.IsSpellBookDirty() or (self._spellbookEpoch or -1) ~= U.SpellBookEpoch())
        and not (InCombatLockdown and InCombatLockdown()) then
        self:RebuildSpellBars()
        return
    end
    if not self.generic and not (InCombatLockdown and InCombatLockdown()) then
        local epoch = U.SpellBookEpoch and U.SpellBookEpoch() or 0
        if (self._prewarmEpoch or -1) ~= epoch then
            self._prewarmEpoch = epoch
            if self.PrepareCastMemory then self:PrepareCastMemory() end
        end
        -- Warm a few spell tooltips per refresh instead of all at once.
        if self.PrewarmStep then self:PrewarmStep(4) end
    end
    SyncDefaultCastBar()
    if self.generic and #(self.mainNormal or {}) == 0 and #U.SpellbookList() > 0 then
        self:RebuildSpellBars()
        return
    end
    self:UpdateAuraSnapshots()
    local test = (WA.profile and WA.profile.hud.test == true) or (WA:IsEditMode() == true)
    local preview = self:MaxPreview()
    local resolvedIndex, resolvedName = ResolveSpec(self.classToken)
    local specIndex = resolvedIndex or 1
    self.specIndex = specIndex
    self.specKey = (not self.generic and self.classToken == "HUNTER" and specIndex == 3) and "survival" or "bm"
    self.specName = resolvedName or CurrentSpecName(specIndex)
    local druid = self.classToken == "DRUID"
    local function ShowOrHide(slot, active, testNow, ignoreForm)
        local allowed = (not druid) or ignoreForm or preview or testNow or self:DruidFormAllows(slot.name)
        if active and allowed then
            UpdateSpellSlot(slot, testNow)
        else
            HideSpellSlot(slot)
            if not allowed then slot.tooltipSpell = nil end
        end
    end

    local mainGroup = GroupEnabled("main")
    local formOrStance = (self.classToken == "WARRIOR" or self.classToken == "DRUID") and not self.generic
    if formOrStance then
        local activeVariant = self:ActiveMainVariant()
        local activeList = (self.mainLists and self.mainLists[activeVariant]) or self.mainNormal or {}
        local clickChanged = false
        for variant, list in pairs(self.mainLists or {}) do
            local visible = mainGroup and list == activeList
            for i, slot in ipairs(list) do
                slot.testIndex = i
                if visible then
                    ShowOrHide(slot, true, test, true)
                else
                    HideSpellSlot(slot)
                    if mainGroup then
                        -- Prepare click data for every form before combat so the
                        -- secure state driver can switch bars without protected calls.
                        if PrimeSlotClick(slot, test) then clickChanged = true end
                    else
                        slot.clickSpell = nil
                        slot.clickName = nil
                        slot.clickRect = nil
                    end
                end
            end
        end
        LayoutRow(activeList, self.groups.main, "main")
        self:UpdateMainClickRects()
        if clickChanged and WA.Click then WA.Click:RequestRebuild() end
    else
        local normalVisible = mainGroup and self.specKey ~= "survival"
        local svVisible = mainGroup and self.specKey == "survival"
        for i, slot in ipairs(self.mainNormal) do
            slot.testIndex = i
            ShowOrHide(slot, normalVisible, test)
        end
        for i, slot in ipairs(self.mainSurvival) do
            slot.testIndex = i
            ShowOrHide(slot, svVisible, test)
        end
        LayoutRow(self.mainNormal, self.groups.main, "main")
        if svVisible then
            LayoutRow(self.mainSurvival, self.groups.main, "main")
        end
    end

    local cdGroup = GroupEnabled("cooldown")
    for i, slot in ipairs(self.cooldownSlots) do
        slot.testIndex = i
        ShowOrHide(slot, cdGroup, test)
    end
    LayoutRow(self.cooldownSlots, self.groups.cooldown, "cooldown")

    local healGroup = GroupEnabled("healing")
    for i, slot in ipairs(self.healSlots or {}) do
        slot.testIndex = i
        ShowOrHide(slot, healGroup, test, true)
    end
    LayoutRow(self.healSlots or {}, self.groups.healing, "healing")

    local aspGroup = GroupEnabled("aspects")
    for i, slot in ipairs(self.aspectSlots) do
        slot.testIndex = i
        if aspGroup then UpdateSpellSlot(slot, test) else HideSpellSlot(slot) end
    end
    LayoutRow(self.aspectSlots, self.groups.aspects, "aspects")

    local totemGroup = GroupEnabled("totems") and self.classToken == "SHAMAN"
    for i, slot in ipairs(self.totemSlots or {}) do
        slot.testIndex = i
        if totemGroup then UpdateSpellSlot(slot, test) else HideSpellSlot(slot) end
    end
    LayoutRow(self.totemSlots or {}, self.groups.totems, "totems")
    if not totemGroup then
        if self.groups.totems:IsShown() then self.groups.totems:Hide() end
        WA.Anchors:SetBounds("totems", 24, 24, true)
    elseif not self.groups.totems:IsShown() then
        self.groups.totems:Show()
        WA.Anchors:SetGroupEnabled("totems", true)
    end

    if GroupEnabled("consumables") then
        self.groups.consumables:Show()
        self:UpdateItems(test)
    else
        for _, slot in ipairs(self.itemSlots or {}) do
            R:SetSlotVisible(slot, false)
            slot.tooltipItem = nil
        end
        WA.Anchors:SetBounds("consumables", 24, 24, true)
    end

    for i, slot in ipairs(self.rangedSlots) do
        slot.testIndex = i
        HideSpellSlot(slot)
    end
    module._layoutSig = module._layoutSig or {}
    module._layoutSig.ranged = "swing"
    module._layoutSig.melee = "swing"
    local swingLook = self:SwingLook()
    if GroupEnabled("ranged") then
        self.groups.ranged:Show()
        WA.Anchors:SetBounds("ranged", swingLook.width, swingLook.rangedHeight, true)
    else
        self.groups.ranged:Hide()
        WA.Anchors:SetBounds("ranged", 24, 24, true)
    end
    if GroupEnabled("melee") then
        self.groups.melee:Show()
        local sw = self.swing
        local hasOff = sw and sw.off and sw.off.frame:IsShown()
        local hasHelper = sw and sw.helper and sw.helper.bar and sw.helper.bar:IsShown()
        local mh = swingLook.mainHeight
        if hasOff then mh = mh + swingLook.offHeight + 2 end
        if hasHelper then mh = mh + 8 end
        WA.Anchors:SetBounds("melee", swingLook.width, mh, true)
    else
        self.groups.melee:Hide()
        WA.Anchors:SetBounds("melee", 24, 24, true)
    end

    if GroupEnabled("resource") then
        self.groups.resource:Show()
        self:UpdateResource()
    else
        self.groups.resource:Hide()
        WA.Anchors:SetBounds("resource", 24, 24, true)
    end
    local castLook = self:CastLook()
    if GroupEnabled("cast") then
        self.groups.cast:Show()
        self.groups.cast:SetSize(castLook.width, castLook.height)
        WA.Anchors:SetBounds("cast", castLook.width, castLook.height, true)
    else
        self.groups.cast:Hide()
        WA.Anchors:SetBounds("cast", 24, 24, true)
        if self.cast then self.cast.active = false; self.cast.box:Hide() end
    end

    local targetLook = self:TargetLook()
    if GroupEnabled("targetcast") then
        self.groups.targetcast:Show()
        self.groups.targetcast:SetSize(targetLook.width, targetLook.height)
        WA.Anchors:SetBounds("targetcast", targetLook.width, targetLook.height, true)
        self:PollTargetCast()
    else
        self.groups.targetcast:Hide()
        WA.Anchors:SetBounds("targetcast", 24, 24, true)
        if self.targetCast then self.targetCast.active = false; self.targetCast.box:Hide() end
    end

    if GroupEnabled("pet") then
        self.groups.pet:Show()
        WA.Anchors:SetBounds("pet", PET_W, PET_H, true)
        self:UpdatePet()
    else
        self.groups.pet:Hide()
        WA.Anchors:SetBounds("pet", 24, 24, true)
        self:ShowPetActions(false)
        if self.petInfo and self.petInfo.box:IsShown() then self.petInfo.box:Hide() end
    end

    self:UpdateProcGlow(test)
    if GroupEnabled("buffs") then
        self:UpdateBuffs(test)
    else
        for _, slot in ipairs(self.buffSlots) do slot.frame:Hide(); slot.shown = false end
        WA.Anchors:SetBounds("buffs", 24, 24, true)
    end
end

-- Module lifecycle -----------------------------------------------------------
function module:TryEnable()
    local className, classToken = UnitClass("player")
    classToken = U.Str(classToken) or "HUNTER"
    className = U.Str(className)
    local hasPack = WA.ClassData and WA.ClassData[classToken] ~= nil
    if hasPack then data = WA.ClassData[classToken]; self.data = data end
    if WA.HunterData ~= nil and classToken == "HUNTER" then WA.HunterData = data end
    self.available = true
    self.classToken = classToken
    self.generic = not hasPack
    self.title = className or (self.generic and "Class" or "Hunter")
    if self.generic then
        self.icon = M.hunter
    else
        self.icon = data.icon
    end
    self:Enable()
    if WA.Options and WA.Options:IsOpen() then
        WA.Options:UpdateNavActive()
        WA.Options:RefreshPage()
    end
end

function module:Enable()
    if self.enabled then return end
    self.enabled = true
    self:CreateDisplays()
    self:HookDebuffMemory()
    for key, frame in pairs(self.groups) do frame:Show() end
    WA.Anchors:ApplyAll()
    if not self._updater then
        self._updater = function() self:UpdateAll() end
        R:AddUpdater(self._updater)
    end
    self:UpdateAll()
    if WA.Click then WA.Click:RequestRebuild() end
    if WA.SAO and WA.SAO.ApplyState then WA.SAO:ApplyState() end
    if WA.Options and WA.Options:IsOpen() then
        WA.Options:UpdateNavActive()
    end
end

function module:Disable()
    self.enabled = false
    SyncDefaultCastBar()
    if self.cast then self.cast.active = false; self.cast.box:Hide() end
    if self.targetCast then self.targetCast.active = false; self.targetCast.box:Hide() end
    if self.petInfo and self.petInfo.box:IsShown() then self.petInfo.box:Hide() end
    local offLists = { self.mainNormal or {}, self.mainSurvival or {}, self.cooldownSlots or {}, self.healSlots or {}, self.aspectSlots or {}, self.totemSlots or {} }
    if type(self.mainLists) == "table" then
        for _, list in pairs(self.mainLists) do offLists[#offLists + 1] = list end
    end
    for _, list in ipairs(offLists) do
        for _, slot in ipairs(list) do R:SetSlotProcGlow(slot, false) end
    end
    self.overlaySpells = nil
    if self.groups then
        for _, frame in pairs(self.groups) do frame:Hide() end
    end
    if WA.Click then WA.Click:Reset() end
    if WA.SAO and WA.SAO.ApplyState then WA.SAO:ApplyState() end
end

function module:SetTest(on)
    on = on == true
    if not self.enabled then return end
    R:RefreshAll()
    if WA.Click then WA.Click:RequestRebuild() end
end

function module:SetEditMode(on)
    WA.Anchors:SetEditMode(on)
    if R and R.RefreshAll then R:RefreshAll() end
end

function module:OnProfileReset()
    module.lastActiveAspect = nil
    if self.groups then
        WA.Anchors:ApplyAll()
        for _, slot in ipairs(self.buffSlots or {}) do slot.lastUsed = nil end
    end
    WA.profile.bars = {}
    self:RebuildSpellBars()
    R:RequestFullRefresh()
    if WA.Click then WA.Click:Refresh() end
end

function module:SetGroupEnabled(key, on)
    WA.profile.groups[key] = on == true
    local effective = on == true and (key ~= "totems" or self.classToken == "SHAMAN")
    WA.Anchors:SetGroupEnabled(key, effective)
    local grp = self.groups and self.groups[key]
    if grp then
        if effective and self.enabled then grp:Show() else grp:Hide() end
    end
    R:RequestRefresh()
    if R.RefreshNow then R:RefreshNow() end
    if WA.Click then WA.Click:Refresh() end
    if key == "procglow" and WA.SAO and WA.SAO.ApplyState then WA.SAO:ApplyState() end
end

function module:SetBuffCategory(key, on)
    WA.profile.buffs.hidden = WA.profile.buffs.hidden or {}
    WA.profile.buffs.hidden[key] = not on
    R:RequestRefresh()
end

function module:IsBuffCategoryEnabled(key)
    local hidden = WA.profile.buffs and WA.profile.buffs.hidden or {}
    return not hidden[key]
end

function module:GetSummary()
    local slotCount = #(self:ActiveMainList() or {}) + #(self.cooldownSlots or {}) + #(self.healSlots or {}) + #(self.aspectSlots or {}) + #(self.rangedSlots or {})
    local auraCount = 0
    if not self.generic then
        for _, cat in ipairs(data.buffs) do auraCount = auraCount + #(cat.ids or {}) end
    end
    return {
        title = string.upper(self.title or "Hunter"),
        pack = self.generic and "Generic class preset  ·  editable bars" or ((self.title or "Class") .. " class preset  ·  v" .. tostring(data.version or "1.0")),
        packShort = self.generic and "Generic preset" or "Class preset",
        description = "Live cooldown, resource, cast bar, stances and auras, buffs and procs on the WildAuras runtime. All bars are editable in Bars & Spells. Click-to-cast is off by default.",
        icon = self.generic and M.hunter or data.icon,
        spec = self.specName,
        slots = slotCount .. " slots",
        slotSummary = slotCount .. " slots  ·  " .. auraCount .. " auras",
        auraCount = auraCount,
    }
end

function module:DebugInfo()
    local lines = {}
    local _, classToken = UnitClass("player")
    lines[#lines + 1] = string.format("debug v%s class=%s enabled=%s generic=%s spec=%s", WA.version, tostring(classToken), tostring(self.enabled), tostring(self.generic), tostring(self.specKey))
    if WA.Minimap and WA.Minimap.DebugInfo then lines[#lines + 1] = WA.Minimap:DebugInfo() end
    local function report(slot)
        local parts = {}
        for _, id in ipairs(slot.spells or {}) do
            local name = U.SpellName(id)
            local knownId = U.FindKnownSpell(id, slot.lookup)
            local tex = U.SpellTexture(knownId or id)
            parts[#parts + 1] = string.format("%d:%s:known=%s->%s:tex=%s", id, tostring(name), tostring(knownId ~= nil), tostring(knownId), tostring(tex))
        end
        lines[#lines + 1] = (slot.name or "?") .. " shown=" .. tostring(slot.shown) .. " " .. table.concat(parts, " | ")
    end
    for _, slot in ipairs(self.mainNormal or {}) do report(slot) end
    for _, slot in ipairs(self.cooldownSlots or {}) do report(slot) end
    for i = 1, math.min(#lines, 24) do WA:Print(lines[i]) end
end

-- Pages ----------------------------------------------------------------------
local function Card(parent, y, height, texture, width)
    local f = W.Panel(parent, { texture = texture or M.card, margin = 14 })
    f:SetPoint("TOPLEFT", 0, -y)
    f:SetSize(width or 800, height)
    return f
end

local function Heading(parent, y, kicker, title, desc, width)
    width = width or 800
    if kicker and kicker ~= "" then
        local k = W.FS(parent, "bodySemi", 10, C.accent, string.upper(kicker))
        k:SetPoint("TOPLEFT", 2, -y)
        y = y + 18
    end
    local t = W.FS(parent, "displaySemi", 19, C.text, title or "")
    t:SetPoint("TOPLEFT", 0, -y)
    y = y + 26
    if desc and desc ~= "" then
        local d = W.FS(parent, "body", 12.5, C.dim, desc)
        d:SetPoint("TOPLEFT", 2, -y)
        d:SetWidth(width - 6)
        d:SetWordWrap(true)
        y = y + 16 + 12
    else
        y = y + 10
    end
    return y
end

local function InfoPanel(parent, y, text, width)
    local card = Card(parent, y, 52, M.cardSoft, width)
    local dot = card:CreateTexture(nil, "ARTWORK")
    dot:SetTexture(M.white)
    dot:SetSize(6, 6)
    dot:SetPoint("LEFT", 18, 0)
    dot:SetVertexColor(0.31, 0.71, 1, 1)
    local fs = W.FS(card, "body", 12, C.dim, text)
    fs:SetPoint("LEFT", 34, 0)
    fs:SetWidth((width or 800) - 56)
    fs:SetWordWrap(true)
    return y + 52
end

local function RenderMaxPreviewCard(page, y, width)
    y = Heading(page, y, "Level 60 preview", "Preview max level layout", "Show every slot of your class pack as if you were level 60. Use it to space bars before you learn the spells, then turn it off. In edit mode you can also type /wa maxlevel on or off.", width)
    local card = Card(page, y, 64 + 12, M.card, width)
    local row = W.ToggleRow(card, {
        width = width - 28, height = 64,
        title = "Show full level 60 pack",
        desc = "All class pack slots and cooldowns show, even ones you have not learned yet.",
        on = module:MaxPreview(),
        onChange = function(on) module:SetMaxPreview(on) end,
    })
    row:SetPoint("TOPLEFT", 8, -8)
    return y + 64 + 12 + 18
end

local function RenderSpecCard(page, y, width)
    y = Heading(page, y, "Current spec", "Select your current spec", "Bars, cooldowns and reminders follow this spec. If the auto scan is wrong, click your spec below. Saved for this character.", width)
    local choices = module:SpecChoices()
    local manualKey = module:SpecOverrideKey()
    local _, autoName = module:AutoSpec()
    local currentName = module:SpecName()
    local entries = { { key = "auto", label = "Auto" } }
    for _, choice in ipairs(choices) do entries[#entries + 1] = { key = choice.key, label = choice.name, desc = "Use " .. choice.name .. " for bars, cooldowns and reminders." } end
    local card = Card(page, y, 80, M.card, width)
    local gap = 8
    local count = #entries
    local btnW = math.floor((width - 36 - gap * (count - 1)) / count)
    for i, entry in ipairs(entries) do
        local selected = entry.key == "auto" and not manualKey or entry.key == manualKey
        local btn = W.Button(card, entry.label, {
            primary = selected,
            width = btnW, height = 34, fontSize = 12,
            tip = entry.key == "auto" and "Auto-detect spec" or entry.label,
            tipDesc = entry.key == "auto" and ("Scan the spec from your talents. Detected: " .. tostring(autoName or "unknown") .. ".") or entry.desc,
            onClick = function()
                module:SetSpecOverride(entry.key == "auto" and nil or entry.key)
            end,
        })
        btn:SetPoint("TOPLEFT", 18 + (i - 1) * (btnW + gap), -14)
    end
    local hintText
    if manualKey then
        hintText = "Current: " .. tostring(currentName or "Unknown") .. " (set by hand). Click Auto to scan again."
    else
        hintText = "Current: " .. tostring(autoName or currentName or "Unknown") .. " (auto-detected). Click your spec if this is wrong."
    end
    local hint = W.FS(card, "body", 11.5, manualKey and C.gold or C.dim, hintText)
    hint:SetPoint("TOPLEFT", 18, -56)
    return y + 80 + 18
end

local function RenderOverview(page, width)
    width = width or 800
    local y = 2
    local classLabel = module.title or "Hunter"
    y = RenderSpecCard(page, y, width)
    y = Heading(page, y, "Tracked groups", "What shows on your HUD", "Turn whole groups on or off. Icons appear and collapse live as auras and cooldowns change.", width)
    local rowH = 64
    local stance = StanceInfo()
    local hunter = module.classToken == "HUNTER"
    local groups = {
        { key = "main", title = "Main Bar", desc = module.generic and "Auto-filled from your known spellbook. Add or remove spells in Bars & Spells." or "Class abilities from your class pack. Only spells you know show." },
        { key = "cooldown", title = "Cooldown Bar", desc = "All class cooldowns in one bar: basic, defensive and healer abilities. Edit the list in Bars & Spells." },
        { key = "healing", title = "Healing Bar", desc = "Known healing spells for your class, in every form. Cooldown heals stay on the Cooldown Bar. You can add or remove spells in Bars & Spells." },
        { key = "aspects", title = stance.label, desc = stance.desc },
        { key = "consumables", title = "Items & Consumables", desc = "Expanded potion, bandage, flask, elixir, food, water, rune and class item tracking, plus custom items you add." },
        { key = "ranged", title = hunter and "Ranged Shoot Bar" or "Ranged Swing Bar", desc = hunter and "Auto Shot icon with swing timer. Click-to-cast can toggle it." or "Shoot (wand) icon with swing timer." },
        { key = "melee", title = "Melee Swing Timers", desc = "Main-hand bar, plus an off-hand bar when you dual wield. Extra class hints live in Bars & Spells." },
        { key = "resource", title = "Mana & Health Bar", desc = "Health and your class resource (mana, energy, rage, focus)." },
        { key = "cast", title = "Cast Bar", desc = "Your cast, channel and gather bar with spell icon, name and time left. Replaces the default cast bar." },
        { key = "targetcast", title = "Target Cast Bar", desc = "Enemy cast and channel bar with spell icon, name and time left." },
        { key = "pet", title = "Pet Info", desc = "Pet name, health and mana or focus. Hidden when you have no pet." },
        { key = "procglow", title = "Spell Activation Overlay", desc = "Spell alert icons near your character, glowing action buttons and HUD proc glow." },
        { key = "buffs", title = "Buffs & Procs", desc = module.generic and "Player and pet buffs and procs." or "Class buffs and procs, consumables, enchants, racials and trinkets." },
    }
    if module.classToken == "SHAMAN" then
        table.insert(groups, 4, { key = "totems", title = "Totem Bar", desc = "Shaman totem spells you know, one icon per totem type. Mana Tide Totem shows for Restoration." })
    end
    local cardH = rowH * #groups + 12
    local card = Card(page, y, cardH, M.card, width)
    for i, g in ipairs(groups) do
        local row = W.ToggleRow(card, {
            width = width - 28, height = rowH,
            title = g.title, desc = g.desc,
            on = GroupEnabled(g.key),
            onChange = function(on) module:SetGroupEnabled(g.key, on) end,
        })
        row:SetPoint("TOPLEFT", 8, -8 - (i - 1) * rowH)
    end
    y = y + cardH + 18

    if WA.SAO and WA.SAO:IsAvailable() then
        y = Heading(page, y, "Spell Activation Overlay", "Proc alerts and button glow", "Spell alert icons pop up near your character when a spell procs. Glowing buttons light up the matching button on your action bars, for example Revenge on a Protection Warrior. Both use the Spell Activation Overlay switch above.", width)
        local saoH = 64 * 3 + 60
        local saoCard = Card(page, y, saoH, M.card, width)
        local saoRows = {
            { title = "Spell alert icons", desc = "Big proc icons around your character. Move them with the Spell Activation Overlay anchor in edit mode.", on = WA.SAO:AlertEnabled(), onChange = function(on) WA.SAO:SetAlertEnabled(on) end },
            { title = "Glowing buttons", desc = "Glow the matching ability on your action bars when it procs or is ready to use.", on = WA.SAO:GlowEnabled(), onChange = function(on) WA.SAO:SetGlowEnabled(on) end },
            { title = "Spell alert sound", desc = "Play the proc sound when a spell alert shows.", on = WA.SAO:SoundEnabled(), onChange = function(on) WA.SAO:SetSoundEnabled(on) end },
        }
        for i, r in ipairs(saoRows) do
            local row = W.ToggleRow(saoCard, {
                width = width - 28, height = 64,
                title = r.title, desc = r.desc,
                on = r.on, onChange = r.onChange,
            })
            row:SetPoint("TOPLEFT", 8, -8 - (i - 1) * 64)
        end
        local saoBtn = W.Button(saoCard, "Open detailed overlay options", { height = 32, width = 240, fontSize = 12, onClick = function()
            if WA.Options then WA.Options:Close() end
            if WA.SAO then WA.SAO:OpenOptions() end
        end })
        saoBtn:SetPoint("BOTTOMLEFT", 18, 12)
        local saoHint = W.FS(saoCard, "body", 11.5, C.dim, "Per-spell alert and glow settings for your class.")
        saoHint:SetPoint("LEFT", saoBtn, "RIGHT", 12, 0)
        y = y + saoH + 18
    end

    y = Heading(page, y, "Resource bar", "Health and mana separately", "Show or hide the health bar and the resource bar (mana, energy, rage, focus) on their own. Rogues and Druid Cat Form show a combo point row with five pips and an N CP label above the bars. Druids see shapeshift lines and shifts left on the mana bar, plus a thin mana bar in forms.", width)
    local partCard = Card(page, y, 64 * 2 + 12, M.card, width)
    local partHealth = W.ToggleRow(partCard, {
        width = width - 28, height = 64,
        title = "Health bar", desc = "Green health bar with current and maximum health.",
        on = module:ResourcePart("health"),
        onChange = function(on) module:SetResourcePart("health", on) end,
    })
    partHealth:SetPoint("TOPLEFT", 8, -8)
    local partPower = W.ToggleRow(partCard, {
        width = width - 28, height = 64,
        title = "Mana / resource bar", desc = "Mana is blue, energy is yellow and rage is red. Druid mana bars show shapeshift cost lines and shifts left.",
        on = module:ResourcePart("power"),
        onChange = function(on) module:SetResourcePart("power", on) end,
    })
    partPower:SetPoint("TOPLEFT", 8, -8 - 64)
    y = y + 64 * 2 + 12 + 18

    y = Heading(page, y, "Swing timers", "Basic or with hints", "Pick what the ranged swing timer shows while Auto Shot or a wand Shoot counts down.", width)
    local swingCard = Card(page, y, 80, M.card, width)
    local curStyle = module:GetSwingStyle()
    local styles = {
        { key = "basic", label = "Basic", desc = "Bar and time only" },
        { key = "move", label = "Safe Move", desc = "Shows MOVE, then STOP in the last 0.5 s" },
        { key = "cast", label = "Cast Window", desc = "Shows CAST, then STOP in the last 0.5 s" },
    }
    for i, st in ipairs(styles) do
        local btn = W.Button(swingCard, st.label, { primary = curStyle == st.key, width = 190, height = 34, fontSize = 12, onClick = function()
            module:SetSwingStyle(st.key)
            WA:Print("Ranged swing timer style: " .. st.label .. " (" .. st.desc .. ").")
            if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
        end })
        btn:SetPoint("TOPLEFT", 18 + (i - 1) * 200, -14)
    end
    local swingHint = W.FS(swingCard, "body", 11, C.dim, "Melee and ranged swing bars use the game's PLAYER_SWING timer. STOP marks the last 0.5 s before Auto Shot or a wand Shoot fires.")
    swingHint:SetPoint("TOPLEFT", 18, -56)
    y = y + 80 + 18

    y = RenderMaxPreviewCard(page, y, width)

    y = Heading(page, y, "Actions", "Place, preview and edit", "Move anchors directly on screen, preview every tracker for 15 seconds, or edit bar spells.", width)
    local act = Card(page, y, 96, M.card, width)
    local edit = W.Button(act, "Edit layout", { primary = true, height = 36, icon = WA.Icons.edit, onClick = function()
        WA:StartEditMode()
    end })
    edit:SetPoint("LEFT", 18, 0)
    local test = W.Button(act, WA.profile.hud.test and "Stop test mode" or "Preview for 15 seconds", { height = 36, icon = WA.Icons.play, onClick = function()
        local on = not WA.profile.hud.test
        WA:SetTest(on)
        test:SetButtonText(on and "Stop test mode" or "Preview for 15 seconds")
    end })
    test:SetPoint("LEFT", edit, "RIGHT", 10, 0)
    local editor = W.Button(act, "Edit bars & spells", { height = 36, icon = WA.Icons.sliders, onClick = function()
        WA.Options:ShowPage("class-bars")
    end })
    editor:SetPoint("LEFT", test, "RIGHT", 10, 0)
    y = y + 96 + 18

    y = InfoPanel(page, y, "Consumables & Items row: tracks your bag items with counts, including potions, bandages, flasks, elixirs, food, water, runes, conjured items and class items. Add custom items in Bars & Spells. Buff auras from potions, food, scrolls, enchants, racials, trinkets and items you use are tracked on the Buffs & Procs bar.", width)
    return y
end

local function RenderLayout(page, width)
    width = width or 800
    local y = 2

    y = Heading(page, y, "Scale", "HUD scale", "Scales every WildAuras group around its anchor. Positions stay unchanged.", width)
    local scaleCard = Card(page, y, 76, M.card, width)
    local scaleRow = W.SliderRow(scaleCard, {
        width = width - 28, height = 68,
        title = "Global scale", desc = "Master scale for all HUD groups.",
        min = 0.7, max = 1.5, step = 0.05, value = WA:GetScale(),
        format = function(v) return string.format("%.2fx", v) end,
        onChange = function(v)
            WA.profile.hud.scale = v
            WA.Anchors:ApplyAll()
            R:RequestRefresh()
            if WA.Click then WA.Click:RequestRebuild() end
        end,
    })
    scaleRow:SetPoint("TOPLEFT", 8, -4)
    y = y + 76 + 18

    y = Heading(page, y, "Tooltips", "Bar tooltips", "Hover a spell or item icon on a bar to show its game tooltip. Turn this off to hide all bar tooltips.", width)
    local tipCard = Card(page, y, 64 + 12, M.card, width)
    local tipRow = W.ToggleRow(tipCard, {
        width = width - 28, height = 64,
        title = "Show tooltips on bars",
        desc = "Show the spell or item tooltip when you hover an icon on a bar.",
        on = module:BarTooltips(),
        onChange = function(on) module:SetBarTooltips(on) end,
    })
    tipRow:SetPoint("TOPLEFT", 8, -8)
    y = y + 64 + 12 + 18

    y = RenderMaxPreviewCard(page, y, width)

    y = Heading(page, y, "Bar direction", "Vertical or horizontal for each bar", "Pick the direction for every bar separately. Each bar updates right away.", width)
    local barDirs = {
        { key = "main", title = "Main Bar" },
        { key = "cooldown", title = "Cooldown Bar" },
        { key = "healing", title = "Healing Bar" },
        { key = "aspects", title = StanceInfo().label },
        { key = "buffs", title = "Buffs & Procs" },
        { key = "consumables", title = "Items & Consumables" },
    }
    if module.classToken == "SHAMAN" then
        table.insert(barDirs, 4, { key = "totems", title = "Totem Bar" })
    end
    local dirRowH = 58
    local dirCard = Card(page, y, dirRowH * #barDirs + 12, M.card, width)
    for i, d in ipairs(barDirs) do
        local row = W.ToggleRow(dirCard, {
            width = width - 28, height = dirRowH,
            title = d.title, desc = "On: icons stack top to bottom. Off: icons run left to right.",
            on = module:BarVertical(d.key),
            onChange = function(on) module:SetBarVertical(d.key, on) end,
        })
        row:SetPoint("TOPLEFT", 8, -8 - (i - 1) * dirRowH)
    end
    y = y + dirRowH * #barDirs + 12 + 18

    y = Heading(page, y, "Placement", "Edit anchors", "Open edit mode to drag every bar on a grid. Positions snap to 32 px and save automatically.", width)
    local act = Card(page, y, 92, M.card, width)
    local edit = W.Button(act, "Enter edit mode", { primary = true, height = 36, icon = WA.Icons.edit, onClick = function()
        WA:StartEditMode()
    end })
    edit:SetPoint("LEFT", 18, 0)
    local reset = W.Button(act, "Reset positions", { height = 36, icon = WA.Icons.reset, onClick = function()
        WA.Anchors:ResetPositions()
        WA:Print("HUD anchors reset to defaults.")
    end })
    reset:SetPoint("LEFT", edit, "RIGHT", 10, 0)
    local scaleHint = W.FS(act, "body", 11.5, C.dim, "A blue grid and snap guide are shown in edit mode.")
    scaleHint:SetPoint("RIGHT", -18, 0)
    y = y + 92 + 18

    local groupDefs = {
        { key = "main", title = "Main Bar", desc = "Class abilities or generic spellbook preset." },
        { key = "cooldown", title = "Cooldown Bar", desc = "All class cooldowns in one bar." },
        { key = "healing", title = "Healing Bar", desc = "Known healing spells for your class, in every form. Cooldown heals stay on the Cooldown Bar." },
        { key = "aspects", title = StanceInfo().label, desc = StanceInfo().desc },
        { key = "consumables", title = "Items & Consumables", desc = "Expanded tracked items and custom items, with bag counts." },
        { key = "ranged", title = module.classToken == "HUNTER" and "Ranged Shoot Bar" or "Ranged Swing Bar", desc = module.classToken == "HUNTER" and "Auto Shot icon and swing bar." or "Shoot (wand) icon and swing bar." },
        { key = "melee", title = "Melee Swing Timers", desc = "Main-hand and off-hand swing bars." },
        { key = "resource", title = "Mana & Health Bar", desc = "Health and class resource." },
        { key = "cast", title = "Cast Bar", desc = "Your cast, channel and gather bar. Replaces the default cast bar." },
        { key = "targetcast", title = "Target Cast Bar", desc = "Enemy cast and channel bar with icon and time left." },
        { key = "pet", title = "Pet Info", desc = "Pet name, health and mana or focus." },
        { key = "procglow", title = "Spell Activation Overlay", desc = "Spell alert icons, action button glow and HUD proc glow. The overlay widget has its own anchor." },
        { key = "buffs", title = "Buffs & Procs", desc = "Buff categories, including consumables and items." },
    }
    if module.classToken == "SHAMAN" then
        table.insert(groupDefs, 4, { key = "totems", title = "Totem Bar", desc = "Shaman totem spells, one icon per totem type." })
    end
    y = Heading(page, y, "Groups", "Visible groups", "Disabled groups stay configured but hide from the HUD and edit mode.", width)
    local groupRowH = 62
    local groupCard = Card(page, y, groupRowH * #groupDefs + 12, M.card, width)
    for i, g in ipairs(groupDefs) do
        local row = W.ToggleRow(groupCard, {
            width = width - 28, height = groupRowH,
            title = g.title, desc = g.desc,
            on = GroupEnabled(g.key),
            onChange = function(on) module:SetGroupEnabled(g.key, on) end,
        })
        row:SetPoint("TOPLEFT", 8, -8 - (i - 1) * groupRowH)
    end
    y = y + groupRowH * #groupDefs + 12 + 18

    if not module.generic then
        y = Heading(page, y, "Auras", "Buff categories", "Choose which aura categories the Buffs & Procs row tracks.", width)
        local buffDefs = data.buffs
        local buffRowH = 58
        local buffCard = Card(page, y, buffRowH * #buffDefs + 12, M.card, width)
        for i, cat in ipairs(buffDefs) do
            local desc
            if cat.auto then
                desc = (cat.auto == "target" and "Target debuffs" or "Player buffs") .. "  ·  automatic from known spells  ·  up to " .. (cat.max or 8) .. " icons"
            else
                desc = (cat.unit == "pet" and "Pet auras" or (cat.unit == "target" and "Target auras" or "Player buff auras")) .. "  ·  " .. #(cat.ids or {}) .. " tracked IDs  ·  up to " .. (cat.max or 8) .. " icons"
            end
            local row = W.ToggleRow(buffCard, {
                width = width - 28, height = buffRowH,
                title = cat.label,
                desc = desc,
                on = module:IsBuffCategoryEnabled(cat.key),
                onChange = function(on) module:SetBuffCategory(cat.key, on) end,
            })
            row:SetPoint("TOPLEFT", 8, -8 - (i - 1) * buffRowH)
        end
        y = y + buffRowH * #buffDefs + 12 + 8
    end

    local bstate = BuffSettings()
    local function MakeInput(parent, left, top, w)
        local eb = CreateFrame("EditBox", nil, parent)
        eb:SetSize(w, 28)
        eb:SetPoint("TOPLEFT", left, top)
        eb:SetAutoFocus(false)
        eb:SetFont(M.fonts.body, 12, "")
        eb:SetTextColor(W.Color(C.text))
        eb:SetTextInsets(10, 10, 0, 0)
        eb:SetMaxLetters(60)
        local ebg = eb:CreateTexture(nil, "BACKGROUND")
        ebg:SetAllPoints(eb)
        ebg:SetTexture(M.pillSoft)
        W.Slice(ebg, 10)
        eb:SetText("")
        return eb
    end

    y = Heading(page, y, "Custom auras", "Watched buffs & debuffs", "Track any buff on you or debuff on your target, even when it is not in your class pack. Add it by spell name or spell ID, then pick buff or debuff.", width)
    local watchCardH = 66 + #bstate.watched * 34
    local watchCard = Card(page, y, watchCardH, M.card, width)
    local watchEb = MakeInput(watchCard, 18, -14, 330)
    local function submitWatch(kind)
        local ok, msg = module:AddWatchedAura(watchEb:GetText() or "", kind)
        WA:Print(msg)
        if ok and WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
    end
    watchEb:SetScript("OnEnterPressed", function() submitWatch("buff") end)
    watchEb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    local watchBuffBtn = W.Button(watchCard, "Watch as buff", { primary = true, width = 124, height = 28, fontSize = 11, onClick = function() submitWatch("buff") end })
    watchBuffBtn:SetPoint("LEFT", watchEb, "RIGHT", 8, 0)
    local watchDebuffBtn = W.Button(watchCard, "Watch as debuff", { width = 132, height = 28, fontSize = 11, onClick = function() submitWatch("debuff") end })
    watchDebuffBtn:SetPoint("LEFT", watchBuffBtn, "RIGHT", 8, 0)
    for i, w in ipairs(bstate.watched) do
        local rowTop = -52 - (i - 1) * 34
        local txt = W.FS(watchCard, "body", 12, C.text, (w.kind == "debuff" and "Target debuff: " or "Player buff: ") .. tostring(w.name or w.value))
        txt:SetPoint("TOPLEFT", 22, rowTop - 6)
        local rm = W.Button(watchCard, "Remove", { width = 84, height = 24, fontSize = 11, danger = true, onClick = function()
            local ok, msg = module:RemoveWatchedAura(i)
            WA:Print(msg)
            if ok and WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
        end })
        rm:SetPoint("TOPRIGHT", -18, rowTop)
    end
    y = y + watchCardH + 16

    y = Heading(page, y, "Custom auras", "Hide single auras", "Hide one buff or debuff by name or spell ID without hiding its whole category. Works on the Buffs & Procs bar.", width)
    local hideCardH = 66 + #bstate.hiddenAuras * 34
    local hideCard = Card(page, y, hideCardH, M.card, width)
    local hideEb = MakeInput(hideCard, 18, -14, 330)
    local function submitHide()
        local ok, msg = module:AddHiddenAura(hideEb:GetText() or "")
        WA:Print(msg)
        if ok then hideEb:SetText(""); hideEb:ClearFocus(); if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end end
    end
    hideEb:SetScript("OnEnterPressed", function() submitHide() end)
    hideEb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    local hideBtn = W.Button(hideCard, "Hide aura", { primary = true, width = 110, height = 28, fontSize = 12, onClick = submitHide })
    hideBtn:SetPoint("LEFT", hideEb, "RIGHT", 8, 0)
    for i, v in ipairs(bstate.hiddenAuras) do
        local rowTop = -52 - (i - 1) * 34
        local shown = tonumber(v) and (U.SpellName(tonumber(v)) or tostring(v)) or tostring(v)
        local txt = W.FS(hideCard, "body", 12, C.text, "Hidden: " .. tostring(shown))
        txt:SetPoint("TOPLEFT", 22, rowTop - 6)
        local rm = W.Button(hideCard, "Show again", { width = 96, height = 24, fontSize = 11, onClick = function()
            local ok, msg = module:RemoveHiddenAura(i)
            WA:Print(msg)
            if ok and WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
        end })
        rm:SetPoint("TOPRIGHT", -18, rowTop)
    end
    y = y + hideCardH + 12
    return y
end

local function RenderClick(page, width)
    width = width or 800
    local y = 2
    y = Heading(page, y, "Master switch", "Click-to-cast", "Off by default. When enabled, clicking an ability icon casts that spell through a secure button, including during combat.", width)

    local master = Card(page, y, 104, M.cardHero, width)
    local row = W.ToggleRow(master, {
        width = width - 28, height = 92,
        title = "Enable click-to-cast",
        titleSize = 16,
        desc = WA:ClickEnabled() and "Click-to-cast is ON. Turn it off to use the HUD as display only." or "Click-to-cast is OFF (default). Turn it on to cast by clicking HUD icons.",
        on = WA:ClickEnabled(),
        onChange = function(on)
            WA:SetClickEnabled(on)
            if WA.Options then WA.Options:ShowPage("class-click") end
        end,
    })
    row:SetPoint("TOPLEFT", 8, -6)
    y = y + 104 + 16

    if WA:IsEditMode() then
        local notice = Card(page, y, 54, M.cardSoft, width)
        local t = W.FS(notice, "body", 12.5, C.gold, "Edit mode is open. Click overlays stay hidden until you finish edit mode.")
        t:SetPoint("LEFT", 18, 0)
        y = y + 54 + 16
    end

    y = Heading(page, y, "Clickable rows", "Which bars accept clicks", "Each bar has its own switch so you can click core abilities but not utility, or the other way around.", width)
    local clickRows = {
        { key = "main", title = "Main Bar clicks", desc = "Cast abilities by clicking their icons." },
        { key = "cooldown", title = "Cooldown Bar clicks", desc = "Cast utility abilities such as Feign Death and traps by clicking." },
        { key = "healing", title = "Healing Bar clicks", desc = "Cast healing spells by clicking their icons." },
        { key = "aspects", title = StanceInfo().label .. " clicks", desc = "Switch stances, forms, aspects or armor by clicking their icons." },
        { key = "ranged", title = "Ranged Bar clicks", desc = module.classToken == "HUNTER" and "Click Auto Shot to toggle ranged auto attack." or "Click Shoot to toggle wand auto attack." },
        { key = "consumables", title = "Item clicks", desc = "Use potions, bandages, conjured items and other consumables by clicking their icons." },
        { key = "pet", title = "Pet action clicks", desc = "Command your pet: Attack, Follow, Stay or Passive on the Pet Info bar." },
    }
    if module.classToken == "SHAMAN" then
        clickRows[#clickRows + 1] = { key = "totems", title = "Totem Bar clicks", desc = "Cast totems by clicking their icons." }
    end
    local clickCard = Card(page, y, #clickRows * 64 + 12, M.card, width)
    for i, def in ipairs(clickRows) do
        local r = W.ToggleRow(clickCard, {
            width = width - 28, height = 64,
            title = def.title, desc = def.desc,
            on = WA.profile.click[def.key] ~= false,
            onChange = function(on)
                WA.profile.click[def.key] = on
                if WA.Click then WA.Click:Refresh() end
            end,
        })
        r:SetPoint("TOPLEFT", 8, -8 - (i - 1) * 64)
        r:SetEnabled(WA:ClickEnabled())
    end
    y = y + #clickRows * 64 + 12 + 18

    y = Heading(page, y, "How it works", "Good to know", nil, width)
    local info = Card(page, y, 172, M.cardSoft, width)
    local bullets = {
        { "Secure buttons", "Clicks use protected action buttons, so they work in combat and respect the spell's normal cooldown and resource cost." },
        { "Automatic re-arm", "Buttons hide while edit mode or this window is open. They re-arm after you close it or leave combat." },
        { "Icon colors", "Blue tint means not enough resource. Red tint means the target is out of range." },
        { "Not clickable", "Buffs and procs are display only. Click settings apply to the spell bars." },
    }
    for i, b in ipairs(bullets) do
        local dot = info:CreateTexture(nil, "ARTWORK")
        dot:SetTexture(M.white)
        dot:SetSize(5, 5)
        dot:SetPoint("TOPLEFT", 20, -21 - (i - 1) * 38)
        dot:SetVertexColor(0.31, 0.71, 1, 1)
        local t = W.FS(info, "bodySemi", 12.5, C.text, b[1])
        t:SetPoint("TOPLEFT", 34, -14 - (i - 1) * 38)
        local d = W.FS(info, "body", 12, C.dim, b[2])
        d:SetPoint("TOPLEFT", 150, -14 - (i - 1) * 38)
        d:SetWidth(width - 180)
        d:SetWordWrap(true)
    end
    y = y + 172
    return y
end

local function RenderBarTextSection(page, y, width)
    y = Heading(page, y, "Bar look", "Bar text", "Turn the text on or off for each bar and pick its color. Text has a dark outline so it stays readable over the bar fill.", width)
    local rowH = 60
    local card = Card(page, y, rowH * #BAR_TEXT_DEFS + 12, M.card, width)
    for i, def in ipairs(BAR_TEXT_DEFS) do
        local row = CreateFrame("Frame", nil, card)
        row:SetSize(width - 28, rowH)
        row:SetPoint("TOPLEFT", 8, -6 - (i - 1) * rowH)
        local t = W.FS(row, "bodySemi", 14, C.text, def.label)
        t:SetPoint("TOPLEFT", 12, -11)
        local d = W.FS(row, "body", 12, C.dim, def.desc)
        d:SetPoint("TOPLEFT", 12, -30)
        local show = module:BarText(def.key)
        local sw = W.Toggle(row, {
            on = show, width = 54, height = 26,
            onChange = function(on) module:SetBarTextShow(def.key, on) end,
            tip = "Show text", tipDesc = "Hide or show the text on this bar.",
        })
        sw:SetPoint("RIGHT", -10, 0)
        local _, color = module:BarText(def.key)
        for ci, cdef in ipairs(BAR_TEXT_COLORS) do
            local swatch = CreateFrame("Button", nil, row)
            swatch:SetSize(22, 22)
            swatch:SetPoint("LEFT", 286 + (ci - 1) * 30, 0)
            local bg = swatch:CreateTexture(nil, "ARTWORK")
            bg:SetAllPoints(swatch)
            bg:SetTexture(M.white)
            bg:SetVertexColor(cdef[2][1], cdef[2][2], cdef[2][3], 1)
            local selected = math.abs(cdef[2][1] - color[1]) < 0.02
                and math.abs(cdef[2][2] - color[2]) < 0.02
                and math.abs(cdef[2][3] - color[3]) < 0.02
            local mark = swatch:CreateTexture(nil, "OVERLAY")
            mark:SetTexture(M.white)
            mark:SetSize(18, 3)
            mark:SetPoint("BOTTOM", swatch, "BOTTOM", 0, -4)
            mark:SetVertexColor(0.31, 0.71, 1, 1)
            mark:SetShown(selected)
            W.Tip(swatch, cdef[1], "Set the text color to " .. string.lower(cdef[1]) .. ".")
            swatch:SetScript("OnClick", function()
                module:SetBarTextColor(def.key, cdef[2])
                if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
            end)
        end
    end
    return y + rowH * #BAR_TEXT_DEFS + 12 + 18
end

local LOOK_SWATCHES = {
    { "Blue", { 0.25, 0.52, 0.95 } },
    { "Purple", { 0.56, 0.42, 0.95 } },
    { "Orange", { 0.95, 0.62, 0.25 } },
    { "Gold", { 0.96, 0.78, 0.42 } },
    { "Green", { 0.40, 0.87, 0.62 } },
    { "Red", { 0.78, 0.24, 0.24 } },
    { "White", { 0.92, 0.95, 1 } },
}

local function RefreshOptionsPage()
    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
end

local function LookPresetCard(page, y, width, desc, presets, current, onPick)
    local card = Card(page, y, 80, M.card, width)
    for i, p in ipairs(presets) do
        local col = (i - 1) % 6
        local row = math.floor((i - 1) / 6)
        local btn = W.Button(card, p.label, { primary = current == p.key, width = 112, height = 30, fontSize = 11, onClick = function()
            onPick(p.key)
            RefreshOptionsPage()
        end })
        btn:SetPoint("TOPLEFT", 14 + col * 120, -10 - row * 34)
        W.Tip(btn, p.label, p.desc)
    end
    local hint = W.FS(card, "body", 11, C.dim, desc)
    hint:SetPoint("TOPLEFT", 16, -52)
    return y + 80 + 16
end

local function LookSlidersCard(page, y, width, defs)
    local rowH = 64
    local card = Card(page, y, rowH * #defs + 12, M.card, width)
    for i, def in ipairs(defs) do
        local row = W.SliderRow(card, {
            width = width - 28, height = rowH,
            title = def.title, desc = def.desc,
            min = def.min, max = def.max, step = def.step, value = def.value,
            format = def.format, onChange = def.onChange,
        })
        row:SetPoint("TOPLEFT", 8, -6 - (i - 1) * rowH)
    end
    return y + rowH * #defs + 12 + 16
end

local function LookToggleCard(page, y, width, rows)
    local rowH = 58
    local card = Card(page, y, rowH * #rows + 12, M.card, width)
    for i, r in ipairs(rows) do
        local row = W.ToggleRow(card, { width = width - 28, height = rowH, title = r.title, desc = r.desc, on = r.on, onChange = r.onChange })
        row:SetPoint("TOPLEFT", 8, -6 - (i - 1) * rowH)
    end
    return y + rowH * #rows + 12 + 16
end

local function LookSwatchCard(page, y, width, rows)
    local rowH = 42
    local card = Card(page, y, rowH * #rows + 12, M.card, width)
    for i, def in ipairs(rows) do
        local row = CreateFrame("Frame", nil, card)
        row:SetSize(width - 28, rowH)
        row:SetPoint("TOPLEFT", 8, -6 - (i - 1) * rowH)
        local t = W.FS(row, "bodySemi", 12.5, C.text, def.label)
        t:SetPoint("LEFT", 12, 0)
        local cur = def.color or {}
        for ci, cdef in ipairs(LOOK_SWATCHES) do
            local swatch = CreateFrame("Button", nil, row)
            swatch:SetSize(22, 22)
            swatch:SetPoint("LEFT", 200 + (ci - 1) * 30, 0)
            local bg = swatch:CreateTexture(nil, "ARTWORK")
            bg:SetAllPoints(swatch)
            bg:SetTexture(M.white)
            bg:SetVertexColor(cdef[2][1], cdef[2][2], cdef[2][3], 1)
            local selected = math.abs(cdef[2][1] - (cur[1] or -1)) < 0.02
                and math.abs(cdef[2][2] - (cur[2] or -1)) < 0.02
                and math.abs(cdef[2][3] - (cur[3] or -1)) < 0.02
            local mark = swatch:CreateTexture(nil, "OVERLAY")
            mark:SetTexture(M.white)
            mark:SetSize(18, 3)
            mark:SetPoint("BOTTOM", swatch, "BOTTOM", 0, -4)
            mark:SetVertexColor(0.31, 71 / 100, 1, 1)
            mark:SetShown(selected)
            W.Tip(swatch, cdef[1], "Set " .. string.lower(def.label) .. " to " .. string.lower(cdef[1]) .. ".")
            swatch:SetScript("OnClick", function()
                def.onPick(cdef[2])
                RefreshOptionsPage()
            end)
        end
    end
    return y + rowH * #rows + 12 + 16
end

local function RenderCastLookSection(page, y, width, which)
    width = width or 800
    local cast = which == "cast"
    local presets = cast and CAST_PRESETS or TARGET_PRESETS
    local getStyle = cast and function() return module:GetCastStyle() end or function() return module:GetTargetStyle() end
    local getLook = cast and function() return module:CastLook() end or function() return module:TargetLook() end
    local setPreset = cast and function(k) module:SetCastPreset(k) end or function(k) module:SetTargetPreset(k) end
    local setOption = cast and function(k, v) module:SetCastOption(k, v) end or function(k, v) module:SetTargetOption(k, v) end
    local label = cast and "Cast bar" or "Target cast bar"
    y = Heading(page, y, cast and "Cast bar style" or "Target cast bar style", label .. " presets and shape",
        "Pick a preset or tune every part of the bar. Changes apply right away. Slim is the thin default; Classic and Bold are thicker for bigger screens.", width)
    y = LookPresetCard(page, y, width, "Presets change width, height, icon size, text size and fill opacity. Colors stay as you set them.", presets, getStyle(), setPreset)
    local look = getLook()
    y = LookToggleCard(page, y, width, {
        { title = "Show spell icon", desc = "Show or hide the spell icon inside the bar.", on = look.icon, onChange = function(on) setOption("icon", on) end },
    })
    y = LookSlidersCard(page, y, width, {
        { title = "Bar width", desc = "Width of the bar in pixels.", min = 160, max = 440, step = 10, value = look.width, format = function(v) return string.format("%.0f px", v) end, onChange = function(v) setOption("width", v) end },
        { title = "Bar height", desc = "Thickness of the bar. Lower is thinner.", min = cast and 10 or 8, max = 48, step = 1, value = look.height, format = function(v) return string.format("%.0f px", v) end, onChange = function(v) setOption("height", v) end },
        { title = "Icon size", desc = "Size of the spell icon.", min = 8, max = 40, step = 1, value = look.iconSize, format = function(v) return string.format("%.0f px", v) end, onChange = function(v) setOption("iconSize", v) end },
        { title = "Text size", desc = "Font size for the spell name and time left.", min = 8, max = 20, step = 0.5, value = look.textSize, format = function(v) return string.format("%.1f", v) end, onChange = function(v) setOption("textSize", v) end },
        { title = "Bar opacity", desc = "Overall opacity of the bar and its text.", min = 0.2, max = 1, step = 0.05, value = look.opacity, format = function(v) return string.format("%.0f%%", v * 100) end, onChange = function(v) setOption("opacity", v) end },
        { title = "Fill opacity", desc = "Opacity of the colored fill.", min = 0.1, max = 1, step = 0.05, value = look.fillAlpha, format = function(v) return string.format("%.0f%%", v * 100) end, onChange = function(v) setOption("fillAlpha", v) end },
        { title = "Background opacity", desc = "Opacity of the dark background.", min = 0, max = 1, step = 0.05, value = look.bgAlpha, format = function(v) return string.format("%.0f%%", v * 100) end, onChange = function(v) setOption("bgAlpha", v) end },
    })
    local colorRows = {
        { label = "Fill color", color = look.color, onPick = function(c) setOption("color", c) end },
        { label = cast and "Channel color" or "Channel color", color = look.channelColor, onPick = function(c) setOption("channelColor", c) end },
    }
    if not cast then
        colorRows[#colorRows + 1] = { label = "Uninterruptible color", color = look.uninterruptibleColor, onPick = function(c) setOption("uninterruptibleColor", c) end }
    end
    colorRows[#colorRows + 1] = { label = "Background color", color = look.bgColor, onPick = function(c) setOption("bgColor", c) end }
    y = LookSwatchCard(page, y, width, colorRows)
    return y
end

local function RenderSwingSection(page, y, width)
    width = width or 800
    y = Heading(page, y, "Swing timers", "Bars, hints and class helpers", "Turn each swing bar on or off and pick the hint style for ranged shots. Applies to Auto Shot and wand Shoot.", width)
    local rows = {}
    rows[#rows + 1] = { title = "Ranged swing timer", desc = "Hunter Auto Shot or wand Shoot. Shows range and the MOVE / CAST / STOP window.", on = GroupEnabled("ranged"), onChange = function(on) module:SetGroupEnabled("ranged", on) end }
    rows[#rows + 1] = { title = "Melee swing timer", desc = "Main-hand swing bar. At level 20 dual wield adds a second off-hand bar when you swing with it.", on = GroupEnabled("melee"), onChange = function(on) module:SetGroupEnabled("melee", on) end }
    rows[#rows + 1] = { title = "Off-hand swing bar", desc = "Show the off-hand melee bar when you dual wield. Turn off to keep only the main-hand bar.", on = module:SwingOpt("off"), onChange = function(on) module:SetSwingOpt("off", on) end }
    local cls = module.classToken
    if cls == "WARRIOR" then
        rows[#rows + 1] = { title = "Slam window", desc = "Red window at the end of the main-hand swing for Slam timing, with a SLAM tag.", on = module:SwingOpt("slam"), onChange = function(on) module:SetSwingOpt("slam", on) end }
        rows[#rows + 1] = { title = "Shield Block helper bar", desc = "Blue bar under the melee swing bars with the time left on Shield Block.", on = module:SwingOpt("shield"), onChange = function(on) module:SetSwingOpt("shield", on) end }
    elseif cls == "ROGUE" then
        rows[#rows + 1] = { title = "Slice & Dice helper bar", desc = "Yellow bar under the melee swing bars with the time left on Slice & Dice.", on = module:SwingOpt("slice"), onChange = function(on) module:SetSwingOpt("slice", on) end }
    end
    if cls == "WARRIOR" or cls == "DRUID" or cls == "HUNTER" then
        local qdesc
        if cls == "WARRIOR" then qdesc = "Color the melee bars when Heroic Strike or Cleave is queued."
        elseif cls == "DRUID" then qdesc = "Color the melee bars when Maul is queued."
        else qdesc = "Color the melee bars when Raptor Strike is queued." end
        rows[#rows + 1] = { title = "Queued attack color", desc = qdesc, on = module:SwingOpt("queue"), onChange = function(on) module:SetSwingOpt("queue", on) end }
    end
    local rowH = 58
    local card = Card(page, y, rowH * #rows + 12, M.card, width)
    for i, r in ipairs(rows) do
        local row = W.ToggleRow(card, { width = width - 28, height = rowH, title = r.title, desc = r.desc, on = r.on, onChange = r.onChange })
        row:SetPoint("TOPLEFT", 8, -8 - (i - 1) * rowH)
    end
    y = y + rowH * #rows + 12 + 16

    local styleCard = Card(page, y, 80, M.card, width)
    local curStyle = module:GetSwingStyle()
    local styles = {
        { key = "basic", label = "Basic", desc = "Bar and time only" },
        { key = "move", label = "Safe Move", desc = "Shows MOVE, then STOP in the last 0.5 s" },
        { key = "cast", label = "Cast Window", desc = "Shows CAST, then STOP in the last 0.5 s" },
    }
    for i, st in ipairs(styles) do
        local btn = W.Button(styleCard, st.label, { primary = curStyle == st.key, width = 190, height = 34, fontSize = 12, onClick = function()
            module:SetSwingStyle(st.key)
            WA:Print("Ranged swing timer style: " .. st.label .. " (" .. st.desc .. ").")
            if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
        end })
        btn:SetPoint("TOPLEFT", 18 + (i - 1) * 200, -14)
    end
    local hint = W.FS(styleCard, "body", 11, C.dim, "Style hints apply to the ranged bar for Hunters and wand classes (Mage, Priest, Warlock).")
    hint:SetPoint("TOPLEFT", 18, -56)
    y = y + 80 + 18

    local swingLook = module:SwingLook()
    y = LookPresetCard(page, y, width, "Presets set the width, bar heights, text size, icons and tags for all swing bars.", SWING_PRESETS, module:GetSwingPreset(), function(k) module:SetSwingPreset(k) end)
    y = LookSlidersCard(page, y, width, {
        { title = "Swing bar width", desc = "Width of the ranged, main-hand and off-hand bars.", min = 160, max = 360, step = 5, value = swingLook.width, format = function(v) return string.format("%.0f px", v) end, onChange = function(v) module:SetSwingOption("width", v) end },
        { title = "Ranged bar height", desc = "Height of the Auto Shot / Shoot bar.", min = 10, max = 40, step = 1, value = swingLook.rangedHeight, format = function(v) return string.format("%.0f px", v) end, onChange = function(v) module:SetSwingOption("rangedHeight", v) end },
        { title = "Main-hand bar height", desc = "Height of the main-hand melee bar.", min = 8, max = 32, step = 1, value = swingLook.mainHeight, format = function(v) return string.format("%.0f px", v) end, onChange = function(v) module:SetSwingOption("mainHeight", v) end },
        { title = "Off-hand bar height", desc = "Height of the off-hand melee bar when you dual wield.", min = 6, max = 24, step = 1, value = swingLook.offHeight, format = function(v) return string.format("%.0f px", v) end, onChange = function(v) module:SetSwingOption("offHeight", v) end },
        { title = "Swing text size", desc = "Font size for the timer, Ready, tags and hints.", min = 8, max = 18, step = 1, value = swingLook.textSize, format = function(v) return string.format("%.0f", v) end, onChange = function(v) module:SetSwingOption("textSize", v) end },
        { title = "STOP window", desc = "Length of the red STOP window at the end of a ranged swing.", min = 0.2, max = 1, step = 0.05, value = swingLook.stopWindow, format = function(v) return string.format("%.2f s", v) end, onChange = function(v) module:SetSwingOption("stopWindow", v) end },
        { title = "Bar opacity", desc = "Overall opacity of active swing bars.", min = 0.2, max = 1, step = 0.05, value = swingLook.opacity, format = function(v) return string.format("%.0f%%", v * 100) end, onChange = function(v) module:SetSwingOption("opacity", v) end },
        { title = "Ready opacity", desc = "Opacity of swing bars when the swing is ready.", min = 0.2, max = 1, step = 0.05, value = swingLook.readyAlpha, format = function(v) return string.format("%.0f%%", v * 100) end, onChange = function(v) module:SetSwingOption("readyAlpha", v) end },
    })
    y = LookToggleCard(page, y, width, {
        { title = "Show swing icons", desc = "Show the ranged shot icon and the equipped weapon icons inside the swing bars.", on = swingLook.icon, onChange = function(on) module:SetSwingOption("icon", on) end },
        { title = "Show tags & hints", desc = "Show MAIN, OFF, SHOT and the MOVE / CAST / SLAM / queued attack hints.", on = swingLook.tags, onChange = function(on) module:SetSwingOption("tags", on) end },
    })
    y = LookSwatchCard(page, y, width, {
        { label = "Swing bar color", color = swingLook.color, onPick = function(c) module:SetSwingOption("color", c) end },
    })
    return y
end

local function RenderBars(page, width)
    width = width or 800
    local y = 2
    y = Heading(page, y, "Bars", "Bars & Spells", "Turn bars on or off, add, remove or reorder abilities, pick the spell version a slot shows with < and >, set icon size and direction for each bar, and track items. Known castable class spells fill each Main Bar automatically. A spell owned by a specialized bar (Totem, Cooldown, Healing or Stance) is removed from the other automatic bars.", width)
    y = RenderCastLookSection(page, y, width, "cast")
    y = RenderCastLookSection(page, y, width, "target")
    y = RenderSwingSection(page, y, width)
    y = RenderBarTextSection(page, y, width)

    y = Heading(page, y, "Spell & ability bars", "Bar visibility", "Turn each spell bar on or off here. These switches match the group switches in Layout & Anchors and update the HUD right away.", width)
    local visRows = {
        { key = "main", title = "Main Bar", desc = "Your main class abilities. Warriors have a Main Bar for each stance and Druids for each form." },
        { key = "cooldown", title = "Cooldown Bar", desc = "Class cooldowns, defensive abilities, racials and utility." },
        { key = "healing", title = "Healing Bar", desc = "All known healing spells for your class, in every form." },
        { key = "aspects", title = StanceInfo().label, desc = StanceInfo().desc },
    }
    if module.classToken == "SHAMAN" then
        visRows[#visRows + 1] = { key = "totems", title = "Totem Bar", desc = "Shaman totems you know, one icon per totem type." }
    end
    local visRowH = 56
    local visCard = Card(page, y, visRowH * #visRows + 12, M.card, width)
    for i, v in ipairs(visRows) do
        local row = W.ToggleRow(visCard, {
            width = width - 28, height = visRowH,
            title = v.title, desc = v.desc,
            on = GroupEnabled(v.key),
            onChange = function(on)
                module:SetGroupEnabled(v.key, on)
                if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
            end,
        })
        row:SetPoint("TOPLEFT", 8, -8 - (i - 1) * visRowH)
    end
    y = y + visRowH * #visRows + 12 + 16

    y = Heading(page, y, "Spells on each bar", "Edit spells", "Use ^ and v on a row or drag rows to reorder. Use < and > on a row to pick which known spell version shows on that slot, for example Warlock curses or Mage Polymorph. Type a known spell name or ID and press Enter, or drag a spell from your spellbook onto a bar card. Green counts show how many icons are on screen now.", width)

    local function dropSpell(key)
        if not GetCursorInfo then return end
        local kind, a, b = GetCursorInfo()
        if kind ~= "spell" then return end
        local id = tonumber(b) or tonumber(a)
        if not id then return end
        if ClearCursor then pcall(ClearCursor) end
        local ok, msg = module:AddSpellByID(key, id)
        WA:Print(msg)
        if ok and WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
    end

    local variant = module.specKey == "survival" and "sv" or "bm"

    local editGroups = {}
    for _, key in ipairs(EDIT_GROUPS) do
        if key == "main" and not module.generic and module.classToken == "WARRIOR" then
            for _, mk in ipairs(WARRIOR_MAIN_KEYS) do editGroups[#editGroups + 1] = mk end
        elseif key == "main" and not module.generic and module.classToken == "DRUID" then
            for _, mk in ipairs(DRUID_MAIN_KEYS) do editGroups[#editGroups + 1] = mk end
        elseif key ~= "totems" or module.classToken == "SHAMAN" then
            editGroups[#editGroups + 1] = key
        end
    end
    for _, key in ipairs(editGroups) do
        local edits = Edits(key)
        local byName, names = {}, {}
        for _, def in ipairs(module:BaseDefs(key, variant)) do
            if not byName[def.name] then
                byName[def.name] = { name = def.name, id = def.spells[1], added = false }
                names[#names + 1] = def.name
            end
        end
        for _, a in ipairs(edits.added) do
            if not byName[a.name] then
                byName[a.name] = { name = a.name, id = a.id, added = true }
                names[#names + 1] = a.name
            end
        end
        local rows, used = {}, {}
        for _, n in ipairs(module:FullOrder(key)) do
            local r = byName[n]
            if r and not used[n] then
                used[n] = true
                rows[#rows + 1] = { name = r.name, id = r.id, added = r.added, removed = edits.removed[n] == true }
            end
        end
        for _, n in ipairs(names) do
            local r = byName[n]
            if r and not used[n] then
                used[n] = true
                rows[#rows + 1] = { name = r.name, id = r.id, added = r.added, removed = edits.removed[n] == true }
            end
        end
        local anyEdit = #edits.added > 0 or next(edits.removed) ~= nil or edits.order ~= nil or next(edits.choice) ~= nil
        local rowH = 36
        local cardH = 46 + math.max(1, #rows) * rowH + 78
        local card = Card(page, y, cardH, M.card, width)
        card:EnableMouse(true)
        card:SetScript("OnReceiveDrag", function() dropSpell(key) end)

        local title = W.FS(card, "displaySemi", 15, C.text, module:BarTitle(key))
        title:SetPoint("TOPLEFT", 18, -12)
        local barOn
        if MAIN_BAR_TITLES[key] then barOn = GroupEnabled("main") else barOn = GroupEnabled(key) end
        local shownNow = module:ScreenshownCount(key)
        local count = W.FS(card, "body", 10.5, barOn and (shownNow > 0 and C.green or C.gold) or C.red, tostring(#rows) .. " slots  ·  " .. tostring(shownNow) .. " shown" .. (barOn and "" or "  ·  bar OFF"))
        count:SetPoint("LEFT", title, "RIGHT", 10, 0)
        local function refreshAfter()
            if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
        end
        if anyEdit then
            local resetBtn = W.Button(card, "Reset bar", { width = 112, height = 24, fontSize = 11, icon = WA.Icons.reset, onClick = function()
                module:ResetBar(key)
                WA:Print(module:BarTitle(key) .. " reset to the default list.")
                refreshAfter()
            end })
            resetBtn:SetPoint("TOPRIGHT", card, "TOPRIGHT", -16, -10)
        end
        local scalePct = math.floor(module:BarScale(key) * 100 + 0.5)
        local sizeUp = W.Button(card, "+", { width = 30, height = 24, fontSize = 14, onClick = function()
            module:SetBarScale(key, 0.1)
            refreshAfter()
        end, tip = "Bigger icons", tipDesc = "Make icons on this bar bigger (maximum 160%)." })
        sizeUp:SetPoint("TOPRIGHT", card, "TOPRIGHT", -134, -10)
        local sizeReset = W.Button(card, tostring(scalePct) .. "%", { width = 64, height = 24, fontSize = 11, onClick = function()
            module:SetBarScale(key, 1 - module:BarScale(key))
            refreshAfter()
        end, tip = "Icon size", tipDesc = "Reset icons on this bar to 100%." })
        sizeReset:SetPoint("TOPRIGHT", card, "TOPRIGHT", -170, -10)
        local sizeDown = W.Button(card, "-", { width = 30, height = 24, fontSize = 14, onClick = function()
            module:SetBarScale(key, -0.1)
            refreshAfter()
        end, tip = "Smaller icons", tipDesc = "Make icons on this bar smaller (minimum 60%)." })
        sizeDown:SetPoint("TOPRIGHT", card, "TOPRIGHT", -240, -10)
        local dirBtn = W.Button(card, module:BarVertical(key) and "Vertical" or "Horizontal", { width = 86, height = 24, fontSize = 10.5, onClick = function()
            module:SetBarVertical(key, not module:BarVertical(key))
            refreshAfter()
        end, tip = "Bar direction", tipDesc = "Switch this bar between horizontal and vertical." })
        dirBtn:SetPoint("TOPRIGHT", card, "TOPRIGHT", -276, -10)
        if #rows == 0 then
            local empty = W.FS(card, "body", 12, C.dim, "No spells on this bar yet. Add one below or drop one from your spellbook.")
            empty:SetPoint("TOPLEFT", 20, -48)
        end

        for i, r in ipairs(rows) do
            local ry = -42 - (i - 1) * rowH
            local removed = r.removed
            local gkey, sname, isAdded = key, r.name, r.added
            local row = CreateFrame("Button", nil, card)
            row:SetSize(width - 32, rowH - 2)
            row:SetPoint("TOPLEFT", 16, ry)
            row._barRowName = r.name
            local rowBg = row:CreateTexture(nil, "BACKGROUND")
            rowBg:SetAllPoints(row)
            rowBg:SetTexture(M.pillSoft)
            W.Slice(rowBg, 10)
            rowBg:SetAlpha(0)
            row:SetScript("OnEnter", function(self)
                rowBg:SetAlpha(0.7)
                local d = WA.Options and WA.Options._barDrag
                if d and d.group == key and d.name ~= r.name then d.target = r.name end
            end)
            row:SetScript("OnLeave", function() rowBg:SetAlpha(0) end)
            row:SetScript("OnDragStart", function(self)
                if WA.Options then WA.Options._barDrag = { group = key, name = r.name } end
                self:SetAlpha(0.5)
            end)
            row:SetScript("OnDragStop", function(self)
                self:SetAlpha(1)
                local d = WA.Options and WA.Options._barDrag
                if WA.Options then WA.Options._barDrag = nil end
                if GetMouseFocus then
                    local focus = GetMouseFocus()
                    if focus and focus._barRowName and focus._barRowName ~= r.name then
                        if d and d.group == key then d.target = focus._barRowName end
                    end
                end
                if d and d.group == key and d.target and d.target ~= d.name then
                    module:MoveSlot(key, d.name, d.target)
                    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
                end
            end)
            row:RegisterForDrag("LeftButton")
            row:SetScript("OnReceiveDrag", function() dropSpell(key) end)

            local def = module:FindBarDef(gkey, r.name)
            local variants = def and module:AvailableSlotVariants(def)
            local currentVariant = (variants and #variants > 1) and module:CurrentSlotVariant(gkey, def) or nil
            local displayId = r.id
            if currentVariant and currentVariant.spells and currentVariant.spells[1] then displayId = currentVariant.spells[1] end
            local name = W.FS(row, "bodySemi", 13, removed and C.faint or C.text, r.name)
            name:SetPoint("LEFT", 14, 0)
            local idText = W.FS(row, "body", 11, C.faint, "#" .. tostring(displayId) .. (isAdded and "  ·  custom" or ((variants and #variants > 1) and ("  ·  " .. tostring(#variants) .. " versions") or "")))
            idText:SetPoint("LEFT", name, "RIGHT", 10, 0)

            local btn
            if removed then
                btn = W.Button(row, "Restore", { width = 92, height = 24, fontSize = 11, onClick = function()
                    module:RestoreSlot(gkey, sname)
                    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
                end })
            elseif isAdded then
                btn = W.Button(row, "Remove", { width = 92, height = 24, fontSize = 11, danger = true, onClick = function()
                    module:DeleteAdded(gkey, sname)
                    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
                end })
            else
                btn = W.Button(row, "Remove", { width = 92, height = 24, fontSize = 11, danger = true, onClick = function()
                    module:RemoveSlot(gkey, sname)
                    if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
                end })
            end
            if removed then
                btn:SetPoint("RIGHT", row, "RIGHT", -4, 0)
            else
                local downBtn = W.Button(row, "v", { width = 28, height = 24, fontSize = 12, onClick = function()
                    if module:MoveSlotStep(gkey, sname, 1) then
                        WA:Print("Moved " .. sname .. " down.")
                        if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
                    end
                end, tip = "Move down", tipDesc = "Move " .. sname .. " one slot later." })
                downBtn:SetPoint("RIGHT", row, "RIGHT", -4, 0)
                local upBtn = W.Button(row, "^", { width = 28, height = 24, fontSize = 12, onClick = function()
                    if module:MoveSlotStep(gkey, sname, -1) then
                        WA:Print("Moved " .. sname .. " up.")
                        if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
                    end
                end, tip = "Move up", tipDesc = "Move " .. sname .. " one slot earlier." })
                upBtn:SetPoint("RIGHT", downBtn, "LEFT", -6, 0)
                btn:SetPoint("RIGHT", upBtn, "LEFT", -6, 0)
                if variants and #variants > 1 then
                    local currentIndex = 1
                    for i, v in ipairs(variants) do
                        if currentVariant and v.key == currentVariant.key then currentIndex = i; break end
                    end
                    local nextVar = W.Button(row, ">", { width = 24, height = 24, fontSize = 12, onClick = function()
                        module:CycleSlotVariant(gkey, sname, 1)
                        if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
                    end, tip = "Next spell version", tipDesc = "Show the next known spell version on this slot." })
                    nextVar:SetPoint("RIGHT", btn, "LEFT", -8, 0)
                    local varLabel = W.FS(row, "bodySemi", 10.5, C.gold, tostring(currentIndex) .. "/" .. tostring(#variants) .. "  " .. tostring(module:SlotVariantLabel(currentVariant) or r.name))
                    varLabel:SetPoint("RIGHT", nextVar, "LEFT", -4, 0)
                    local prevVar = W.Button(row, "<", { width = 24, height = 24, fontSize = 12, onClick = function()
                        module:CycleSlotVariant(gkey, sname, -1)
                        if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
                    end, tip = "Previous spell version", tipDesc = "Show the previous known spell version on this slot." })
                    prevVar:SetPoint("RIGHT", varLabel, "LEFT", -4, 0)
                end
            end
        end

        -- drop target + add row
        local dropBtn = W.Button(card, "Drop spell here", { width = 150, height = 30, fontSize = 11.5, icon = WA.Icons.spell, onClick = function()
            WA:Print("Drag a spell from your spellbook and drop it on this card or button.")
        end })
        dropBtn:SetPoint("BOTTOMLEFT", 18, 12)
        dropBtn:SetScript("OnReceiveDrag", function() dropSpell(key) end)

        local eb = CreateFrame("EditBox", nil, card)
        eb:SetSize(250, 30)
        eb:SetPoint("BOTTOMLEFT", 180, 12)
        eb:SetAutoFocus(false)
        eb:SetFont(M.fonts.body, 12, "")
        eb:SetTextColor(W.Color(C.text))
        eb:SetTextInsets(12, 12, 0, 0)
        eb:SetMaxLetters(60)
        local ebBg = eb:CreateTexture(nil, "BACKGROUND")
        ebBg:SetAllPoints(eb)
        ebBg:SetTexture(M.pillSoft)
        W.Slice(ebBg, 10)
        eb:SetText("")
        local function submit()
            local ok, msg = module:AddSpell(key, eb:GetText() or "")
            WA:Print(msg)
            if ok then
                eb:SetText("")
                eb:ClearFocus()
                if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
            end
        end
        eb:SetScript("OnEnterPressed", function() submit() end)
        eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        local addBtn = W.Button(card, "Add to bar", { primary = true, width = 104, height = 30, fontSize = 12, onClick = submit })
        addBtn:SetPoint("LEFT", eb, "RIGHT", 10, 0)
        local hint = W.FS(card, "body", 11, C.dim, "Use ^ / v or drag rows to reorder. Use < / > to pick the spell version on a slot. Type a known spell name or ID and press Enter, or drag a spell from your spellbook here.")
        hint:SetPoint("BOTTOMLEFT", 20, 52)

        y = y + cardH + 16
    end

    local builtin = module:BuiltinItemLines()
    local config = EnsureItemConfig()
    local custom = config and config.custom or {}
    y = Heading(page, y, "Items & Consumables", "Tracked items & consumables", "The Items & Consumables bar tracks the built-in groups below for your class. A group shows when you carry that item, with the total bag count. Add extra items by name from the list or by full item ID.", width)
    local estLines = 0
    for _, line in ipairs(builtin) do estLines = estLines + math.max(1, math.ceil(#line / 105)) end
    local builtinEnd = 40 + estLines * 17 + #builtin * 2 + 8
    local manualTop = builtinEnd
    local inputTop = manualTop + 26
    local listTop = inputTop + 74
    local cardH = listTop + math.max(1, #custom) * 34 + 12
    local itemCard = Card(page, y, cardH, M.card, width)
    local builtTitle = W.FS(itemCard, "displaySemi", 15, C.text, "Built-in tracking for " .. tostring(module:ClassName()))
    builtTitle:SetPoint("TOPLEFT", 18, -12)
    local by = 40
    for _, line in ipairs(builtin) do
        local fs = W.FS(itemCard, "body", 11.5, C.dim, line)
        fs:SetPoint("TOPLEFT", 20, -by)
        fs:SetWidth(width - 44)
        fs:SetWordWrap(true)
        by = by + math.max(1, math.ceil(#line / 105)) * 17 + 2
    end
    local manualTitle = W.FS(itemCard, "bodySemi", 13, C.text, "Add a tracked item")
    manualTitle:SetPoint("TOPLEFT", 20, -manualTop)
    local itemEb = CreateFrame("EditBox", nil, itemCard)
    itemEb:SetSize(330, 30)
    itemEb:SetPoint("TOPLEFT", 20, -inputTop)
    itemEb:SetAutoFocus(false)
    itemEb:SetFont(M.fonts.body, 12, "")
    itemEb:SetTextColor(W.Color(C.text))
    itemEb:SetTextInsets(12, 12, 0, 0)
    itemEb:SetMaxLetters(60)
    local itemEbBg = itemEb:CreateTexture(nil, "BACKGROUND")
    itemEbBg:SetAllPoints(itemEb)
    itemEbBg:SetTexture(M.pillSoft)
    W.Slice(itemEbBg, 10)
    itemEb:SetText("")
    local function submitItem()
        local ok, msg = module:AddTrackedItem(itemEb:GetText() or "")
        WA:Print(msg)
        if ok then
            itemEb:SetText("")
            itemEb:ClearFocus()
            if WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
        end
    end
    itemEb:SetScript("OnEnterPressed", function() submitItem() end)
    itemEb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    local addItemBtn = W.Button(itemCard, "Add item", { primary = true, width = 104, height = 30, fontSize = 12, onClick = submitItem })
    addItemBtn:SetPoint("LEFT", itemEb, "RIGHT", 10, 0)
    local itemHint = W.FS(itemCard, "body", 11, C.dim, "Type a full item ID from the game, or a name from the list above. Custom items stay on the bar at 0 count so you can see when you run out.")
    itemHint:SetPoint("TOPLEFT", 20, -(inputTop + 38))
    itemHint:SetWidth(width - 44)
    itemHint:SetWordWrap(true)
    if #custom == 0 then
        local none = W.FS(itemCard, "body", 11.5, C.faint, "No custom tracked items yet.")
        none:SetPoint("TOPLEFT", 24, -listTop)
    else
        for i, e in ipairs(custom) do
            local rowY = listTop + (i - 1) * 34
            local rowText = W.FS(itemCard, "bodySemi", 12, C.text, "Custom: " .. tostring(e.name or "Item") .. "  (#" .. tostring(e.id) .. ")")
            rowText:SetPoint("TOPLEFT", 24, -rowY)
            local idx = i
            local rm = W.Button(itemCard, "Remove", { width = 84, height = 24, fontSize = 11, danger = true, onClick = function()
                local ok, msg = module:RemoveTrackedItem(idx)
                WA:Print(msg)
                if ok and WA.Options and WA.Options:IsOpen() then WA.Options:RefreshPage() end
            end })
            rm:SetPoint("TOPRIGHT", itemCard, "TOPRIGHT", -18, -rowY)
        end
    end
    y = y + cardH + 16

    y = InfoPanel(page, y, "Rows show the slot name and the spell ID of the chosen version. WildAuras uses your highest known rank even when that ID is a higher rank. Use < and > on a slot to pick which known spell version shows, for example a Warlock curse. Known castable class spells fill each Main Bar automatically; remove any you do not want and use ^ / v to reorder. Removed spells, custom additions, spell version choices, row order, icon size and direction are saved for this character only. Use Reset bar to restore a bar, or /wa reset to reset every bar. Warriors have a Main Bar for each stance and Druids for each form; the active stance or form bar shows live when you switch. Travel and Aquatic Form bars include your caster spells. Healing Bar always shows all known heals. A spell only appears on its highest-priority bar: Totem, then Cooldown, Healing, Stance and Main. Level 60 preview shows every preset slot.", width)
    return y
end

function module:ScreenshownCount(key)
    local n = 0
    local list
    if MAIN_BAR_TITLES[key] then
        local variant = MainVariantForKey(key)
        list = (module.mainLists and module.mainLists[variant]) or module[key]
    elseif key == "main" then
        list = module:ActiveMainList()
    else
        local lists = { cooldown = module.cooldownSlots, healing = module.healSlots, aspects = module.aspectSlots, totems = module.totemSlots, ranged = module.rangedSlots }
        list = lists[key]
    end
    for _, slot in ipairs(list or {}) do
        if slot.shown then n = n + 1 end
    end
    return n
end

module.pages = {
    { key = "class-overview", label = "Class HUD", title = "Class HUD", subtitle = "Class module overview, tracked groups and quick actions.", icon = WA.Icons["class"], render = RenderOverview },
    { key = "class-layout", label = "Layout & Anchors", title = "Layout & Anchors", subtitle = "Scale, place and preview each HUD group.", icon = WA.Icons.layout, render = RenderLayout },
    { key = "class-bars", label = "Bars & Spells", title = "Bars & Spells", subtitle = "Add or remove spells on every bar.", icon = WA.Icons.sliders, render = RenderBars },
    { key = "class-click", label = "Click to Cast", title = "Click to Cast", subtitle = "Display only by default. Enable clickable icons here.", icon = WA.Icons.click, render = RenderClick },
}
