test("the next recommended talent is the first name still short of its rank", function()
    local ns = {}
    loadAddon("Modules/Talents/Model.lua", ns)
    local guide = ns.TalentGuide
    assert(guide.Order.HUNTER[1].name == "Tödliche Aspekte" and guide.Order.HUNTER[1].need == 5)
    assert(guide.Order.PRIEST[1].name == "Zauberstab-Spezialisierung" and guide.Order.PRIEST[1].need == 2)
    assert(guide.Order.ROGUE and guide.Order.WARRIOR, "every class has a list")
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
    assert(guide.Next("MONK", rankOf) == nil, "a class without a list has no next talent")
    assert(guide.Order.HUNTER[1].en == "Deadly Aspects")
    assert(guide.Next("HUNTER", function(name) return name == "Deadly Aspects" and 1 or nil end) == "Tödliche Aspekte",
        "an English client rank still selects the same next talent")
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
    local failed = button(frost.spellName)
    failed.Show = function(self)
        self.shown = true
        error("protected Show")
    end
    assert(pcall(guide.Mark, {failed}, frost.spellName) and not failed.shown,
        "a failed Show is caught and the outline is hidden")
    assert(pcall(guide.Mark, {failed, frost, duplicate}, frost.spellName))
    assert(not failed.shown and frost.shown and not duplicate.shown, "only the first successful match is outlined")
    failed.SetVertexColor = function() error("protected SetVertexColor") end
    assert(pcall(guide.Mark, {failed, frost}, frost.spellName))
    assert(not failed.shown and frost.shown)
    frost.Hide = function() error("protected Hide") end
    frost.SetShown = function(self, shown) self.shown = shown end
    assert(pcall(guide.Mark, {frost}, nil) and not frost.shown)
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
    assert(guide.Order.MAGE and guide.Next("MONK", function() return 0 end) == nil)
    local english = button("Improved Frostbolt")
    local englishOther = button("Frostbite")
    englishOther.shown = true
    guide.Mark({english, englishOther}, "Verbesserter Frostblitz")
    assert(english.shown == true and englishOther.shown == false, "the English spell name gets the same outline")
    withGlobals({GetLocale = function() return "enUS" end}, function()
        local shown = guide.Rows("MAGE", rankOf)
        assert(shown[1].name == "Improved Frostbolt" and shown[2].name == "Frostbite")
    end)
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

test("failed trait reads leave the next talent unreadable", function()
    local ns = {}
    loadAddon("Modules/Talents/Model.lua", ns)
    loadAddon("Modules/Talents/View.lua", ns)
    local guide = ns.TalentGuide
    local name = "Konzentriertes Feuer"
    local failedRead

    local function stub(api, value)
        return function()
            if failedRead == api then error("protected " .. api) end
            return value
        end
    end
    local traits = {
        GetConfigInfo = function() return {treeIDs = {2}} end,
        GetTreeNodes = stub("GetTreeNodes", {3}),
        GetNodeInfo = stub("GetNodeInfo", {currentRank = 0, entryIDs = {4}}),
        GetEntryInfo = stub("GetEntryInfo", {definitionID = 5}),
        GetDefinitionInfo = stub("GetDefinitionInfo", {spellID = 6}),
    }
    local spells = {GetSpellInfo = stub("GetSpellInfo", {name = name})}
    local secret = {}
    withGlobals({
        C_ClassTalents = {GetActiveConfigID = function() return 1 end},
        C_Traits = traits,
        C_Spell = spells,
        issecretvalue = function(value) return value == secret end,
    }, function()
        assert(guide.Next("HUNTER", guide.RankLookup()) == name)
        for _, api in ipairs({"GetNodeInfo", "GetTreeNodes", "GetEntryInfo", "GetDefinitionInfo", "GetSpellInfo"}) do
            failedRead = api
            local rankOf = guide.RankLookup()
            assert(guide.Next("HUNTER", rankOf) == nil)
            assert(rankOf(name) == false and rankOf("Tödliche Aspekte") == false, api .. " must block all ranks")
        end
        failedRead = nil
        traits.GetNodeInfo = function() return {currentRank = 0, entryIDs = secret} end
        assert(guide.RankLookup()(name) == false, "secret entryIDs are unreadable")
        traits.GetNodeInfo = function() return {currentRank = 0, entryIDs = {secret}} end
        assert(guide.RankLookup()(name) == false, "a secret entry ID is unreadable")
        traits.GetNodeInfo = function() return {currentRank = 0, entryIDs = {4}} end
        local getEntryInfo = traits.GetEntryInfo
        traits.GetEntryInfo = function() return {definitionID = secret} end
        assert(guide.RankLookup()(name) == false, "a secret definition ID is unreadable")
        traits.GetEntryInfo = getEntryInfo
        spells.GetSpellInfo = function() return {name = ""} end
        assert(guide.RankLookup()(name) == nil, "an empty name is not a node")
        spells.GetSpellInfo = function() end
        assert(guide.RankLookup()(name) == nil, "no spell info is not a node")
        traits.GetNodeInfo = function() end
        assert(guide.RankLookup()(name) == nil, "no node info is not a node")

        local later = "Belastbarkeit-Ausbildung"
        local emptyStage
        traits.GetTreeNodes = function() return {3, 4} end
        traits.GetNodeInfo = function(_, id)
            if id == 3 and emptyStage == "node" then return true end
            return {currentRank = 0, entryIDs = {id}}
        end
        traits.GetEntryInfo = function(_, id)
            if id == 3 and emptyStage == "entry" then return true end
            return {definitionID = id}
        end
        traits.GetDefinitionInfo = function(id) return {spellID = id} end
        spells.GetSpellInfo = function(id)
            if id == 3 and emptyStage == "spell" then return true end
            return {name = id == 3 and name or later}
        end
        for _, stage in ipairs({"node", "entry", "spell"}) do
            emptyStage = stage
            local rankOf = guide.RankLookup()
            assert(rankOf(name) == nil and guide.Next("HUNTER", rankOf) == later,
                "a successful non-table " .. stage .. " result does not block a later talent")
        end
    end)
end)

test("refresh prefers a visible talent button when spell names repeat", function()
    local ns = {}
    loadAddon("Modules/Talents/Model.lua", ns)
    loadAddon("Modules/Talents/View.lua", ns)
    local guide = ns.TalentGuide
    local name = "Konzentriertes Feuer"
    local function frame(visibility)
        local border = {
            SetTexture = function() end,
            SetAllPoints = function() end,
            Show = function(self) self.shown = true end,
            Hide = function(self) self.shown = false end,
        }
        return {spellName = name, IsVisible = visibility, CreateTexture = function() return border end}, border
    end
    local hidden, hiddenBorder = frame(function() return false end)
    local unknown, unknownBorder = frame(function() error("protected IsVisible") end)
    local visible, visibleBorder = frame(function() return true end)
    local secretTrue = false
    local mark = guide.Mark
    guide.Mark = function(buttons, nextName)
        assert(buttons and (#buttons == 1 or #buttons == 0), "discovery returns one border for the shared name")
        mark(buttons, nextName)
    end
    guide.RankLookup = function()
        return function(spell) if spell == name then return 0 end end
    end

    withGlobals({
        UnitClass = function() return "Jäger", "HUNTER" end,
        PlayerSpellsFrame = {GetChildren = function() return hidden, unknown end},
        ClassTalentFrame = {GetChildren = function() return visible end},
        issecretvalue = function(value) return secretTrue and value == true end,
    }, function()
        guide.Refresh()
        assert(visibleBorder.shown and not hiddenBorder.shown and not unknownBorder.shown)

        secretTrue = true
        guide.Refresh()
        assert(not hiddenBorder.shown and not unknownBorder.shown and not visibleBorder.shown,
            "a secret visibility result does not outline a hidden talent")

        secretTrue = false
        visible.IsVisible = function() return 1 end
        guide.Refresh()
        assert(not hiddenBorder.shown and not visibleBorder.shown, "only boolean true counts as visible")
    end)
end)

test("the talent list captures clicks and refresh clears unreadable recommendations", function()
    local close
    local ns = {
        L = {RECOMMENDED_TALENTS = "Recommended talents"},
        UI = {CloseButton = function(_, callback) close = callback end},
    }
    loadAddon("UI/Theme.lua", ns)
    loadAddon("Modules/Talents/Model.lua", ns)
    loadAddon("Modules/Talents/View.lua", ns)
    local guide = ns.TalentGuide
    local name = "Konzentriertes Feuer"
    local function noop() end
    local function widget()
        return {
            SetSize = noop, SetHeight = noop, SetPoint = noop, SetFrameStrata = noop,
            SetAllPoints = noop, SetColorTexture = noop, SetText = noop,
            EnableMouse = function(self, enabled) self.mouse = enabled end,
            Show = function(self) self.shown = true end,
            Hide = function(self) self.shown = false end,
            IsShown = function(self) return self.shown end,
            SetScrollChild = function(self, child) self.scrollChild = child end,
            SetTextColor = function(self, red) self.red = red end,
        }
    end
    local window, scroll
    local border = widget()
    local talent = {spellName = name, talentMark = border, IsVisible = function() return true end}
    local specialFrames = {}
    guide.RankLookup = function()
        return function(spell) if spell == name then return 0 end end
    end
    withGlobals({
        UIParent = {},
        UISpecialFrames = specialFrames,
        PlayerSpellsFrame = {GetChildren = function() return talent end},
        ClassTalentFrame = false,
        UnitClass = function() return "Jäger", "HUNTER" end,
        CreateFrame = function(kind, frameName, parent)
            local frame = widget()
            frame.CreateTexture = widget
            frame.CreateFontString = widget
            if parent == UIParent then window = frame; window.name = frameName end
            if kind == "ScrollFrame" then scroll = frame end
            return frame
        end,
    }, function()
        guide.Toggle()
        assert(window.mouse and window.name == "ForeverUIRecommendedTalents", "the named window intercepts clicks")
        assert(specialFrames[1] == window.name and close)
        assert(scroll and scroll.scrollChild)

        guide.Refresh()
        assert(border.shown and scroll.scrollChild.rows[2].red == 1)
        guide.RankLookup = function() error("protected RankLookup") end
        assert(pcall(guide.Refresh) and not border.shown, "a failed lookup clears the old outline")
        assert(scroll.scrollChild.rows[2].red == 0.79, "a failed lookup clears the gold row")
        close()
        assert(not window.shown)
    end)
end)

test("refresh hides a texture whose talent outline setup throws", function()
    local ns = {}
    loadAddon("Modules/Talents/Model.lua", ns)
    loadAddon("Modules/Talents/View.lua", ns)
    local guide = ns.TalentGuide
    local name = "Konzentriertes Feuer"
    local border = {
        shown = true,
        SetTexture = function() end,
        SetAllPoints = function() error("protected SetAllPoints") end,
        Hide = function(self) self.shown = false end,
    }
    local talent = {spellName = name, IsVisible = function() return true end, CreateTexture = function() return border end}
    guide.RankLookup = function()
        return function(spell) if spell == name then return 0 end end
    end
    withGlobals({
        UnitClass = function() return "Jäger", "HUNTER" end,
        PlayerSpellsFrame = {GetChildren = function() return talent end},
        ClassTalentFrame = false,
    }, function()
        guide.Refresh()
        assert(not border.shown and not talent.talentMark, "failed setup leaves no visible or cached overlay")
    end)
end)

test("talent outline blends additively and is cropped to the ring", function()
    local ns = {}
    loadAddon("Modules/Talents/Model.lua", ns)
    loadAddon("Modules/Talents/View.lua", ns)
    local guide = ns.TalentGuide
    local name = "Konzentriertes Feuer"
    local border = {
        SetTexture = function() end,
        SetAllPoints = function() end,
        SetBlendMode = function(self, mode) self.blend = mode end,
        SetTexCoord = function(self, ...) self.coords = {...} end,
        Show = function(self) self.shown = true end,
        Hide = function(self) self.shown = false end,
    }
    local talent = {spellName = name, IsVisible = function() return true end, CreateTexture = function() return border end}
    guide.RankLookup = function()
        return function(spell) if spell == name then return 0 end end
    end
    withGlobals({
        UnitClass = function() return "Jäger", "HUNTER" end,
        PlayerSpellsFrame = {GetChildren = function() return talent end},
        ClassTalentFrame = false,
    }, function()
        guide.Refresh()
        assert(border.shown, "the recommended talent is outlined")
        assert(border.blend == "ADD", "the border's black background must not cover the icon")
        local c = border.coords
        assert(c and #c == 4 and c[1] > 0 and c[2] < 1 and c[3] > 0 and c[4] < 1,
            "the texture is cropped so the ring sits on the button edge")
    end)
end)

test("a recommended talent that is still locked is reported and not outlined", function()
    local ns = {L = {RECOMMENDED_TALENTS = "Recommended talents", TALENT_LOCKED = "locked"}}
    loadAddon("Modules/Talents/Model.lua", ns)
    loadAddon("Modules/Talents/View.lua", ns)
    local guide = ns.TalentGuide
    local wand, penance = "Zauberstab-Spezialisierung", "Sühne"
    local ranks = {[wand] = 2, [penance] = 0}
    local function rankOf(name) return ranks[name] end
    local open = {}
    local function availableOf(name) return open[name] end

    assert(guide.Next("PRIEST", rankOf) == penance)
    assert(guide.Locked("PRIEST", rankOf, availableOf) == false, "unknown availability is not treated as locked")
    open[penance] = false
    assert(guide.Locked("PRIEST", rankOf, availableOf) == true)
    open[penance] = true
    assert(guide.Locked("PRIEST", rankOf, availableOf) == false)
    assert(guide.Locked("PRIEST", rankOf, nil) == false, "a missing availability lookup is unknown")
    open.Penance = false
    assert(guide.Locked("PRIEST", rankOf, availableOf) == true, "any client name reporting locked counts")
    open.Penance = nil

    open[penance] = false
    local rows = guide.Rows("PRIEST", rankOf, availableOf)
    assert(rows[2].name:find("locked", 1, true) and rows[2].color[1] == 1, "the locked next row stays gold with a hint")
    assert(not rows[1].name:find("locked", 1, true))

    local border = {
        Show = function(self) self.shown = true end,
        Hide = function(self) self.shown = false end,
    }
    local talent = {spellName = penance, talentMark = border, IsVisible = function() return true end}
    guide.RankLookup = function() return rankOf, availableOf end
    withGlobals({
        UnitClass = function() return "Priester", "PRIEST" end,
        PlayerSpellsFrame = {GetChildren = function() return talent end},
        ClassTalentFrame = false,
    }, function()
        guide.Refresh()
        assert(not border.shown, "a locked talent gets no outline")
        open[penance] = true
        guide.Refresh()
        assert(border.shown, "an available talent is outlined")
    end)
end)

test("trait lookup reports node availability from gates and edges", function()
    local ns = {}
    loadAddon("Modules/Talents/Model.lua", ns)
    loadAddon("Modules/Talents/View.lua", ns)
    local guide = ns.TalentGuide
    local secret = {}
    local node = {currentRank = 0, entryIDs = {11}}
    withGlobals({
        C_ClassTalents = {GetActiveConfigID = function() return 1 end},
        C_Traits = {
            GetConfigInfo = function() return {treeIDs = {2}} end,
            GetTreeNodes = function() return {3} end,
            GetNodeInfo = function() return node end,
            GetEntryInfo = function(_, id) return {definitionID = id} end,
            GetDefinitionInfo = function(id) return {spellID = id} end,
        },
        C_Spell = {GetSpellInfo = function() return {name = "Sühne"} end},
        issecretvalue = function(value) return value == secret end,
    }, function()
        local function available()
            local _, availableOf = guide.RankLookup()
            return availableOf("Sühne")
        end
        assert(available() == nil, "missing fields are unknown")
        node.isAvailable, node.meetsEdgeRequirements = true, true
        assert(available() == true)
        node.isAvailable = false
        assert(available() == false, "an unmet tier gate locks the talent")
        node.isAvailable, node.meetsEdgeRequirements = true, false
        assert(available() == false, "an unmet arrow requirement locks the talent")
        node.isAvailable, node.meetsEdgeRequirements = secret, secret
        assert(available() == nil, "secret availability is unknown")
    end)
end)

test("a locked next talent hands the outline to the first open recommended talent", function()
    local ns = {L = {RECOMMENDED_TALENTS = "Recommended talents", TALENT_LOCKED = "locked",
        TALENT_OPEN_NOW = "open now"}}
    loadAddon("Modules/Talents/Model.lua", ns)
    loadAddon("Modules/Talents/View.lua", ns)
    local guide = ns.TalentGuide
    -- Seraphine: Benediction 5/5, the next recommended talent is gated, only Divine Strength is open.
    local ranks = {["Segnung"] = 5, ["Verbessertes Richturteil"] = 0, ["Göttliche Stärke"] = 0,
        ["Champion des Lichts"] = 0}
    local open = {["Segnung"] = true, ["Verbessertes Richturteil"] = false, ["Göttliche Stärke"] = true,
        ["Champion des Lichts"] = false}
    local function rankOf(name) return ranks[name] end
    local function availableOf(name) return open[name] end

    assert(guide.Next("PALADIN", rankOf) == "Verbessertes Richturteil")
    assert(guide.Locked("PALADIN", rankOf, availableOf) == true)
    assert(guide.OpenAlternative("PALADIN", rankOf, availableOf) == "Göttliche Stärke")
    assert(guide.OpenAlternative("PALADIN", rankOf, nil) == nil, "unknown availability offers nothing")
    open["Göttliche Stärke"] = nil
    assert(guide.OpenAlternative("PALADIN", rankOf, availableOf) == nil, "only a talent the client reports open")
    open["Göttliche Stärke"] = true
    ranks["Göttliche Stärke"] = 1
    assert(guide.OpenAlternative("PALADIN", rankOf, availableOf) == nil, "a finished talent is not offered")
    ranks["Göttliche Stärke"] = 0

    local rows = guide.Rows("PALADIN", rankOf, availableOf)
    local strength
    for _, row in ipairs(rows) do
        if row.name:find("Göttliche Stärke", 1, true) then strength = row end
    end
    assert(strength.name:find("open now", 1, true) and strength.color[1] == 1, "the open alternative is gold with a hint")

    local judgement = {Show = function(self) self.shown = true end, Hide = function(self) self.shown = false end}
    local divine = {Show = function(self) self.shown = true end, Hide = function(self) self.shown = false end}
    local buttons = {
        {spellName = "Verbessertes Richturteil", talentMark = judgement, IsVisible = function() return true end},
        {spellName = "Göttliche Stärke", talentMark = divine, IsVisible = function() return true end},
    }
    guide.RankLookup = function() return rankOf, availableOf end
    withGlobals({
        UnitClass = function() return "Paladin", "PALADIN" end,
        PlayerSpellsFrame = {GetChildren = function() return unpack(buttons) end},
        ClassTalentFrame = false,
    }, function()
        guide.Refresh()
        assert(not judgement.shown, "the locked talent gets no outline")
        assert(divine.shown, "the open alternative is outlined")
    end)
end)

test("talent outline sits outside the button and pulses so it stands out", function()
    local ns = {}
    loadAddon("Modules/Talents/Model.lua", ns)
    loadAddon("Modules/Talents/View.lua", ns)
    local guide = ns.TalentGuide
    local name = "Konzentriertes Feuer"
    local group = {animations = {}}
    function group:SetLooping(mode) self.looping = mode end
    function group:Play() self.playing = true end
    function group:CreateAnimation(kind)
        local animation = {kind = kind}
        function animation:SetFromAlpha(value) self.from = value end
        function animation:SetToAlpha(value) self.to = value end
        function animation:SetDuration(value) self.duration = value end
        self.animations[#self.animations + 1] = animation
        return animation
    end
    local border = {points = {}}
    function border:SetTexture() end
    function border:SetAllPoints() end
    function border:ClearAllPoints() self.points = {} end
    function border:SetPoint(...) self.points[#self.points + 1] = {...} end
    function border:SetBlendMode(mode) self.blend = mode end
    function border:SetTexCoord() end
    function border:Show() self.shown = true end
    function border:Hide() self.shown = false end
    function border:CreateAnimationGroup() return group end
    local talent = {spellName = name, IsVisible = function() return true end, CreateTexture = function() return border end,
        GetWidth = function() return 40 end}
    guide.RankLookup = function()
        return function(spell) if spell == name then return 0 end end
    end
    withGlobals({
        UnitClass = function() return "Jäger", "HUNTER" end,
        PlayerSpellsFrame = {GetChildren = function() return talent end},
        ClassTalentFrame = false,
    }, function()
        guide.Refresh()
        assert(border.shown)
        local topLeft = border.points[1]
        assert(topLeft and topLeft[1] == "TOPLEFT" and topLeft[3] < 0 and topLeft[4] > 0,
            "the ring is drawn outside the button edge")
        assert(group.looping == "BOUNCE" and group.playing, "the outline pulses")
        local alpha = group.animations[1]
        assert(alpha and alpha.kind == "Alpha" and alpha.from > alpha.to)
    end)
end)

test("every recommended talent has a German and an English name", function()
    local ns = {}
    loadAddon("Modules/Talents/Model.lua", ns)
    local guide = ns.TalentGuide
    local function check(order, label)
        for _, entry in ipairs(order) do
            assert(type(entry.name) == "string" and type(entry.en) == "string", label .. ": " .. tostring(entry.name))
            assert(entry.name ~= "Blutsauger", "Blutsauger is Drain Life, a spell without a talent node")
        end
    end
    for class, order in pairs(guide.Order) do check(order, class) end
    for class, specs in pairs(guide.SpecOrder) do
        for spec, order in pairs(specs) do check(order, class .. " " .. spec) end
    end
end)

test("warrior, rogue and shadow priest follow the list of their spec", function()
    local ns = {}
    loadAddon("Modules/Talents/Model.lua", ns)
    local guide = ns.TalentGuide
    local prot = guide.SpecOrder.WARRIOR.PROTECTION[1]
    assert(prot.name == "Schild-Spezialisierung" and prot.en == "Shield Specialization" and prot.need == 5)
    assert(guide.SpecOrder.ROGUE.SUBTLETY[1].name == "Günstige Gelegenheit")
    assert(guide.SpecOrder.PRIEST.SHADOW[1].en == "Blackout" and guide.SpecOrder.PRIEST.SHADOW[1].need == 5)
    assert(guide.OrderFor("WARRIOR", nil) == guide.SpecOrder.WARRIOR.FURY, "warrior without spec uses Fury")
    assert(guide.OrderFor("ROGUE", nil) == guide.SpecOrder.ROGUE.COMBAT, "rogue without spec uses Combat")
    assert(guide.OrderFor("PRIEST", "DISCIPLINE") == guide.Order.PRIEST, "a spec without its own list uses the class list")

    local ranks = {}
    local function rankOf(name) return ranks[name] or 0 end
    assert(guide.Next("PRIEST", rankOf, "SHADOW") == "Blackout")
    assert(guide.Next("PRIEST", rankOf) == "Zauberstab-Spezialisierung")

    assert(guide.GuessSpec("PRIEST", rankOf) == nil, "no points: class list")
    ranks.Blackout = 3
    assert(guide.GuessSpec("PRIEST", rankOf) == "SHADOW")
    ranks = {["Schild-Spezialisierung"] = 5}
    assert(guide.GuessSpec("WARRIOR", rankOf) == "PROTECTION")
    ranks = {Grausamkeit = 5}
    assert(guide.GuessSpec("WARRIOR", rankOf) == nil, "the default spec wins with its own points")
    assert(guide.GuessSpec("MAGE", rankOf) == nil)
end)

test("a talent listed twice is gold only in the row that is next", function()
    local ns = {L = {}}
    loadAddon("Modules/Talents/Model.lua", ns)
    loadAddon("Modules/Talents/View.lua", ns)
    local guide = ns.TalentGuide
    local ranks = {["Verbessertes Verwunden"] = 3, Abwehr = 2, ["Verbesserter Taktiker"] = 0}
    local function rankOf(name) return ranks[name] or 0 end
    withGlobals({GetLocale = function() return "deDE" end}, function()
        local rows = guide.Rows("WARRIOR", rankOf, nil, "ARMS")
        assert(rows[2].name == "Abwehr 2" and rows[2].color[1] == 0.53, "the reached first part is muted")
        assert(rows[3].color[1] == 1, "the next talent is gold")
        assert(rows[5].name == "Abwehr 3" and rows[5].color[1] == 0.79, "the later part is not gold yet")
    end)
end)

test("the spec comes from the client first and from learned points otherwise", function()
    local ns = {CraftWeights = {Specs = {PRIEST = {tabs = {"DISCIPLINE", "HOLY", "SHADOW"}}}}}
    loadAddon("Modules/Talents/Model.lua", ns)
    loadAddon("Modules/Talents/View.lua", ns)
    local guide = ns.TalentGuide
    local function rankOf(name) return name == "Blackout" and 5 or 0 end
    withGlobals({GetSpecialization = function() return 1 end}, function()
        assert(guide.CurrentSpec("PRIEST", rankOf) == "DISCIPLINE")
    end)
    withGlobals({GetSpecialization = false}, function()
        assert(guide.CurrentSpec("PRIEST", rankOf) == "SHADOW")
    end)
    assert(guide.CurrentSpec("MAGE", rankOf) == nil, "classes with one list have no spec")
end)
