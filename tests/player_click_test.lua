local function withClick(body)
    local state = {rect = {28, 400, 390, 244}, scale = 1, registered = {}, calls = 0}
    local root = {GetRect = function() return (table.unpack or unpack)(state.rect) end, GetScale = function() return state.scale end,
        GetFrameLevel = function() return 1 end, GetScript = function(_, name) return function() state.dragged = name end end}
    local button
    local ns = {Healing = {Register = function(frame) state.registered[#state.registered + 1] = frame end},
        Player = {Refresh = function() state.refreshed = true end}}
    withGlobals({
        UIParent = {}, InCombatLockdown = function() return state.combat == true end,
        SecureUnitButton_OnLoad = function(frame, unit) frame.secureUnit = unit end,
        CreateFrame = function(_, _, parent, template)
            button = {parent = parent, template = template, scripts = {}}
            return setmetatable(button, {__index = function(t, key)
                if key == "SetPoint" then return function(_, ...) t.point = {...}; state.calls = state.calls + 1 end
                elseif key == "SetSize" then return function(_, w, h) t.width, t.height = w, h end
                elseif key == "Show" then return function() t.shown = true end
                elseif key == "Hide" then return function() t.shown = false end
                elseif key == "SetScript" then return function(_, name, fn) t.scripts[name] = fn end
                elseif type(key) == "string" and key:find("^%u") then return function() end end
            end})
        end,
    }, function()
        loadAddon("Core/Read.lua", ns)
        loadAddon("Modules/Player/Click.lua", ns)
        body(ns.PlayerClick, root, state, function() return button end)
    end)
end

test("the click area covers the status part beside the portrait and takes heal clicks", function()
    withClick(function(Click, root, state, button)
        Click.Sync(root, 104, true)
        local b = button()
        assert(b.template == "SecureUnitButtonTemplate" and b.secureUnit == "player" and b.shown)
        assert(b.parent == UIParent and b.point[2] == UIParent, "the player frame itself must stay unprotected")
        assert(b.point[4] == 112 and b.point[5] == 540 and b.width == 306 and b.height == 104)
        assert(state.registered[1] == b)
        b.scripts.OnDragStart(b)
        assert(state.dragged == "OnDragStart")
        b.scripts.OnDragStop(b)
        assert(state.refreshed, "the area follows after a move")
    end)
end)

test("the click area follows the frame but never changes in combat", function()
    withClick(function(Click, root, state, button)
        Click.Sync(root, 104, true)
        Click.Sync(root, 104, true)
        assert(state.calls == 1, "nothing to do without a change")
        state.combat, state.rect = true, {100, 400, 390, 244}
        Click.Sync(root, 104, true)
        Click.Sync(root, 104, false)
        assert(state.calls == 1 and button().shown)
        state.combat = false
        Click.Sync(root, 104, true)
        assert(state.calls == 2 and button().point[4] == 184)
        Click.Sync(root, 104, false)
        assert(button().shown == false)
        Click.Sync(root, 104, true)
        assert(button().shown, "shown again at the same place")
    end)
end)
