local function widget(kind, parent, log)
    local self = {kind = kind, parent = parent, points = {}, scripts = {}, shown = true}
    log[#log + 1] = self
    return setmetatable(self, {__index = function(t, key)
        if key == "CreateTexture" or key == "CreateFontString" then return function() return widget(key, t, log) end end
        if key == "SetText" then return function(_, value) t.text = value end end
        if key == "SetPoint" then return function(_, ...) t.points[#t.points + 1] = {...} end end
        if key == "ClearAllPoints" then return function() t.points = {} end end
        if key == "SetSize" then return function(_, w, h) t.width, t.height = w, h end end
        if key == "SetWidth" then return function(_, w) t.width = w end end
        if key == "Show" then return function() t.shown = true end end
        if key == "Hide" then return function() t.shown = false end end
        if key == "SetShown" then return function(_, value) t.shown = value and true or false end end
        if key == "IsShown" then return function() return t.shown end end
        if key == "SetScript" or key == "HookScript" then return function(_, event, fn) t.scripts[event] = fn end end
        if key:match("^[A-Z]") then return function() end end
    end})
end

local function withView(body)
    local ns, log, special, cooldowns = {}, {}, {}, {}
    withGlobals({
        GetLocale = function() return "deDE" end, UIParent = widget("UIParent", nil, log), UISpecialFrames = special,
        CreateFrame = function(kind, name, parent) local w = widget(kind, parent, log); w.name = name; return w end,
        InCombatLockdown = function() return false end,
        C_Spell = {GetSpellTexture = function(id) return id end},
        GameTooltip = widget("tooltip", nil, log),
    }, function()
        loadAddon("Locales.lua", ns)
        loadAddon("Core/Read.lua", ns)
        ns.Theme = setmetatable({}, {__index = function() return {1, 1, 1, 1} end})
        ns.UI = {
            CreatePanel = function(parent, name) local w = widget("panel", parent, log); w.name = name; return w end,
            Text = function(parent) return widget("text", parent, log) end,
            Rect = function(parent) return widget("rect", parent, log) end,
            Button = function(parent, label) local w = widget("button", parent, log); w.label = widget("text", w, log); w.label.text = label; return w end,
            CloseButton = function(_, fn) ns.close = fn end,
            CreateIconButton = function(parent) local w = widget("icon", parent, log); w.icon = widget("texture", w, log); return w end,
            MakeMovable = function(frame, key) frame.movable = key end,
            Place = function(frame, key) frame.placed = key end,
            TrackSpellCooldown = function(_, _, id) cooldowns[#cooldowns + 1] = id end,
        }
        ns.db = {cheatBar = {enabled = false}}
        loadAddon("Modules/CheatSheet/View.lua", ns)
        body(ns, log, special, cooldowns)
    end)
end

local function snapshot(rows)
    return {name = "Thyra", className = "Schamanin", level = 10, spec = "ENHANCEMENT", hasList = true, readable = true, days = 6,
        sheet = {unreadable = {}, sections = {
            {key = "SINGLE", numbered = true, rows = rows or {
                {name = "Blitzschlag", spellID = 1, note = "RANGED", key = "2", isNew = true},
                {name = "Erdschock", spellID = 2, note = "READY", key = false}, {name = "Angreifen", spellID = 3, note = "UNTIL_DEAD", key = ""}}},
            {key = "EMERGENCY", rows = {{name = "Welle der Heilung", spellID = 4, note = "SELF_HEAL"}}},
            {key = "SOON", rows = {{name = "Sturmschlag", spellID = 5, level = 25, talent = true}}}}}}
end
local function texts(log)
    local found = {}
    for _, item in ipairs(log) do
        if item.text and item.shown and (not item.parent or item.parent.shown) then found[item.text] = item end
    end
    return found
end

test("the card names the character, the order, the keys and what comes next", function()
    withView(function(ns, log, special)
        assert(not ns.CheatSheetView.IsShown())
        ns.CheatSheetView.Show(snapshot())
        assert(ns.CheatSheetView.IsShown() and special[1] == "ForeverUI_CheatSheet", "Esc closes the card")
        local found = texts(log)
        for _, expected in ipairs({"Thyra · Schamanin 10 · Verstärkung", "zuletzt vor 6 Tagen", "Ein Gegner", "Blitzschlag", "2",
            "aus der Ferne eröffnen", "nicht auf Leiste", "ohne Taste", "?", "In Not", "Bald", "Stufe 25", "Talent"}) do
            assert(found[expected], "missing: " .. expected)
        end
        ns.CheatSheetView.Hide()
        assert(not ns.CheatSheetView.IsShown())
    end)
end)

test("the card says when a list or the spell book is missing", function()
    withView(function(ns, log)
        local value = snapshot()
        value.defaultSpec = true
        ns.CheatSheetView.Show(value)
        assert(texts(log)["Noch keine Spezialisierung. Gezeigt wird: Verstärkung"] and texts(log)["Thyra · Schamanin 10"])
        value.readable, value.sheet = false, {sections = {}, unreadable = {}}
        ns.CheatSheetView.Show(value)
        assert(texts(log)["Der Client gibt dein Zauberbuch gerade nicht preis."] and not texts(log)["Blitzschlag"], "old rows are gone")
    end)
end)

test("automatic attacks do not nag about a missing key", function()
    withView(function(ns, log)
        ns.CheatSheetView.Show(snapshot({{name = "Angreifen", spellID = 6603, note = "UNTIL_DEAD", key = false}}))
        assert(texts(log)["Angreifen"] and not texts(log)["nicht auf Leiste"])
    end)
end)

test("both columns stay inside the card and do not overlap", function()
    withView(function(ns)
        local rows, height = ns.CheatSheetView.Layout(snapshot().sheet)
        local bottom, x = {}, {}
        for _, item in ipairs(rows) do
            assert(item.y <= (bottom[item.column] or 0), "rows overlap")
            bottom[item.column] = item.y - item.height
            assert(-bottom[item.column] <= height)
        end
        assert(bottom[1] and bottom[2])
    end)
end)

test("the narrow bar shows the single target order with keys and cooldowns", function()
    withView(function(ns, log, _, cooldowns)
        ns.CheatSheetView.RefreshBar(nil)
        assert(#cooldowns == 0, "nothing is built while it is off")
        ns.CheatSheetView.RefreshBar(snapshot())
        assert(table.concat(cooldowns, ",") == "1,2,3")
        local bar
        for _, item in ipairs(log) do if item.name == "ForeverUI_CheatBar" then bar = item end end
        assert(bar.movable == "cheatBar" and bar.placed == "cheatBar" and bar.shown)
        assert(texts(log)["2"] and texts(log)["?"] == nil)
        ns.CheatSheetView.RefreshBar(snapshot({{name = "Erdschock", spellID = 2, key = "3"}}))
        assert(#cooldowns == 3, "icons are reused")
        ns.CheatSheetView.RefreshBar(nil)
        assert(not bar.shown)
    end)
end)

test("spell numbers the client does not know are named", function()
    withView(function(ns, log)
        local value = snapshot()
        value.sheet.unreadable = {14290, 5}
        ns.CheatSheetView.Show(value)
        assert(texts(log)["Diese Zaubernummern kennt der Client nicht: 14290, 5"])
    end)
end)
