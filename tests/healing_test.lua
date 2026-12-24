local function loadModel()
    local ns = {}
    loadAddon("Modules/Healing/Model.lua", ns)
    return ns.HealingModel, ns
end

test("HealingModel defaults per healer class", function()
    local M = loadModel()
    local slots = M.Defaults("PRIEST")
    assert(#slots == 8)
    assert(slots[1].action == "target" and slots[1].combo == "1")
    assert(slots[2].action == "lesserHeal" and slots[2].combo == "2")
    assert(slots[3].action == "renew" and slots[3].combo == "shift-2")
    assert(slots[4].action == "shield" and slots[4].combo == "ctrl-2")
    assert(slots[5].action == "menu" and slots[5].combo == "alt-2")
    assert(slots[6].action == nil and slots[6].combo == nil)
    assert(M.Defaults("PALADIN")[2].action == "holyLight")
    assert(M.Defaults("PALADIN")[3].action == nil)
    assert(M.Defaults("SHAMAN")[2].action == "healingWave")
    assert(M.Defaults("DRUID")[2].action == "healingTouch")
    assert(M.Defaults("DRUID")[3].action == "rejuvenation")
    assert(M.Defaults("WARRIOR") == nil)
    assert(M.Defaults("PRIEST") ~= slots, "defaults must be a fresh copy")
end)

test("HealingModel.Load drops invalid and duplicate slots", function()
    local M = loadModel()
    local loaded = M.Load({enabled = false, slots = {
        {action = "flashHeal", combo = "2"},
        {action = "bogus", combo = "3"},
        {action = "renew", combo = "2"},
        {action = 5, combo = "meta-9"},
    }})
    assert(loaded.enabled == false)
    assert(#loaded.slots == 8)
    assert(loaded.slots[1].action == "flashHeal" and loaded.slots[1].combo == "2")
    assert(loaded.slots[2].action == nil and loaded.slots[2].combo == "3")
    assert(loaded.slots[3].action == "renew" and loaded.slots[3].combo == nil)
    assert(loaded.slots[4].action == nil and loaded.slots[4].combo == nil)
    local fresh = M.Load(nil)
    assert(fresh.enabled == true and fresh.slots == nil)
    assert(M.Load({slots = "x"}).slots == nil)
    local many = {}
    for index = 1, 12 do many[index] = {action = "target"} end
    assert(#M.Load({slots = many}).slots == 8)
end)

test("HealingModel.Assign rejects a used combo", function()
    local M = loadModel()
    local slots = M.Defaults("PRIEST")
    local ok, reason = M.Assign(slots, 6, "2")
    assert(ok == false and reason == "conflict")
    assert(M.Assign(slots, 2, "2") == true, "a slot may keep its own combo")
    assert(M.Assign(slots, 6, "ctrl-3") == true and slots[6].combo == "ctrl-3")
    assert(M.Assign(slots, 6, nil) == true and slots[6].combo == nil)
    assert(M.Assign(slots, 6, "meta-1") == false)
end)

test("HealingModel macros reject unsafe names", function()
    local M = loadModel()
    assert(M.ClickMacro("party1", "Heal") == "/cast [@party1,help,nodead] Heal")
    assert(M.KeyMacro("Renew") == "/cast [@mouseover,help,nodead][@target,help,nodead][@player] Renew")
    assert(M.ClickMacro("party1", "Resurrection", true) == "/cast [@party1,help,dead] Resurrection")
    assert(M.KeyMacro("Rebirth", true) == "/cast [@mouseover,help,dead][@target,help,dead] Rebirth")
    for _, name in ipairs({"a;b", "a]", "[a", "a\nb", ""}) do
        assert(M.ClickMacro("party1", name) == nil and M.KeyMacro(name) == nil, name)
    end
    assert(M.ClickMacro("party1", nil) == nil and M.KeyMacro(nil) == nil)
    assert(M.ClickMacro(nil, "Heal") == nil)
end)

test("HealingModel.Attributes builds click macros per unit", function()
    local M = loadModel()
    local attributes = M.Attributes(M.Defaults("PRIEST"), {lesserHeal = "Lesser Heal", renew = "Renew"}, "party2", "togglemenu")
    assert(attributes.type1 == "target" and attributes.macrotext1 == false)
    assert(attributes.type2 == "macro")
    assert(attributes.macrotext2 == "/cast [@party2,help,nodead] Lesser Heal")
    assert(attributes["shift-type2"] == "macro")
    assert(attributes["shift-macrotext2"] == "/cast [@party2,help,nodead] Renew")
    assert(attributes["ctrl-type2"] == false and attributes["ctrl-macrotext2"] == false)
    assert(attributes["alt-type2"] == "togglemenu")
    assert(attributes.type3 == false)
    local count = 0
    for _ in pairs(attributes) do count = count + 1 end
    assert(count == 40)
end)

test("HealingModel.Attributes restores menu without a menu slot", function()
    local M = loadModel()
    local slots = M.Load({slots = {{action = "renew", combo = "alt-2"}}}).slots
    local attributes = M.Attributes(slots, {renew = "Renew"}, "party1", "togglemenu")
    assert(attributes["alt-type2"] == "togglemenu")
    assert(attributes["alt-macrotext2"] == false)
    assert(M.Attributes(slots, {}, nil, "menu")["alt-type2"] == "menu")
end)

local function stubFrame(kind, name)
    local frame = {kind = kind, name = name, attributes = {}, shown = false, scripts = {}, events = {}}
    function frame:SetAttribute(key, value) self.attributes[key] = value end
    function frame:GetAttribute(key) return self.attributes[key] end
    function frame:Show() self.shown = true end
    function frame:Hide() self.shown = false end
    function frame:SetShown(value) self.shown = value and true or false end
    function frame:IsShown() return self.shown end
    function frame:GetName() return self.name end
    function frame:SetSize() end
    function frame:SetPoint() end
    function frame:EnableMouse() end
    function frame:RegisterForClicks() end
    function frame:RegisterEvent(event) self.events[event] = true end
    function frame:SetScript(key, fn) self.scripts[key] = fn end
    return frame
end

local function withHealer(class, options, body)
    options = options or {}
    local state = {locked = false, created = {}, known = options.known or {[2050] = true},
        names = options.names or {[2050] = "Lesser Heal", [139] = "Renew"}}
    withGlobals({
        UnitClass = function() return class, class end,
        InCombatLockdown = function() return state.locked end,
        CreateFrame = function(kind, name)
            local frame = stubFrame(kind, name)
            state.created[#state.created + 1] = frame
            return frame
        end,
        UIParent = {},
        C_Spell = {GetSpellName = function(id) return state.names[id] end},
        C_SpellBook = {IsSpellKnown = function(id) return state.known[id] == true end},
        IsPlayerSpell = function(id) return state.known[id] == true end,
        IsSpellKnown = function(id) return state.known[id] == true end,
        GetLocale = function() return "enUS" end,
    }, function()
        local ns = {db = {healing = options.healing or {enabled = true}}}
        loadAddon("Locales.lua", ns)
        loadAddon("Core/Read.lua", ns)
        loadAddon("Core/CombatQueue.lua", ns)
        ns.CombatQueue = ns.CombatQueue.New(function() return state.locked end, function(_, message) error(message) end)
        local watched, refreshed = {}, 0
        ns.Bindings = {
            ButtonName = function(id) return "ForeverUI_Bind_" .. id end,
            Watch = function(id, button) watched[id] = button end,
            Refresh = function() refreshed = refreshed + 1 end,
        }
        loadAddon("Modules/Healing/Model.lua", ns)
        loadAddon("Modules/Healing/Controller.lua", ns)
        state.watched = watched
        state.refreshed = function() return refreshed end
        body(ns, state)
    end)
end

local function unitButton(unit)
    local button = stubFrame("Button")
    button.attributes.unit = unit
    button.attributes["*type1"] = "target"
    button.attributes["*type2"] = "togglemenu"
    return button
end

test("Healing applies list attributes to registered frames", function()
    withHealer("PRIEST", nil, function(ns)
        ns.Healing.Init()
        local button = unitButton("party1")
        ns.Healing.Register(button)
        assert(button.attributes.type1 == "target")
        assert(button.attributes.type2 == "macro")
        assert(button.attributes.macrotext2 == "/cast [@party1,help,nodead] Lesser Heal")
        assert(button.attributes["shift-type2"] == nil, "renew is not learned")
        assert(button.attributes["alt-type2"] == "togglemenu")
        assert(button.attributes["*type2"] == "togglemenu")
        local early = unitButton("party2")
        assert(ns.db.healing.slots[2].action == "lesserHeal")
        ns.Healing.Register(early)
        assert(early.attributes.macrotext2 == "/cast [@party2,help,nodead] Lesser Heal")
    end)
end)

test("Healing clears its attributes when disabled", function()
    withHealer("PRIEST", nil, function(ns)
        ns.Healing.Init()
        local button = unitButton("party1")
        ns.Healing.Register(button)
        assert(ns.Healing.SetEnabled(false) == true)
        for key, value in pairs(button.attributes) do
            assert(key == "unit" or key:sub(1, 1) == "*", key .. " should be cleared, is " .. tostring(value))
        end
        assert(ns.db.healing.enabled == false)
    end)
end)

test("Healing queues attribute changes in combat", function()
    withHealer("PRIEST", nil, function(ns, state)
        ns.Healing.Init()
        local button = unitButton("party3")
        ns.Healing.Register(button)
        state.known[139] = true
        state.locked = true
        ns.Healing.Refresh()
        assert(button.attributes["shift-type2"] == nil, "nothing changes in combat")
        state.locked = false
        ns.CombatQueue.Flush()
        assert(button.attributes["shift-macrotext2"] == "/cast [@party3,help,nodead] Renew")
    end)
end)

test("Healing rejects edits in combat and used combos", function()
    withHealer("PRIEST", nil, function(ns, state)
        ns.Healing.Init()
        local ok, message = ns.Healing.SetCombo(6, "2")
        assert(ok == false and message == ns.L.HEAL_COMBO_CONFLICT)
        assert(ns.Healing.SetCombo(6, "ctrl-3") == true and ns.db.healing.slots[6].combo == "ctrl-3")
        assert(ns.Healing.SetAction(6, "flashHeal") == true and ns.db.healing.slots[6].action == "flashHeal")
        assert(ns.Healing.SetAction(6, "bogus") == false)
        state.locked = true
        ok, message = ns.Healing.SetCombo(7, "3")
        assert(ok == false and message == ns.L.BIND_COMBAT)
        ok, message = ns.Healing.SetAction(7, "heal")
        assert(ok == false and message == ns.L.BIND_COMBAT)
        ok, message = ns.Healing.SetEnabled(false)
        assert(ok == false and message == ns.L.BIND_COMBAT)
    end)
end)

test("Healing key buttons carry mouseover macros", function()
    withHealer("PRIEST", nil, function(ns, state)
        ns.Healing.Init()
        local heal, renew = state.watched.Heal2, state.watched.Heal3
        assert(heal and renew and state.watched.Heal8 and not state.watched.Heal9)
        assert(heal.kind == "Button" and heal.name == "ForeverUI_Bind_Heal2")
        assert(heal.attributes.type == "macro")
        assert(heal.attributes.macrotext == ns.HealingModel.KeyMacro("Lesser Heal"))
        assert(heal.shown == true)
        assert(renew.shown == false, "an unlearned slot has no active key")
        assert(state.watched.Heal1.shown == false, "target is not a key action")
        assert(state.refreshed() > 0)
        assert(ns.Healing.ActionLabel("lesserHeal") == "Lesser Heal")
        assert(ns.Healing.ActionLabel("menu") == ns.L.HEAL_ACTION_MENU)
        assert(ns.Healing.ActionLabel(nil) == ns.L.HEAL_ACTION_NONE)
        assert(ns.Healing.IsUsable("lesserHeal") == true and ns.Healing.IsUsable("renew") == false)
        assert(ns.Healing.IsUsable("target") == true)
        assert(ns.Healing.SlotLabel(2) == "Heal 2: Lesser Heal")
    end)
end)

test("Healing leaves other classes untouched", function()
    withHealer("WARRIOR", nil, function(ns, state)
        ns.Healing.Init()
        local button = unitButton("party1")
        ns.Healing.Register(button)
        assert(#state.created == 0)
        assert(button.attributes.type2 == nil)
        assert(ns.db.healing.slots == nil)
    end)
end)

test("Settings load healing and profiles exclude it", function()
    local ns = {}
    loadAddon("Core/Settings.lua", ns)
    loadAddon("Modules/Healing/Model.lua", ns)
    loadAddon("Core/Profiles.lua", ns)
    local loaded = ns.Settings.Load(nil)
    assert(loaded.healing.enabled == true and loaded.healing.slots == nil)
    local kept = ns.Settings.Load({healing = {enabled = false, slots = {{action = "renew", combo = "2"}}}})
    assert(kept.healing.enabled == false and kept.healing.slots[1].action == "renew")
    assert(ns.Profiles.IsExcluded({"healing", "slots"}) == true)
    assert(ns.Profiles.IsExcluded({"healing", "enabled"}) == true)
end)

test("Healing locales exist in both languages", function()
    local keys = {"HEALING", "HEALING_ENABLE", "HEAL_ACTION_NONE", "HEAL_ACTION_TARGET", "HEAL_ACTION_MENU",
        "HEAL_NOT_LEARNED", "HEAL_COMBO_NONE", "HEAL_COMBO_CONFLICT", "MOUSE_1", "MOUSE_2", "MOUSE_3", "MOUSE_4",
        "MOUSE_5", "MOD_SHIFT", "MOD_CTRL", "MOD_ALT", "BIND_HEAL_SLOT", "HEAL_HINT"}
    for _, locale in ipairs({"enUS", "deDE"}) do
        local ns = {}
        withGlobals({GetLocale = function() return locale end}, function() loadAddon("Locales.lua", ns) end)
        for _, key in ipairs(keys) do
            local value = locale == "deDE" and rawget(ns.L, key) or ns.L[key]
            assert(type(value) == "string" and value ~= "", locale .. " lacks " .. key)
        end
    end
end)

test("Healing click labels read modifier and mouse button", function()
    local ns = {UI = {}, Theme = {}}
    withGlobals({GetLocale = function() return "deDE" end}, function() loadAddon("Locales.lua", ns) end)
    loadAddon("Modules/Healing/Model.lua", ns)
    loadAddon("UI/Healing.lua", ns)
    assert(ns.UI.HealComboLabel("2") == "Rechts")
    assert(ns.UI.HealComboLabel("ctrl-1") == "Strg+Links")
    assert(ns.UI.HealComboLabel("alt-5") == "Alt+Taste 5")
    assert(ns.UI.HealComboLabel(nil) == "Kein Klick")
end)
