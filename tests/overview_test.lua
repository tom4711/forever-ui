local DAY = 86400
local NOW = 100 * DAY

local function load()
    local ns = {}
    loadAddon("Modules/Crafting/Materials.lua", ns)
    loadAddon("Modules/Overview/Model.lua", ns)
    return ns, ns.OverviewModel
end

local function rested(fields)
    local estimate = {percent = 80, full = false, fullIn = DAY}
    for key, value in pairs(fields or {}) do estimate[key] = value end
    return estimate
end

local function upgrade(id, crafter, state, parts)
    return {item = {id = id, name = "Item" .. id}, crafter = crafter, status = {state = state, parts = parts or {}}}
end

local function rows(M, input)
    input.characters, input.now = input.characters or {}, NOW
    return M.Rows(input)
end

local function byKey(list, key)
    for _, row in ipairs(list) do if row.key == key then return row end end
end

test("shares use the crafter's own stock first and never more than needed", function()
    local ns = load()
    local shares = ns.CraftMaterials.Shares({parts = {
        {item = 1, need = 10, sources = {{char = "Otto", place = "bank", count = 8}, {char = "Ylva", place = "bags", count = 4},
            {char = "Pixie", place = "bags", count = 9}}},
        {item = 2, need = 1, vendor = true, sources = {}},
        {item = 3, need = 2, sources = {}, via = {crafter = "Pixie", parts = {
            {item = 4, need = 5, sources = {{char = "Ylva", place = "bags", count = 7}}}}}},
    }}, "Ylva")
    assert(#shares == 3)
    assert(shares[1].char == "Ylva" and shares[1].count == 4)
    assert(shares[2].char == "Otto" and shares[2].count == 6 and shares[2].to == "Ylva")
    assert(shares[3].item == 4 and shares[3].count == 5 and shares[3].to == "Pixie", "raw material goes to its maker")
end)

test("the overview puts fully rested first, then upgrades, and the current character last", function()
    local _, M = load()
    local list = rows(M, {current = "Me", characters = {
        Me = {name = "Me", level = 33}, A = {name = "A", level = 5}, B = {name = "B"}, C = {name = "C"}, D = {name = "D"}},
        rested = {B = {estimate = rested({percent = 150, full = true, fullSince = DAY})},
            C = {estimate = rested({percent = 150, full = true, fullSince = 3 * DAY})}, A = {estimate = rested()}},
        lists = {D = {upgrades = {upgrade(1, "A", 1), upgrade(2, "A", 2)}}, Me = {upgrades = {upgrade(1, "A", 1)}}}})
    local order = {}
    for index, row in ipairs(list) do order[index] = row.key end
    assert(table.concat(order, " ") == "C B D A Me", table.concat(order, " "))
    assert(list[3].upgrades == 1 and #list[3].upgradeNames == 1, "only what is craftable now counts")
    assert(list[5].current and list[5].level == 33 and list[3].rested == nil, "unknown rested stays unknown")
end)

test("a character known only to the rested store still gets a row", function()
    local _, M = load()
    local list = rows(M, {characters = {["A-Realm"] = {name = "A-Realm"}}, rested = {["Z-Realm"] = {name = "Z", level = 9, estimate = rested()}}})
    assert(#list == 2)
    local z = byKey(list, "Z-Realm")
    assert(byKey(list, "A-Realm").name == "A", "the realm is not shown")
    assert(z.name == "Z" and z.level == 9 and z.rested.percent == 80)
end)

test("expiring mail shows from seven days and never after the date", function()
    local _, M = load()
    local list = rows(M, {characters = {
        A = {name = "A", mailExpires = NOW + 3 * DAY}, B = {name = "B", mailExpires = NOW + 8 * DAY},
        C = {name = "C", mailExpires = NOW - 5}, D = {name = "D"}, E = {name = "E", mailExpires = "soon"}}})
    assert(byKey(list, "A").mail == 3 * DAY)
    for _, key in ipairs({"B", "C", "D", "E"}) do assert(byKey(list, key).mail == nil, key) end
end)

test("material held for others is named once even when two recipients want the craft", function()
    local _, M = load()
    local parts = {{item = 7, need = 14, sources = {{char = "Ylva", place = "bags", count = 20}}}}
    local unsure = {{item = 8, need = 3, unknown = true, sources = {{char = "Ylva", place = "bags", count = 1}}}}
    local list = rows(M, {characters = {Ylva = {name = "Ylva"}, Nixie = {name = "Nixie"}, Otto = {name = "Otto"}},
        lists = {Nixie = {upgrades = {upgrade(1, "Nixie", 2, parts), upgrade(3, "Nixie", 2, unsure)}},
            Otto = {upgrades = {upgrade(1, "Nixie", 2, parts), upgrade(2, "Nixie", 3, parts)}}}})
    local gives = byKey(list, "Ylva").gives
    assert(#gives == 1 and gives[1].item == 7 and gives[1].count == 14 and gives[1].to == "Nixie")
    assert(#byKey(list, "Nixie").gives == 0)
end)

test("stale data is a note and missing data only a gap", function()
    local _, M = load()
    local list = rows(M, {characters = {Otto = {name = "Otto"}}, coverage = {{key = "Otto", cells = {
        {area = "bags", state = "ok", at = 1}, {area = "bank", state = "stale", at = NOW - 9 * DAY},
        {area = "mail", state = "missing"}}}}})
    assert(#list[1].stale == 1 and list[1].stale[1].area == "bank" and list[1].stale[1].age == 9 * DAY)
    assert(#list[1].gaps == 2)
end)

test("the login line takes at most two things, expiring mail first", function()
    local _, M = load()
    local full = rested({full = true, fullSince = DAY, percent = 150})
    local list = rows(M, {current = "Me", characters = {Me = {name = "Me", mailExpires = NOW + DAY},
        A = {name = "A"}, B = {name = "B", mailExpires = NOW + 2 * DAY}, C = {name = "C", mailExpires = NOW + 5 * DAY}},
        rested = {A = {estimate = full}, B = {estimate = full}},
        lists = {C = {upgrades = {upgrade(1, "A", 1)}}, Me = {upgrades = {upgrade(1, "A", 1)}}}})
    local facts = M.Facts(list)
    assert(#facts == 2)
    assert(facts[1].kind == "mail" and facts[1].row.key == "Me")
    assert(facts[2].kind == "mail" and facts[2].row.key == "B")
    local rest = M.Facts(rows(M, {current = "Me", characters = {Me = {name = "Me"}, A = {name = "A"}, C = {name = "C"}},
        rested = {A = {estimate = full}}, lists = {C = {upgrades = {upgrade(1, "A", 1)}}, Me = {upgrades = {upgrade(1, "A", 1)}}}}))
    assert(#rest == 2 and rest[1].kind == "rested" and rest[2].kind == "upgrades" and rest[2].row.key == "C")
    assert(#M.Facts(rows(M, {characters = {A = {name = "A"}}})) == 0)
end)

test("where a character was comes along, also for one only known by its note", function()
    local _, M = load()
    local list = rows(M, {characters = {A = {name = "A"}}, journeys = {A = {zone = "Silberwald"}, Otto = {note = "x"}}})
    assert(byKey(list, "A").journey.zone == "Silberwald" and byKey(list, "Otto").journey.note == "x")
    assert(byKey(list, "Otto").name == "Otto")
end)
