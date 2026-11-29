local ns = {Read = {}}
loadAddon("Core/Read.lua", ns)
loadAddon("Modules/Reagents.lua", ns)
local Reagents = ns.Reagents

local function knowing(...)
    local set = {}
    for _, id in ipairs({...}) do set[id] = true end
    return function(id) return set[id] == true end
end

test("reagents follow the highest known spell rank", function()
    local needed = Reagents.Needed(Reagents.Groups.DRUID, knowing(20484, 20739, 21849))
    assert(#needed == 2)
    assert(needed[1].key == "REBIRTH" and needed[1].item == 17035, "rank 2 Rebirth uses Stranglethorn Seeds")
    assert(needed[2].key == "GIFT" and needed[2].item == 17021)
end)

test("classes without the spell yet get no reagent warning", function()
    assert(#Reagents.Needed(Reagents.Groups.PALADIN, knowing()) == 0)
    assert(#Reagents.Needed(nil, knowing(697)) == 0, "classes without reagents are ignored")
    local warlock = Reagents.Needed(Reagents.Groups.WARLOCK, knowing(697))
    assert(#warlock == 1 and warlock[1].item == 6265)
end)

test("the reagent warning fires once per drop below the threshold", function()
    local low, warn = Reagents.Transition(false, 4, 5)
    assert(low and warn)
    low, warn = Reagents.Transition(low, 3, 5)
    assert(low and not warn, "no repeat while still low")
    low, warn = Reagents.Transition(low, 20, 5)
    assert(not low and not warn)
    low, warn = Reagents.Transition(low, nil, 5)
    assert(not low and not warn, "unknown counts keep the last state")
    assert(select(2, Reagents.Transition(false, 0, 0)) == false, "0 disables the warning")
end)
