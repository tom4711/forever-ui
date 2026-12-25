local STRANGE_DUST, LESSER_MAGIC, GREATER_MAGIC, SMALL_GLIMMERING = 10940, 10938, 10939, 10978

-- 1 green robe (item level 15), 2 green sword (20), 3 blue robe, 4 green shirt.
local function gear(name, fields)
    local item = {name = name, classID = 4, subclassID = 1, quality = 2, kind = "armor", subclass = "CLOTH", slot = "INVTYPE_CHEST",
        minLevel = 10, level = 15, sell = 10, stats = {ITEM_MOD_INTELLECT_SHORT = 1}}
    for key, value in pairs(fields or {}) do item[key] = value end
    return item
end
local ITEMS = {
    [1] = gear("Robe"), [2] = gear("Schwert", {classID = 2, kind = "weapon", subclass = "SWORD", slot = "INVTYPE_WEAPON", level = 20, dps = 1}),
    [3] = gear("Blaue Robe", {quality = 3}), [4] = gear("Hemd", {slot = "INVTYPE_BODY"}),
    [6] = gear("Uralte Robe", {level = 80}),
    [90] = gear("Angelegt", {level = 60, stats = {ITEM_MOD_INTELLECT_SHORT = 99, ITEM_MOD_AGILITY_SHORT = 99, ITEM_MOD_STRENGTH_SHORT = 99}}),
    [91] = gear("Waffe", {classID = 2, kind = "weapon", subclass = "SWORD", slot = "INVTYPE_WEAPON", dps = 99}),
}
for id, item in pairs(ITEMS) do item.id = id end

local function load()
    local ns = {}
    for _, file in ipairs({"Modules/Crafting/Weights.lua", "Modules/Crafting/Rules.lua", "Modules/Crafting/Materials.lua",
        "Modules/Mail/Prices.lua", "Modules/Mail/Disenchant.lua", "Modules/Mail/Model.lua"}) do loadAddon(file, ns) end
    return ns
end

local function world(item, prices, extra)
    local function char(class, professions)
        return {class = class, level = 20, professions = professions or {}, recipes = {}, bags = {}, equipped = {[5] = 90, [16] = 91, [17] = 91}}
    end
    local input = {current = "Ylva", info = function(id) return ITEMS[id] end, lists = {}, rules = {bank = "Otto"}, disenchant = true,
        price = function(id) return prices and prices[id] end,
        stacks = {{bag = 0, slot = 1, item = item, count = 1, bound = false, quality = ITEMS[item].quality, locked = false}},
        characters = {Ylva = char("HUNTER"), Otto = char("WARRIOR"),
            Nixie = char("WARLOCK", {Verzauberkunst = {skill = 50, max = 150}}), Pia = char("MAGE", {Enchanting = {skill = 5, max = 75}})}}
    for key, value in pairs(extra or {}) do input[key] = value end
    return input
end

local function only(input)
    local plan = load().MailModel.Plan(input)
    assert(#plan.letters <= 1 and (not plan.letters[1] or #plan.letters[1].items == 1))
    local letter = plan.letters[1]
    return letter and letter.to, letter and letter.items[1].reason, plan
end

-- Robe: 80 % 1.5 dust, 20 % 1.5 essence = 120 + 60 = 180, 171 after the cut.
local MATERIALS = {[STRANGE_DUST] = 100, [LESSER_MAGIC] = 200, [GREATER_MAGIC] = 400, [SMALL_GLIMMERING] = 1000}
local function prices(own) local p = {}; for k, v in pairs(MATERIALS) do p[k] = v end; for k, v in pairs(own or {}) do p[k] = v end; return p end

test("green gear nobody needs goes to the best enchanter with both values", function()
    local to, reason = only(world(1, prices({[1] = 150})))
    assert(to == "Nixie" and reason.kind == "disenchant" and reason.materials == 171 and reason.sale == 142, tostring(reason.materials))
end)

test("gear that sells clearly better goes to the bank character", function()
    local to, reason = only(world(1, prices({[1] = 400})))
    assert(to == "Otto" and reason.kind == "sell" and reason.sale == 380 and reason.materials == 171 and not reason.vendor)
    to = only(world(1, prices({[1] = 200})))
    assert(to == "Nixie", "a little more is not worth an auction")
end)

test("a merchant can pay more than the materials are worth", function()
    ITEMS[1].sell = 500
    local to, reason = only(world(1, prices({[1] = 400})))
    ITEMS[1].sell = 10
    assert(to == "Otto" and reason.kind == "sell" and reason.vendor and reason.sale == 500)
end)

test("weapons give essence by their own table", function()
    -- 20 % 2.5 dust, 75 % 1.5 essence, 5 % shard = 50 + 450 + 50 = 550.
    local _, reason = only(world(2, prices({[2] = 10})))
    assert(reason.kind == "disenchant" and reason.materials == 522, tostring(reason.materials))
end)

test("without prices it still goes to the enchanter and says so", function()
    for _, case in ipairs({{1, nil}, {1, prices()}, {1, {[1] = 900}}, {6, prices({[6] = 900})}}) do
        local to, reason = only(world(case[1], case[2]))
        assert(to == "Nixie" and reason.kind == "disenchant" and not (reason.sale and reason.materials))
    end
    local _, reason = only(world(1, nil, {price = function() end}))
    assert(reason.kind == "disenchant" and reason.sale == nil)
end)

test("a lone fantasy price is not believed", function()
    local to, reason = only(world(1, nil, {price = function(id) if id == 1 then return 100000, 1 end return MATERIALS[id], 500 end}))
    assert(to == "Nixie" and reason.sale == nil)
    to = only(world(1, nil, {price = function(id) if id == 1 then return 100000, 9 end return MATERIALS[id], 500 end}))
    assert(to == "Otto")
end)

test("blue gear, shirts and a switched off option keep the old way", function()
    for _, item in ipairs({3, 4}) do
        local to, reason = only(world(item, prices({[item] = 1})))
        assert(to == "Otto" and reason.kind == "bank", item)
    end
    local to, reason = only(world(1, prices(), {disenchant = false}))
    assert(to == "Otto" and reason.kind == "bank")
end)

test("needed gear, rules and bound gear come before disenchanting", function()
    local input = world(1, prices())
    input.characters.Pia.equipped = {}
    local to, reason = only(input)
    assert(to == "Pia" and reason.kind == "upgrade")
    to = only(world(1, prices(), {rules = {bank = "Otto", never = {[1] = true}}}))
    assert(to == nil)
    to, reason = only(world(1, prices(), {rules = {bank = "Otto", always = {[1] = "Otto"}}}))
    assert(to == "Otto" and reason.kind == "always")
    input = world(1, prices())
    input.stacks[1].bound = true
    assert(only(input) == nil)
end)

test("the enchanter keeps her own and the bank character keeps what sells", function()
    assert(only(world(1, prices(), {current = "Nixie"})) == nil)
    assert(only(world(1, prices({[1] = 900}), {current = "Nixie"})) == "Otto")
    assert(only(world(1, prices(), {current = "Otto"})) == "Nixie")
    assert(only(world(1, prices({[1] = 900}), {current = "Otto"})) == nil)
end)

local NOW = 1000000
local function book(fields)
    local entry = {p = 135, t = NOW - 60, n = 40}
    for key, value in pairs(fields or {}) do entry[key] = value end
    return {prices = {["eu-normal-Alliance"] = {items = {[7] = entry}}}}
end

test("prices of Mastercraft are read when fresh and listed", function()
    local P = load().MailPrices
    local price, count = P.Reader(book(), "Alliance", NOW)(7)
    assert(price == 135 and count == 40)
    assert(P.Reader(book(), "Alliance", NOW)(8) == nil)
    for _, fields in ipairs({{t = NOW - 4 * 86400}, {gone = true}, {nt = 1}, {p = "135"}, {p = 0}, {t = false}, {n = false}}) do
        assert(P.Reader(book(fields), "Alliance", NOW)(7) == nil)
    end
end)

test("an unknown price format never breaks and never guesses the auction house", function()
    local P = load().MailPrices
    for _, db in ipairs({false, 5, {}, {prices = 3}, {prices = {["x-Alliance"] = 3}}, {prices = {["x-Alliance"] = {items = 4}}},
        {prices = {["x-Alliance"] = {items = {[7] = 9}}}}}) do
        assert(P.Reader(db, "Alliance", NOW)(7) == nil)
    end
    assert(P.Reader(book(), "Horde", NOW)(7) == nil)
    assert(P.Reader(book(), nil, NOW)(7) == nil)
    assert(P.Reader(book(), "Alliance", nil)(7) == nil)
    local two = book()
    two.prices["us-normal-Alliance"] = two.prices["eu-normal-Alliance"]
    assert(P.Reader(two, "Alliance", NOW)(7) == nil, "two books, no choice")
end)
