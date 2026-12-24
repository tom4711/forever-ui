local function load() local ns = {}; loadAddon("Modules/Crafting/Materials.lua", ns); return ns.CraftMaterials end
local NOW = 1000000
local function char(bags, bank, mail, recipes)
    return {items = {bags = bags or {}, bank = bank or {}, mail = mail or {}}, recipes = recipes or {},
        scanned = {bags = NOW, bank = NOW, mail = NOW}}
end
local vest = {item = 100, made = 1, reagents = {{item = 2318, count = 6}}}

test("the crafter's own stock makes a recipe craftable now and names the bank", function()
    local M = load()
    local chars = {Ylva = char({[2318] = 2}, {[2318] = 4})}
    local r = M.Status(vest, "Ylva", chars, {}, NOW)
    assert(r.state == 1)
    local bank = r.parts[1].sources[2]
    assert(bank.place == "bank" and bank.count == 4)
end)

test("materials spread over characters are state two with sources", function()
    local M = load()
    local chars = {Ylva = char({[2318] = 2}), Otto = char(nil, {[2318] = 4}), Thyra = char()}
    local r = M.Status(vest, "Ylva", chars, {}, NOW)
    assert(r.state == 2 and #r.parts[1].sources == 2)
end)

test("a missing amount is state three", function()
    local M = load()
    local r = M.Status(vest, "Ylva", {Ylva = char({[2318] = 2})}, {}, NOW)
    assert(r.state == 3 and r.parts[1].missing == 4)
end)

test("an intermediate one level deep makes missing bars obtainable", function()
    local M = load()
    local bars = {item = 2840, made = 1, reagents = {{item = 2770, count = 1}}}     -- copper bar from copper ore
    local plate = {item = 200, made = 1, reagents = {{item = 2840, count = 4}}}
    local chars = {Seraphine = char(nil, nil, nil, {Mining = {list = {bars, plate}}}), Otto = char(nil, {[2770] = 8})}
    local byItem = M.ByItem(chars)
    local r = M.Status(plate, "Seraphine", chars, byItem, NOW)
    assert(r.state == 2 and r.parts[1].via.crafter == "Seraphine")
    local ore = r.parts[1].via.parts
    assert(#ore == 1 and ore[1].item == 2770 and ore[1].need == 4, "ore needed for four bars")
    assert(#ore[1].sources == 1 and ore[1].sources[1].char == "Otto" and ore[1].sources[1].place == "bank"
        and ore[1].sources[1].count == 8, "where the raw material lies")
    local deep = {item = 300, made = 1, reagents = {{item = 200, count = 1}}}
    -- plate is craftable only via bars, so a recursive lookup would cover it
    local d = M.Status(deep, "Seraphine", chars, byItem, NOW)
    assert(d.state == 3 and d.parts[1].via == nil and d.parts[1].missing == 1, "two levels deep are not followed")
end)

test("vendor reagents never block craftable now and old bank stock is stale", function()
    local M = load()
    M.Vendor[2320] = true
    local recipe = {item = 100, made = 1, reagents = {{item = 2318, count = 1}, {item = 2320, count = 1}}}
    local ylva = char(nil, {[2318] = 1})
    ylva.scanned.bank = NOW - 8 * 86400
    local r = M.Status(recipe, "Ylva", {Ylva = ylva}, {}, NOW)
    assert(r.state == 1 and r.parts[2].vendor == true and r.parts[2].missing == nil)
    assert(r.parts[1].sources[1].stale == true)
end)

test("an intermediate that lacks its own materials leaves the part missing", function()
    local M = load()
    local bars = {item = 2840, made = 2, reagents = {{item = 2770, count = 1}}}
    local plate = {item = 200, made = 1, reagents = {{item = 2840, count = 4}}}
    local chars = {Seraphine = char(nil, nil, nil, {Mining = {list = {bars}}}), Otto = char(nil, {[2770] = 1})}
    local r = M.Status(plate, "Seraphine", chars, M.ByItem(chars), NOW)
    assert(r.state == 3 and r.parts[1].missing == 4 and r.parts[1].via == nil)
end)

test("an unscanned mailbox does not hide the intermediate route", function()
    local M = load()
    local bars = {item = 2840, made = 1, reagents = {{item = 2770, count = 1}}}
    local plate = {item = 200, made = 1, reagents = {{item = 2840, count = 4}}}
    local chars = {Seraphine = char(nil, nil, nil, {Mining = {list = {bars, plate}}}), Otto = char(nil, {[2770] = 8})}
    chars.Otto.scanned.mail = nil
    local r = M.Status(plate, "Seraphine", chars, M.ByItem(chars), NOW)
    assert(r.state == 2 and r.parts[1].via and r.parts[1].via.crafter == "Seraphine")
    assert(r.parts[1].unknown == nil and r.parts[1].missing == nil)
end)

test("a shortage is unknown, not missing, while a bank or mailbox was never scanned", function()
    local M = load()
    local chars = {Ylva = char({[2318] = 2}), Otto = char()}
    chars.Otto.scanned.bank = nil
    local r = M.Status(vest, "Ylva", chars, {}, NOW)
    assert(r.state == 2 and r.parts[1].unknown == true and r.parts[1].missing == nil)
    chars.Ylva.items.bags[2318] = 6
    r = M.Status(vest, "Ylva", chars, {}, NOW)
    assert(r.state == 1 and r.parts[1].unknown == nil, "enough stock is certain")
end)
