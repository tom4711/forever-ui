local DAY = 86400

-- A forgiving stand-in for every widget: any method works, creators return new widgets.
local function widget(all, label)
    local self = {shown = true, text = label}
    all[#all + 1] = self
    return setmetatable(self, {__index = function(t, key)
        if key == "SetText" then return function(_, text) t.text = text end
        elseif key == "SetShown" then
            return function(_, value)
                local changed = t.shown ~= value
                t.shown = value
                if changed and value and t.OnShow then t.OnShow() end
            end
        elseif key == "Show" then return function() t.shown = true end
        elseif key == "Hide" then return function() t.shown = false end
        elseif key == "IsShown" then return function() return t.shown end
        elseif key == "SetScript" then return function(_, event, fn) t[event] = fn end
        elseif key == "SetScrollChild" then return function(_, child) t.child = child end
        elseif key == "GetVerticalScrollRange" or key == "GetHeight" or key == "GetValue" or key == "GetStringHeight" then
            return function() return 0 end
        elseif key == "GetMinMaxValues" then return function() return 0, 0 end
        elseif key:find("^%u") then return function() end end
    end})
end

local function withOverview(options, body)
    local all, printed, timers, hooks = {}, {}, {}, {}
    local color = {1, 1, 1}
    local ns = {db = {journey = {enabled = true}, comfort = {crafting = true, overviewLine = true}},
        Print = function(message) printed[#printed + 1] = message end,
        Theme = {muted = color, text = color, goldLight = color, good = color, quest = color, gold = color},
        Rested = {Others = function() return options.rested or {} end}}
    for key, value in pairs(options.comfort or {}) do ns.db.comfort[key] = value end
    ns.UI = {CreatePanel = function() ns.panel = widget(all); return ns.panel end,
        Text = function() return widget(all) end, CloseButton = function() return widget(all) end,
        Rect = function() return widget(all) end,
        Button = function(_, text) local b = widget(all); b.label = widget(all); b.label:SetText(text); return b end}
    withGlobals({
        GetLocale = function() return "deDE" end, UISpecialFrames = {}, UIParent = widget(all), GameTooltip = widget(all),
        CreateFrame = function() local f = widget(all); f.RegisterEvent = function() end; return f end,
        ForeverUIAltsDB = {characters = options.characters or {
            ["Ylva-R"] = {name = "Ylva", level = 33}, ["Thyra-R"] = {name = "Thyra", level = 10}}},
        C_Timer = {After = function(_, fn) timers[#timers + 1] = fn end}, time = function() return 100 * DAY end,
        SetItemRef = function() end, hooksecurefunc = function(name, fn) hooks[name] = fn end,
        C_ClassColor = false, RAID_CLASS_COLORS = false,
    }, function()
        for _, file in ipairs({"Locales.lua", "Core/Read.lua", "Core/Modules.lua", "Core/Format.lua",
            "Modules/Crafting/Store.lua", "Modules/Crafting/Materials.lua", "Modules/Crafting/Coverage.lua",
            "Modules/Overview/Model.lua", "Modules/Overview/Controller.lua", "Modules/Overview/View.lua",
            "Modules/Crafting/View.lua"}) do loadAddon(file, ns) end
        ns.Crafting = {CurrentKey = function() return "Ylva-R" end, OnChange = function() end}
        ns.Journey = options.journeys and {All = function() return options.journeys end,
            SetNote = function(note, key)
                options.journeys[key] = options.journeys[key] or {recent = {}, ready = {}, moreReady = 0, open = 0, finished = 0}
                options.journeys[key].note = note ~= "" and note or nil
                options.saves = (options.saves or 0) + 1
            end}
        ns.CraftItems = {Info = function(id) return {id = id, name = "Leichtes Leder"} end}
        ns.CraftList = {Build = function(_, key)
            ns.built = key
            return options.lists and options.lists[key] or {loading = 0, upgrades = {}, soon = {}, consumables = {}}
        end}
        local function shows(text)
            for _, w in ipairs(all) do
                if w.shown and type(w.text) == "string" and w.text:find(text, 1, true) then return w end
            end
        end
        body(ns, {shows = shows, printed = printed, timers = timers, hooks = hooks, all = all})
    end)
end

local full = {key = "Thyra-R", name = "Thyra", level = 10, estimate = {percent = 150, full = true, fullSince = 2 * DAY}}

test("a row names rested state, upgrades, material for others and stale data", function()
    withOverview({}, function(ns)
        local row = {name = "Thyra", level = 10, rested = full.estimate, upgrades = 2, upgradeNames = {}, mail = 3 * DAY,
            gives = {{item = 1, count = 14, to = "Nixie-R"}, {item = 2, count = 1, to = "Otto-R"}},
            stale = {{area = "bank", age = 9 * DAY}}, gaps = {}}
        local name, level, rested, facts = ns.OverviewView.Format(row, ns.CraftItems.Info)
        assert(name == "Thyra" and level == "10" and rested == "voll erholt seit 2 T", rested)
        assert(facts == "Post läuft ab in 3 T · 2 Verbesserungen herstellbar · hat 14 Leichtes Leder für Nixie (+1 weitere) · Bank vor 9 T erfasst!", facts)
        local _, unknown, none, nothing = ns.OverviewView.Format({name = "Z", upgrades = 0, gives = {}, stale = {}}, nil)
        assert(unknown == "?" and none == "–" and nothing == "")
    end)
end)

test("a click on a character opens the crafting page for it", function()
    withOverview({rested = {full}}, function(ns, ui)
        ns.Overview.Toggle()
        assert(ns.panel.shown and ui.shows("voll erholt seit 2 T") and not ui.shows("Für: "))
        local row
        for _, w in ipairs(ui.all) do if rawget(w, "row") and w.row.key == "Thyra-R" then row = w end end
        row.OnClick(row)
        assert(ns.panel.shown and ns.built == "Thyra-R" and ui.shows("Für: Thyra"))
    end)
end)

test("the crafting command switches the page before it closes the window", function()
    withOverview({}, function(ns, ui)
        ns.Overview.Toggle()
        ns.CraftingView.Toggle()
        assert(ns.panel.shown and ui.shows("Für: Ylva"), "switched to crafting")
        ns.CraftingView.Toggle()
        assert(not ns.panel.shown)
        ns.Overview.Toggle()
        ns.Overview.Toggle()
        assert(not ns.panel.shown)
    end)
end)

test("without crafting the overview still opens but offers no crafting page", function()
    withOverview({comfort = {crafting = false}, rested = {full}}, function(ns, ui)
        ns.Overview.Toggle()
        assert(ns.panel.shown and ui.shows("voll erholt") and ns.built == nil)
        ns.CraftingView.Open("crafting", "Thyra-R")
        assert(ui.shows("voll erholt"), "a click changes nothing")
    end)
end)

local function login(ns, ui, initial)
    ns.Overview.Init()
    local frame = ui.all[#ui.all]
    frame.OnEvent(frame, "PLAYER_ENTERING_WORLD", initial)
end

test("login prints one clickable line after item data had time to load", function()
    withOverview({rested = {full}}, function(ns, ui)
        login(ns, ui, true)
        assert(#ui.printed == 0 and #ui.timers == 1)
        ui.timers[1]()
        assert(#ui.printed == 1 and ui.printed[1]:find("Thyra: voll erholt seit 2 T", 1, true), ui.printed[1])
        local link = ui.printed[1]:match("|H(.-)|h")
        ui.hooks.SetItemRef("item:2318")
        assert(not ns.panel, "other links are left alone")
        ui.hooks.SetItemRef(link)
        assert(ns.panel.shown and ui.shows("voll erholt"))
    end)
end)

test("the login line stays quiet on reload, when switched off and without news", function()
    withOverview({rested = {full}}, function(ns, ui)
        login(ns, ui, false)
        assert(#ui.timers == 0)
    end)
    withOverview({rested = {full}, comfort = {overviewLine = false}}, function(ns, ui)
        login(ns, ui, true)
        ui.timers[1]()
        assert(#ui.printed == 0)
    end)
    withOverview({}, function(ns, ui)
        login(ns, ui, true)
        ui.timers[1]()
        assert(#ui.printed == 0)
    end)
end)

local function journey(changes)
    local value = {recent = {}, ready = {}, moreReady = 0, open = 0, finished = 0}
    for key, change in pairs(changes) do value[key] = change end
    return value
end
local function rowOf(ui, key)
    for _, w in ipairs(ui.all) do if rawget(w, "row") and w.row.key == key then return w end end
end

test("a row says what is noted, where the character was and what is finished", function()
    withOverview({}, function(ns)
        local line = ns.OverviewView.JourneyLine
        assert(line(journey({note = "Leder verkaufen", zone = "Silberwald", subzone = "Das Grabmal", finished = 3}))
            == "|cffffd16bLeder verkaufen|r · Silberwald · 3 Quests fertig")
        assert(line(journey({finished = 1})) == "1 Quest fertig" and line(journey({})) == "" and line(nil) == "")
    end)
    withOverview({journeys = {["Thyra-R"] = journey({zone = "Silberwald"})}}, function(ns, ui)
        ns.Overview.Toggle()
        assert(ui.shows("Silberwald"))
    end)
end)

test("a right click edits the note of any character", function()
    local options = {journeys = {["Thyra-R"] = journey({note = "Alt"})}}
    withOverview(options, function(ns, ui)
        ns.Overview.Toggle()
        local row = rowOf(ui, "Thyra-R")
        row.OnClick(row, "RightButton")
        local input
        for _, w in ipairs(ui.all) do if rawget(w, "OnEditFocusLost") then input = w end end
        assert(input.shown and input.text == "Alt" and ns.built ~= nil and not ui.shows("Für: "), "no crafting page")
        rawset(input, "GetText", function() return input.text end)
        rawset(input, "ClearFocus", function() input.OnEditFocusLost(input) end)
        input.text = "Weg"
        input.OnEscapePressed(input)
        assert(not input.shown and options.saves == nil and ui.shows("Alt"))
        row.OnClick(row, "RightButton")
        input.text = "Neu"
        ns.CraftingView.Refresh()
        assert(input.shown and input.text == "Neu", "a redraw keeps the typed text")
        input.OnEnterPressed(input)
        assert(not input.shown and options.saves == 1 and ui.shows("Neu"))
        local other = rowOf(ui, "Ylva-R")
        other.OnClick(other, "RightButton")
        input.text = "Sumpf"
        input.OnEnterPressed(input)
        assert(options.journeys["Ylva-R"].note == "Sumpf" and ui.shows("Sumpf"))
    end)
end)

test("without the journey a right click does nothing", function()
    withOverview({}, function(ns, ui)
        ns.Overview.Toggle()
        local row = rowOf(ui, "Thyra-R")
        row.OnClick(row, "RightButton")
        assert(not ui.shows("Für: "))
        for _, w in ipairs(ui.all) do assert(not (rawget(w, "OnEditFocusLost") and w.shown)) end
    end)
end)
