local function world(options, body)
    local ns, handler, timers, printed, refreshed = {}, nil, {}, {}, 0
    local state = {log = {}, expected = nil, zone = "Silberwald", sub = "Das Grabmal", resting = false, taxi = false, clock = 1000000}
    local secret = {}
    withGlobals({
        GetLocale = function() return "deDE" end,
        issecretvalue = function(value) return value == secret end,
        time = function() return state.clock end,
        UnitName = function() return "Thyra", "Sturmrune" end, GetRealmName = function() return "" end,
        IsResting = function() return state.resting end, UnitOnTaxi = function() return state.taxi end,
        GetRealZoneText = function() return state.zone end, GetSubZoneText = function() return state.sub end,
        C_Timer = {After = function(_, fn) timers[#timers + 1] = fn end},
        C_QuestLog = {
            GetNumQuestLogEntries = function()
                local quests = 0
                for _, info in ipairs(state.log) do if not info.isHeader then quests = quests + 1 end end
                return #state.log, state.expected or quests
            end,
            GetInfo = function(index) return state.log[index] end,
            IsComplete = function(id) for _, info in ipairs(state.log) do if info.questID == id then return info.complete or false end end end,
            IsFailed = function() return false end,
            GetQuestObjectives = function(id)
                for _, info in ipairs(state.log) do
                    if info.questID == id then return {{text = "Wolf: " .. info.count .. "/10", finished = false, numFulfilled = info.count}} end
                end
            end,
        },
        CreateFrame = function() return {RegisterEvent = function() end, SetScript = function(_, _, fn) handler = fn end} end,
        ForeverUIJourneyDB = false,
    }, function()
        for _, path in ipairs({"Locales.lua", "Core/Read.lua", "Core/Modules.lua", "Core/Settings.lua", "Modules/Journey/Model.lua",
            "Modules/Journey/Controller.lua"}) do loadAddon(path, ns) end
        ns.Print = function(message) printed[#printed + 1] = message end
        ns.db = ns.Settings.Load({cheatSheet = {lastPlayed = options.lastPlayed}})
        ns.Crafting = {CurrentKey = function() return "Thyra" end}
        ns.CheatSheet = {JourneyChanged = function() refreshed = refreshed + 1 end, ShowJourney = function() ns.opened = true end}
        ForeverUIJourneyDB = ns.JourneyModel.Load(options.saved)
        ns.Journey.Init()
        body({ns = ns, state = state, secret = secret, printed = printed, refreshed = function() return refreshed end,
            entry = function() return ForeverUIJourneyDB.characters.Thyra or {} end,
            emit = function(...) handler(nil, ...) end,
            run = function() local pending = timers; timers = {}; for _, fn in ipairs(pending) do fn() end end})
    end)
end
local function header() return {isHeader = true, title = "Silberwald", questID = 0} end
local function quest(id, count, complete) return {isHeader = false, questID = id, title = "Q" .. id, count = count, complete = complete} end

test("quest progress is stored and shown newest first", function()
    world({}, function(w)
        w.state.log = {header(), quest(1, 0), quest(2, 0), quest(3, 10, true)}
        w.emit("PLAYER_ENTERING_WORLD", true, false); w.run()
        assert(#w.ns.Journey.Summary().recent == 0 and w.ns.Journey.Summary().finished == 1)
        w.state.log[3].count = 4
        w.emit("QUEST_LOG_UPDATE"); w.emit("QUEST_LOG_UPDATE"); w.run()
        local s = w.ns.Journey.Summary()
        assert(s.recent[1].title == "Q2" and s.recent[1].objectives[1] == "Wolf: 4/10" and s.ready[1].title == "Q3")
        assert(w.entry().quests[2].at == 1000000 and w.refreshed() > 0)
    end)
end)

test("an incomplete quest log never replaces the stored one", function()
    world({saved = {version = 1, characters = {Thyra = {quests = {[1] = {title = "Q1", at = 5}}}}}}, function(w)
        w.state.expected = 1
        w.emit("PLAYER_ENTERING_WORLD", true, false); w.run()
        assert(w.entry().quests[1].at == 5 and not w.ns.Journey.Summary().readable)
        w.state.log = {{isHeader = false, questID = 1, title = "", count = 0}}
        w.emit("QUEST_LOG_UPDATE"); w.run()
        assert(w.entry().quests[1].title == "Q1", "a quest without a title is not loaded yet")
        w.state.log = {quest(1, 2)}
        w.emit("QUEST_LOG_UPDATE"); w.run()
        assert(w.ns.Journey.Summary().recent[1].title == "Q1" and w.entry().quests[1].at == 5, "the first complete log is the baseline")
        w.state.log[1].title = w.secret
        w.emit("QUEST_LOG_UPDATE"); w.run()
        assert(w.entry().quests[1].title == "Q1")
    end)
end)

test("inns, flights and unknown rest state keep the last place", function()
    world({}, function(w)
        w.emit("PLAYER_ENTERING_WORLD", true, false); w.run()
        assert(w.entry().zone == "Silberwald" and w.entry().subzone == "Das Grabmal")
        -- The hearthstone fires the zone event before the client knows about the inn.
        w.state.zone, w.state.sub = "Durotar", "Klingenhügel"
        w.emit("ZONE_CHANGED_NEW_AREA")
        w.state.resting = true
        w.run()
        assert(w.entry().zone == "Silberwald")
        w.state.resting, w.state.taxi = false, true
        w.emit("ZONE_CHANGED"); w.run()
        assert(w.entry().zone == "Silberwald")
        w.state.taxi, w.state.resting = false, nil
        w.emit("ZONE_CHANGED"); w.run()
        assert(w.entry().zone == "Silberwald")
        w.state.resting, w.state.sub = false, ""
        w.emit("PLAYER_CONTROL_GAINED"); w.run()
        assert(w.entry().zone == "Durotar" and w.entry().subzone == nil)
    end)
end)

test("the short card is due on a login, never on a reload", function()
    world({lastPlayed = 1000000 - 9 * 3600}, function(w)
        assert(not w.ns.Journey.Due(1000000))
        w.emit("PLAYER_ENTERING_WORLD", false, true)
        assert(not w.ns.Journey.Due(1000000))
    end)
    world({lastPlayed = 1000000 - 9 * 3600}, function(w)
        w.emit("PLAYER_ENTERING_WORLD", true, false)
        assert(w.ns.Journey.Due(1000000))
        w.ns.db.journey.enabled = false
        assert(not w.ns.Journey.Due(1000000) and w.ns.Journey.Summary() == nil)
    end)
end)

test("notes are written by command and removed again", function()
    world({}, function(w)
        w.ns.Journey.Command("Stoff für Nixie")
        assert(w.entry().note == "Stoff für Nixie" and #w.printed == 1)
        w.ns.Journey.Command("")
        assert(w.ns.opened and w.entry().note == "Stoff für Nixie")
        w.ns.Journey.SetNote(" ")
        assert(w.entry().note == nil)
    end)
end)

test("deleting a character forgets its entry but not the current one", function()
    world({saved = {version = 1, characters = {Thyra = {note = "a"}, Otto = {note = "b"}}}}, function(w)
        w.ns.Journey.Forget("Otto"); w.ns.Journey.Forget("Thyra")
        assert(ForeverUIJourneyDB.characters.Otto == nil and w.entry().note == "a")
    end)
end)

test("other characters are listed and get notes, even without an entry", function()
    world({saved = {version = 1, characters = {Otto = {zone = "Orgrimmar"}}}}, function(w)
        w.ns.Journey.SetNote("Leder verkaufen", "Otto")
        w.ns.Journey.SetNote("Bergbau", "Pixie")
        local all = w.ns.Journey.All()
        assert(all.Otto.note == "Leder verkaufen" and all.Otto.zone == "Orgrimmar" and all.Pixie.note == "Bergbau")
        assert(w.entry().note == nil)
        w.ns.db.journey.enabled = false
        assert(next(w.ns.Journey.All()) == nil)
    end)
end)
