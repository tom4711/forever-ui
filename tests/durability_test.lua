local ns = {}
loadAddon("Core/Read.lua", ns)
loadAddon("Modules/Durability.lua", ns)
local D = ns.Durability

test("durability reports the most worn item and the average", function()
    local summary = D.Summarize({
        {slot = 1, current = 50, maximum = 100},
        {slot = 5, current = 30, maximum = 120},
        {slot = 16, current = 90, maximum = 90},
        {slot = 3},
    })
    assert(summary.items == 3 and summary.lowestSlot == 5 and summary.lowest == 25)
    assert(math.abs(summary.average - 175 / 3) < 0.001 and summary.broken == 0)
    assert(D.Summarize({{slot = 1}}) == nil, "no durable items means nothing to show")
end)

test("durability levels color worn, low and broken equipment", function()
    assert(D.Level({lowest = 80, broken = 0}, 20) == "good")
    assert(D.Level({lowest = 50, broken = 0}, 20) == "worn")
    assert(D.Level({lowest = 19, broken = 0}, 20) == "low")
    assert(D.Level({lowest = 0, broken = 1}, 20) == "broken")
end)

test("the durability warning fires once until the gear is repaired", function()
    local low, warn = D.Transition(false, {lowest = 15}, 20)
    assert(low and warn)
    low, warn = D.Transition(low, {lowest = 10}, 20)
    assert(low and not warn)
    low, warn = D.Transition(low, {lowest = 100}, 20)
    assert(not low and not warn)
    assert(select(2, D.Transition(false, {lowest = 1}, 0)) == false, "off when warnings are disabled")
end)
