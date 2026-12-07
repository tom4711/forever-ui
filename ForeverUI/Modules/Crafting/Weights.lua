local _, ns = ...

-- Stat weights per class and spec, derived from the Icy Veins WoW Forever
-- leveling guides. Each list is ordered by priority; every entry is a rank and
-- may hold several stats that share it. Rank 1 weighs 1.0, each further rank
-- 0.2 less, never below 0.2. Stats a guide does not name weigh 0.
local Weights = {}
ns.CraftWeights = Weights

local STR, AGI = "ITEM_MOD_STRENGTH_SHORT", "ITEM_MOD_AGILITY_SHORT"
local STA, INT = "ITEM_MOD_STAMINA_SHORT", "ITEM_MOD_INTELLECT_SHORT"
local SPI = "ITEM_MOD_SPIRIT_SHORT"
local HIT, CRIT = "ITEM_MOD_HIT_RATING_SHORT", "ITEM_MOD_CRIT_RATING_SHORT"
local SP, HEAL = "ITEM_MOD_SPELL_POWER_SHORT", "ITEM_MOD_SPELL_HEALING_DONE_SHORT"
local MP5, AP = "ITEM_MOD_MANA_REGENERATION_SHORT", "ITEM_MOD_ATTACK_POWER_SHORT"
local EXP, HASTE = "ITEM_MOD_EXPERTISE_RATING_SHORT", "ITEM_MOD_HASTE_RATING_SHORT"
local BLOCK, DEF = "ITEM_MOD_BLOCK_RATING_SHORT", "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT"
local RAP = "ITEM_MOD_RANGED_ATTACK_POWER_SHORT"
local ARMOR = "RESISTANCE0_NAME"
local DPS = "WEAPON_DPS"

Weights.ARMOR_WEIGHT = 0.02
Weights.ARMOR_KEY = ARMOR
local NO_MANA = {WARRIOR = true, ROGUE = true}
local MANA_STATS = {INT, SPI, MP5}
local WAND_CLASSES = {PRIEST = true, MAGE = true, WARLOCK = true}
-- Classic rule: 2 attack power per point of this stat (hunters: ranged attack power
-- from agility). Where a guide leaves attack power out, it weighs half that stat.
local AP_FROM = {HUNTER = AGI, ROGUE = AGI, SHAMAN = STR, WARRIOR = STR, PALADIN = STR, DRUID = STR}

Weights.Specs = {
    -- Leveling default: the spec of the built-in talent recommendation.
    HUNTER = {tabs = {"BEAST_MASTERY", "MARKSMANSHIP", "SURVIVAL"}, default = "BEAST_MASTERY"},
    PALADIN = {tabs = {"HOLY", "PROTECTION", "RETRIBUTION"}, default = "RETRIBUTION"},
    WARLOCK = {tabs = {"AFFLICTION", "DEMONOLOGY", "DESTRUCTION"}, default = "AFFLICTION"},
    PRIEST = {tabs = {"DISCIPLINE", "HOLY", "SHADOW"}, default = "DISCIPLINE"},
    MAGE = {tabs = {"ARCANE", "FIRE", "FROST"}, default = "FROST"},
    SHAMAN = {tabs = {"ELEMENTAL", "ENHANCEMENT", "RESTORATION"}, default = "ENHANCEMENT"},
    -- Leveling default: the spec the Icy Veins leveling guide recommends.
    WARRIOR = {tabs = {"ARMS", "FURY", "PROTECTION"}, default = "FURY"},
    ROGUE = {tabs = {"ASSASSINATION", "COMBAT", "SUBTLETY"}, default = "COMBAT"},
    -- The druid guide recommends Balance or Feral; Feral is used because its
    -- page could be read.
    DRUID = {tabs = {"BALANCE", "FERAL", "RESTORATION"}, default = "FERAL"},
}

-- Each entry is a list of ranks; each rank is a list of stat keys.
local FERAL = {{DPS}, {HIT, EXP}, {CRIT}, {AGI}, {STR, AP}, {STA}} -- feral-druid-leveling
local LISTS = {
    HUNTER = {
        -- https://www.icy-veins.com/wow-forever/beast-mastery-hunter-leveling
        BEAST_MASTERY = {{DPS}, {HIT}, {AGI}, {CRIT}, {INT}, {SPI}, {STA}},
        -- https://www.icy-veins.com/wow-forever/marksmanship-hunter-leveling
        MARKSMANSHIP = {{DPS}, {HIT}, {AGI}, {CRIT}, {INT}, {SPI}, {STA}},
        -- https://www.icy-veins.com/wow-forever/survival-hunter-leveling
        SURVIVAL = {{DPS, AGI}, {CRIT}, {INT}, {SPI}, {STA}},
    },
    PALADIN = {
        -- https://www.icy-veins.com/wow-forever/holy-paladin-leveling
        HOLY = {{HEAL}, {INT}, {MP5}, {CRIT}, {HASTE}, {SPI}},
        -- https://www.icy-veins.com/wow-forever/protection-paladin-leveling
        -- (armor holds rank 7 in the guide; it always weighs 0.02 here)
        PROTECTION = {{STA}, {SP}, {STR}, {BLOCK}, {HIT}, {DEF}, {ARMOR}, {INT}, {AGI}},
        -- https://www.icy-veins.com/wow-forever/retribution-paladin-leveling
        RETRIBUTION = {{DPS}, {HIT, EXP}, {SP}, {INT}, {CRIT}, {STR, AP}, {AGI}},
    },
    WARLOCK = {
        -- https://www.icy-veins.com/wow-forever/affliction-warlock-leveling
        AFFLICTION = {{SP}, {CRIT}, {HIT}, {INT, STA}, {SPI}},
        -- https://www.icy-veins.com/wow-forever/demonology-warlock-leveling
        -- (guide gives no ranking; the order of its stat section is used)
        DEMONOLOGY = {{SP}, {CRIT}, {HIT}, {INT, STA}, {SPI}},
        -- https://www.icy-veins.com/wow-forever/destruction-warlock-leveling
        -- (guide gives no ranking; the order of its stat section is used)
        DESTRUCTION = {{SP}, {HIT}, {CRIT}, {INT, STA}, {SPI}},
    },
    PRIEST = {
        -- https://www.icy-veins.com/wow-forever/discipline-priest-leveling
        DISCIPLINE = {{HEAL}, {MP5}, {INT}, {SPI}, {CRIT}},
        -- https://www.icy-veins.com/wow-forever/holy-priest-leveling
        HOLY = {{HEAL}, {MP5}, {SPI}, {INT}, {CRIT}},
        -- https://www.icy-veins.com/wow-forever/shadow-priest-leveling
        SHADOW = {{SP}, {CRIT}, {HIT}, {INT}, {STA}, {MP5}},
    },
    MAGE = {
        -- https://www.icy-veins.com/wow-forever/arcane-mage-leveling
        ARCANE = {{SP}, {INT}, {SPI}, {CRIT}, {STA}},
        -- https://www.icy-veins.com/wow-forever/fire-mage-leveling
        FIRE = {{SP}, {CRIT}, {INT}, {SPI}, {STA}},
        -- https://www.icy-veins.com/wow-forever/frost-mage-leveling
        FROST = {{HIT}, {SP}, {CRIT}, {SPI}, {INT}, {STA}},
    },
    SHAMAN = {
        -- https://www.icy-veins.com/wow-forever/elemental-shaman-leveling
        ELEMENTAL = {{SP}, {CRIT}, {HIT}, {INT}, {MP5}, {SPI}, {STA}},
        -- https://www.icy-veins.com/wow-forever/enhancement-shaman-leveling
        ENHANCEMENT = {{DPS}, {STR}, {INT}, {SPI}, {AGI}, {STA}},
        -- https://www.icy-veins.com/wow-forever/restoration-shaman-leveling
        RESTORATION = {{HEAL}, {CRIT}, {INT}, {SPI}, {MP5}, {STA}},
    },
    WARRIOR = {
        -- https://www.icy-veins.com/wow-forever/arms-warrior-leveling
        ARMS = {{DPS}, {HIT, EXP}, {STR, AP}, {AGI, CRIT}},
        -- https://www.icy-veins.com/wow-forever/fury-warrior-leveling
        FURY = {{DPS}, {HIT, EXP}, {STR, AP}, {AGI, CRIT}},
        -- https://www.icy-veins.com/wow-forever/protection-warrior-leveling
        PROTECTION = {{DPS}, {HIT, EXP}, {STR, AP}, {AGI, CRIT}, {ARMOR, STA}, {DEF, BLOCK}},
    },
    ROGUE = {
        -- https://www.icy-veins.com/wow-forever/assassination-rogue-leveling
        ASSASSINATION = {{DPS}, {HIT, EXP}, {AGI}, {CRIT}, {STR}, {STA}},
        -- https://www.icy-veins.com/wow-forever/combat-rogue-leveling
        COMBAT = {{DPS}, {HIT, EXP}, {AGI}, {CRIT}, {STR}, {STA}},
        -- https://www.icy-veins.com/wow-forever/subtlety-rogue-leveling
        SUBTLETY = {{DPS}, {HIT, EXP}, {AGI}, {AP}, {CRIT}, {STR}},
    },
    DRUID = {
        -- https://www.icy-veins.com/wow-forever/balance-druid-leveling could
        -- not be read; falls back to the class default (feral) list.
        BALANCE = FERAL,
        -- https://www.icy-veins.com/wow-forever/feral-druid-leveling
        FERAL = FERAL,
        -- https://www.icy-veins.com/wow-forever/restoration-druid-leveling
        RESTORATION = {{SP}, {HEAL}, {INT}, {CRIT}, {HASTE}, {SPI}, {MP5}},
    },
}

local cache = {}

local function build(class, spec)
    local weights, dps = {}, 0
    local list = LISTS[class] and LISTS[class][spec]
    if not list then return weights, dps end
    for rank, stats in ipairs(list) do
        local w = math.max(1.0 - 0.2 * (rank - 1), 0.2)
        for _, key in ipairs(stats) do weights[key] = w end
    end
    if NO_MANA[class] then
        for _, key in ipairs(MANA_STATS) do weights[key] = nil end
    end
    local source = AP_FROM[class] and weights[AP_FROM[class]]
    if not weights[AP] and source then weights[AP] = source / 2 end
    if class == "HUNTER" and weights[AP] then weights[RAP] = weights[RAP] or weights[AP] end
    if list[1][1] == DPS then dps = 10 * weights[DPS] end
    weights[DPS] = nil
    weights[ARMOR] = Weights.ARMOR_WEIGHT
    return weights, dps
end

local function resolve(class, spec)
    local specs = Weights.Specs[class]
    if not specs then return nil end
    if not (LISTS[class] and LISTS[class][spec]) then spec = specs.default end
    return spec
end

-- True if the spec has its own weights list (no fallback to the class default).
function Weights.Has(class, spec)
    return (LISTS[class] and LISTS[class][spec]) ~= nil
end

-- Returns the stat weight table and the per-dps weight (0 if dps does not count by spec).
function Weights.For(class, spec)
    spec = resolve(class, spec)
    if not spec then return {}, 0 end
    local key = class .. ":" .. spec
    if not cache[key] then
        local weights, dps = build(class, spec)
        cache[key] = {weights, dps}
    end
    return cache[key][1], cache[key][2]
end

local function dpsCounts(item, class, dpsWeight)
    local slot, wand = item.slot, item.subclass == "WAND"
    if wand and WAND_CLASSES[class] then return 10 end
    if dpsWeight == 0 then return 0 end
    if class == "HUNTER" then
        local ranged = slot == "INVTYPE_RANGED" or slot == "INVTYPE_RANGEDRIGHT"
        return (ranged and not wand) and dpsWeight or 0
    end
    return dpsWeight
end

Weights.DPS_KEY = "ITEM_MOD_DAMAGE_PER_SECOND_SHORT"

-- Weight of one point of a stat for this item, class and spec (weapon dps included).
function Weights.KeyWeight(key, item, class, spec)
    local weights, dpsWeight = Weights.For(class, spec)
    if key == Weights.DPS_KEY then
        return type(item) == "table" and item.kind == "weapon" and dpsCounts(item, class, dpsWeight) or 0
    end
    return weights[key] or 0
end

function Weights.Score(item, class, spec)
    if type(item) ~= "table" then return 0 end
    local weights, dpsWeight = Weights.For(class, spec)
    local score = 0
    for key, value in pairs(item.stats or {}) do
        score = score + (tonumber(value) or 0) * (weights[key] or 0)
    end
    if item.kind == "weapon" and type(item.dps) == "number" then
        score = score + item.dps * dpsCounts(item, class, dpsWeight)
    end
    return score
end
