local function loadModel()
    local ns = {}
    loadAddon("Modules/Healing/Model.lua", ns)
    return ns.HealingModel, ns
end

test("HealingModel defaults per healer class", function()
    local M = loadModel()
    local slots = M.Defaults("PRIEST")
    assert(#slots == 8)
    assert(slots[1].action == "target" and slots[1].combo == "1")
    assert(slots[2].action == "lesserHeal" and slots[2].combo == "2")
    assert(slots[3].action == "renew" and slots[3].combo == "shift-2")
    assert(slots[4].action == "shield" and slots[4].combo == "ctrl-2")
    assert(slots[5].action == "menu" and slots[5].combo == "alt-2")
    assert(slots[6].action == nil and slots[6].combo == nil)
    assert(M.Defaults("PALADIN")[2].action == "holyLight")
    assert(M.Defaults("PALADIN")[3].action == nil)
    assert(M.Defaults("SHAMAN")[2].action == "healingWave")
    assert(M.Defaults("DRUID")[2].action == "healingTouch")
    assert(M.Defaults("DRUID")[3].action == "rejuvenation")
    assert(M.Defaults("WARRIOR") == nil)
    assert(M.Defaults("PRIEST") ~= slots, "defaults must be a fresh copy")
end)

test("HealingModel.Load drops invalid and duplicate slots", function()
    local M = loadModel()
    local loaded = M.Load({enabled = false, slots = {
        {action = "flashHeal", combo = "2"},
        {action = "bogus", combo = "3"},
        {action = "renew", combo = "2"},
        {action = 5, combo = "meta-9"},
    }})
    assert(loaded.enabled == false)
    assert(#loaded.slots == 8)
    assert(loaded.slots[1].action == "flashHeal" and loaded.slots[1].combo == "2")
    assert(loaded.slots[2].action == nil and loaded.slots[2].combo == "3")
    assert(loaded.slots[3].action == "renew" and loaded.slots[3].combo == nil)
    assert(loaded.slots[4].action == nil and loaded.slots[4].combo == nil)
    local fresh = M.Load(nil)
    assert(fresh.enabled == true and fresh.slots == nil)
    assert(M.Load({slots = "x"}).slots == nil)
    local many = {}
    for index = 1, 12 do many[index] = {action = "target"} end
    assert(#M.Load({slots = many}).slots == 8)
end)

test("HealingModel.Assign rejects a used combo", function()
    local M = loadModel()
    local slots = M.Defaults("PRIEST")
    local ok, reason = M.Assign(slots, 6, "2")
    assert(ok == false and reason == "conflict")
    assert(M.Assign(slots, 2, "2") == true, "a slot may keep its own combo")
    assert(M.Assign(slots, 6, "ctrl-3") == true and slots[6].combo == "ctrl-3")
    assert(M.Assign(slots, 6, nil) == true and slots[6].combo == nil)
    assert(M.Assign(slots, 6, "meta-1") == false)
end)

test("HealingModel macros reject unsafe names", function()
    local M = loadModel()
    assert(M.ClickMacro("party1", "Heal") == "/cast [@party1,help,nodead] Heal")
    assert(M.KeyMacro("Renew") == "/cast [@mouseover,help,nodead][@target,help,nodead][@player] Renew")
    for _, name in ipairs({"a;b", "a]", "[a", "a\nb", ""}) do
        assert(M.ClickMacro("party1", name) == nil and M.KeyMacro(name) == nil, name)
    end
    assert(M.ClickMacro("party1", nil) == nil and M.KeyMacro(nil) == nil)
    assert(M.ClickMacro(nil, "Heal") == nil)
end)

test("HealingModel.Attributes builds click macros per unit", function()
    local M = loadModel()
    local attributes = M.Attributes(M.Defaults("PRIEST"), {lesserHeal = "Lesser Heal", renew = "Renew"}, "party2", "togglemenu")
    assert(attributes.type1 == "target" and attributes.macrotext1 == false)
    assert(attributes.type2 == "macro")
    assert(attributes.macrotext2 == "/cast [@party2,help,nodead] Lesser Heal")
    assert(attributes["shift-type2"] == "macro")
    assert(attributes["shift-macrotext2"] == "/cast [@party2,help,nodead] Renew")
    assert(attributes["ctrl-type2"] == false and attributes["ctrl-macrotext2"] == false)
    assert(attributes["alt-type2"] == "togglemenu")
    assert(attributes.type3 == false)
    local count = 0
    for _ in pairs(attributes) do count = count + 1 end
    assert(count == 40)
end)

test("HealingModel.Attributes restores menu without a menu slot", function()
    local M = loadModel()
    local slots = M.Load({slots = {{action = "renew", combo = "alt-2"}}}).slots
    local attributes = M.Attributes(slots, {renew = "Renew"}, "party1", "togglemenu")
    assert(attributes["alt-type2"] == "togglemenu")
    assert(attributes["alt-macrotext2"] == false)
    assert(M.Attributes(slots, {}, nil, "menu")["alt-type2"] == "menu")
end)
