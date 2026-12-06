test("weights follow the guide order and ignore unused stats", function()
    local ns = {}; loadAddon("Modules/Crafting/Weights.lua", ns)
    local W = ns.CraftWeights
    local hunter = W.For("HUNTER", "BEAST_MASTERY")
    assert(hunter.ITEM_MOD_AGILITY_SHORT == 0.6, "agility is third after weapon damage and hit")
    assert(hunter.ITEM_MOD_STAMINA_SHORT == 0.2)
    assert((hunter.ITEM_MOD_STRENGTH_SHORT or 0) == 0)
    local warrior = W.For("WARRIOR", W.Specs.WARRIOR.default)
    assert((warrior.ITEM_MOD_INTELLECT_SHORT or 0) == 0 and (warrior.ITEM_MOD_SPIRIT_SHORT or 0) == 0)
    assert(W.For("MAGE", nil) == W.For("MAGE", "FROST"), "no spec falls back to the class default")
end)

test("item score adds weighted stats, armor and weapon dps", function()
    local ns = {}; loadAddon("Modules/Crafting/Weights.lua", ns)
    local W = ns.CraftWeights
    local vest = {kind = "armor", stats = {ITEM_MOD_AGILITY_SHORT = 5, ITEM_MOD_SPIRIT_SHORT = 5, RESISTANCE0_NAME = 100}}
    assert(math.abs(W.Score(vest, "HUNTER", "BEAST_MASTERY") - (5 * 0.6 + 5 * 0.2 + 100 * 0.02)) < 1e-6)
    local spiritRobe = {kind = "armor", stats = {ITEM_MOD_SPIRIT_SHORT = 8}}
    assert(W.Score(spiritRobe, "WARRIOR", W.Specs.WARRIOR.default) == 0)
    local bow = {kind = "weapon", slot = "INVTYPE_RANGED", subclass = "BOW", dps = 10, stats = {}}
    assert(W.Score(bow, "HUNTER", "BEAST_MASTERY") == 100, "weapon damage first: 10 x top weight 1.0 per dps")
    local sword = {kind = "weapon", slot = "INVTYPE_WEAPON", subclass = "SWORD1H", dps = 10, stats = {ITEM_MOD_AGILITY_SHORT = 2}}
    assert(math.abs(W.Score(sword, "HUNTER", "BEAST_MASTERY") - 1.2) < 1e-6, "hunter melee counts stats only")
    local wand = {kind = "weapon", slot = "INVTYPE_RANGEDRIGHT", subclass = "WAND", dps = 8, stats = {}}
    assert(W.Score(wand, "PRIEST", "DISCIPLINE") == 80)
    local staff = {kind = "weapon", slot = "INVTYPE_2HWEAPON", subclass = "STAFF", dps = 8, stats = {}}
    assert(W.Score(staff, "PRIEST", "DISCIPLINE") == 0, "caster melee dps counts 0")
end)

test("every class has tabs, a default among them, and weights for every tab", function()
    local ns = {}; loadAddon("Modules/Crafting/Weights.lua", ns)
    local W = ns.CraftWeights
    for _, class in ipairs({"HUNTER","WARRIOR","ROGUE","DRUID","PALADIN","PRIEST","SHAMAN","MAGE","WARLOCK"}) do
        local s = W.Specs[class]
        assert(s and #s.tabs == 3, class)
        local found
        for _, tab in ipairs(s.tabs) do
            if tab == s.default then found = true end
            assert(W.Has(class, tab), class .. " " .. tab .. " has no weights list of its own")
        end
        assert(found, class .. " default")
    end
    assert(W.For("PALADIN", "RETRIBUTION").ITEM_MOD_HIT_RATING_SHORT == W.For("PALADIN", "RETRIBUTION").ITEM_MOD_EXPERTISE_RATING_SHORT, "ties share a rank")
    assert(W.Score(nil, "MAGE", "FROST") == 0)
end)
