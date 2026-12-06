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
