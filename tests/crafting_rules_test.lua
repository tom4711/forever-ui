local function load()
    local ns = {}; loadAddon("Modules/Crafting/Weights.lua", ns); loadAddon("Modules/Crafting/Rules.lua", ns)
    return ns.CraftRules
end
local thyra = {name = "Thyra", class = "SHAMAN", level = 10, spec = "ENHANCEMENT", faction = "Alliance",
    bags = {{slots = 6, family = "NORMAL"}, {slots = 4, family = "NORMAL"}, {slots = 6, family = "NORMAL"}, {slots = 6, family = "NORMAL"}}}
local ylva = {name = "Ylva", class = "HUNTER", level = 33, spec = "BEAST_MASTERY", faction = "Alliance", bags = {}}

test("wearability follows armor type, level and faction", function()
    local R = load()
    assert(R.CanWear({kind = "armor", subclass = "LEATHER", slot = "INVTYPE_CHEST", minLevel = 10}, thyra))
    assert(not R.CanWear({kind = "armor", subclass = "LEATHER", slot = "INVTYPE_CHEST", minLevel = 11}, thyra))
    assert(not R.CanWear({kind = "armor", subclass = "MAIL", slot = "INVTYPE_CHEST", minLevel = 10}, thyra), "mail from 40")
    assert(not R.CanWear({kind = "armor", subclass = "PLATE", slot = "INVTYPE_CHEST", minLevel = 1},
        {class = "PALADIN", level = 39}))
    assert(R.CanWear({kind = "armor", subclass = "PLATE", slot = "INVTYPE_CHEST", minLevel = 1}, {class = "PALADIN", level = 40}))
    assert(not R.CanWear({kind = "armor", subclass = "CLOTH", slot = "INVTYPE_CHEST", minLevel = 1, faction = "Horde"}, thyra))
end)

test("weapons follow the class proficiencies", function()
    local R = load()
    local sword = {kind = "weapon", subclass = "SWORD", slot = "INVTYPE_WEAPON", minLevel = 1}
    assert(R.CanWear(sword, ylva))
    assert(not R.CanWear(sword, thyra), "shamans use no swords")
    assert(not R.CanWear({kind = "weapon", subclass = "SWORD", slot = "INVTYPE_2HWEAPON"}, {class = "MAGE", level = 20}))
    assert(R.CanWear({kind = "weapon", subclass = "AXE", slot = "INVTYPE_2HWEAPON"}, thyra))
    assert(R.CanWear({kind = "weapon", subclass = "WAND", slot = "INVTYPE_RANGEDRIGHT"}, {class = "MAGE", level = 20}))
    assert(not R.CanWear({kind = "weapon", subclass = "WAND", slot = "INVTYPE_RANGEDRIGHT"}, ylva))
    assert(not R.CanWear({kind = "armor", subclass = "SHIELD", slot = "INVTYPE_SHIELD"}, ylva))
    assert(R.CanWear({kind = "armor", subclass = "SHIELD", slot = "INVTYPE_SHIELD"}, thyra))
    assert(R.CanWear({kind = "armor", slot = "INVTYPE_FINGER"}, {class = "MAGE", level = 1}))
end)

test("slots map item slots to inventory slots", function()
    local R = load()
    assert(table.concat(R.SlotsFor("INVTYPE_FINGER"), ",") == "11,12")
    assert(table.concat(R.SlotsFor("INVTYPE_TRINKET"), ",") == "13,14")
    assert(table.concat(R.SlotsFor("INVTYPE_ROBE"), ",") == "5")
    assert(table.concat(R.SlotsFor("INVTYPE_WEAPON", "ROGUE"), ",") == "16,17")
    assert(table.concat(R.SlotsFor("INVTYPE_WEAPON", "SHAMAN"), ",") == "16")
    assert(table.concat(R.SlotsFor("INVTYPE_WEAPON"), ",") == "16")
    assert(#R.SlotsFor("INVTYPE_WEAPONOFFHAND") == 0)
    assert(table.concat(R.SlotsFor("INVTYPE_WEAPONOFFHAND", "HUNTER"), ",") == "17")
    assert(#R.SlotsFor("INVTYPE_WEAPONOFFHAND", "PALADIN") == 0)
    assert(table.concat(R.SlotsFor("INVTYPE_2HWEAPON", "WARRIOR"), ",") == "16")
    assert(table.concat(R.SlotsFor("INVTYPE_THROWN"), ",") == "18")
    assert(#R.SlotsFor("INVTYPE_BAG") == 0)
end)

test("an upgrade beats the weaker of two rings and an empty slot is new", function()
    local R = load()
    local ring = {kind = "armor", slot = "INVTYPE_FINGER", minLevel = 1, stats = {ITEM_MOD_AGILITY_SHORT = 5}}
    local strong = {stats = {ITEM_MOD_AGILITY_SHORT = 10}}
    local weak = {stats = {ITEM_MOD_AGILITY_SHORT = 2}}
    local gain = R.Upgrade(ring, ylva, function(slot) return slot == 11 and strong or weak end)
    assert(gain and math.abs(gain.percent - 150) < 1e-6, "compares with the weaker ring")
    gain = R.Upgrade(ring, ylva, function(slot) return slot == 11 and strong or nil end)
    assert(gain and gain.percent == nil, "an empty ring slot is new")
    assert(R.Upgrade(ring, ylva, function() return strong end) == nil)
    ring.minLevel = 50
    assert(R.Upgrade(ring, ylva, function() return nil end) == nil, "not wearable, no upgrade")
end)

test("bound items count only for their crafter", function()
    local R = load()
    assert(R.Bound({bind = "pickup"}, "Ylva", "Thyra") == true)
    assert(R.Bound({bind = "pickup"}, "Ylva", "Ylva") == false)
    assert(R.Bound({bind = "equip"}, "Ylva", "Thyra") == false)
end)

test("bags must beat the smallest bag and special bags need their class", function()
    local R = load()
    assert(R.BagUpgrade({kind = "bag", bagSlots = 6, bagFamily = "NORMAL"}, thyra) == 2)
    assert(R.BagUpgrade({kind = "bag", bagSlots = 4, bagFamily = "NORMAL"}, thyra) == nil)
    assert(R.BagUpgrade({kind = "bag", bagSlots = 4, bagFamily = "NORMAL"}, ylva) == 4, "an empty bag slot takes any bag")
    assert(R.BagUpgrade({kind = "bag", bagSlots = 8, bagFamily = "QUIVER"}, thyra) == nil)
    assert(R.BagUpgrade({kind = "bag", bagSlots = 8, bagFamily = "QUIVER"}, ylva) == 8)
    local withQuiver = {class = "HUNTER", level = 33, bags = {
        {slots = 6, family = "NORMAL"}, {slots = 6, family = "NORMAL"}, {slots = 6, family = "NORMAL"}, {slots = 6, family = "QUIVER"}}}
    assert(R.BagUpgrade({kind = "bag", bagSlots = 10, bagFamily = "QUIVER"}, withQuiver) == 4)
    assert(R.BagUpgrade({kind = "bag", bagSlots = 6, bagFamily = "QUIVER"}, withQuiver) == nil)
    assert(R.BagUpgrade({kind = "bag", bagSlots = 8, bagFamily = "NORMAL"}, withQuiver) == 2, "normal bags ignore the quiver")
    assert(R.BagUpgrade({kind = "bag", bagSlots = 12, bagFamily = "SOUL"}, {class = "WARLOCK", level = 30, bags = {}}) == 12)
end)

test("consumables match class, ranged weapon and keep the best rank", function()
    local R = load()
    local warrior = {class = "WARRIOR", level = 20}
    assert(R.Consumable({kind = "consumable", consumable = "MANA", minLevel = 1}, warrior) == nil)
    assert(R.Consumable({kind = "consumable", consumable = "HEAL", minLevel = 1}, warrior) == "HEAL")
    local hunterGun = {class = "HUNTER", level = 33, rangedSubclass = "GUN"}
    assert(R.Consumable({kind = "consumable", consumable = "ARROW", minLevel = 1}, hunterGun) == nil)
    assert(R.Consumable({kind = "consumable", consumable = "BULLET", minLevel = 1}, hunterGun) == "AMMO")
    assert(R.Consumable({kind = "consumable", consumable = "BULLET", minLevel = 1}, thyra) == nil)
    assert(R.Consumable({kind = "consumable", consumable = "MANA", minLevel = 1}, thyra) == "MANA")
    assert(R.Consumable({kind = "consumable", consumable = "HEAL", minLevel = 11}, thyra) == nil, "level too high")
    local best = R.BestPerGroup({
        {group = "HEAL", item = {level = 5}}, {group = "HEAL", item = {level = 15}},
        {group = "FOOD", item = {level = 10}}, {group = "STAT_FOOD", item = {level = 5}},
    })
    assert(#best == 3)
    for _, entry in ipairs(best) do
        if entry.group == "HEAL" then assert(entry.item.level == 15) end
    end
end)

test("armor alone does not make an item with useless stats an upgrade", function()
    local R = load()
    local warrior = {class = "WARRIOR", level = 20, spec = "FURY"}
    local bracer = {kind = "armor", subclass = "CLOTH", slot = "INVTYPE_WRIST", minLevel = 1,
        stats = {ITEM_MOD_SPIRIT_SHORT = 3, RESISTANCE0_NAME = 12}}
    assert(R.Upgrade(bracer, warrior, function() return nil end) == nil, "cloth spirit bracer is no warrior upgrade")
    local plain = {kind = "armor", subclass = "LEATHER", slot = "INVTYPE_WRIST", minLevel = 1, stats = {RESISTANCE0_NAME = 20}}
    local gain = R.Upgrade(plain, warrior, function() return nil end)
    assert(gain and gain.percent == nil, "an item with armor only is judged by armor")
    local useful = {kind = "armor", subclass = "LEATHER", slot = "INVTYPE_WRIST", minLevel = 1,
        stats = {ITEM_MOD_STRENGTH_SHORT = 2, RESISTANCE0_NAME = 20}}
    assert(R.Upgrade(useful, warrior, function() return nil end), "strength counts")
end)

test("a filled slot with score 0 shows an absolute gain, only an empty slot is new", function()
    local R = load()
    local ring = {kind = "armor", slot = "INVTYPE_FINGER", minLevel = 1, stats = {ITEM_MOD_AGILITY_SHORT = 5}}
    local junk = {stats = {ITEM_MOD_SPELL_POWER_SHORT = 5}}
    local gain = R.Upgrade(ring, ylva, function() return junk end)
    assert(gain and gain.percent == nil and gain.filled == true and gain.score > 0, "filled slot, old score 0")
    gain = R.Upgrade(ring, ylva, function() return nil end)
    assert(gain and gain.percent == nil and not gain.filled, "empty slot")
end)

local warrior = {name = "Wulf", class = "WARRIOR", level = 40, spec = "FURY", faction = "Alliance", bags = {}}
local polearm = {slot = "INVTYPE_2HWEAPON", kind = "weapon", subclass = "POLEARM", stats = {ITEM_MOD_STRENGTH_SHORT = 20}}

test("a two-hander in the main hand is the loadout for the off-hand slot", function()
    local R = load()
    local equipped = function(slot) if slot == 16 then return polearm end end
    local dagger = {kind = "weapon", slot = "INVTYPE_WEAPON", subclass = "DAGGER", minLevel = 1,
        stats = {ITEM_MOD_STRENGTH_SHORT = 5}}
    assert(R.Upgrade(dagger, warrior, equipped) == nil, "a weak one-hander is no gain over the two-hander")
    local shield = {kind = "armor", slot = "INVTYPE_SHIELD", subclass = "SHIELD", minLevel = 1,
        stats = {ITEM_MOD_STRENGTH_SHORT = 5}}
    assert(R.Upgrade(shield, warrior, equipped) == nil, "a weak shield is no gain either")
    dagger.stats.ITEM_MOD_STRENGTH_SHORT = 40
    local gain = R.Upgrade(dagger, warrior, equipped)
    assert(gain, "a much stronger one-hander counts")
    assert(gain.percent ~= nil, "compared with the two-hander, not new")
end)

test("a two-hander is compared with main hand and off hand together", function()
    local R = load()
    local sword = {slot = "INVTYPE_WEAPON", kind = "weapon", subclass = "SWORD", stats = {ITEM_MOD_STRENGTH_SHORT = 15}}
    local shield = {slot = "INVTYPE_SHIELD", kind = "armor", subclass = "SHIELD", stats = {ITEM_MOD_STRENGTH_SHORT = 15}}
    local equipped = function(slot) if slot == 16 then return sword elseif slot == 17 then return shield end end
    assert(R.Upgrade(polearm, warrior, equipped) == nil, "20 is less than 15 + 15")
    local weak = function(slot) if slot == 16 then return sword end end
    assert(R.Upgrade(polearm, warrior, weak), "20 beats a lone 15")
end)

test("a hunter with a polearm does not get a one-hander as new", function()
    local R = load()
    local hunterPolearm = {slot = "INVTYPE_2HWEAPON", kind = "weapon", subclass = "POLEARM", stats = {}, dps = 20}
    local sword = {kind = "weapon", slot = "INVTYPE_WEAPON", subclass = "SWORD", minLevel = 1,
        stats = {ITEM_MOD_AGILITY_SHORT = 4}}
    local gain = R.Upgrade(sword, ylva, function(slot) if slot == 16 then return hunterPolearm end end)
    assert(gain == nil or gain.percent ~= nil or gain.filled, "never claim an empty slot")
end)

test("a bag of unknown family is never treated as the smallest normal bag", function()
    local R = load()
    local unknown = {class = "HUNTER", level = 33, bags = {
        {slots = 6, family = "NORMAL"}, {slots = 6, family = "NORMAL"}, {slots = 6, family = "NORMAL"}, {slots = 16}}}
    assert(R.BagUpgrade({kind = "bag", bagSlots = 8, bagFamily = "NORMAL"}, unknown) == 2, "compared with a 6, not the 16")
    assert(R.BagUpgrade({kind = "bag", bagSlots = 8, bagFamily = "QUIVER"}, unknown) == nil, "an unidentified bag may be the quiver")
    local onlyUnknown = {class = "WARRIOR", level = 33, bags = {{slots = 4}, {slots = 4}, {slots = 4}, {slots = 4}}}
    assert(R.BagUpgrade({kind = "bag", bagSlots = 8, bagFamily = "NORMAL"}, onlyUnknown) == nil,
        "four occupied slots, none known as normal: nothing to compare with")
end)

test("stat diff lists what changes against the replaced item, counted stats first", function()
    local Rules = load()
    -- Thomas's cloak: Dunkler Lederumhang replaces Umhang des Wachhauptmanns.
    local new = {kind = "armor", slot = "INVTYPE_CLOAK", name = "Dunkler Lederumhang",
        stats = {RESISTANCE0_NAME = 18, ITEM_MOD_STRENGTH_SHORT = 2, ITEM_MOD_AGILITY_SHORT = 3}}
    local old = {kind = "armor", slot = "INVTYPE_CLOAK", name = "Umhang des Wachhauptmanns",
        stats = {RESISTANCE0_NAME = 23, ITEM_MOD_STAMINA_SHORT = 7}}
    local gain = Rules.Upgrade(new, ylva, function(slot) if slot == 15 then return old end end)
    assert(gain and gain.replaced and gain.replaced[1] == old, "the upgrade names the replaced item")
    local diff = Rules.StatDiff(new, gain.replaced, "HUNTER", "BEAST_MASTERY")
    local keys = {}
    for i, row in ipairs(diff) do keys[i] = row.key end
    assert(table.concat(keys, ",") ==
        "ITEM_MOD_AGILITY_SHORT,ITEM_MOD_STAMINA_SHORT,RESISTANCE0_NAME,ITEM_MOD_STRENGTH_SHORT", table.concat(keys, ","))
    assert(diff[1].delta == 3 and math.abs(diff[1].weight - 0.6) < 1e-6)
    assert(diff[2].delta == -7 and math.abs(diff[2].weight - 0.2) < 1e-6)
    assert(diff[3].delta == -5)
    assert(diff[4].delta == 2 and diff[4].weight == 0, "strength does not count for a hunter")
end)

test("stat diff against an empty slot lists all stats and skips unchanged ones", function()
    local Rules = load()
    local a = {kind = "armor", stats = {ITEM_MOD_AGILITY_SHORT = 4, ITEM_MOD_STAMINA_SHORT = 2}}
    local b = {kind = "armor", stats = {ITEM_MOD_AGILITY_SHORT = 4, ITEM_MOD_STAMINA_SHORT = 5}}
    local empty = Rules.StatDiff(a, {}, "HUNTER", "BEAST_MASTERY")
    assert(#empty == 2 and empty[1].key == "ITEM_MOD_AGILITY_SHORT" and empty[1].delta == 4)
    local diff = Rules.StatDiff(b, {a}, "HUNTER", "BEAST_MASTERY")
    assert(#diff == 1 and diff[1].key == "ITEM_MOD_STAMINA_SHORT" and diff[1].delta == 3)
    local bow = {kind = "weapon", slot = "INVTYPE_RANGED", subclass = "BOW", dps = 12,
        stats = {ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 12}}
    local oldBow = {kind = "weapon", slot = "INVTYPE_RANGED", subclass = "BOW", dps = 9,
        stats = {ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 9}}
    local dps = Rules.StatDiff(bow, {oldBow}, "HUNTER", "BEAST_MASTERY")
    assert(dps[1].key == "ITEM_MOD_DAMAGE_PER_SECOND_SHORT" and dps[1].delta == 3 and dps[1].weight == 10)
end)

test("quiver and ammo pouch share one role and follow the ranged weapon", function()
    local R = load()
    local function hunter(ranged, bags)
        return {class = "HUNTER", level = 33, rangedSubclass = ranged, bags = bags or {
            {slots = 6, family = "NORMAL"}, {slots = 6, family = "NORMAL"}, {slots = 6, family = "NORMAL"},
            {slots = 10, family = "AMMO"}}}
    end
    local quiver = {kind = "bag", bagSlots = 8, bagFamily = "QUIVER"}
    local pouch = {kind = "bag", bagSlots = 12, bagFamily = "AMMO"}
    assert(R.BagUpgrade(quiver, hunter("GUN")) == nil, "a gun needs no quiver")
    assert(R.BagUpgrade(quiver, hunter("BOW")) == nil, "the bigger ammo pouch already fills the role")
    assert(R.BagUpgrade({kind = "bag", bagSlots = 14, bagFamily = "QUIVER"}, hunter("BOW")) == 4)
    assert(R.BagUpgrade(pouch, hunter("GUN")) == 2)
    assert(R.BagUpgrade(pouch, hunter("CROSSBOW")) == nil, "a crossbow shoots bolts, not bullets")
    assert(R.BagUpgrade(quiver, hunter(nil, {})) == 8, "an unknown ranged weapon is not filtered")
end)

test("elixirs are offered only for stats the spec ranks", function()
    local R = load()
    local agility = {kind = "consumable", consumable = "ELIXIR", elixirStat = "ITEM_MOD_AGILITY_SHORT", minLevel = 15}
    local intellect = {kind = "consumable", consumable = "ELIXIR", elixirStat = "ITEM_MOD_INTELLECT_SHORT", minLevel = 15}
    local armor = {kind = "consumable", consumable = "ELIXIR", elixirStat = "RESISTANCE0_NAME", minLevel = 15}
    local warrior = {class = "WARRIOR", spec = "FURY", level = 30}
    assert(R.Consumable(agility, ylva) == "ELIXIR:ITEM_MOD_AGILITY_SHORT")
    assert(R.Consumable(intellect, warrior) == nil, "no intellect elixir for a warrior")
    assert(R.Consumable(armor, ylva) == nil, "armor alone weighs too little")
    assert(R.Consumable(agility, {class = "HUNTER", spec = "BEAST_MASTERY", level = 10}) == nil, "level too low")
end)

local STAT_NAMES = {ITEM_MOD_STAMINA_SHORT = {"Ausd", "Ausdauer"}, ITEM_MOD_AGILITY_SHORT = {"Bew", "Beweglichkeit"},
    ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = {"Vert", "Verteidigung"}, RESISTANCE0_NAME = {"Rüst", "Rüstung"}}

test("enchant recipes are read from the client's name and description", function()
    local R = load()
    local chest = R.ParseEnchant("Brust - Minderwertige Ausdauer",
        "Eine Brustrüstung dauerhaft so verzaubern, dass sie die Ausdauer des Trägers um 2 erhöht.", STAT_NAMES)
    assert(chest and chest.slot == "CHEST" and chest.stat == "ITEM_MOD_STAMINA_SHORT" and chest.amount == 2)
    local bracer = R.ParseEnchant("Armschiene - Schwache Abwehr",
        "Armschienen dauerhaft so verzaubern, dass sie die Verteidigungsfertigkeit des Trägers um 3 erhöhen.", STAT_NAMES)
    assert(bracer.slot == "WRIST" and bracer.stat == "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT" and bracer.amount == 3)
    assert(R.ParseEnchant("Verzauberte Laute", "Stellt eine verzauberte Laute her.", STAT_NAMES) == nil)
    assert(R.ParseEnchant("Brust - Geringe Gesundheit", "… die Gesundheit um 15 erhöht.", STAT_NAMES) == nil, "unknown effect")
end)

test("the best learned enchant for a slot follows the stat weights", function()
    local R = load()
    local enchants = {
        {name = "Umhang - Geringer Schutz", slot = "CLOAK", stat = "RESISTANCE0_NAME", amount = 20},
        {name = "Umhang - Geringe Beweglichkeit", slot = "CLOAK", stat = "ITEM_MOD_AGILITY_SHORT", amount = 1},
        {name = "Brust - Minderwertige Ausdauer", slot = "CHEST", stat = "ITEM_MOD_STAMINA_SHORT", amount = 2},
    }
    local best = R.BestEnchant({kind = "armor", slot = "INVTYPE_CLOAK"}, enchants, "HUNTER", "BEAST_MASTERY")
    assert(best and best.name == "Umhang - Geringe Beweglichkeit", best and best.name)
    assert(R.BestEnchant({kind = "armor", slot = "INVTYPE_FEET"}, enchants, "HUNTER", "BEAST_MASTERY") == nil)
    local robe = R.BestEnchant({kind = "armor", slot = "INVTYPE_ROBE"}, enchants, "HUNTER", "BEAST_MASTERY")
    assert(robe and robe.slot == "CHEST")
end)

local WORDS = {HEALTH = {"Gesundheit"}, MANA = {"Mana"}, ALL_STATS = {"alle Werte", "alle Attribute"}, WEAPON_DAMAGE = {"Schaden"}}

test("health, mana, all stats and weapon damage enchants are converted by classic rules", function()
    local R = load()
    local health = R.ParseEnchant("Brust - Geringe Gesundheit", "… die Gesundheit des Trägers um 15 erhöht.", STAT_NAMES, WORDS)
    assert(health and health.stat == "HEALTH" and health.amount == 15)
    local all = R.ParseEnchant("Brust - Geringe Werte", "… alle Werte des Trägers um 1 erhöht.", STAT_NAMES, WORDS)
    assert(all and all.stat == "ALL_STATS")
    local dmg = R.ParseEnchant("Waffe - Geringes Schlagen", "… zusätzlich 2 Schaden zufügt.", STAT_NAMES, WORDS)
    assert(dmg and dmg.slot == "WEAPON" and dmg.stat == "WEAPON_DAMAGE" and dmg.amount == 2)
    local chest = {kind = "armor", slot = "INVTYPE_CHEST"}
    -- Hunter: stamina 0.2, intellect 0.2, agility 0.6, strength 0, spirit 0.2.
    assert(math.abs(R.EnchantValue(health, chest, "HUNTER", "BEAST_MASTERY") - 1.5 * 0.2) < 1e-6)
    assert(math.abs(R.EnchantValue(all, chest, "HUNTER", "BEAST_MASTERY") - (0.2 + 0.2 + 0.6 + 0.2)) < 1e-6)
    local axe = {kind = "weapon", slot = "INVTYPE_2HWEAPON", subclass = "AXE", speed = 2.5}
    -- Warrior Fury: weapon damage first, 10 per dps; +2 damage at 2.5 speed = 0.8 dps.
    assert(math.abs(R.EnchantValue(dmg, axe, "WARRIOR", "FURY") - 8) < 1e-6)
    assert(R.EnchantValue(dmg, {kind = "weapon", slot = "INVTYPE_2HWEAPON"}, "WARRIOR", "FURY") == nil, "unknown speed stays unknown")
end)
