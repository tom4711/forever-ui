local NAMES = {[2139] = "Gegenzauber", [6552] = "Zuschlagen", [72] = "Schildhieb", [136] = "Tier heilen", [1022] = "Segen des Schutzes",
    [498] = "Göttlicher Schutz", [1243] = "Seelenstärke", [17] = "Schild", [5487] = "Bär", [9634] = "Terrorbär", [768] = "Katze", [783] = "Reise",
    [19244] = "Zaubersperre", [11426] = "Eisbarriere", [1463] = "Manaschild", [1459] = "Arkane Intelligenz"}

local function world(class, book, body, options)
    options = options or {}
    local ns, combat, taken, applied, refreshes = {}, false, options.taken or {}, {}, nil
    withGlobals({
        GetLocale = function() return "deDE" end, UnitClass = function() return class, class end,
        InCombatLockdown = function() return combat end, UIParent = {},
        C_Spell = {GetSpellName = function(id) return NAMES[id] end}, C_SpellBook = false,
        IsSpellKnown = function(id, pet) return pet == true and options.pet == id end,
        GetBindingAction = function(key, override)
            if override and applied[key] then return "CLICK " .. applied[key] .. ":LeftButton" end
            return taken[key] or ""
        end,
        SetOverrideBindingClick = function(_, _, key, name) applied[key] = name; return true end,
        ClearOverrideBindings = function() for key in pairs(applied) do applied[key] = nil end end,
        CreateFrame = function(_, name)
            local frame = {name = name, attributes = {}, shown = true, scripts = {}}
            return setmetatable(frame, {__index = {
                GetName = function(self) return self.name end, IsVisible = function(self) return self.shown end,
                SetShown = function(self, value) self.shown = value end, Hide = function(self) self.shown = false end,
                SetAttribute = function(self, key, value) self.attributes[key] = value end,
                SetScript = function(self, event, fn) self.scripts[event] = fn; if name == nil then refreshes = fn end end,
                RegisterEvent = function() end, SetSize = function() end, SetPoint = function() end, EnableMouse = function() end,
                RegisterForClicks = function() end,
            }})
        end,
    }, function()
        for _, path in ipairs({"Locales.lua", "Core/Read.lua", "Core/Settings.lua", "Core/CombatQueue.lua", "Core/Bindings.lua",
            "Modules/Healing/Model.lua", "Core/SharedKeys.lua"}) do loadAddon(path, ns) end
        ns.Read.SpellBook = function() return book end
        ns.db = ns.Settings.Load(nil)
        ns.SharedKeys.Load(options.saved)
        ns.Bindings.Init()
        ns.SharedKeys.Init()
        body({ns = ns, S = ns.SharedKeys, B = ns.Bindings, applied = applied, combat = function(value) combat = value end,
            learn = function(value) book = value; ns.SharedKeys.Refresh() end})
    end)
end

test("one shared key casts the interrupt of each class", function()
    world("MAGE", {Gegenzauber = 1}, function(w)
        assert(w.S.Set("interrupt", "F"))
        assert(w.applied.F and w.S.Macro("interrupt") == "/cast Gegenzauber" and w.S.Effect("interrupt") == "Gegenzauber")
        assert(w.S.Status("interrupt") == nil and w.S.SpellKeys().Gegenzauber == "F")
    end)
    world("WARRIOR", {Zuschlagen = 1, Schildhieb = 1}, function(w)
        assert(w.S.Macro("interrupt") == "/cast [stance:3] Zuschlagen; Schildhieb")
        w.learn({Schildhieb = 1})
        assert(w.S.Macro("interrupt") == "/cast Schildhieb")
    end)
    world("WARLOCK", {}, function(w) assert(w.S.Macro("interrupt") == "/cast Zaubersperre") end, {pet = 19244})
end)

test("tasks a class does not have leave the key alone", function()
    world("HUNTER", {["Tier heilen"] = 1}, function(w)
        assert(w.S.Set("interrupt", "F") and not w.applied.F)
        assert(w.S.Effect("interrupt") == "hat diese Klasse nicht" and w.S.Status("interrupt") == w.ns.L.SHARED_IDLE)
        assert(w.S.Set("petHeal", "G") and w.applied.G)
    end)
end)

test("the first learned spell is used and later ones start working when learned", function()
    world("PALADIN", {}, function(w)
        assert(w.S.Set("protect", "X") and not w.applied.X)
        assert(w.S.Effect("protect") == "Segen des Schutzes (nicht gelernt)")
        w.combat(true)
        w.learn({["Göttlicher Schutz"] = 1})
        assert(not w.applied.X, "nothing protected changes in combat")
        w.combat(false)
        w.ns.CombatQueue.Flush()
        assert(w.applied.X and w.S.Macro("protect") == "/cast [@player] Göttlicher Schutz")
        w.learn({["Göttlicher Schutz"] = 1, ["Segen des Schutzes"] = 1})
        assert(w.S.Macro("protect") == "/cast [@player] Segen des Schutzes")
    end)
end)

test("the character's own key wins over the shared one", function()
    world("MAGE", {Gegenzauber = 1, Schild = 1, Manaschild = 1}, function(w)
        assert(w.S.Set("interrupt", "F"))
        local shared = w.applied.F
        assert(w.B.Set("MageIntellect", "F"), "an own key may take over a shared one")
        assert(not w.applied.F and w.S.Status("interrupt") == w.ns.L.SHARED_OWN_KEY, "own button is hidden, the shared one still yields")
        w.B.Watch("MageIntellect", {IsVisible = function() return true end, GetName = function() return "Own" end})
        w.B.Refresh()
        assert(w.applied.F == "Own")
        assert(w.B.Set("MageIntellect", nil) and w.applied.F == shared)
    end)
end)

test("keys used by WoW or another task are refused, keys taken later only warn", function()
    local taken = {W = "MOVEFORWARD"}
    world("MAGE", {Gegenzauber = 1, Eisbarriere = 1}, function(w)
        local ok, message = w.S.Set("interrupt", "W")
        assert(not ok and message == w.ns.L.BIND_CONFLICT)
        assert(w.S.Set("interrupt", "F"))
        ok, message = w.S.Set("protect", "F")
        assert(not ok and message == w.ns.L.SHARED_TAKEN)
        assert(w.S.Set("interrupt", "F"), "setting the same key again is fine")
        taken.F = "JUMP"
        w.B.Refresh()
        assert(not w.applied.F and w.S.Status("interrupt") == w.ns.L.BIND_CONFLICT)
        w.combat(true)
        assert(not w.S.Set("protect", "G"))
    end, {taken = taken})
end)

test("saved shared keys are checked and stay account data", function()
    world("MAGE", {Gegenzauber = 1}, function(w)
        assert(w.S.Key("interrupt") == "F" and w.S.Key("protect") == nil and w.S.Key("buff") == nil and w.applied.F)
        assert(w.ns.db.bindings.interrupt == nil)
    end, {saved = {keys = {interrupt = "F", protect = "F", buff = 3, unknown = "Q"}}})
    world("MAGE", {}, function(w) assert(w.S.Key("interrupt") == nil) end, {saved = "broken"})
end)

test("forms use the better learned one and heal slots only exist for healers", function()
    world("DRUID", {["Bär"] = 1, Katze = 1}, function(w)
        assert(w.S.Macro("form1") == "/cast Bär" and w.S.Macro("form2") == "/cast Katze" and w.S.Macro("form3") == nil)
        w.learn({["Terrorbär"] = 1})
        assert(w.S.Macro("form1") == "/cast Terrorbär")
        assert(#w.S.Tasks() == 15)
        local heal = {IsVisible = function() return true end, GetName = function() return "HealOne" end}
        w.B.Watch("Heal1", heal)
        assert(w.S.Set("heal1", "Q") and w.applied.Q == "HealOne")
    end)
    world("ROGUE", {}, function(w) assert(#w.S.Tasks() == 7) end)
end)

test("the key column shows the shared tasks above the class actions", function()
    world("HUNTER", {["Tier heilen"] = 1}, function(w)
        local texts, buttons = {}, {}
        local function widget()
            return setmetatable({scripts = {}}, {__index = function(t, key)
                if key == "SetText" then return function(_, value) t.text = value; texts[#texts + 1] = t end end
                if key == "SetPoint" then return function(_, _, _, y) t.y = y end end
                if key == "SetScript" or key == "HookScript" then return function(_, event, fn) t.scripts[event] = fn end end
                if key:match("^%u") then return function() end end
            end})
        end
        w.ns.Theme = {}
        w.ns.UI = {Text = widget, CreatePanel = widget, CloseButton = widget, Tooltip = function() end,
            Button = function() local b = widget(); b.label = widget(); buttons[#buttons + 1] = b; return b end}
        w.ns.Options = {Refresh = function() end}
        loadAddon("UI/Bindings.lua", w.ns)
        local parent = widget()
        local refreshers = {}
        local height = w.ns.UI.BuildBindingOptions(parent, setmetatable({GetFrameLevel = function() return 1 end}, {}), refreshers)
        local at = {}
        for _, item in ipairs(texts) do if not at[item.text] then at[item.text] = item.y end end
        assert(at["Für alle Charaktere"] > at["Unterbrechen"] and at["Unterbrechen"] > at["Nur dieser Charakter"])
        assert(at["hat diese Klasse nicht"] and at["Tier heilen"], "says what each task does here")
        assert(#refreshers == 7 + 6 and height >= 13 * 31)
    end)
end)
