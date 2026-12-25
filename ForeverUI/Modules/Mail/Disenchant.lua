local _, ns = ...

-- What a green weapon or armor is worth in enchanting materials, compared with selling it.
-- Pure logic, no WoW API. The yields are averages from public Forever tables
-- (wow-professions.com and rankedboost.com, 2026-12-25), so every value is an estimate.
local D = {}
ns.MailDisenchant = D

local STRANGE, SOUL, VISION, DREAM, ILLUSION = 10940, 11083, 11137, 11176, 16204
local MAGIC_LESSER, MAGIC_GREATER, ASTRAL_LESSER, ASTRAL_GREATER = 10938, 10939, 10998, 11082
local MYSTIC_LESSER, MYSTIC_GREATER, NETHER_LESSER, NETHER_GREATER = 11134, 11135, 11174, 11175
local ETERNAL_LESSER, ETERNAL_GREATER = 16202, 16203
local GLIMMERING_SMALL, GLIMMERING_LARGE, GLOWING_SMALL, GLOWING_LARGE = 10978, 11084, 11138, 11139
local RADIANT_SMALL, RADIANT_LARGE, BRILLIANT_SMALL, BRILLIANT_LARGE = 11177, 11178, 14343, 14344

local LOWEST_LEVEL, STEP = 5, 5
-- One row per five item levels, the first for 5 to 15: dust, average amount, essence, average amount, shard.
local FIRST_ROW = 3
local YIELDS = {
    [3] = {STRANGE, 1.5, MAGIC_LESSER, 1.5},
    [4] = {STRANGE, 2.5, MAGIC_GREATER, 1.5, GLIMMERING_SMALL},
    [5] = {STRANGE, 5, ASTRAL_LESSER, 1.5, GLIMMERING_SMALL},
    [6] = {SOUL, 1.5, ASTRAL_GREATER, 1.5, GLIMMERING_LARGE},
    [7] = {SOUL, 3.5, MYSTIC_LESSER, 1.5, GLOWING_SMALL},
    [8] = {VISION, 1.5, MYSTIC_GREATER, 1.5, GLOWING_LARGE},
    [9] = {VISION, 3.5, NETHER_LESSER, 1.5, RADIANT_SMALL},
    [10] = {DREAM, 1.5, NETHER_GREATER, 1.5, RADIANT_LARGE},
    [11] = {DREAM, 3.5, ETERNAL_LESSER, 1.5, BRILLIANT_SMALL},
    [12] = {ILLUSION, 1.5, ETERNAL_GREATER, 1.5, BRILLIANT_LARGE},
    [13] = {ILLUSION, 3.5, ETERNAL_GREATER, 2, BRILLIANT_LARGE},
}

local WEAPON, ARMOR, UNCOMMON = 2, 4, 2
local NEVER = {INVTYPE_BODY = true, INVTYPE_TABARD = true}
-- Selling has to bring clearly more: it takes a deposit, time and a buyer.
local CLEARLY = 1.25
local AFTER_CUT = 0.95
-- A lone listing far above the vendor price is a wish, not a price.
local FEW_LISTED, FANTASY = 5, 20

function D.Suits(item)
    return (item.classID == WEAPON or item.classID == ARMOR) and item.quality == UNCOMMON and not NEVER[item.slot]
end

-- Average value of the materials after the auction cut, or nil when a price or the yield is unknown.
local function materials(item, price)
    local level = item.level
    if not level or level < LOWEST_LEVEL then return nil end
    local row = YIELDS[math.max(FIRST_ROW, math.ceil(level / STEP))]
    if not row then return nil end
    local dust, essence, shard = price(row[1]), price(row[3]), 0
    if row[5] then shard = price(row[5]) end
    if not dust or not essence or not shard then return nil end
    -- Armor gives mostly dust, weapons mostly essence; the lowest items give no shard.
    local often, rare, seldom = row[5] and 0.75 or 0.8, 0.2, 0.05
    local weapon = item.classID == WEAPON
    local sum = (weapon and rare or often) * row[2] * dust + (weapon and often or rare) * row[4] * essence + seldom * shard
    return math.floor(sum * AFTER_CUT)
end

local function auction(item, price)
    local value, listed = price(item.id)
    if not value then return nil end
    if listed and listed < FEW_LISTED and value > FANTASY * (item.sell or 0) then return nil end
    return math.floor(value * AFTER_CUT)
end

-- Returns the reason for the mail row: kind "sell" or "disenchant", with the values that are known.
function D.Judge(item, price)
    local worth, sale, vendor = materials(item, price), auction(item, price), item.sell or 0
    if worth and vendor >= worth * CLEARLY and vendor >= (sale or 0) then
        return {kind = "sell", sale = vendor, materials = worth, vendor = true}
    end
    if worth and sale and sale >= worth * CLEARLY then return {kind = "sell", sale = sale, materials = worth} end
    return {kind = "disenchant", sale = sale, materials = worth}
end
