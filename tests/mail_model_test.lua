-- Trade goods: 1 cloth, 2 dust, 3 wolf meat, 4 herb; 5 grey, 6 quest, 7 arrows, 8 potion, 9 vest, 10 thread, 11 sword.
local ITEMS = {
    [1] = {name = "Leinenstoff", classID = 7, subclassID = 5, quality = 1},
    [2] = {name = "Seltsamer Staub", classID = 7, subclassID = 12, quality = 1},
    [3] = {name = "Wolfsfleisch", classID = 7, subclassID = 8, quality = 1},
    [4] = {name = "Friedensblume", classID = 7, subclassID = 9, quality = 1},
    [5] = {name = "Schrott", classID = 15, subclassID = 0, quality = 0},
    [6] = {name = "Questding", classID = 7, subclassID = 5, quality = 1, quest = true},
    [7] = {name = "Pfeile", classID = 6, subclassID = 2, quality = 1, kind = "consumable", consumable = "ARROW"},
    [8] = {name = "Manatrank", classID = 0, subclassID = 1, quality = 1, kind = "consumable", consumable = "MANA"},
    [9] = {name = "Robe", classID = 4, subclassID = 1, quality = 2, kind = "armor", bind = "equip", subclass = "CLOTH",
        slot = "INVTYPE_CHEST", minLevel = 5, stats = {ITEM_MOD_INTELLECT_SHORT = 5}},
    [12] = {name = "Kettenhemd", classID = 4, subclassID = 3, quality = 2, kind = "armor", subclass = "MAIL",
        slot = "INVTYPE_CHEST", stats = {ITEM_MOD_AGILITY_SHORT = 20, ITEM_MOD_INTELLECT_SHORT = 20}},
    [2320] = {name = "Faden", classID = 7, subclassID = 5, quality = 1},
}
for id, item in pairs(ITEMS) do item.id, item.kind = id, item.kind or "other" end
local function info(id) return ITEMS[id] end

local function load()
    local ns = {}
    for _, file in ipairs({"Modules/Crafting/Weights.lua", "Modules/Crafting/Rules.lua", "Modules/Crafting/Materials.lua",
        "Modules/Mail/Model.lua"}) do loadAddon(file, ns) end
    return ns.MailModel
end

local function recipe(item, ...)
    local reagents = {}
    for _, id in ipairs({...}) do reagents[#reagents + 1] = {item = id, count = 1} end
    return {item = item, made = 1, reagents = reagents}
end

local function char(class, level, professions, recipes, extra)
    local c = {class = class, level = level, professions = {}, recipes = {}, equipped = {}, bags = {}}
    for name, skill in pairs(professions or {}) do c.professions[name] = {skill = skill, max = 300} end
    for name, list in pairs(recipes or {}) do c.recipes[name] = {skill = professions[name], list = list} end
    for key, value in pairs(extra or {}) do c[key] = value end
    return c
end

local function stack(item, count, extra)
    local s = {bag = 0, slot = 1, item = item, count = count, bound = false, quality = ITEMS[item] and ITEMS[item].quality, locked = false}
    for key, value in pairs(extra or {}) do s[key] = value end
    return s
end

-- Ylva mails; Nixie sews and enchants, Otto is the bank character.
local function world(stacks, extra)
    local input = {current = "Ylva-R", info = info, stacks = stacks, lists = {}, rules = {bank = "Otto-R"},
        characters = {["Ylva-R"] = char("HUNTER", 33, nil, nil, {equipped = {[5] = 12}}), ["Otto-R"] = char("WARRIOR", 6),
            ["Nixie-R"] = char("WARLOCK", 10, {Schneiderei = 60, Verzauberkunst = 40},
                {Schneiderei = {recipe(100, 1, 2320)}, Verzauberkunst = {}})}}
    for key, value in pairs(extra or {}) do input[key] = value end
    return input
end

-- "Nixie-R:1x20 profession" per row, letters in order.
local function text(plan)
    local out = {}
    for _, letter in ipairs(plan.letters) do
        for _, row in ipairs(letter.items) do
            out[#out + 1] = letter.to .. ":" .. row.item .. "x" .. row.count .. " " .. row.reason.kind
        end
    end
    return table.concat(out, ", ")
end

local function check(input, expected)
    local plan = load().Plan(input)
    assert(text(plan) == expected, text(plan))
    return plan
end

test("material goes to whoever uses it and only the rest to the bank character", function()
    check(world({stack(1, 20), stack(2, 6), stack(3, 9)}),
        "Nixie-R:1x20 profession, Nixie-R:2x6 profession, Otto-R:3x9 bank")
end)

test("material for own professions stays", function()
    local input = world({stack(1, 20)})
    input.characters["Ylva-R"] = char("HUNTER", 33, {Schneiderei = 1}, {Schneiderei = {recipe(100, 1)}})
    check(input, "")
end)

test("a concrete craft gets the needed amount and the rest goes by profession", function()
    local input = world({stack(1, 20)})
    input.characters["Lunessa-R"] = char("PRIEST", 10, {Schneiderei = 100}, {Schneiderei = {recipe(100, 1)}})
    local craft = {item = {id = 100, name = "Leinentasche"}, crafter = "Nixie-R", status = {state = 2,
        parts = {{item = 1, need = 6, sources = {{char = "Ylva-R", place = "bags", count = 20}}}}}}
    -- Wanted by two recipients: the material is still needed once.
    input.lists = {["Otto-R"] = {upgrades = {craft}}, ["Lunessa-R"] = {upgrades = {craft}}}
    local plan = check(input, "Lunessa-R:1x14 profession, Nixie-R:1x6 craft")
    assert(plan.letters[2].items[1].reason.name == "Leinentasche")
end)

test("two crafts share one stock and an uncertain craft gets nothing", function()
    local input = world({stack(1, 8)})
    local function craft(id, unknown)
        return {item = {id = id, name = "x" .. id}, crafter = "Nixie-R", status = {state = 2, parts = {{item = 1, need = 6,
            unknown = unknown, sources = {{char = "Ylva-R", place = "bags", count = 8}}}}}}
    end
    input.lists = {["Otto-R"] = {upgrades = {craft(99, true), craft(100), craft(101)}}}
    local plan = check(input, "Nixie-R:1x6 craft, Nixie-R:1x2 craft")
    assert(plan.letters[1].items[1].reason.craft == 100)
end)

test("bound, quest, grey, ammo, reagents, thread and tools never leave", function()
    ITEMS[7005] = {id = 7005, name = "Kürschnermesser", classID = 2, subclassID = 14, quality = 2, kind = "weapon", slot = "INVTYPE_WEAPON"}
    ITEMS[17030] = {id = 17030, name = "Ankh", classID = 7, subclassID = 0, quality = 1, kind = "other"}
    check(world({stack(1, 5, {bound = true}), stack(4, 5, {bound = "?"}), stack(5, 1), stack(6, 1), stack(7, 200),
        stack(2320, 5), stack(7005, 1), stack(17030, 3)}, {reagents = {[17030] = true}}), "")
end)

test("uncaptured recipes hold material back and say whose", function()
    local input = world({stack(4, 5), stack(3, 2)})
    input.characters["Lunessa-R"] = char("PRIEST", 10, {Alchemie = 50, ["Kräuterkunde"] = 60})
    local plan = check(input, "Otto-R:3x2 bank")
    assert(#plan.holds == 1 and plan.holds[1].item == 4 and plan.holds[1].key == "Lunessa-R" and plan.holds[1].profession == "Alchemie")
    input = world({stack(1, 5)})
    input.characters["Ylva-R"] = char("HUNTER", 33, {Schneiderei = 1})
    plan = check(input, "")
    assert(plan.holds[1].key == "Ylva-R", "own recipes count too")
end)

test("never and always rules come first", function()
    local plan = check(world({stack(1, 5), stack(2, 5), stack(3, 5)},
        {rules = {bank = "Otto-R", never = {[1] = true}, always = {[2] = "Otto-R", [3] = "Ylva-R"}}}), "Otto-R:2x5 always")
    assert(#plan.kept == 2 and plan.kept[1].item == 1 and plan.kept[1].rule == "never" and plan.kept[2].rule == "always")
    check(world({stack(2, 5)}, {rules = {always = {[2] = "Gone-R"}}}), "Nixie-R:2x5 profession")
    check(world({stack(2, 5, {bound = true})}, {rules = {always = {[2] = "Otto-R"}}}), "")
end)

test("gear goes to the character it improves and stays when it improves this one", function()
    check(world({stack(9, 1)}), "Nixie-R:9x1 upgrade")
    local input = world({stack(9, 1)})
    input.characters["Nixie-R"].equipped = {[5] = 999}
    local plan = check(input, "")
    assert(plan.loading == 1, "unknown equipment is not guessed")
    input = world({stack(9, 1)}, {current = "Nixie-R"})
    check(input, "")
    input = world({stack(9, 1)})
    input.characters["Nixie-R"] = nil
    check(input, "Otto-R:9x1 bank")
end)

test("potions go only to someone they are listed for and never to the bank character", function()
    local input = world({stack(8, 5)})
    input.characters["Ylva-R"].class = "WARRIOR"
    check(input, "")
    input.lists = {["Nixie-R"] = {consumables = {{item = ITEMS[8], crafter = "Ylva-R", status = {state = 3, parts = {}}}}}}
    check(input, "Nixie-R:8x5 consumable")
    input.characters["Ylva-R"].class = "HUNTER"
    check(input, "")
end)

test("only characters of the same realm and faction are recipients", function()
    local input = world({stack(1, 5)})
    input.characters["Nixie-Q"], input.characters["Nixie-R"] = input.characters["Nixie-R"], nil
    check(input, "Otto-R:1x5 bank")
    input.characters["Otto-R"].faction, input.characters["Ylva-R"].faction = "Horde", "Alliance"
    check(input, "")
end)

test("unloaded items wait and without a bank character nothing goes there", function()
    local plan = check(world({stack(555, 5)}), "")
    assert(plan.loading == 1)
    check(world({stack(3, 5)}, {rules = {}}), "")
    check(world({stack(3, 5)}, {rules = {bank = "Ylva-R"}}), "")
end)

test("stacks are picked whole first and the last one is split", function()
    local M = load()
    local stacks = {stack(1, 20, {slot = 1}), stack(1, 5, {slot = 2}), stack(1, 9, {slot = 3, locked = true}), stack(2, 9, {slot = 4})}
    local picks = M.Pick(stacks, 1, 25)
    assert(#picks == 2 and not picks[1].split and not picks[2].split)
    picks = M.Pick(stacks, 1, 6)
    assert(#picks == 2 and picks[1].slot == 2 and picks[2].slot == 1 and picks[2].count == 1 and picks[2].split)
    assert(M.Pick(stacks, 1, 26) == nil, "less in the bags than planned")
end)
