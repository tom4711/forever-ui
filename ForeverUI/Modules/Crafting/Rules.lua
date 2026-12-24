local _, ns = ...

-- Decides which crafted items suit a character: wearability, upgrades over
-- the equipped item, bags and consumables. Pure logic, no WoW API.
-- Proficiencies are the classic-era ones, written from memory of the class
-- trainers' skill lists; the Forever client has not been checked against them.
local Rules = {}
ns.CraftRules = Rules

-- Profession names that mean Enchanting, as the client spells them.
Rules.Enchanting = {Enchanting = true, Verzauberkunst = true}

local BAG_SLOTS = 4
local WEAPON_SLOTS = {INVTYPE_WEAPON = true, INVTYPE_2HWEAPON = true, INVTYPE_WEAPONMAINHAND = true,
    INVTYPE_WEAPONOFFHAND = true, INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true}
-- Armor slots that take no armor type (any class may wear them).
local FREE_ARMOR_SLOTS = {INVTYPE_FINGER = true, INVTYPE_NECK = true, INVTYPE_TRINKET = true,
    INVTYPE_CLOAK = true, INVTYPE_HOLDABLE = true, INVTYPE_TABARD = true, INVTYPE_BODY = true}
local DUAL_WIELD = {WARRIOR = true, ROGUE = true, HUNTER = true}
local NO_MANA = {WARRIOR = true, ROGUE = true}

local SLOT_IDS = {
    INVTYPE_HEAD = {1}, INVTYPE_NECK = {2}, INVTYPE_SHOULDER = {3}, INVTYPE_CHEST = {5}, INVTYPE_ROBE = {5},
    INVTYPE_WAIST = {6}, INVTYPE_LEGS = {7}, INVTYPE_FEET = {8}, INVTYPE_WRIST = {9}, INVTYPE_HAND = {10},
    INVTYPE_FINGER = {11, 12}, INVTYPE_TRINKET = {13, 14}, INVTYPE_CLOAK = {15},
    INVTYPE_2HWEAPON = {16}, INVTYPE_WEAPONMAINHAND = {16},
    INVTYPE_SHIELD = {17}, INVTYPE_HOLDABLE = {17},
    INVTYPE_RANGED = {18}, INVTYPE_RANGEDRIGHT = {18}, INVTYPE_THROWN = {18},
}

-- Armor types: subclass -> class -> minimum level (0 = always).
local ARMOR = {
    LEATHER = {WARRIOR = 0, PALADIN = 0, HUNTER = 0, ROGUE = 0, SHAMAN = 0, DRUID = 0},
    MAIL = {WARRIOR = 0, PALADIN = 0, HUNTER = 40, SHAMAN = 40},
    PLATE = {WARRIOR = 40, PALADIN = 40},
    SHIELD = {WARRIOR = 0, PALADIN = 0, SHAMAN = 0},
}

-- Weapon types: class -> subclass -> true (any hand) or "1H" (one-handed only).
local WEAPONS = {
    WARRIOR = {AXE = true, MACE = true, SWORD = true, DAGGER = true, FIST = true, POLEARM = true, STAFF = true,
        BOW = true, GUN = true, CROSSBOW = true, THROWN = true},
    PALADIN = {AXE = true, MACE = true, SWORD = true, POLEARM = true},
    HUNTER = {AXE = true, SWORD = true, DAGGER = true, FIST = true, POLEARM = true, STAFF = true,
        BOW = true, GUN = true, CROSSBOW = true, THROWN = true},
    ROGUE = {DAGGER = true, FIST = true, MACE = "1H", SWORD = "1H", BOW = true, GUN = true, CROSSBOW = true, THROWN = true},
    PRIEST = {DAGGER = true, MACE = "1H", STAFF = true, WAND = true},
    SHAMAN = {AXE = true, MACE = true, DAGGER = true, FIST = true, STAFF = true},
    MAGE = {DAGGER = true, SWORD = "1H", STAFF = true, WAND = true},
    WARLOCK = {DAGGER = true, SWORD = "1H", STAFF = true, WAND = true},
    DRUID = {DAGGER = true, FIST = true, MACE = true, STAFF = true},
}

local ELIXIR_MIN_WEIGHT = 0.2
local SPECIAL_BAGS = {QUIVER = "HUNTER", AMMO = "HUNTER", SOUL = "WARLOCK"}
-- Quiver and ammo pouch fill the same role; only one of them is worn.
local BAG_ROLE = {QUIVER = "AMMO_BAG", AMMO = "AMMO_BAG"}
-- Which ranged weapons each ammo bag serves (arrows: bows, crossbows; bullets: guns).
local AMMO_BAG_FOR = {QUIVER = {BOW = true, CROSSBOW = true}, AMMO = {GUN = true}}

function Rules.SlotsFor(itemSlot, class)
    if itemSlot == "INVTYPE_WEAPON" then
        if class and DUAL_WIELD[class] then return {16, 17} end
        return {16}
    end
    if itemSlot == "INVTYPE_WEAPONOFFHAND" then
        if class and DUAL_WIELD[class] then return {17} end
        return {}
    end
    local ids = SLOT_IDS[itemSlot]
    if not ids then return {} end
    return {unpack(ids)}
end

local function canWearArmor(item, class, level)
    if FREE_ARMOR_SLOTS[item.slot] then return true end
    local rule = ARMOR[item.subclass]
    if item.subclass == "CLOTH" then return true end
    local from = rule and rule[class]
    return from ~= nil and level >= from
end

local function canWearWeapon(item, class)
    local rule = WEAPONS[class] and WEAPONS[class][item.subclass]
    if not rule then return false end
    if rule == "1H" and item.slot == "INVTYPE_2HWEAPON" then return false end
    if item.slot == "INVTYPE_WEAPONOFFHAND" and not DUAL_WIELD[class] then return false end
    return true
end

function Rules.CanWear(item, recipient)
    if type(item) ~= "table" or type(recipient) ~= "table" then return false end
    local level = recipient.level
    if type(level) ~= "number" or not recipient.class then return false end
    if (item.minLevel or 0) > level then return false end
    if item.faction and item.faction ~= recipient.faction then return false end
    if item.kind == "armor" then return canWearArmor(item, recipient.class, level) end
    if item.kind == "weapon" then return canWearWeapon(item, recipient.class) end
    return false
end

-- Score without armor, and whether the item has anything besides armor.
local function scoreWithoutArmor(item, class, spec)
    local Weights = ns.CraftWeights
    local stats, other = {}, false
    for key, value in pairs(item.stats or {}) do
        if key ~= Weights.ARMOR_KEY then
            stats[key] = value
            if (tonumber(value) or 0) ~= 0 then other = true end
        end
    end
    if item.kind == "weapon" and type(item.dps) == "number" and item.dps > 0 then other = true end
    local copy = {}
    for key, value in pairs(item) do copy[key] = value end
    copy.stats = stats
    return Weights.Score(copy, class, spec), other
end

-- Returns {score, old, percent, filled} when the item beats what the recipient
-- has in its slot (the weaker of two equal slots). percent is nil when there is
-- nothing to compare with: filled = false means the slot is empty ("new"),
-- filled = true means the equipped item scores 0 and only the absolute gain is
-- meaningful. A two-hander in the main hand is the loadout of the off-hand
-- slot, and a new two-hander replaces main hand and off hand together.
-- Armor alone only decides for items without any other stats, so a cloth
-- spirit bracer is never a warrior upgrade just for its armor.
function Rules.Upgrade(item, recipient, equippedInfo)
    if not Rules.CanWear(item, recipient) then return nil end
    local slots = Rules.SlotsFor(item.slot, recipient.class)
    if #slots == 0 then return nil end
    local Weights = ns.CraftWeights
    local useful, other = scoreWithoutArmor(item, recipient.class, recipient.spec)
    if other and useful <= 0 then return nil end
    local score = Weights.Score(item, recipient.class, recipient.spec)
    local function equipped(slot) return equippedInfo and equippedInfo(slot) or nil end
    local function value(info) return info and Weights.Score(info, recipient.class, recipient.spec) or 0 end
    local old, filled, replaced
    local main = equipped(16)
    if item.slot == "INVTYPE_2HWEAPON" then
        local off = equipped(17)
        old, filled = value(main) + value(off), (main or off) ~= nil
        replaced = {}
        if main then replaced[#replaced + 1] = main end
        if off then replaced[#replaced + 1] = off end
    else
        local twoHanded = main and main.slot == "INVTYPE_2HWEAPON"
        for _, slot in ipairs(slots) do
            local info = (slot == 17 and twoHanded) and main or equipped(slot)
            local current = value(info)
            if old == nil or current < old then old, filled, replaced = current, info ~= nil, {info} end
        end
    end
    if score <= old then return nil end
    return {score = score, old = old, percent = old > 0 and (score - old) / old * 100 or nil, filled = filled,
        replaced = replaced}
end

-- What changes against the replaced items: {key, delta, weight} per stat, counted stats
-- first (by weighted change), then the rest (by size of change). Pure logic.
function Rules.StatDiff(item, replaced, class, spec)
    local Weights = ns.CraftWeights
    local deltas = {}
    for key, value in pairs(type(item) == "table" and item.stats or {}) do
        deltas[key] = (deltas[key] or 0) + (tonumber(value) or 0)
    end
    for _, old in ipairs(replaced or {}) do
        for key, value in pairs(type(old) == "table" and old.stats or {}) do
            deltas[key] = (deltas[key] or 0) - (tonumber(value) or 0)
        end
    end
    local rows = {}
    for key, delta in pairs(deltas) do
        if delta ~= 0 then
            rows[#rows + 1] = {key = key, delta = delta, weight = Weights.KeyWeight(key, item, class, spec)}
        end
    end
    table.sort(rows, function(a, b)
        local ca, cb = a.weight > 0, b.weight > 0
        if ca ~= cb then return ca end
        local va = math.abs(a.delta * (ca and a.weight or 1))
        local vb = math.abs(b.delta * (cb and b.weight or 1))
        if va ~= vb then return va > vb end
        return a.key < b.key
    end)
    return rows
end

function Rules.BagUpgrade(item, recipient)
    if type(item) ~= "table" or type(recipient) ~= "table" then return nil end
    local slots = item.bagSlots
    if type(slots) ~= "number" or slots <= 0 then return nil end
    if (item.minLevel or 0) > (recipient.level or 0) then return nil end
    local family = item.bagFamily or "NORMAL"
    local bags = recipient.bags or {}
    if family ~= "NORMAL" and SPECIAL_BAGS[family] ~= recipient.class then return nil end
    local ranged = recipient.rangedSubclass
    if AMMO_BAG_FOR[family] and ranged and not AMMO_BAG_FOR[family][ranged] then return nil end
    local role = BAG_ROLE[family] or family
    local smallest, count, unknown = nil, 0, false
    for _, bag in pairs(bags) do
        count = count + 1
        -- A bag whose family is not known yet is never guessed to be a normal one.
        if bag.family == nil then
            unknown = true
        elseif (BAG_ROLE[bag.family] or bag.family) == role and (smallest == nil or bag.slots < smallest) then
            smallest = bag.slots
        end
    end
    -- An unidentified bag might be the quiver or soul bag already worn.
    if unknown and family ~= "NORMAL" then return nil end
    if smallest == nil then
        -- No bag of this family yet: a special bag takes any slot (the player
        -- decides what to swap out); a normal bag needs a free slot.
        if family == "NORMAL" and count >= BAG_SLOTS then return nil end
        return slots
    end
    if count < BAG_SLOTS and family == "NORMAL" then return slots end
    if slots > smallest then return slots - smallest end
    return nil
end

function Rules.Consumable(item, recipient)
    if type(item) ~= "table" or type(recipient) ~= "table" then return nil end
    if (item.minLevel or 0) > (recipient.level or 0) then return nil end
    local kind = item.consumable
    if kind == "HEAL" or kind == "FOOD" or kind == "STAT_FOOD" then return kind end
    if kind == "MANA" then
        if NO_MANA[recipient.class] then return nil end
        return "MANA"
    end
    if kind == "ELIXIR" then
        -- Only stats the spec's guide ranks (weight 0.2 or more); armor alone (0.02) never.
        local weight = ns.CraftWeights.KeyWeight(item.elixirStat, item, recipient.class, recipient.spec)
        if weight >= ELIXIR_MIN_WEIGHT then return "ELIXIR:" .. item.elixirStat end
        return nil
    end
    if recipient.class ~= "HUNTER" then return nil end
    local ranged = recipient.rangedSubclass
    if kind == "ARROW" and (ranged == "BOW" or ranged == "CROSSBOW") then return "AMMO" end
    if kind == "BULLET" and ranged == "GUN" then return "AMMO" end
    return nil
end

function Rules.BestPerGroup(entries)
    local best, order = {}, {}
    for _, entry in ipairs(entries or {}) do
        local current = best[entry.group]
        if not current then
            best[entry.group] = entry
            order[#order + 1] = entry.group
        elseif (entry.item.level or 0) > (current.item.level or 0) then
            best[entry.group] = entry
        end
    end
    local result = {}
    for _, group in ipairs(order) do result[#result + 1] = best[group] end
    return result
end

function Rules.Bound(item, crafterKey, recipientKey)
    return type(item) == "table" and item.bind == "pickup" and crafterKey ~= recipientKey
end

-- Enchant slot words as the client names them (German and English) and the item slots they fit.
local ENCHANT_SLOTS = {
    Armschiene = "WRIST", Bracer = "WRIST", Brust = "CHEST", Chest = "CHEST", Umhang = "CLOAK", Cloak = "CLOAK",
    Stiefel = "FEET", Boots = "FEET", Handschuhe = "HANDS", Gloves = "HANDS", Schild = "SHIELD", Shield = "SHIELD",
    Waffe = "WEAPON", Weapon = "WEAPON", Zweihandwaffe = "2H", ["2H Weapon"] = "2H",
}
local ITEM_ENCHANT_SLOTS = {
    INVTYPE_WRIST = {WRIST = true}, INVTYPE_CHEST = {CHEST = true}, INVTYPE_ROBE = {CHEST = true},
    INVTYPE_CLOAK = {CLOAK = true}, INVTYPE_FEET = {FEET = true}, INVTYPE_HAND = {HANDS = true},
    INVTYPE_SHIELD = {SHIELD = true}, INVTYPE_WEAPON = {WEAPON = true}, INVTYPE_WEAPONMAINHAND = {WEAPON = true},
    INVTYPE_WEAPONOFFHAND = {WEAPON = true}, INVTYPE_2HWEAPON = {WEAPON = true, ["2H"] = true},
}

-- Reads "Brust - Minderwertige Ausdauer" plus "... die Ausdauer des Trägers um 2 erhöht." into
-- {slot, stat, amount}; statNames maps stat keys to {short, long}. Unknown slot or effect: nil.
-- words maps the pseudo stats HEALTH, MANA, ALL_STATS and WEAPON_DAMAGE to lists of phrases.
function Rules.ParseEnchant(name, description, statNames, words)
    if type(name) ~= "string" or type(description) ~= "string" or type(statNames) ~= "table" then return nil end
    local prefix = name:match("^(.-)%s+%-%s+")
    local slot = prefix and ENCHANT_SLOTS[prefix]
    if not slot then return nil end
    local lower = description:lower()
    -- The stat word must start a word: "Brustrüstung" does not mean armor.
    local function startsWord(word)
        local from = 1
        while true do
            local at = lower:find(word, from, true)
            if not at then return false end
            local before = at > 1 and lower:sub(at - 1, at - 1) or " "
            if not before:match("[%w\128-\255]") then return true end
            from = at + 1
        end
    end
    for key, pair in pairs(statNames) do
        local long = type(pair) == "table" and pair[2]
        if type(long) == "string" and startsWord(long:lower()) then
            local amount = tonumber(description:match("(%d+)"))
            if amount then return {slot = slot, stat = key, amount = amount} end
        end
    end
    -- Effects without a weighted stat, converted later by EnchantValue.
    for _, key in ipairs({"ALL_STATS", "HEALTH", "MANA", "WEAPON_DAMAGE"}) do
        local weapon = slot == "WEAPON" or slot == "2H"
        if key ~= "WEAPON_DAMAGE" or weapon then
            for _, phrase in ipairs(type(words) == "table" and type(words[key]) == "table" and words[key] or {}) do
                if type(phrase) == "string" and startsWord(phrase:lower()) then
                    local amount = tonumber(description:match("(%d+)"))
                    if amount then return {slot = slot, stat = key, amount = amount} end
                end
            end
        end
    end
    return nil
end

local PRIMARY = {"ITEM_MOD_STRENGTH_SHORT", "ITEM_MOD_AGILITY_SHORT", "ITEM_MOD_STAMINA_SHORT",
    "ITEM_MOD_INTELLECT_SHORT", "ITEM_MOD_SPIRIT_SHORT"}

-- Weighted value of an enchant on this item. Classic rules: 10 health per stamina, 15 mana per
-- intellect, "all stats" adds one point of each primary stat, extra weapon damage is damage / speed in dps.
function Rules.EnchantValue(enchant, item, class, spec)
    local Weights = ns.CraftWeights
    local function w(key) return Weights.KeyWeight(key, item, class, spec) end
    local amount, stat = tonumber(enchant and enchant.amount) or 0, enchant and enchant.stat
    if stat == "HEALTH" then return amount / 10 * w("ITEM_MOD_STAMINA_SHORT") end
    if stat == "MANA" then return amount / 15 * w("ITEM_MOD_INTELLECT_SHORT") end
    if stat == "ALL_STATS" then
        local sum = 0
        for _, key in ipairs(PRIMARY) do sum = sum + w(key) end
        return amount * sum
    end
    if stat == "WEAPON_DAMAGE" then
        local speed = type(item) == "table" and tonumber(item.speed)
        if not speed or speed <= 0 then return nil end
        return amount / speed * w(Weights.DPS_KEY)
    end
    return amount * w(stat)
end

-- The enchant with the highest weighted value that fits the item's slot, or nil.
function Rules.BestEnchant(item, enchants, class, spec)
    local fits = type(item) == "table" and ITEM_ENCHANT_SLOTS[item.slot]
    if not fits then return nil end
    local best, bestValue = nil, 0
    for _, enchant in ipairs(enchants or {}) do
        if fits[enchant.slot] then
            local value = Rules.EnchantValue(enchant, item, class, spec)
            if type(value) == "number" and value > bestValue then best, bestValue = enchant, value end
        end
    end
    return best
end
