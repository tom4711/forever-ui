local NAMES = {[2318] = "Leichtes Leder", [2320] = "Faden", [3575] = "Kupferbarren", [2770] = "Kupfererz",
    [2589] = "Leinenstoff", [100] = "Grobe Lederweste"}
local function info(id) return NAMES[id] and {id = id, name = NAMES[id]} or nil end

local function loadView(comfort)
    local ns = {db = {comfort = comfort or {crafting = true}}}
    withGlobals({GetLocale = function() return "deDE" end}, function() loadAddon("Locales.lua", ns) end)
    ns.UI = {}
    ns.Theme = {muted = {1, 1, 1}, text = {1, 1, 1}, goldLight = {1, 1, 1}, good = {0, 1, 0}, quest = {1, 1, 0},
        gold = {1, 1, 0}}
    loadAddon("Core/Read.lua", ns)
    loadAddon("Modules/Crafting/View.lua", ns)
    return ns, ns.CraftingView
end

local function entry(state, parts, extra)
    local result = {item = {id = 100, name = "Grobe Lederweste"}, crafter = "Ylva", own = false,
        profession = "Leatherworking", status = {state = state, parts = parts}}
    for key, value in pairs(extra or {}) do result[key] = value end
    return result
end

test("Format says what to fetch from the bank when everything is on hand", function()
    local _, View = loadView()
    local parts = {{item = 2318, need = 6, sources = {{char = "Ylva", place = "bank", count = 6}}}}
    local main, status = View.Format(entry(1, parts, {gain = {percent = 38.4, score = 5, old = 3}}), info)
    assert(status == "Jetzt herstellbar · aus der Bank holen", status)
    assert(main:find("Grobe Lederweste", 1, true) and main:find("+38 %", 1, true), main)
    local _, ready = View.Format(entry(1, {{item = 2318, need = 6, sources = {{char = "Ylva", place = "bags", count = 6}}}}), info)
    assert(ready == "Jetzt herstellbar", ready)
    local _, mail = View.Format(entry(1, {{item = 2318, need = 6, sources = {{char = "Ylva", place = "mail", count = 6}}}}), info)
    assert(mail == "Jetzt herstellbar · aus der Post holen", mail)
    local _, stale = View.Format(entry(1, {{item = 2318, need = 6, sources = {{char = "Ylva", place = "mail", count = 6, stale = true}}}}), info)
    assert(stale == "Jetzt herstellbar · aus der Post holen!", stale)
    local _, other = View.Format(entry(1, {{item = 2318, need = 6, sources = {{char = "Ylva", place = "bags", count = 6},
        {char = "Otto", place = "bank", count = 3, stale = true}}}}), info)
    assert(other == "Jetzt herstellbar", "another character's stale stock is not used: " .. other)
end)

test("Format lists where the parts are when they are spread out", function()
    local _, View = loadView()
    local parts = {
        {item = 2318, need = 6, sources = {{char = "Otto", place = "bank", count = 4}, {char = "Thyra", place = "bags", count = 2}}},
        {item = 2320, need = 1, vendor = true, sources = {}},
    }
    local _, status = View.Format(entry(2, parts), info)
    assert(status == "Leichtes Leder 6: Otto (Bank) 4, Thyra 2; Faden 1: beim Händler", status)
    local stale = {{item = 2318, need = 6, sources = {{char = "Otto-Realm", place = "mail", count = 6, stale = true}}}}
    local _, text = View.Format(entry(2, stale), info)
    assert(text == "Leichtes Leder 6: Otto (Post) 6!", text)
end)

test("Format names the crafter of an intermediate product", function()
    local _, View = loadView()
    local via = {crafter = "Seraphine", recipe = {item = 3575, reagents = {{item = 2770, count = 2}}}}
    local _, status = View.Format(entry(2, {{item = 3575, need = 4, sources = {}, via = via}}), info)
    assert(status == "Kupferbarren 4: über Seraphine aus Kupfererz", status)
end)

test("Format says where the raw material of an intermediate product lies", function()
    local _, View = loadView()
    local via = {crafter = "Seraphine", recipe = {item = 3575, reagents = {{item = 2770, count = 1}}},
        parts = {{item = 2770, need = 4, sources = {{char = "Otto", place = "bank", count = 8}}}}}
    local _, status = View.Format(entry(2, {{item = 3575, need = 4, sources = {}, via = via}}), info)
    assert(status == "Kupferbarren 4: über Seraphine aus Kupfererz, Otto (Bank) 8", status)
    via.parts[1].sources[1].stale = true
    _, status = View.Format(entry(2, {{item = 3575, need = 4, sources = {}, via = via}}), info)
    assert(status == "Kupferbarren 4: über Seraphine aus Kupfererz, Otto (Bank) 8!", status)
end)

test("Format names what is missing", function()
    local _, View = loadView()
    local _, status = View.Format(entry(3, {{item = 2589, need = 5, missing = 3, sources = {}},
        {item = 2318, need = 1, sources = {{char = "Ylva", place = "bags", count = 1}}}}), info)
    assert(status == "Fehlt: Leinenstoff 3", status)
end)

test("Format marks an empty slot as new and counts bag slots", function()
    local _, View = loadView()
    local main = View.Format(entry(1, {}, {gain = {score = 5, old = 0}}), info)
    assert(main:find("neu", 1, true) and not main:find("%%"), main)
    local filled = View.Format(entry(1, {}, {gain = {score = 3.24, old = 0, filled = true}}), info)
    assert(filled:find("+3,2", 1, true) and not filled:find("neu", 1, true), filled)
    local bag = View.Format(entry(1, {}, {extraSlots = 2}), info)
    assert(bag:find("+2 Plätze", 1, true), bag)
end)

test("Toggle does nothing while crafting is switched off", function()
    local _, View = loadView({crafting = false})
    withGlobals({CreateFrame = function() error("no frame expected") end}, function()
        View.Toggle()
    end)
end)

-- A forgiving stand-in for every widget: any method works, creators return new widgets.
local function widget(log)
    local self = {children = {}, shown = true}
    return setmetatable(self, {__index = function(t, key)
        if key == "CreateFontString" or key == "CreateTexture" or key == "CreateLine" then
            return function() return widget(log) end
        elseif key == "SetText" then
            return function(_, text) log[#log + 1] = text; t.text = text end
        elseif key == "SetShown" then
            return function(_, value)
                local changed = t.shown ~= value
                t.shown = value
                if changed and value and t.OnShow then t.OnShow() end
            end
        elseif key == "Show" then return function() t.shown = true end
        elseif key == "Hide" then return function() t.shown = false end
        elseif key == "IsShown" then return function() return t.shown end
        elseif key == "SetScript" then
            return function(_, event, fn) t[event] = fn end
        elseif key == "GetVerticalScrollRange" or key == "GetHeight" or key == "GetValue" then
            return function() return 0 end
        elseif key == "GetMinMaxValues" then return function() return 0, 0 end
        end
        return function() end
    end})
end

test("the window builds, renders the list and the coverage rows, and opens once", function()
    local ns, View = loadView()
    local log, panel = {}, nil
    local ui = ns.UI
    for key, value in pairs({
        CreatePanel = function() panel = widget(log); return panel end,
        Text = function() return widget(log) end,
        Button = function(_, text) local b = widget(log); b.label = widget(log); b.label:SetText(text); return b end,
        CloseButton = function() return widget(log) end,
        Rect = function() return widget(log) end,
    }) do ui[key] = value end
    ns.Crafting = {CurrentKey = function() return "Ylva" end, OnChange = function(fn) ns.changed = fn end}
    ns.CraftStore = {List = function() return {"Otto", "Ylva"} end}
    ns.CraftCoverage = {Rows = function()
        return {{key = "Ylva", cells = {{area = "bags", state = "ok", at = 1}, {area = "bank", state = "missing", hint = "CRAFT_HINT_BANK"}}}}
    end}
    ns.CraftItems = {Info = info}
    ns.CraftList = {Build = function(_, key)
        assert(key == "Ylva", "defaults to the current character")
        return {loading = 2, soon = {}, consumables = {},
            upgrades = {entry(1, {}, {gain = {score = 5, old = 0}})}}
    end}
    local frames = {}
    withGlobals({
        UISpecialFrames = {}, UIParent = widget(log), GameTooltip = widget(log), GetTime = function() return 1 end,
        CreateFrame = function(_, name) local f = widget(log); frames[#frames + 1] = name; return f end,
        ForeverUIAltsDB = {characters = {Ylva = {name = "Ylva"}, Otto = {name = "Otto"}}},
        C_Timer = {After = function(_, fn) ns.timer = fn end}, time = function() return 5 end,
    }, function()
        View.Toggle()
        assert(panel.shown == true, "first Toggle opens")
        local joined = table.concat(log, "\n")
        assert(joined:find("Grobe Lederweste", 1, true), "entry drawn")
        assert(joined:find("2 Gegenstände werden geladen", 1, true), "loading hint drawn")
        assert(joined:find("Für: Ylva", 1, true), "recipient button")
        assert(UISpecialFrames[1] == "ForeverUI_Crafting")
        assert(type(ns.changed) == "function", "listens for crafting changes")
        View.Toggle()
        assert(panel.shown == false, "second Toggle closes")
    end)
end)

test("the delayed refresh after item data arrives runs through the module guard", function()
    local ns, View = loadView()
    local log, frames, keys = {}, {}, {}
    local ui = ns.UI
    for key, value in pairs({
        CreatePanel = function() return widget(log) end,
        Text = function() return widget(log) end,
        Button = function() local b = widget(log); b.label = widget(log); return b end,
        CloseButton = function() return widget(log) end,
        Rect = function() return widget(log) end,
    }) do ui[key] = value end
    ns.Crafting = {CurrentKey = function() return "Ylva" end, OnChange = function() end}
    ns.CraftStore = {List = function() return {"Ylva"} end}
    ns.CraftCoverage = {Rows = function() return {} end}
    ns.CraftItems = {Info = info}
    ns.CraftList = {Build = function() return {loading = 0, soon = {}, consumables = {}, upgrades = {}} end}
    ns.Modules = {Call = function(key, fn, ...) keys[#keys + 1] = key; return pcall(fn, ...) end}
    local timer
    withGlobals({
        UISpecialFrames = {}, UIParent = widget(log), GameTooltip = widget(log),
        CreateFrame = function() local f = widget(log); frames[#frames + 1] = f; return f end,
        ForeverUIAltsDB = {characters = {Ylva = {name = "Ylva"}}},
        C_Timer = {After = function(_, fn) timer = fn end}, time = function() return 5 end,
    }, function()
        View.Toggle()
        local events
        for _, f in ipairs(frames) do if f.OnEvent then events = f end end
        events.OnEvent()
        assert(timer, "item data schedules a refresh")
        timer()
        assert(table.concat(keys, ","):find("crafting:refresh", 1, true), table.concat(keys, ","))
    end)
end)

test("character management deletes other characters but never the current one", function()
    local ns = loadView()
    local log, buttons = {}, {}
    local ui = ns.UI
    ui.CreatePanel = function() return widget(log) end
    ui.Text = function() return widget(log) end
    ui.CloseButton = function() return widget(log) end
    ui.Button = function() local b = widget(log); buttons[#buttons + 1] = b; return b end
    ns.Crafting = {CurrentKey = function() return "Ylva" end}
    ns.CraftStore = {List = function(db)
        local keys = {}
        for key in pairs(db.characters) do keys[#keys + 1] = key end
        table.sort(keys)
        return keys
    end, Delete = function(db, key, current)
        if key == current or not db.characters[key] then return false end
        db.characters[key] = nil
        return true
    end}
    loadAddon("Modules/Crafting/Manage.lua", ns)
    withGlobals({UISpecialFrames = {}, UIParent = widget(log),
        ForeverUIAltsDB = {characters = {Otto = {level = 5}, Ylva = {level = 33}}}}, function()
        ns.CraftManage.Toggle()
        assert(#buttons == 2 and buttons[1].shown == true and buttons[2].shown == false, "no delete for the current character")
        buttons[1].OnClick()
        assert(ForeverUIAltsDB.characters.Otto == nil and ForeverUIAltsDB.characters.Ylva)
        assert(buttons[1].shown == false, "the row of a deleted character is hidden")
    end)
end)

test("Format returns the stat changes, counted ones colored", function()
    local ns, View = loadView()
    local diff = {
        {key = "ITEM_MOD_AGILITY_SHORT", delta = 3, weight = 0.6},
        {key = "ITEM_MOD_STAMINA_SHORT", delta = -7, weight = 0.2},
        {key = "ITEM_MOD_STRENGTH_SHORT", delta = 2, weight = 0},
    }
    local _, _, _, changes = View.Format(entry(1, {}, {gain = {percent = 16, score = 2.16, old = 1.86}, diff = diff}), info)
    assert(changes:find("+3 Bew", 1, true) and changes:find("-7 Ausd", 1, true) and changes:find("+2 Stä", 1, true), changes)
    assert(changes:find("|cff", 1, true), "counted stats are colored")
    local _, _, _, none = View.Format(entry(1, {}), info)
    assert(none == "")
end)

test("window layout keeps valid saved size and position and clamps the rest", function()
    local _, View = loadView()
    local default = View.WindowLayout(nil)
    assert(default.width == 640 and default.height == 540 and default.point == "CENTER" and default.x == 0)
    local saved = View.WindowLayout({point = "TOPLEFT", relativePoint = "TOPLEFT", x = 40, y = -60, width = 900, height = 700})
    assert(saved.point == "TOPLEFT" and saved.x == 40 and saved.y == -60 and saved.width == 900 and saved.height == 700)
    local clamped = View.WindowLayout({point = "NOPE", x = 1 / 0, width = 100, height = 99999})
    assert(clamped.point == "CENTER" and clamped.x == 0 and clamped.width == 520 and clamped.height == 1200)
end)

test("the window can be dragged and resized and remembers both", function()
    local ns, View = loadView()
    local log, panel = {}, nil
    local ui = ns.UI
    for key, value in pairs({
        CreatePanel = function()
            panel = widget(log)
            panel.calls = {}
            for _, name in ipairs({"SetMovable", "SetResizable", "RegisterForDrag", "SetClampedToScreen"}) do
                panel[name] = function(_, ...) panel.calls[name] = {...} end
            end
            panel.SetSize = function(_, w, h) panel.w, panel.h = w, h end
            panel.GetSize = function() return panel.w, panel.h end
            panel.GetWidth = function() return panel.w end
            panel.GetHeight = function() return panel.h end
            panel.GetPoint = function() return "TOPLEFT", nil, "TOPLEFT", 10, -20 end
            return panel
        end,
        Text = function() return widget(log) end,
        Button = function() local b = widget(log); b.label = widget(log); return b end,
        CloseButton = function() return widget(log) end,
        Rect = function() return widget(log) end,
    }) do ui[key] = value end
    ns.Crafting = {CurrentKey = function() return "Ylva" end, OnChange = function() end}
    ns.CraftStore = {List = function() return {"Ylva"} end}
    ns.CraftCoverage = {Rows = function() return {} end}
    ns.CraftItems = {Info = info}
    ns.CraftList = {Build = function() return {loading = 0, soon = {}, consumables = {}, upgrades = {}} end}
    local db = {characters = {Ylva = {name = "Ylva"}}, window = {point = "CENTER", relativePoint = "CENTER", x = 0, y = 0, width = 800, height = 600}}
    withGlobals({
        UISpecialFrames = {}, UIParent = widget(log), GameTooltip = widget(log), InCombatLockdown = function() return false end,
        CreateFrame = function() return widget(log) end, ForeverUIAltsDB = db,
        C_Timer = {After = function() end}, time = function() return 5 end,
    }, function()
        View.Toggle()
        assert(panel.w == 800 and panel.h == 600, "saved size applied")
        assert(panel.calls.SetMovable and panel.calls.SetMovable[1] == true and panel.calls.RegisterForDrag)
        assert(panel.calls.SetResizable and panel.calls.SetResizable[1] == true)
        assert(panel.OnDragStart and panel.OnDragStop)
        panel.w, panel.h = 700, 500
        panel.OnDragStop(panel)
        assert(db.window.point == "TOPLEFT" and db.window.x == 10 and db.window.y == -20
            and db.window.width == 700 and db.window.height == 500, "position and size saved")
    end)
end)

test("weights and scores keep two decimals so armor does not read as 0", function()
    local _, View = loadView()
    assert(View.Number(0.02, 2) == "0,02")
    assert(View.Number(0.6, 2) == "0,6")
    assert(View.Number(1.86, 2) == "1,86")
    assert(View.Number(3) == "3" and View.Number(2.5) == "2,5")
end)

test("Format names how many other characters can craft the same item", function()
    local _, View = loadView()
    local e = entry(1, {}, {others = {{crafter = "Pixie-Realm", profession = "Kochkunst"}, {crafter = "Seraphine"}}})
    local _, _, who = View.Format(e, info)
    assert(who:find("+2 weitere", 1, true), who)
    local _, _, alone = View.Format(entry(1, {}, {others = {}}), info)
    assert(not alone:find("weitere", 1, true))
end)

test("Format adds the enchanting hint to the status line", function()
    local _, View = loadView()
    local _, status = View.Format(entry(1, {}, {enchanters = {"Nixie-Realm"}}), info)
    assert(status:find("Nixie", 1, true) and status:find("verzaubern", 1, true), status)
end)

test("Format names the best enchant in the hint", function()
    local _, View = loadView()
    local _, status = View.Format(entry(1, {}, {enchanters = {"Nixie"},
        enchant = {crafter = "Nixie-Realm", name = "Umhang - Geringe Beweglichkeit"}}), info)
    assert(status:find("Umhang - Geringe Beweglichkeit", 1, true) and status:find("Nixie", 1, true), status)
end)

test("Format says when a shortage may only be an unscanned bank or mailbox", function()
    local _, View = loadView()
    local _, status = View.Format(entry(2, {{item = 2589, need = 5, unknown = true, sources = {}}}), info)
    assert(status == "Leinenstoff 5: Bestand unklar (Bank/Post nicht erfasst)", status)
    _, status = View.Format(entry(2, {{item = 2589, need = 5, unknown = true,
        sources = {{char = "Otto", place = "bags", count = 2}}}}), info)
    assert(status == "Leinenstoff 5: Otto 2, Bestand unklar (Bank/Post nicht erfasst)", status)
end)
