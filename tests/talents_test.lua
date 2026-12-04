test("the next recommended talent is the first name still short of its rank", function()
    local ns = {}
    loadAddon("Modules/Talents/Model.lua", ns)
    local guide = ns.TalentGuide
    assert(guide.Order.HUNTER[1].name == "Tödliche Aspekte" and guide.Order.HUNTER[1].need == 5)
    assert(guide.Order.PRIEST[1].name == "Zauberstab-Spezialisierung" and guide.Order.PRIEST[1].need == 2)
    assert(guide.Order.ROGUE == nil and guide.Order.WARRIOR == nil)
    local ranks = {["Tödliche Aspekte"] = 1, ["Konzentriertes Feuer"] = 0}
    local function rankOf(name) return ranks[name] end
    assert(guide.Next("HUNTER", rankOf) == "Tödliche Aspekte", "rank 1 of 5 stays next")
    ranks["Tödliche Aspekte"] = 5
    assert(guide.Next("HUNTER", rankOf) == "Konzentriertes Feuer")
    assert(guide.Next("HUNTER", function(name)
        if name == "Falke beschwören" then return nil end
        return 5
    end) == nil, "a name without a node is skipped and a finished order has no next talent")
    assert(guide.Next("HUNTER", function() return false end) == nil, "an unreadable rank has no next talent")
    assert(guide.Next("ROGUE", rankOf) == nil)
end)
