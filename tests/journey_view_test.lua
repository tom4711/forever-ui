local function widget(kind, parent, log)
    local self = {kind = kind, parent = parent, scripts = {}, shown = true, text = kind == "EditBox" and "" or nil}
    log[#log + 1] = self
    return setmetatable(self, {__index = function(t, key)
        if key == "CreateTexture" then return function() return widget("texture", t, log) end end
        if key == "SetText" then return function(_, value) t.text = value end end
        if key == "GetText" then return function() return t.text end end
        if key == "HasFocus" then return function() return t.focus == true end end
        if key == "ClearFocus" then return function()
            if t.focus then t.focus = false; t.scripts.OnEditFocusLost(t) end
        end end
        if key == "SetPoint" then return function(_, ...) t.point = {...} end end
        if key == "SetSize" then return function(_, w, h) t.width, t.height = w, h end end
        if key == "SetWidth" then return function(_, w) t.width = w end end
        if key == "Show" then return function() t.shown = true end end
        if key == "Hide" then return function() t.shown = false end end
        if key == "SetShown" then return function(_, value) t.shown = value and true or false end end
        if key == "IsShown" then return function() return t.shown end end
        if key == "SetScript" then return function(_, event, fn) t.scripts[event] = fn end end
        if key:match("^[A-Z]") then return function() end end
    end})
end

local function withView(body)
    local ns, log, notes = {}, {}, {}
    withGlobals({
        GetLocale = function() return "deDE" end, UIParent = widget("UIParent", nil, log), UISpecialFrames = {},
        CreateFrame = function(kind, _, parent) return widget(kind, parent, log) end,
        InCombatLockdown = function() return false end, GameTooltip = widget("tooltip", nil, log),
    }, function()
        loadAddon("Locales.lua", ns)
        loadAddon("Core/Read.lua", ns)
        ns.Theme = setmetatable({}, {__index = function() return {1, 1, 1, 1} end})
        ns.UI = {
            CreatePanel = function(parent) return widget("panel", parent, log) end,
            Text = function(parent) return widget("text", parent, log) end,
            Rect = function(parent) return widget("rect", parent, log) end,
            Button = function(parent, label) local w = widget("button", parent, log); w.label = widget("text", w, log); w.label.text = label; return w end,
            CloseButton = function() end,
        }
        ns.db = {cheatBar = {enabled = false}}
        ns.Journey = {SetNote = function(note) notes[#notes + 1] = note or "(none)" end}
        ns.CheatSheet = {Toggle = function() ns.toggled = true end}
        loadAddon("Modules/Journey/View.lua", ns)
        loadAddon("Modules/CheatSheet/View.lua", ns)
        body(ns, log, notes)
    end)
end

local function summary(changes)
    local value = {readable = true, note = "Stoff farmen", zone = "Silberwald", subzone = "Das Grabmal", open = 9, finished = 5, moreReady = 2,
        recent = {{title = "Wolfsplage", objectives = {"Wölfe: 7/10", "Felle: 1/4"}}, {title = "Die Kiste", objectives = {}}},
        ready = {{title = "Brief"}, {title = "Helm"}, {title = "Ring"}}}
    for key, change in pairs(changes or {}) do value[key] = change end
    return value
end
local function snapshot(journey, short)
    return {name = "Thyra", readable = true, hasList = true, journey = journey, short = short, sheet = {unreadable = {}, sections = {
        {key = "SINGLE", numbered = true, rows = {{name = "Blitzschlag", spellID = 1, key = "2"}}}}}}
end
local function visible(item)
    while item do
        if not item.shown then return false end
        item = item.parent
    end
    return true
end
local function texts(log)
    local found = {}
    for _, item in ipairs(log) do if item.text and visible(item) then found[item.text] = item end end
    return found
end
local function only(log, kind)
    for _, item in ipairs(log) do if item.kind == kind then return item end end
end

test("the section names note, place, quests and counts above the spells", function()
    withView(function(ns, log)
        ns.CheatSheetView.Show(snapshot(summary()))
        local found = texts(log)
        for _, expected in ipairs({"Wo war ich?", "Stoff farmen", "Silberwald, Das Grabmal", "Wolfsplage", "Wölfe: 7/10 · Felle: 1/4",
            "Die Kiste", "Brief · Helm · Ring · +2 weitere", "9 offen, 5 fertig", "Erledigt", "Blitzschlag", "Leiste zeigen"}) do
            assert(found[expected], "missing: " .. expected)
        end
        assert(not found["Zauber zeigen"])
        local section = found["Wo war ich?"].parent
        assert(found["Ein Gegner"].point[5] <= section.point[5] - section.height, "the spells start below the section")
    end)
end)

test("empty facts leave no line and an unreadable log is named", function()
    withView(function(ns)
        local lines = ns.JourneyView.Lines({readable = false, recent = {}, ready = {}, moreReady = 0, open = 0, finished = 0})
        assert(#lines == 1 and lines[1].text == "gerade nicht lesbar")
    end)
end)

test("the short card hides the spells and offers them", function()
    withView(function(ns, log)
        ns.CheatSheetView.Show(snapshot(summary()))
        ns.CheatSheetView.Show(snapshot(summary({recent = {}, ready = {}}), true))
        local found = texts(log)
        assert(found["Zauber zeigen"] and not found["Blitzschlag"] and not found["Leiste zeigen"] and not found["Wolfsplage"])
        found["Zauber zeigen"].parent.scripts.OnClick()
        assert(ns.toggled)
        ns.CheatSheetView.Show(snapshot(nil))
        assert(not texts(log)["Wo war ich?"] and texts(log)["Blitzschlag"], "switched off")
    end)
end)

test("the note is saved on Enter, kept on Escape and survives a redraw", function()
    withView(function(ns, log, notes)
        ns.CheatSheetView.Show(snapshot(summary()))
        local input = only(log, "EditBox")
        input.focus = true
        input:SetText("Leder verk")
        ns.CheatSheetView.Show(snapshot(summary()))
        assert(input.text == "Leder verk", "typing is not interrupted")
        input.scripts.OnEscapePressed(input)
        assert(input.text == "Stoff farmen" and #notes == 0)
        input.focus = true
        input:SetText("Leder verkaufen")
        input.scripts.OnEnterPressed(input)
        assert(#notes == 1 and notes[1] == "Leder verkaufen")
        texts(log)["Erledigt"].parent.scripts.OnClick()
        assert(notes[#notes] == "(none)" and input.text == "")
    end)
end)
