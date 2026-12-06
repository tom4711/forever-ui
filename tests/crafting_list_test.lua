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

test("two crafters of the same item both stay listed", function()
    local L = load()
    local c = chars()
    c.Thyra.recipes = {Leatherworking = {list = {{item = 100, made = 1, reagents = {}}}}}
    local list = L.Build(c, "Thyra", info, NOW)
    assert(#list.upgrades == 2 and list.upgrades[1].status.state == 1)
    assert(list.upgrades[1].crafter ~= list.upgrades[2].crafter)
end)
