local _, ns = ...

-- What to press while leveling, per class and spec, in order. Taken from the Icy Veins
-- WoW Forever leveling guides (icy-veins.com/wow-forever/<page>); the page is named above
-- each list. An entry is {spell, note, level=, talent=, with=, without=, from=, till=}:
--   spell    any rank's spell ID, or a list of IDs of which the first learned one is shown
--   note     key of a short condition (ns.L["CS_" .. note])
--   level    when it becomes available, only where the guide or the tooltip names it
--   talent   true if it comes from the talent tree
--   with     spell ID that has to be learned for this entry
--   without  spell ID that replaces this entry once it is learned
--   from     first character level at which a learned spell belongs here
--   till     character level from which it no longer does
-- "single" is the order to press; what only fits certain moments or runs by itself goes to "occasion".
local Data = {}
ns.CheatSheetData = Data

local ATTACK, SHOOT = 6603, 5019
local HEALTHSTONE = {11730, 11729, 5699, 6202, 6201}
local DEMON_ARMOR = {11735, 696}
local DEMONS_TANK = {697, 688}

local function join(...)
    local result = {}
    for index = 1, select("#", ...) do
        for _, entry in ipairs((select(index, ...))) do result[#result + 1] = entry end
    end
    return result
end

local HUNTER_AOE = {{2643, "MANY"}, {14317, "TRAP"}, {14295, "MANY3"}}
local HUNTER_BEFORE = {{14325, "ONCE"}, {883, "PET"}, {14320, "BUFF"}}
-- Arcane Shot shares its cooldown with Summon Hawk, and only two hawks can be out at once.
local ARCANE_AFTER_HAWKS, ARCANE = {14287, "TWO_HAWKS", with = 1293241}, {14287, "MUCH_MANA", without = 1293241}
local HUNTER_EMERGENCY = {{5384, "THREAT", level = 30}, {13544, "PETHEAL"}, {14273, "ESCAPE"}, {14311, "CC"}, {13809, "SLOW"}}
local HUNTER_SOON = {{5118, "TRAVEL", level = 20}}

local PALADIN_EMERGENCY = {{10310, "FULLHEAL", level = 10}, {1020, "IMMUNE", level = 34}, {5573, "LESS_DAMAGE"},
    {10278, "NO_MELEE", level = 10}, {10308, "STUN"}, {25292, "SELF_HEAL"}}

local WARLOCK_EMERGENCY = {{11700, "SELF_HEAL", level = 14}, {6215, "CC", level = 8}, {17926, "ESCAPE", level = 42},
    {17928, "FEAR_ALL", level = 40}, {HEALTHSTONE, "PREPARE"}}

local PRIEST_BEFORE = {{10938, "BUFF"}, {10952, "BUFF"}}
local PRIEST_EMERGENCY = {{10917, "FAST_HEAL"}, {25315, "OVER_TIME", level = 8}, {10890, "FEAR_ALL", level = 14},
    {10942, "THREAT", level = 8}}

local MAGE_EMERGENCY = {{10230, "ROOT"}, {1953, "ESCAPE", level = 20}, {12826, "CC"}, {10193, "ABSORB"},
    {11958, "IMMUNE", talent = true}, {12051, "MANA_BACK", level = 20}}

local SHAMAN_EMERGENCY = {{{10468, 25357}, "SELF_HEAL"}, {2484, "SLOW"}, {10428, "TOTEM_TANK"}}
local SHAMAN_SOON = {{2645, "TRAVEL", level = 20}}

local WARRIOR_BEFORE = {{25289, "BUFF"}, {2687, "RAGE_GAIN"}}
local WARRIOR_EMERGENCY = {{402927, "AFTER_KILL", level = 20}, {20230, "MELEE"}, {5246, "FEAR_ALL"}, {7373, "SLOW"},
    {71, "LESS_DAMAGE"}}

local ROGUE_BEFORE = {{1787, "STEALTH"}}
local ROGUE_EMERGENCY = {{5277, "LESS_DAMAGE"}, {1857, "ESCAPE", level = 22}, {2094, "CC", level = 34}, {8643, "STUN"},
    {11286, "CC"}}

local DRUID_BEFORE = {{9885, "BUFF"}, {9910, "BUFF"}}
local DRUID_EMERGENCY = {{9858, "FAST_HEAL"}, {25297, "BIG_HEAL"}}

Data.Lists = {
    HUNTER = {
        -- beast-mastery-hunter-leveling
        BEAST_MASTERY = {
            single = {{25295, "KEEP_UP"}, {1293241, "READY", level = 25, talent = true}, {20904, "READY"},
                ARCANE_AFTER_HAWKS, ARCANE},
            occasion = {{75, "ALONGSIDE"}, {14266, "MELEE"}, {19577, "STUN", talent = true}, {19574, "ELITES", talent = true}, {3045, "ELITES"}},
            aoe = HUNTER_AOE, before = HUNTER_BEFORE, emergency = HUNTER_EMERGENCY, soon = HUNTER_SOON,
        },
        -- marksmanship-hunter-leveling
        MARKSMANSHIP = {
            single = {{25295, "KEEP_UP"}, {7032, "PROC", level = 40, talent = true}, {20904, "READY"},
                {1293241, "READY", talent = true}, ARCANE_AFTER_HAWKS, ARCANE},
            occasion = {{75, "ALONGSIDE"}, {14266, "MELEE"}, {3045, "ELITES"}},
            aoe = HUNTER_AOE, before = HUNTER_BEFORE, emergency = HUNTER_EMERGENCY, soon = HUNTER_SOON,
        },
        -- survival-hunter-leveling
        SURVIVAL = {
            single = {{25295, "KEEP_UP"}, {14287, "READY"}, {14266, "MELEE"}, {14271, "READY"},
                {1317257, "READY", level = 30, talent = true}},
            occasion = {{75, "ALONGSIDE"}},
            aoe = {{2643, "MANY"}, {14317, "TRAP", level = 34}, {14295, "MANY3"}},
            before = HUNTER_BEFORE,
            emergency = join(HUNTER_EMERGENCY, {{14268, "SLOW", level = 12}, {5116, "SLOW"}}), soon = HUNTER_SOON,
        },
    },
    PALADIN = {
        -- retribution-paladin-leveling
        RETRIBUTION = {
            single = {{20308, "SEAL_FIRST"}, {{20920, 20293}, "SEAL", level = 20, talent = true}, {20271, "READY"}, {10333, "READY"},
                {24239, "EXECUTE", level = 44}},
            occasion = {{ATTACK, "AUTO"}, {20924, "MUCH_MANA", level = 20}, {10314, "UNDEAD", level = 20}},
            aoe = {{20924, "MANY", level = 20}, {10318, "UNDEAD", level = 50}},
            before = {{{20217, 25291}, "BUFF"}, {{10301, 10293}, "BUFF"}},
            emergency = join(PALADIN_EMERGENCY, {{20066, "CC", level = 30, talent = true}}),
            soon = {{20217, "BUFF", level = 20}},
        },
        -- holy-paladin-leveling
        HOLY = {
            single = {{{20293, 20349}, "SEAL"}, {20271, "READY"}, {10333, "READY"}},
            occasion = {{ATTACK, "AUTO"}, {10314, "UNDEAD"}},
            aoe = {{20924, "MANY"}, {1310911, "READY", level = 40, talent = true}},
            before = {{{20217, 25290, 25291}, "BUFF"}, {{10293, 10301}, "BUFF"}},
            emergency = join({{19943, "FAST_HEAL"}, {20930, "INSTANT_HEAL", level = 30, talent = true}}, PALADIN_EMERGENCY, {{1044, "FREEDOM"}}),
        },
        -- protection-paladin-leveling
        PROTECTION = {
            single = {{1311649, "SEAL", level = 10}, {20271, "READY"}, {10333, "READY"}},
            occasion = {{ATTACK, "AUTO"}, {20924, "MUCH_MANA"}, {10314, "UNDEAD"}, {1310994, "TAUNT", talent = true}},
            aoe = {{20924, "MANY"}},
            before = {{{10301, 10293}, "BUFF"}, {{20217, 25291}, "BUFF"}},
            emergency = PALADIN_EMERGENCY,
        },
    },
    WARLOCK = {
        -- affliction-warlock-leveling
        AFFLICTION = {
            single = {{25307, "OPEN"}, {{440892, 11708}, "ONE_CURSE", level = 20}, {11713, "KEEP_UP", level = 8},
                {25311, "KEEP_UP", level = 4}, {18881, "KEEP_UP", level = 30, talent = true},
                {1316697, "READY", level = 40, talent = true}, {SHOOT, "SAVE_MANA"}},
            occasion = {{25309, "MUCH_MANA"}, {11700, "HURT", level = 14}, {11689, "LOW_MANA", level = 6}},
            aoe = {{11713, "EACH"}, {25311, "EACH"}, {11678, "MANY3", level = 20}, {11684, "MANY3", level = 30}},
            before = {{DEMON_ARMOR, "BUFF", level = 20}, {DEMONS_TANK, "PET", level = 10}},
            emergency = WARLOCK_EMERGENCY,
        },
        -- demonology-warlock-leveling
        DEMONOLOGY = {
            single = {{25307, "OPEN", till = 25}, {17923, "READY", from = 25}, {440892, "ONE_CURSE", level = 20},
                {11713, "KEEP_UP", level = 8}, {25311, "KEEP_UP", level = 4}, {SHOOT, "SAVE_MANA"}},
            occasion = {{25309, "MUCH_MANA"}, {11695, "PET_HEAL", level = 12}, {11700, "HURT", level = 14}, {11689, "LOW_MANA", level = 6}},
            aoe = {{25311, "EACH"}, {11713, "EACH"}, {17923, "MANY"}, {11678, "MANY3", level = 20}, {11684, "MANY3", level = 30}},
            before = {{DEMON_ARMOR, "BUFF", level = 20}, {{712, 697, 688}, "PET"}, {19028, "BUFF", level = 30, talent = true}},
            emergency = join(WARLOCK_EMERGENCY, {{18708, "NEW_PET", level = 28, talent = true}}),
        },
        -- destruction-warlock-leveling
        DESTRUCTION = {
            single = {{440892, "ONE_CURSE", level = 20}, {25307, "OPEN", without = 412758}, {25309, "KEEP_UP"},
                {11713, "KEEP_UP", level = 8}, {18932, "READY", level = 25, talent = true}, {412758, "FILLER", level = 40, talent = true},
                {18871, "FINISH", level = 20, talent = true}, {SHOOT, "SAVE_MANA"}},
            occasion = {{11700, "HURT", level = 14}, {11689, "LOW_MANA", level = 6}},
            aoe = {{1225228, "SECOND", level = 33, talent = true}, {25309, "EACH"}, {11678, "MANY3", level = 20}, {11684, "MANY3", level = 30}},
            before = {{DEMON_ARMOR, "BUFF", level = 20}, {DEMONS_TANK, "PET", level = 10}},
            emergency = WARLOCK_EMERGENCY,
        },
    },
    PRIEST = {
        -- discipline-priest-leveling
        DISCIPLINE = {
            single = {{10901, "SHIELD_FIRST"}, {15261, "OPEN", level = 20}, {10934, "APPROACH"},
                {402174, "READY", level = 30, talent = true}, {10947, "READY"}, {10894, "KEEP_UP"}, {SHOOT, "SAVE_MANA"}},
            aoe = {}, before = PRIEST_BEFORE, emergency = PRIEST_EMERGENCY,
        },
        -- holy-priest-leveling
        HOLY = {
            single = {{10901, "SHIELD_FIRST"}, {15261, "OPEN", level = 20}, {10934, "APPROACH"}, {10947, "READY"},
                {10894, "KEEP_UP"}, {SHOOT, "SAVE_MANA"}},
            aoe = {{27801, "PROC", level = 20, talent = true}}, before = PRIEST_BEFORE,
            emergency = join(PRIEST_EMERGENCY, {{25316, "GROUP_HEAL", level = 30}}),
        },
        -- shadow-priest-leveling
        SHADOW = {
            single = {{10901, "SHIELD_FIRST"}, {10934, "OPEN", without = 18807}, {10947, "READY"}, {10894, "KEEP_UP"},
                {19280, "READY"}, {18807, "FILLER", level = 20, talent = true}, {SHOOT, "SAVE_MANA"}},
            occasion = {{1309636, "FINISH", level = 56}},
            aoe = {{10894, "EACH"}}, before = join(PRIEST_BEFORE, {{15473, "BUFF", level = 40, talent = true}}),
            emergency = PRIEST_EMERGENCY,
        },
    },
    MAGE = {
        -- frost-mage-leveling
        FROST = {
            single = {{25304, "FILLER"}, {400640, "FROZEN", talent = true}, {10199, "FINISH"}, {SHOOT, "SAVE_MANA"}},
            occasion = {{10161, "CLOSE", level = 26}},
            aoe = {{10230, "ROOT"}, {10161, "CLOSE", level = 26}, {10187, "MANY3"}, {10202, "CLOSE", level = 14}, {12472, "RESET", talent = true}},
            before = {{10157, "BUFF"}, {{10220, 7301}, "BUFF"}, {13033, "ABSORB", level = 40, talent = true}},
            emergency = MAGE_EMERGENCY,
        },
        -- fire-mage-leveling
        FIRE = {
            single = {{401502, "OPEN", level = 40}, {18809, "OPEN", level = 20, talent = true},
                {25306, "FILLER", without = 10207}, {400574, "READY"}, {25345, "PROC"}, {10199, "READY"}, {10207, "FILLER"},
                {SHOOT, "SAVE_MANA"}},
            aoe = {{10230, "ROOT"}, {10216, "MANY3"}, {13021, "CLOSE", talent = true}, {10161, "CLOSE"}, {10202, "CLOSE", level = 14}},
            before = {{10157, "BUFF"}, {{10220, 7301}, "BUFF"}},
            emergency = MAGE_EMERGENCY,
        },
        -- arcane-mage-leveling
        ARCANE = {
            single = {{25304, "OPEN", with = 400574}, {25304, "FILLER", without = 400574}, {1326079, "READY", level = 25, talent = true},
                {400574, "FILLER", level = 20, talent = true}, {25345, "PROC"}, {10199, "FINISH"}, {SHOOT, "SAVE_MANA"}},
            aoe = {{10230, "ROOT"}, {10161, "CLOSE"}, {10202, "CLOSE", level = 14}, {10187, "MANY3"}, {10216, "MANY3"}},
            before = {{10157, "BUFF"}, {{22783, 10220, 7301}, "BUFF"}},
            emergency = MAGE_EMERGENCY,
        },
    },
    SHAMAN = {
        -- enhancement-shaman-leveling
        ENHANCEMENT = {
            single = {{15208, "RANGED"}, {17364, "READY", level = 25, talent = true}, {10414, "READY"}},
            occasion = {{ATTACK, "AUTO"}, {15208, "MAELSTROM", from = 35}, {29228, "GROUP_TURNS"}, {8349, "FIRE_TOTEM", level = 12}},
            aoe = {{{10587, 10438}, "TOTEM"}, {8349, "FIRE_TOTEM", level = 12}, {29228, "EACH"}},
            before = {{{16362, 16316}, "WEAPON", level = 30}, {{408510, 10432}, "BUFF"}},
            emergency = SHAMAN_EMERGENCY, soon = SHAMAN_SOON,
        },
        -- elemental-shaman-leveling
        ELEMENTAL = {
            single = {{29228, "KEEP_UP"}, {15208, "FILLER"}},
            occasion = {{16166, "ELITES", level = 40, talent = true}, {ATTACK, "FINISH"}, {10414, "INTERRUPT"}},
            aoe = {{10605, "MANY", level = 32}, {8349, "FIRE_TOTEM", level = 12}, {{10587, 10438}, "TOTEM"}},
            before = {{{408510, 10432}, "BUFF"}, {16316, "WEAPON"}},
            emergency = join(SHAMAN_EMERGENCY, {{10473, "SLOW"}, {8177, "ABSORB_SPELL"}}), soon = SHAMAN_SOON,
        },
        -- restoration-shaman-leveling
        RESTORATION = {
            single = {{29228, "KEEP_UP"}, {15208, "FILLER"}},
            occasion = {{ATTACK, "AUTO"}, {10414, "INTERRUPT"}},
            aoe = {{10605, "MANY", level = 32}, {8349, "FIRE_TOTEM", level = 12}, {{10587, 10438}, "TOTEM"}},
            before = {{{408510, 10432}, "BUFF", level = 20, talent = true}},
            emergency = join({{1239243, "FAST_HEAL", level = 40, talent = true}}, SHAMAN_EMERGENCY,
                {{10623, "GROUP_HEAL", level = 40}, {16188, "INSTANT_HEAL", talent = true}, {17359, "MANA_BACK", talent = true}}),
            soon = SHAMAN_SOON,
        },
    },
    WARRIOR = {
        -- arms-warrior-leveling
        ARMS = {
            single = {{11578, "OPEN"}, {11556, "ONCE"}, {11574, "KEEP_UP"}, {1310222, "READY", level = 25, talent = true},
                {11585, "DODGED"}, {21553, "READY", level = 40, talent = true}, {11605, "FILLER", level = 20},
                {20662, "EXECUTE"}, {25286, "MUCH_RAGE"}},
            occasion = {{11597, "TOUGH"}},
            aoe = {{12292, "READY", level = 30, talent = true}, {11581, "MANY"}, {1680, "READY", level = 36}, {20569, "MUCH_RAGE"}},
            before = WARRIOR_BEFORE, emergency = WARRIOR_EMERGENCY,
        },
        -- fury-warrior-leveling
        FURY = {
            single = {{11578, "OPEN"}, {11556, "ONCE"}, {1680, "READY", level = 36},
                {23894, "READY", level = 40, talent = true}, {20662, "EXECUTE"}, {11585, "DODGED", without = 1680},
                {11574, "KEEP_UP", without = 1680}, {25286, "MUCH_RAGE"}},
            occasion = {{12328, "TOUGH", level = 30, talent = true}, {1329555, "RAGE_GAIN", level = 34, talent = true},
                {18499, "READY", level = 30}, {11597, "TOUGH"}},
            aoe = {{11556, "ONCE"}, {1680, "READY", level = 36}, {11581, "MANY", without = 1680}, {20569, "MUCH_RAGE"}},
            before = WARRIOR_BEFORE, emergency = WARRIOR_EMERGENCY,
        },
        -- protection-warrior-leveling
        PROTECTION = {
            single = {{11578, "OPEN"}, {2565, "READY"}, {25288, "BLOCKED", level = 14}, {23925, "READY", level = 40, talent = true},
                {11581, "READY"}, {11556, "ONCE"}, {11574, "KEEP_UP"}, {11597, "STACK"}, {25286, "MUCH_RAGE"}},
            aoe = {{11581, "MANY"}, {11556, "ONCE"}, {25288, "BLOCKED", level = 14}, {11597, "EACH"}, {20569, "MUCH_RAGE"}},
            before = WARRIOR_BEFORE,
            emergency = {{402927, "AFTER_KILL", level = 20}, {871, "LESS_DAMAGE"}, {12975, "MORE_HEALTH", level = 23, talent = true},
                {1161, "TAUNT"}, {12809, "STUN", level = 33, talent = true}},
        },
    },
    ROGUE = {
        -- combat-rogue-leveling
        COMBAT = {
            single = {{{1833, 11290}, "FROM_STEALTH", level = 26}, {14251, "PROC", level = 20, talent = true}, {11294, "BUILD"},
                {6774, "KEEP_UP"}, {31016, "COMBO"}},
            aoe = {{13877, "READY", level = 30, talent = true}}, before = ROGUE_BEFORE, emergency = ROGUE_EMERGENCY,
        },
        -- assassination-rogue-leveling
        ASSASSINATION = {
            single = {{{1833, 11290}, "FROM_STEALTH", level = 26}, {399956, "BUILD", level = 40, talent = true},
                {25300, "BEHIND", without = 399956}, {11294, "BUILD", without = 399956}, {6774, "KEEP_UP"}, {31016, "COMBO"}},
            aoe = {}, before = ROGUE_BEFORE, emergency = ROGUE_EMERGENCY,
        },
        -- subtlety-rogue-leveling
        SUBTLETY = {
            single = {{11290, "FROM_STEALTH"}, {1329549, "READY", level = 24}, {14278, "READY", talent = true},
                {16511, "BUILD", level = 30, talent = true}, {25300, "BEHIND", without = 16511}, {11294, "BUILD", without = 16511},
                {11275, "COMBO"}, {1316709, "READY", level = 40, talent = true}, {6774, "KEEP_UP"}, {31016, "COMBO"}},
            aoe = {}, before = ROGUE_BEFORE,
            emergency = join(ROGUE_EMERGENCY, {{14185, "RESET", talent = true}, {11297, "CC"}}),
        },
    },
    DRUID = {
        -- feral-druid-leveling
        FERAL = {
            single = {{9835, "RANGED", without = 768}, {9912, "FILLER", without = 5487}, {5229, "BEAR", without = 768},
                {{9867, 9830}, "CAT_STEALTH"}, {9907, "ONCE"}, {414644, "BEAR", level = 25, talent = true, without = 768},
                {9881, "BEAR", without = 768}, {9904, "CAT_KEEP"}, {9850, "CAT_BUILD"}, {{31018, 9896}, "CAT_COMBO"}},
            occasion = {{9830, "CAT_BEHIND"}, {1322605, "CAT_ENERGY", level = 40, talent = true}, {407995, "BEAR", level = 40, talent = true},
                {414644, "BEAR", talent = true, with = 768}, {9881, "BEAR", with = 768}},
            aoe = {{9898, "BEAR"}, {9908, "BEAR"}},
            before = DRUID_BEFORE,
            emergency = join(DRUID_EMERGENCY, {{8983, "BEAR_STUN"}}),
            soon = {{5487, "BEAR", level = 10}, {768, "CAT", level = 20}, {783, "TRAVEL", level = 30}, {9634, "BEAR", level = 40}},
        },
        -- balance-druid-leveling
        BALANCE = {
            single = {{9835, "KEEP_UP"}, {24977, "KEEP_UP", level = 25, talent = true}, {9912, "FILLER"}, {25298, "ECLIPSE"}},
            aoe = {{9835, "EACH"}, {24977, "EACH", level = 25, talent = true}, {17402, "MANY3", level = 40}},
            before = join(DRUID_BEFORE, {{25299, "OVER_TIME"}}),
            emergency = join(DRUID_EMERGENCY, {{22812, "LESS_DAMAGE"}, {17329, "ROOT"}, {9853, "ROOT"}, {18658, "CC_BEAST"}}),
            soon = {{783, "TRAVEL", level = 30}},
        },
        -- restoration-druid-leveling
        RESTORATION = {
            single = {{9835, "KEEP_UP"}, {24977, "KEEP_UP", level = 25, talent = true}, {9912, "FILLER"}},
            aoe = {{9835, "EACH"}, {24977, "EACH", level = 25, talent = true}},
            before = DRUID_BEFORE,
            emergency = join({{18562, "INSTANT_HEAL", talent = true}}, DRUID_EMERGENCY, {{29166, "MANA_BACK", level = 40}, {9853, "ROOT"}}),
            soon = {{783, "TRAVEL", level = 30}},
        },
    },
}

function Data.For(class, spec)
    return Data.Lists[class] and Data.Lists[class][spec] or nil
end
