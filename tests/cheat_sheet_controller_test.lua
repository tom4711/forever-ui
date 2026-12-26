local spells = {
    [1] = "Serpent Sting", [2] = "Arcane Shot", [3] = "Raptor Strike", [4] = "Mend Pet", [5] = "Feign Death", [6] = "Fishing",
    [25295] = "Serpent Sting", [14287] = "Arcane Shot", [14266] = "Raptor Strike", [13544] = "Mend Pet", [136] = "Mend Pet",
    [5384] = "Feign Death", [6603] = "Attack",
}

-- book: spell IDs; actions: [slot] = {type, id, subType}; keys: [command] = key
local function world(options, body)
    local ns, events, timers, combat = {}, nil, {}, options.combat or false
    local clock, shown, bar = options.now or 1000000, nil, nil
    local book = options.book
    local secret = {}
    local globals = {
        GetLocale = function() return "deDE" end,
        issecretvalue = function(value) return value == secret end,
        InCombatLockdown = function() return combat end,
        time = function() return clock end,
        UnitClass = function() return options.className or "Jägerin", options.class or "HUNTER" end,
        UnitLevel = function() return options.level or 33 end,
        UnitName = function() return "Ylva" end,
        GetSpecialization = function() return options.spec end,
        GetBindingKey = function(command) return (options.keys or {})[command] end,
        GetBindingText = function(key) return "<" .. key .. ">" end,
        GetActionInfo = function(slot)
            local action = (options.actions or {})[slot]
            if action == "secret" then return secret end
            if action then return action[1], action[2], action[3] end
        end,
        GetMacroSpell = function(index) return index == 7 and 2 or nil end,
        C_Timer = {After = function(delay, fn) timers[#timers + 1] = fn end},
        C_Spell = {GetSpellName = function(id) return spells[id] end},
        Enum = {SpellBookSpellBank = {Player = 0}, SpellBookItemType = {Spell = 1, FutureSpell = 2}},
        C_SpellBook = {
            GetNumSpellBookSkillLines = function() return book and 1 or 0 end,
            GetSpellBookSkillLineInfo = function() return {itemIndexOffset = 0, numSpellBookItems = #book} end,
            GetSpellBookItemInfo = function(slot, bank)
                assert(bank == 0)
                local item = book[slot]
                if type(item) == "table" then return item end
                return {itemType = 1, spellID = item, name = spells[item], isPassive = false, isOffSpec = false}
            end,
        },
        CreateFrame = function()
            events = {RegisterEvent = function() end, SetScript = function(self, _, fn) self.fire = fn end}
            return events
        end,
    }
    if options.noActions then globals.GetActionInfo = false end
    withGlobals(globals, function()
        for _, path in ipairs({"Locales.lua", "Core/Read.lua", "Core/Settings.lua", "Modules/Crafting/Weights.lua",
            "Modules/CheatSheet/Data.lua", "Modules/CheatSheet/Model.lua", "Modules/CheatSheet/Controller.lua"}) do
            loadAddon(path, ns)
        end
        ns.db = ns.Settings.Load({cheatSheet = options.saved})
        ns.db.bindings = options.bindings or {}
        ns.Bindings = {Status = function(id) return options.inactive and "inactive" or nil end}
        ns.Crafting = {DetectSpec = function() return options.detected end}
        ns.CheatSheetView = {
            Show = function(snapshot) shown = snapshot end, Hide = function() shown = nil end,
            IsShown = function() return shown ~= nil end, RefreshBar = function(snapshot) bar = snapshot or false end,
        }
        ns.Journey = options.journey and {Summary = function() return {recent = {}} end, Due = function() return options.journey == "due" end}
        ns.CheatSheet.Init()
        body({ns = ns, db = ns.db.cheatSheet, shown = function() return shown end, bar = function() return bar end,
            run = function() local pending = timers; timers = {}; for _, fn in ipairs(pending) do fn() end end,
            emit = function(event) events.fire(events, event) end, combat = function(value) combat = value end,
            learn = function(value) book = value end})
    end)
end

local function rows(snapshot, key)
    for _, section in ipairs(snapshot.sheet.sections) do
        if section.key == key then
            local byName = {}
            for _, row in ipairs(section.rows) do byName[row.name] = row end
            return byName, section.rows
        end
    end
    return {}, {}
end
local day = 86400

test("the cheat sheet finds keys on bars, in macros and on stance pages", function()
    world({book = {1, 2, 3, 4}, detected = "BEAST_MASTERY", saved = {lastPlayed = 1000000 - 6 * day, seen = {["Serpent Sting"] = true}},
        actions = {[2] = {"spell", 1}, [61] = {"macro", 7}, [75] = {"macro", 3, "spell"}},
        keys = {ACTIONBUTTON2 = "2", ACTIONBUTTON3 = "3"}}, function(w)
        w.run()
        local snapshot = assert(w.shown(), "shown after six days")
        local single = rows(snapshot, "SINGLE")
        assert(single["Serpent Sting"].key == "<2>" and not single["Serpent Sting"].isNew)
        assert(single["Arcane Shot"].key == "" and single["Arcane Shot"].isNew, "on a bar without a key")
        assert(rows(snapshot, "OCCASION")["Raptor Strike"].key == "<3>")
        assert(rows(snapshot, "EMERGENCY")["Mend Pet"].key == false)
        assert(snapshot.name == "Ylva" and snapshot.level == 33 and snapshot.spec == "BEAST_MASTERY" and not snapshot.defaultSpec)
        assert(snapshot.days == 6)
    end)
end)

test("Forever UI's own active keys count, inactive ones do not", function()
    local options = {book = {4}, detected = "BEAST_MASTERY", bindings = {HunterMend = "F"}}
    world(options, function(w) w.run(); assert(rows(w.shown(), "EMERGENCY")["Mend Pet"].key == "<F>") end)
    options.inactive = true
    world(options, function(w) w.run(); assert(rows(w.shown(), "EMERGENCY")["Mend Pet"].key == false) end)
end)

test("unreadable action slots show as unknown instead of not on a bar", function()
    world({book = {1, 2}, actions = {[1] = "secret", [2] = {"spell", 1}}, keys = {ACTIONBUTTON2 = "2"}}, function(w)
        w.run()
        local single = rows(w.shown(), "SINGLE")
        assert(single["Serpent Sting"].key == "<2>" and single["Arcane Shot"].key == nil)
    end)
    world({book = {1}, noActions = true}, function(w) w.run(); assert(rows(w.shown(), "SINGLE")["Serpent Sting"].key == nil) end)
end)

test("a spell book that loads late sets no baseline and is read again", function()
    world({saved = {lastPlayed = 1000000 - 60}}, function(w)
        w.run()
        assert(not w.shown() and w.db.seen == nil)
        w.learn({1, 2})
        w.run()
        assert(w.db.seen["Serpent Sting"] and w.db.seen["Arcane Shot"] and not w.shown())
    end)
end)

test("future, passive and off spec spells do not count as learned", function()
    world({book = {1, {itemType = 2, spellID = 5, name = "Feign Death"}, {itemType = 1, spellID = 2, name = "Arcane Shot", isPassive = true},
        {itemType = 1, spellID = 3, name = "Raptor Strike", isOffSpec = true}}}, function(w)
        w.run()
        local _, single = rows(w.shown(), "SINGLE")
        assert(#single == 1 and not next((rows(w.shown(), "EMERGENCY"))))
    end)
end)

test("without a specialization the class default is shown and named", function()
    world({book = {1}, level = 8}, function(w)
        w.run()
        assert(w.shown().spec == "BEAST_MASTERY" and w.shown().defaultSpec and w.shown().hasList)
    end)
end)

test("the card stays away in combat and closes when combat starts", function()
    world({book = {1}, combat = true}, function(w) w.run(); assert(not w.shown()) end)
    world({book = {1}}, function(w)
        w.run()
        assert(w.shown())
        w.emit("PLAYER_REGEN_DISABLED")
        assert(not w.shown())
        w.ns.CheatSheet.Toggle()
        assert(w.shown(), "opening by hand always works")
        w.ns.CheatSheet.Toggle()
        assert(not w.shown())
    end)
end)

test("logging out stores the time and only remembers spells the card has shown", function()
    world({book = {1}, saved = {lastPlayed = 1000000 - 60, seen = {["Serpent Sting"] = true}}}, function(w)
        w.run()
        assert(not w.shown(), "played a minute ago, nothing new")
        w.learn({1, 2})
        w.emit("PLAYER_LOGOUT")
        assert(w.db.lastPlayed == 1000000 and not w.db.seen["Arcane Shot"], "still new next time")
        w.ns.CheatSheet.Toggle()
        assert(rows(w.shown(), "SINGLE")["Arcane Shot"].isNew)
        w.emit("PLAYER_LOGOUT")
        assert(w.db.seen["Arcane Shot"] and w.db.seen["Serpent Sting"])
    end)
end)

test("healers see what their heal slots cast", function()
    world({book = {1}, class = "PRIEST", detected = "DISCIPLINE", bindings = {Heal2 = "E"}}, function(w)
        w.ns.HealingModel = {Healers = {PRIEST = true}}
        w.ns.UI = {HealComboLabel = function(combo) return "Klick " .. combo end}
        w.ns.Healing = {IsEnabled = function() return true end, IsUsable = function(action) return action ~= "greater" end,
            Slots = function() return {{action = "target", combo = "1"}, {action = "flash", combo = "2"}, {action = "greater"}, {}} end,
            ActionLabel = function(action) return "Blitzheilung" end}
        w.ns.CheatSheet.Toggle()
        local _, heal = rows(w.shown(), "HEALING")
        assert(#heal == 1 and heal[1].name == "Blitzheilung" and heal[1].key == "<E>" and heal[1].noteText == "Klick 2")
    end)
end)

test("the narrow bar only gets data while it is switched on", function()
    world({book = {1}}, function(w)
        w.ns.CheatSheet.Refresh()
        assert(w.bar() == false)
        w.ns.db.cheatBar.enabled = true
        w.ns.CheatSheet.Refresh()
        assert(w.bar().sheet.sections[1].key == "SINGLE")
    end)
end)

test("the short card appears when only the journey is due and leaves new spells new", function()
    local recent = {lastPlayed = 1000000 - 60, seen = {["Serpent Sting"] = true}}
    world({book = {1}, saved = recent, journey = "idle"}, function(w) w.run(); assert(not w.shown()) end)
    world({book = {1}, saved = recent, journey = "due", combat = true}, function(w) w.run(); assert(not w.shown()) end)
    world({book = {1}, saved = recent, journey = "due"}, function(w)
        w.run()
        assert(w.shown().short and w.shown().journey)
        w.learn({1, 2})
        w.ns.CheatSheet.JourneyChanged()
        assert(w.shown().short, "a redraw keeps the short card")
        w.emit("PLAYER_LOGOUT")
        assert(not w.db.seen["Arcane Shot"])
        w.ns.CheatSheet.Toggle()
        assert(w.shown() and not w.shown().short, "help opens the full card")
        w.ns.CheatSheet.Toggle()
        assert(not w.shown())
        w.ns.CheatSheet.JourneyChanged()
        assert(not w.shown(), "changes do not open the card")
    end)
end)

test("the full card wins and the short card does not need the spell book", function()
    world({book = {1}, journey = "due"}, function(w) w.run(); assert(w.shown() and not w.shown().short) end)
    world({journey = "due"}, function(w)
        for _ = 1, 10 do w.run() end
        assert(w.shown().short)
    end)
end)
