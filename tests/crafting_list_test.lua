local function load()
    local ns = {}
    for _, f in ipairs({"Weights", "Rules", "Materials", "List"}) do loadAddon("Modules/Crafting/" .. f .. ".lua", ns) end
    return ns.CraftList
end
local NOW = 1000000
local items = {
    [100] = {id = 100, kind = "armor", subclass = "LEATHER", slot = "INVTYPE_CHEST", minLevel = 8, stats = {ITEM_MOD_STRENGTH_SHORT = 4}, level = 12},
    [101] = {id = 101, kind = "armor", subclass = "LEATHER", slot = "INVTYPE_LEGS", minLevel = 14, stats = {ITEM_MOD_STRENGTH_SHORT = 4}, level = 16},
    [102] = {id = 102, kind = "consumable", consumable = "HEAL", minLevel = 1, level = 5},
    [103] = {id = 103, kind = "consumable", consumable = "MANA", minLevel = 1, level = 5},
    [2318] = {id = 2318, kind = "other"},
}
local function chars()
    return {
        Ylva = {class = "HUNTER", level = 33, professions = {}, equipped = {}, bags = {},
            items = {bags = {[2318] = 12}, bank = {}, mail = {}}, scanned = {bags = NOW},
            recipes = {Leatherworking = {list = {
                {item = 100, made = 1, reagents = {{item = 2318, count = 6}}},
                {item = 101, made = 1, reagents = {{item = 2318, count = 6}}},
                {item = 999, made = 1, reagents = {}}}}}},
        Lunessa = {class = "PRIEST", level = 10, professions = {}, equipped = {}, bags = {},
            items = {bags = {}, bank = {}, mail = {}}, scanned = {},
            recipes = {Alchemy = {list = {{item = 102, made = 1, reagents = {}}, {item = 103, made = 1, reagents = {}}}}}},
        Thyra = {class = "SHAMAN", level = 10, spec = "ENHANCEMENT", professions = {}, equipped = {}, bags = {},
            items = {bags = {}, bank = {}, mail = {}}, scanned = {}, recipes = {}},
    }
end
local function info(id) return items[id] end

test("the list sorts upgrades, soon items and consumables for the recipient", function()
    local L = load()
    local list = L.Build(chars(), "Thyra", info, NOW)
    assert(#list.upgrades == 1 and list.upgrades[1].item.id == 100 and list.upgrades[1].crafter == "Ylva")
    assert(list.upgrades[1].status.state == 1 and list.upgrades[1].gain.percent == nil)
    assert(list.upgrades[1].profession == "Leatherworking" and list.upgrades[1].own == false)
    assert(#list.soon == 1 and list.soon[1].item.id == 101, "four levels ahead is soon")
    assert(#list.consumables == 2, "shaman uses heal and mana potions")
    assert(list.loading == 1, "item 999 is not loaded yet")
end)

test("a recipient with nothing captured still gets a list", function()
    local L = load()
    local c = chars(); c.Otto = {class = "WARRIOR", level = 5}
    local ok, list = pcall(L.Build, c, "Otto", info, NOW)
    assert(ok and #list.consumables == 1, "warrior skips the mana potion")
end)

test("an equipped item that is still loading is not shown as an empty slot", function()
    local L = load()
    local c = chars(); c.Thyra.equipped = {[5] = 4242}
    local list = L.Build(c, "Thyra", info, NOW)
    assert(#list.upgrades == 0, "chest upgrade must wait for the equipped item")
    assert(list.loading == 2, "item 999 and the equipped chest are loading")
end)

test("bound items are dropped unless the crafter is the recipient", function()
    local L = load()
    local bound = {id = 100, kind = "armor", subclass = "LEATHER", slot = "INVTYPE_CHEST", minLevel = 8,
        bind = "pickup", stats = {ITEM_MOD_STRENGTH_SHORT = 4}}
    local function bi(id) return id == 100 and bound or items[id] end
    local c = chars()
    assert(#L.Build(c, "Thyra", bi, NOW).upgrades == 0)
    c.Thyra.recipes = {Leatherworking = {list = {{item = 100, made = 1, reagents = {}}}}}
    local list = L.Build(c, "Thyra", bi, NOW)
    assert(#list.upgrades == 1 and list.upgrades[1].own == true)
end)

test("two crafters of the same item share one entry", function()
    local L = load()
    local c = chars()
    c.Thyra.recipes = {Leatherworking = {list = {{item = 100, made = 1, reagents = {}}}}}
    local list = L.Build(c, "Thyra", info, NOW)
    assert(#list.upgrades == 1 and list.upgrades[1].status.state == 1)
    local entry = list.upgrades[1]
    assert(#entry.others == 1 and entry.others[1].crafter ~= entry.crafter, "the second crafter is listed as another")
end)

test("consumables made by several characters appear once", function()
    local L = load()
    local c = chars()
    c.Thyra.recipes = {Alchemy = {list = {{item = 102, made = 1, reagents = {}}}}}
    c.Ylva.recipes.Alchemy = {list = {{item = 102, made = 1, reagents = {}}}}
    local list = L.Build(c, "Thyra", info, NOW)
    local heal = 0
    for _, e in ipairs(list.consumables) do if e.item.id == 102 then heal = heal + 1; assert(#e.others == 2) end end
    assert(heal == 1)
end)


local function empty() return {bank = {}, mail = {}, bags = {}} end
local function crafter(class, level, recipes)
    return {class = class, level = level, professions = {}, equipped = {}, bags = {},
        items = empty(), scanned = {}, recipes = recipes or {}}
end
local function recipe(item, reagents) return {item = item, made = 1, reagents = reagents or {}} end
local function ids(entries)
    local out = {}
    for i, e in ipairs(entries) do out[i] = e.item.id end
    return table.concat(out, ",")
end

test("a crafter listing the same item twice appears once", function()
    local L = load()
    local c = chars()
    c.Ylva.recipes.Engineering = {list = {recipe(100)}}
    c.Ylva.recipes.Leatherworking.list[#c.Ylva.recipes.Leatherworking.list + 1] = recipe(100)
    local list = L.Build(c, "Thyra", info, NOW)
    assert(#list.upgrades == 1, "expected one entry, got " .. #list.upgrades)
end)

local sortItems = {
    [200] = {id = 200, kind = "armor", subclass = "LEATHER", slot = "INVTYPE_CHEST", minLevel = 8, stats = {ITEM_MOD_STRENGTH_SHORT = 4}},
    [201] = {id = 201, kind = "armor", subclass = "LEATHER", slot = "INVTYPE_LEGS", minLevel = 8, stats = {ITEM_MOD_STRENGTH_SHORT = 8}},
    [202] = {id = 202, kind = "armor", subclass = "LEATHER", slot = "INVTYPE_HAND", minLevel = 8, stats = {ITEM_MOD_STRENGTH_SHORT = 20}},
    [300] = {id = 300, kind = "bag", bagSlots = 16, minLevel = 1},
    [301] = {id = 301, kind = "bag", bagSlots = 6, minLevel = 1},
    [302] = {id = 302, kind = "bag", bagSlots = 20, minLevel = 35},
    [210] = {id = 210, kind = "armor", subclass = "LEATHER", slot = "INVTYPE_HEAD", minLevel = 38, stats = {ITEM_MOD_STRENGTH_SHORT = 4}},
    [211] = {id = 211, kind = "armor", subclass = "LEATHER", slot = "INVTYPE_FEET", minLevel = 36, stats = {ITEM_MOD_STRENGTH_SHORT = 4}},
    [400] = {id = 400, kind = "consumable", consumable = "HEAL", minLevel = 1, level = 5},
    [401] = {id = 401, kind = "consumable", consumable = "HEAL", minLevel = 1, level = 10},
    [402] = {id = 402, kind = "consumable", consumable = "MANA", minLevel = 1, level = 5},
    [403] = {id = 403, kind = "consumable", consumable = "FOOD", minLevel = 1, level = 5},
    [2318] = {id = 2318, kind = "other"},
}
local function sortInfo(id) return sortItems[id] end
local MISSING = {{item = 2318, count = 1}}

test("per slot only the best upgrade and the best one craftable now stay", function()
    local L = load()
    local chest = function(id, str) return {id = id, kind = "armor", subclass = "LEATHER", slot = "INVTYPE_CHEST",
        minLevel = 1, stats = {ITEM_MOD_STRENGTH_SHORT = str}} end
    local pool = {[500] = chest(500, 10), [501] = chest(501, 6), [502] = chest(502, 4), [503] = chest(503, 2),
        [2318] = {id = 2318, kind = "other"}}
    local c = {Thyra = crafter("SHAMAN", 33), Maker = crafter("SHAMAN", 60, {Leatherworking = {list = {
        recipe(500, MISSING), recipe(501), recipe(502), recipe(503)}}})}
    c.Thyra.spec = "ENHANCEMENT"
    local list = L.Build(c, "Thyra", function(id) return pool[id] end, NOW)
    assert(ids(list.upgrades) == "501,500", "kept " .. ids(list.upgrades))
end)

local function sortChars()
    local c = {Thyra = crafter("SHAMAN", 33)}
    c.Thyra.spec = "ENHANCEMENT"
    c.Thyra.bags = {}
    c.Maker = crafter("SHAMAN", 60, {
        Leatherworking = {list = {recipe(200), recipe(201), recipe(202, MISSING), recipe(300), recipe(301),
            recipe(302), recipe(210), recipe(211)}},
        Alchemy = {list = {recipe(400), recipe(401), recipe(402, MISSING), recipe(403)}}})
    return c
end

test("upgrades sort by state, then gear by gain, then bags by extra slots; soon by level", function()
    local L = load()
    local list = L.Build(sortChars(), "Thyra", sortInfo, NOW)
    assert(ids(list.upgrades) == "201,200,300,202",
        "upgrade order was " .. ids(list.upgrades))
    assert(ids(list.soon) == "302,211,210", "soon order was " .. ids(list.soon))
end)

test("consumables sort by state then group and keep only the best potion per group", function()
    local L = load()
    local c = sortChars()
    c.Other = crafter("PRIEST", 60, {Alchemy = {list = {recipe(401)}}})
    local list = L.Build(c, "Thyra", sortInfo, NOW)
    assert(ids(list.consumables) == "403,401,402", "order was " .. ids(list.consumables))
    local potion = list.consumables[2]
    local crafters = {potion.crafter, potion.others[1].crafter}
    table.sort(crafters)
    assert(crafters[1] == "Maker" and crafters[2] == "Other", "both crafters of the best potion stay in one entry")
end)

test("a hunter with a gun gets bullets but not arrows", function()
    local L = load()
    local gun = {id = 500, kind = "weapon", subclass = "GUN", slot = "INVTYPE_RANGEDRIGHT", minLevel = 1}
    local ammo = {
        [500] = gun,
        [501] = {id = 501, kind = "consumable", consumable = "BULLET", minLevel = 1, level = 5},
        [502] = {id = 502, kind = "consumable", consumable = "ARROW", minLevel = 1, level = 5},
    }
    local c = {Hunter = crafter("HUNTER", 20), Maker = crafter("WARRIOR", 60,
        {Engineering = {list = {recipe(501), recipe(502)}}})}
    c.Hunter.equipped = {[18] = 500}
    local list = L.Build(c, "Hunter", function(id) return ammo[id] end, NOW)
    assert(ids(list.consumables) == "501" and list.consumables[1].group == "AMMO", ids(list.consumables))
    assert(c.Hunter.rangedSubclass == nil, "the stored recipient must not be mutated")
    assert(c.Hunter.level == 20 and c.Hunter.equipped[18] == 500)
end)

test("bullets read by CraftItems reach a hunter with a gun", function()
    -- name, link, quality, itemLevel, minLevel, type, subType, stack, equipLoc, icon, price, classID, subclassID, bindType
    local rows = {
        [600] = {"Gun", "|Hitem:600|h", 1, 10, 5, "", "", 1, "INVTYPE_RANGEDRIGHT", 0, 0, 2, 3, 2},
        [601] = {"Bullet", "|Hitem:601|h", 1, 10, 5, "", "", 200, "INVTYPE_AMMO", 0, 0, 6, 3, 0},
    }
    withGlobals({C_Item = {
        GetItemInfo = function(id) if rows[id] then return (table.unpack or unpack)(rows[id], 1, 14) end end,
        GetItemStats = function() return {} end,
        RequestLoadItemDataByID = function() end,
    }}, function()
        local ns = {Read = {}, L = {}}
        loadAddon("Core/Read.lua", ns)
        for _, f in ipairs({"Items", "Weights", "Rules", "Materials", "List"}) do loadAddon("Modules/Crafting/" .. f .. ".lua", ns) end
        local c = {Hunter = crafter("HUNTER", 20), Maker = crafter("WARRIOR", 60, {Engineering = {list = {recipe(601)}}})}
        c.Hunter.equipped = {[18] = 600}
        local list = ns.CraftList.Build(c, "Hunter", ns.CraftItems.Info, NOW)
        assert(ids(list.consumables) == "601" and list.consumables[1].group == "AMMO", "consumables: " .. ids(list.consumables))
    end)
end)

test("soon lists only items that would be an upgrade at their level", function()
    local L = load()
    local soonItems = {
        [700] = {id = 700, kind = "armor", subclass = "CLOTH", slot = "INVTYPE_ROBE", minLevel = 22,
            stats = {ITEM_MOD_INTELLECT_SHORT = 5, RESISTANCE0_NAME = 30}},
        [701] = {id = 701, kind = "armor", subclass = "LEATHER", slot = "INVTYPE_LEGS", minLevel = 22,
            stats = {ITEM_MOD_STRENGTH_SHORT = 2}},
        [702] = {id = 702, kind = "armor", subclass = "LEATHER", slot = "INVTYPE_FEET", minLevel = 22,
            stats = {ITEM_MOD_STRENGTH_SHORT = 6}},
        [800] = {id = 800, kind = "armor", subclass = "MAIL", slot = "INVTYPE_LEGS", minLevel = 15,
            stats = {ITEM_MOD_STRENGTH_SHORT = 9}},
    }
    local c = {Warrior = crafter("WARRIOR", 20), Maker = crafter("WARRIOR", 60,
        {Tailoring = {list = {recipe(700), recipe(701), recipe(702)}}})}
    c.Warrior.spec = "FURY"
    c.Warrior.equipped = {[7] = 800}
    local list = L.Build(c, "Warrior", function(id) return soonItems[id] end, NOW)
    assert(ids(list.soon) == "702", "soon was " .. ids(list.soon))
end)

test("equipped links are rated by their own stats and old numeric ids still work", function()
    local L = load()
    local suffixed = "|Hitem:100:0:0:0:0:0:-12:5|h"
    local rated = {
        [100] = {id = 100, kind = "armor", subclass = "LEATHER", slot = "INVTYPE_CHEST", minLevel = 8,
            stats = {ITEM_MOD_STRENGTH_SHORT = 4}},
        [suffixed] = {id = 100, kind = "armor", subclass = "LEATHER", slot = "INVTYPE_CHEST", minLevel = 8,
            stats = {ITEM_MOD_STRENGTH_SHORT = 12}},
        [2318] = {id = 2318, kind = "other"},
        [900] = {id = 900, kind = "armor", subclass = "LEATHER", slot = "INVTYPE_CHEST", minLevel = 8,
            stats = {ITEM_MOD_STRENGTH_SHORT = 8}},
        [901] = {id = 901, kind = "armor", subclass = "LEATHER", slot = "INVTYPE_LEGS", minLevel = 8,
            stats = {ITEM_MOD_STRENGTH_SHORT = 8}},
    }
    local c = {Warrior = crafter("WARRIOR", 20), Maker = crafter("WARRIOR", 60,
        {Leatherworking = {list = {recipe(900), recipe(901)}}})}
    c.Warrior.spec = "FURY"
    c.Warrior.equipped = {[5] = suffixed}
    local list = L.Build(c, "Warrior", function(id) return rated[id] end, NOW)
    assert(ids(list.upgrades) == "901", "the suffix chest (12) beats the new 8: " .. ids(list.upgrades))
    c.Warrior.equipped = {[5] = 100}
    list = L.Build(c, "Warrior", function(id) return rated[id] end, NOW)
    assert(ids(list.upgrades) == "901,900", "numeric ids stay readable: " .. ids(list.upgrades))
    assert(list.upgrades[1].gain.percent == nil and not list.upgrades[1].gain.filled, "empty legs are new")
    assert(list.upgrades[2].gain.percent ~= nil, "the chest is compared with the old id")
end)

test("gear that binds on equip names the enchanters who can enchant it first", function()
    local L = load()
    local boe = {id = 600, kind = "armor", subclass = "LEATHER", slot = "INVTYPE_CLOAK", minLevel = 1, bind = "equip",
        stats = {ITEM_MOD_STRENGTH_SHORT = 4}}
    local bop = {id = 601, kind = "armor", subclass = "LEATHER", slot = "INVTYPE_HAND", minLevel = 1, bind = "pickup",
        stats = {ITEM_MOD_STRENGTH_SHORT = 4}}
    local pool = {[600] = boe, [601] = bop}
    local c = {Thyra = crafter("SHAMAN", 33, {Leatherworking = {list = {recipe(600), recipe(601)}}}),
        Nixie = crafter("WARLOCK", 10), Ylva = crafter("HUNTER", 33)}
    c.Thyra.spec = "ENHANCEMENT"
    c.Nixie.professions = {Verzauberkunst = {skill = 50, max = 75}}
    local list = L.Build(c, "Thyra", function(id) return pool[id] end, NOW)
    local byId = {}
    for _, e in ipairs(list.upgrades) do byId[e.item.id] = e end
    assert(byId[600] and byId[600].enchanters and byId[600].enchanters[1] == "Nixie", "Nixie can enchant the cloak first")
    assert(byId[601] and byId[601].enchanters == nil, "soulbound on pickup cannot be mailed")
end)

test("the enchant hint names the best enchant an enchanter knows for the slot", function()
    local L = load()
    local cloak = {id = 610, kind = "armor", subclass = "CLOTH", slot = "INVTYPE_CLOAK", minLevel = 1, bind = "equip",
        stats = {ITEM_MOD_AGILITY_SHORT = 4}}
    local boots = {id = 611, kind = "armor", subclass = "LEATHER", slot = "INVTYPE_FEET", minLevel = 1, bind = "equip",
        stats = {ITEM_MOD_AGILITY_SHORT = 4}}
    local pool = {[610] = cloak, [611] = boots}
    local c = {Ylva = crafter("HUNTER", 33, {Leatherworking = {list = {recipe(610), recipe(611)}}}), Nixie = crafter("WARLOCK", 10)}
    c.Ylva.spec = "BEAST_MASTERY"
    c.Nixie.professions = {Verzauberkunst = {skill = 50, max = 75}}
    c.Nixie.enchants = {
        {name = "Umhang - Geringer Schutz", slot = "CLOAK", stat = "RESISTANCE0_NAME", amount = 20},
        {name = "Umhang - Geringe Beweglichkeit", slot = "CLOAK", stat = "ITEM_MOD_AGILITY_SHORT", amount = 1},
    }
    local list = L.Build(c, "Ylva", function(id) return pool[id] end, NOW)
    local byId = {}
    for _, e in ipairs(list.upgrades) do byId[e.item.id] = e end
    assert(byId[610].enchant and byId[610].enchant.name == "Umhang - Geringe Beweglichkeit" and byId[610].enchant.crafter == "Nixie")
    assert(byId[611].enchant == nil and byId[611].enchanters == nil, "Nixie knows nothing for boots, so no hint")
end)
