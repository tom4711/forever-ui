local HOUR = 3600

local function withRested(setup, body)
    local live = {clock = 0, rested = 0, maximum = 1000, level = 10, resting = true, name = "Ylva", realm = "Realm"}
    local printed = {}
    local ns = {Print = function(message) printed[#printed + 1] = message end}
    local saved = setup and setup(live) or nil
    withGlobals({
        CreateFrame = function()
            local events = {RegisterEvent = function() end, SetScript = function(self, name, fn) self[name] = fn end}
            live.events = events
            return events
        end,
        GetServerTime = function() return live.clock end,
        UnitName = function() return live.name end,
        GetRealmName = function() return live.realm end,
        UnitLevel = function() return live.level end,
        UnitXPMax = function() return live.maximum end,
        GetXPExhaustion = function() return live.rested end,
        IsResting = function() return live.resting end,
        GetMaxPlayerLevel = function() return 60 end,
        GetLocale = function() return "enUS" end,
        ForeverUIRestedDB = false,
    }, function()
        loadAddon("Locales.lua", ns)
        loadAddon("Core/Read.lua", ns)
        loadAddon("Core/Format.lua", ns)
        loadAddon("Modules/Rested/Model.lua", ns)
        loadAddon("Modules/Rested/Controller.lua", ns)
        ForeverUIRestedDB = ns.RestedModel.Load(saved)
        function live:event(name, ...) self.events.OnEvent(self.events, name, ...) end
        body(ns, live, printed)
    end)
end

local function entry(name, fields)
    local e = {name = name, level = 10, maximum = 1000, rested = 0, resting = true, at = 0}
    for key, value in pairs(fields or {}) do e[key] = value end
    return e
end

test("logout saves the current character's rested state", function()
    withRested(nil, function(ns, live)
        ns.Rested.Init()
        live:event("PLAYER_ENTERING_WORLD", true, false)
        live.clock, live.rested, live.resting = 50, 42, false
        live:event("PLAYER_LOGOUT")
        local e = ForeverUIRestedDB.characters["Ylva-Realm"]
        assert(e and e.name == "Ylva" and e.rested == 42 and e.maximum == 1000 and e.resting == false and e.at == 50)
    end)
end)

test("exhaustion events before entering the world keep the saved logout state", function()
    withRested(function() return {version = 1, characters = {["Ylva-Realm"] = entry("Ylva")}} end, function(ns, live)
        ns.Rested.Init()
        live.clock, live.rested = 24 * HOUR, 168
        live:event("UPDATE_EXHAUSTION")
        assert(ForeverUIRestedDB.characters["Ylva-Realm"].rested == 0)
        live:event("PLAYER_ENTERING_WORLD", true, false)
        local e = ForeverUIRestedDB.characters["Ylva-Realm"]
        assert(e.learnedRank == 3 and e.rested == 168)
        assert(math.abs(ns.Rested.CurrentFactor() - 1.12) < 1e-9)
    end)
end)

test("others are listed without the current character and max level characters", function()
    withRested(function() return {version = 1, characters = {
        ["Ylva-Realm"] = entry("Ylva"), ["Thyra-Realm"] = entry("Thyra"),
        ["Nixie-Realm"] = entry("Nixie", {rested = 1400}), ["Old-Realm"] = entry("Old", {atCap = true})}} end,
    function(ns, live)
        ns.Rested.Init()
        live:event("PLAYER_ENTERING_WORLD", true, false)
        local rows = ns.Rested.Others(HOUR)
        assert(#rows == 2 and rows[1].name == "Nixie" and rows[2].name == "Thyra")
        assert(rows[1].rankSource == "unknown" and rows[1].level == 10 and rows[1].estimate)
    end)
end)

test("login names other characters that are fully rested", function()
    withRested(function(live)
        live.clock = 300 * HOUR
        return {version = 1, characters = {["Thyra-Realm"] = entry("Thyra"), ["Nixie-Realm"] = entry("Nixie", {resting = false})}}
    end, function(ns, live, printed)
        ns.Rested.Init()
        live:event("PLAYER_ENTERING_WORLD", true, false)
        assert(#printed == 1 and printed[1]:find("Thyra") and not printed[1]:find("Nixie"))
        live:event("PLAYER_ENTERING_WORLD", false, false)
        assert(#printed == 1, "zoning does not repeat the notice")
    end)
end)

test("a learned rank that differs from the entered rank is reported", function()
    withRested(function() return {version = 1, characters = {["Ylva-Realm"] = entry("Ylva", {manualRank = 1})}} end,
    function(ns, live, printed)
        ns.Rested.Init()
        live.clock, live.rested = 24 * HOUR, 168
        live:event("PLAYER_ENTERING_WORLD", true, false)
        local e = ForeverUIRestedDB.characters["Ylva-Realm"]
        assert(e.learnedRank == 3 and e.manualRank == 1)
        assert(printed[1] and printed[1]:find("3") and printed[1]:find("1"))
    end)
end)

test("rank and forget commands match names and protect the current character", function()
    withRested(function() return {version = 1, characters = {["Thyra-Realm"] = entry("Thyra")}} end, function(ns, live)
        ns.Rested.Init()
        live:event("PLAYER_ENTERING_WORLD", true, false)
        assert(ns.Rested.SetRank("thyra", 4) and ForeverUIRestedDB.characters["Thyra-Realm"].manualRank == 4)
        assert(ns.Rested.SetRank("Thyra", nil) and ForeverUIRestedDB.characters["Thyra-Realm"].manualRank == nil)
        assert(not ns.Rested.SetRank("Thyra", 7) and not ns.Rested.SetRank("Nobody", 1))
        assert(not ns.Rested.Forget("Ylva") and ForeverUIRestedDB.characters["Ylva-Realm"])
        assert(ns.Rested.Forget("THYRA") and not ForeverUIRestedDB.characters["Thyra-Realm"])
        assert(ns.Rested.Command("rank Ylva 2") and ForeverUIRestedDB.characters["Ylva-Realm"].manualRank == 2)
        assert(ns.Rested.Command("rank Ylva ?") and ForeverUIRestedDB.characters["Ylva-Realm"].manualRank == nil)
    end)
end)

test("short names shared by two realms are not guessed", function()
    withRested(function() return {version = 1, characters = {["Tom-A"] = entry("Tom"), ["Tom-B"] = entry("Tom")}} end, function(ns, live)
        ns.Rested.Init()
        live:event("PLAYER_ENTERING_WORLD", true, false)
        assert(not ns.Rested.Forget("Tom") and ns.Rested.Forget("Tom-B") and ForeverUIRestedDB.characters["Tom-A"])
        assert(ns.Rested.SetCurrentRank(2) and ForeverUIRestedDB.characters["Ylva-Realm"].manualRank == 2)
        assert(not ns.Rested.SetCurrentRank(6))
    end)
end)

test("unreadable XP data is not saved as zero", function()
    withRested(function() return {version = 1, characters = {["Ylva-Realm"] = entry("Ylva", {rested = 77})}} end, function(ns, live)
        ns.Rested.Init()
        live.maximum = nil
        live:event("PLAYER_ENTERING_WORLD", true, false)
        live:event("PLAYER_LOGOUT")
        assert(ForeverUIRestedDB.characters["Ylva-Realm"].rested == 77)
    end)
end)

test("an unreadable resting state replaces the older one instead of keeping it", function()
    withRested(nil, function(ns, live)
        ns.Rested.Init()
        live:event("PLAYER_ENTERING_WORLD", true, false)
        assert(ForeverUIRestedDB.characters["Ylva-Realm"].resting == true)
        live.resting = nil
        live:event("PLAYER_LOGOUT")
        assert(ForeverUIRestedDB.characters["Ylva-Realm"].resting == nil)
    end)
end)
