local function layout(groups)
    local ns = {}
    loadAddon("Modules/Raid/Model.lua", ns)
    return ns.RaidModel, ns.RaidModel.Layout(groups)
end

test("raid tiles stand in one column per used group", function()
    local M, positions, width, height = layout({3, 3, 6, 3})
    assert(positions[1].x == 0 and positions[2].x == 0 and positions[4].y == M.Header + M.Gap + 2 * (M.TileHeight + M.Gap))
    assert(positions[3].x == M.TileWidth + M.Gap and positions[3].y == M.Header + M.Gap, "no empty columns between")
    assert(width == 2 * M.TileWidth + M.Gap and height == M.Header + 3 * (M.TileHeight + M.Gap))
end)

test("an unreadable group number still gives every member a place", function()
    local groups = {}
    for index = 1, 12 do groups[index] = false end
    local M, positions = layout(groups)
    local seen = {}
    for index = 1, 12 do
        local key = positions[index].x .. ":" .. positions[index].y
        assert(not seen[key])
        seen[key] = true
    end
    assert(positions[6].x == M.TileWidth + M.Gap and positions[13] == nil)
end)

-- A raid of `state.members` with a forgiving widget stub.
local function withRaid(body)
    local state = {members = 10, raid = true, dead = {}, near = {}, health = 50, timers = {}, watched = 0}
    local events, tiles, all = nil, {}, {}
    local function widget(kind, _, parent, template)
        if kind == "AuraContainer" then error("Lua aura fallback") end
        local self = {kind = kind, parent = parent, shown = true, scripts = {}, points = {}, events = {}}
        all[#all + 1] = self
        if template == "SecureUnitButtonTemplate" then tiles[#tiles + 1] = self end
        return setmetatable(self, {__index = function(t, key)
            if key == "SetText" then return function(_, v) t.text = v end
            elseif key == "SetValue" then return function(_, v) t.value = v end
            elseif key == "SetAlpha" then return function(_, v) t.alpha = v end
            elseif key == "SetTexture" then return function(_, v) t.texture = v end
            elseif key == "SetPoint" then return function(_, ...) assert(not (state.combat and template)); t.point = {...} end
            elseif key == "SetShown" then return function(_, v) t.shown = v end
            elseif key == "Show" then return function() t.shown = true end
            elseif key == "Hide" then return function() t.shown = false end
            elseif key == "IsShown" then return function() return t.shown end
            elseif key == "SetScript" then return function(_, name, fn) t.scripts[name] = fn end
            elseif key == "RegisterEvent" then return function(_, name) t.events[name] = true end
            elseif key == "UnregisterEvent" then return function(_, name) t.events[name] = nil end
            elseif key == "SetParent" then return function(_, v) t.parent = v end
            elseif key == "GetParent" then return function() return t.parent end
            elseif key == "CreateTexture" or key == "CreateFontString" then return function() return widget(key, nil, t) end
            elseif type(key) == "string" and key:find("^%u") then return function() end end
        end})
    end
    local root = {}
    local stock = widget("Frame", nil, root)
    local function index(unit) return tonumber(tostring(unit):match("^raid(%d+)$")) end
    withGlobals({
        CreateFrame = function(...) local f = widget(...); events = events or f; return f end, UIParent = root,
        CompactRaidFrameContainer = stock, GetLocale = function() return "deDE" end, GetTime = function() return 0 end,
        InCombatLockdown = function() return state.combat == true end, IsInRaid = function() return state.raid end,
        SecureUnitButton_OnLoad = function(button, unit) button.secureUnit = unit end,
        RegisterUnitWatch = function() state.watched = state.watched + 1 end, UnregisterUnitWatch = function() end,
        RegisterStateDriver = function(_, _, value) state.driver = value end, UnregisterStateDriver = function() state.driver = nil end,
        UnitExists = function(unit) local i = index(unit); return i ~= nil and i <= state.members end,
        GetRaidRosterInfo = function(i) return "Name" .. i, 0, math.ceil(i / 5) end,
        UnitName = function(unit) return "Name" .. index(unit) end, UnitClass = function() return "Priester", "PRIEST" end,
        UnitHealth = function() return state.health end, UnitHealthMax = function() return 100 end,
        UnitIsConnected = function() return true end, UnitIsDeadOrGhost = function(unit) return state.dead[index(unit)] == true end,
        UnitIsVisible = function() return true end, UnitIsUnit = function(unit) return unit == state.target end,
        UnitInRange = function(unit) return state.near[index(unit)] ~= false, true end,
        issecretvalue = function(value) return type(value) == "table" and value.secret == true end,
        C_UnitAuras = {GetAuraDataByIndex = function() end}, C_Secrets = false, C_AddOns = false, C_ClassColor = false,
        RAID_CLASS_COLORS = {PRIEST = {r = 1, g = 1, b = 1}}, C_Timer = {After = function(_, fn) state.timers[#state.timers + 1] = fn end},
        UnitGroupRolesAssigned = function() return "NONE" end,
    }, function()
        local ns = {}
        for _, file in ipairs({"Locales.lua", "Core/Read.lua", "Core/Modules.lua", "Core/Settings.lua", "Core/CombatQueue.lua",
            "Core/StockFrames.lua", "UI/Theme.lua", "UI/Widgets.lua", "Modules/Party/View.lua", "Modules/Raid/Model.lua",
            "Modules/Raid/View.lua", "Modules/Raid/Controller.lua"}) do loadAddon(file, ns) end
        ns.UI.Place = function() end
        ns.UI.MakeMovable = function() end
        ns.Healing = {registered = 0, Register = function() ns.Healing.registered = ns.Healing.registered + 1 end}
        ns.db = ns.Settings.Load({party = {enabled = true, replaceBlizzard = true}})
        ns.TargetModel = {UnitThreat = function(unit) return unit == state.threat and {state = "warning"} or nil end}
        ns.PartyView.LearnedFamilies = function()
            return {{family = "fortitude", ids = {[1243] = true}, spellName = "Seelenstärke", texture = 77}}
        end
        ns.Raid.Init()
        body(ns, state, {tiles = tiles, stock = stock, root = root, all = all,
            event = function(name, unit) events.scripts.OnEvent(events, name, unit) end, events = events,
            texts = function(tile)
                local found = {}
                for _, w in ipairs(all) do
                    local p = w.parent
                    while p do
                        if p == tile and w.text and w.text ~= "" then found[#found + 1] = w.text end
                        p = p.parent
                    end
                end
                return table.concat(found, "|")
            end,
            bar = function(tile) for _, w in ipairs(all) do if w.kind == "StatusBar" and w.parent == tile then return w end end end,
            find = function(tile, texture)
                for _, w in ipairs(all) do
                    if w.texture == texture and w.shown and w.parent and w.parent.parent == tile then return w end
                end
            end})
    end)
end

test("raid tiles follow the party setting and hide the stock raid frames only in a raid", function()
    withRaid(function(ns, state, ui)
        assert(ns.db.raid.enabled and ns.db.raid.replaceBlizzard)
        assert(#ui.tiles == 40 and state.watched == 40 and state.driver == "[group:raid] show; hide")
        assert(ns.Healing.registered == 40 and ui.tiles[7].secureUnit == "raid7")
        assert(ui.stock.parent ~= ui.root and ui.events.events.UNIT_HEALTH)
        state.raid = false
        ui.event("GROUP_ROSTER_UPDATE")
        assert(ui.stock.parent == ui.root and not ui.events.events.UNIT_HEALTH)
        ns.db.raid.enabled = false
        ns.Raid.Refresh()
        assert(state.driver == nil)
    end)
end)

test("outside a raid no secure raid buttons are made", function()
    withRaid(function(ns, state, ui)
        local count = #ui.tiles
        loadAddon("Modules/Raid/Controller.lua", ns)
        state.raid = false
        ns.Raid.Init()
        assert(#ui.tiles == count)
    end)
end)

test("a tile shows name, state, missing buff and range", function()
    withRaid(function(ns, state, ui)
        local tile = ui.tiles[2]
        assert(ui.texts(tile) == "Name2" and ui.bar(tile).value == 50 and ui.find(tile, 77), "missing fortitude")
        state.dead[2], state.near[3], state.health = true, false, 20
        ui.event("UNIT_HEALTH", "raid2")
        assert(ui.texts(tile):find(ns.L.PARTY_DEAD, 1, true) and ui.bar(tile).value == 20)
        ui.event("UNIT_AURA", "raid2")
        assert(not ui.find(tile, 77), "the dead need no buff")
        ui.event("UNIT_IN_RANGE_UPDATE", "raid3")
        assert(ui.tiles[3].alpha == 0.55 and ui.tiles[2].alpha == 1)
        ui.event("UNIT_HEALTH", "party1")
        ui.event("UNIT_HEALTH", "raidpet1")
    end)
end)

test("hidden health goes to the bar unread", function()
    withRaid(function(_, state, ui)
        state.health = setmetatable({secret = true}, {__eq = error, __lt = error, __tostring = error})
        ui.event("UNIT_HEALTH", "raid1")
        assert(rawequal(ui.bar(ui.tiles[1]).value, state.health))
    end)
end)

test("threat bursts are drawn once", function()
    withRaid(function(ns, state, ui)
        state.threat = "raid4"
        for _ = 1, 5 do ui.event("UNIT_THREAT_LIST_UPDATE", "target") end
        assert(#state.timers == 1)
        local seen = 0
        ns.TargetModel.UnitThreat = function() seen = seen + 1 end
        state.timers[1]()
        assert(seen == 10, "every present member once")
    end)
end)

test("joining in combat moves nothing until the fight is over", function()
    withRaid(function(ns, state, ui)
        state.combat, state.members = true, 11
        ui.event("GROUP_ROSTER_UPDATE")
        assert(ui.tiles[11].point == nil and ui.texts(ui.tiles[11]) == "Name11", "content is current")
        state.combat = false
        ns.CombatQueue.Flush()
        assert(ui.tiles[11].point)
    end)
end)
