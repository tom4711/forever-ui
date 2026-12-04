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

test("the recommended talent is outlined and the list uses the three text colors", function()
    local ns = {}
    loadAddon("UI/Theme.lua", ns)
    withGlobals({GetLocale = function() return "deDE" end}, function()
        loadAddon("Locales.lua", ns)
    end)
    loadAddon("Modules/Talents/Model.lua", ns)
    loadAddon("Modules/Talents/View.lua", ns)
    local guide = ns.TalentGuide
    local function button(name)
        return {spellName = name, shown = false, color = nil,
            Show = function(self) self.shown = true end,
            Hide = function(self) self.shown = false end,
            SetVertexColor = function(self, r, g, b) self.color = {r, g, b} end}
    end
    local frost = button("Verbesserter Frostblitz")
    local duplicate = button("Verbesserter Frostblitz")
    local other = button("Erfrierung")
    duplicate.shown, other.shown = true, true
    guide.Mark({frost, duplicate, other}, "Verbesserter Frostblitz")
    assert(frost.shown == true and frost.color[1] == 1 and frost.color[2] == 0.82 and frost.color[3] == 0.42)
    assert(duplicate.shown == false, "only the first matching talent is outlined")
    assert(other.shown == false, "only the next talent is outlined")
    guide.Mark({frost, duplicate, other}, nil)
    assert(frost.shown == false and duplicate.shown == false and other.shown == false)
    local ranks = {["Verbesserter Frostblitz"] = 5}
    local function rankOf(name)
        if ranks[name] == nil then return 0 end
        return ranks[name]
    end
    local rows = guide.Rows("MAGE", rankOf)
    assert(rows[1].name == "Verbesserter Frostblitz" and rows[1].color[1] == 0.53, "a finished talent is muted")
    assert(rows[2].name == "Erfrierung" and rows[2].color[1] == 1, "the next talent is gold")
    assert(rows[3].color[1] == 0.79, "a later talent stays in the normal text color")
    rows = guide.Rows("MAGE", function() return false end)
    assert(rows[1].color[1] == 0.79 and rows[2].color[1] == 0.79, "an unreadable rank leaves every row in the normal color")
    assert(guide.Order.MAGE and guide.Next("ROGUE", function() return 0 end) == nil)
end)

test("the inactive talent choice stays selectable at rank zero", function()
    local ns = {}
    loadAddon("Modules/Talents/Model.lua", ns)
    loadAddon("Modules/Talents/View.lua", ns)
    local guide = ns.TalentGuide
    local first, second = "Konzentriertes Feuer", "Belastbarkeit-Ausbildung"
    local node = {currentRank = 1, entryIDs = {11, 12}, activeEntry = 12}
    local secret = {}

    withGlobals({
        C_ClassTalents = {GetActiveConfigID = function() return 1 end},
        C_Traits = {
            GetConfigInfo = function() return {treeIDs = {2}} end,
            GetTreeNodes = function() return {3} end,
            GetNodeInfo = function() return node end,
            GetEntryInfo = function(_, id) return {definitionID = id} end,
            GetDefinitionInfo = function(id) return {spellID = id} end,
        },
        C_Spell = {GetSpellInfo = function(id) return {name = id == 11 and first or second} end},
        issecretvalue = function(value) return value == secret end,
    }, function()
        local function checkChoice()
            local rankOf = guide.RankLookup()
            assert(guide.Next("HUNTER", rankOf) == first, "Next must consider the inactive choice")
            assert(rankOf(first) == 0 and rankOf(second) == 1)
        end
        checkChoice()
        node.activeEntry = {entryID = 12}
        checkChoice()

        node.activeEntry = secret
        assert(guide.RankLookup()(first) == false)
        node.activeEntry = {entryID = secret}
        assert(guide.RankLookup()(second) == false)

        node.activeEntry = nil
        local rankOf = guide.RankLookup()
        assert(rankOf(first) == 1 and rankOf(second) == 1, "without an active entry the node rank still applies")
    end)
end)
