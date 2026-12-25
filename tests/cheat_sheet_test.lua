local ns = {}
loadAddon("Modules/Crafting/Weights.lua", ns)
loadAddon("Modules/CheatSheet/Data.lua", ns)
loadAddon("Modules/CheatSheet/Model.lua", ns)
local Data, Model = ns.CheatSheetData, ns.CheatSheetModel

local names = {[1] = "Bolt", [2] = "Shock", [3] = "Strike", [4] = "Weapon", [5] = "Better Weapon", [6] = "Heal", [7] = "Wolf", [8] = "Late", [9] = "Later"}
local function context(known, extra)
    local ctx = {level = 10, known = {}, new = {}, nameOf = function(id) return names[id] end, keyOf = function() return false end}
    for _, id in ipairs(known) do ctx.known[names[id]] = id * 100 end
    for key, value in pairs(extra or {}) do ctx[key] = value end
    return ctx
end
local function section(sheet, key)
    for _, item in ipairs(sheet.sections) do if item.key == key then return item end end
end
local function rowNames(item)
    local result = {}
    for _, row in ipairs(item and item.rows or {}) do result[#result + 1] = row.name end
    return table.concat(result, ",")
end

test("the cheat sheet keeps the order and shows learned spells only", function()
    local list = {single = {{1, "OPEN"}, {2, "READY"}, {3, "READY", without = 2}}, aoe = {{3, "MANY"}}, before = {{{5, 4}, "WEAPON"}}, emergency = {{6, "SELF_HEAL"}}}
    local sheet = Model.Build(list, context({1, 2, 4}, {keyOf = function(name) if name == "Bolt" then return "2" end return false end}))
    local single = section(sheet, "SINGLE")
    assert(rowNames(single) == "Bolt,Shock" and single.numbered)
    assert(single.rows[1].key == "2" and single.rows[1].note == "OPEN" and single.rows[1].spellID == 100)
    assert(single.rows[2].key == false)
    assert(not section(sheet, "AOE") and not section(sheet, "EMERGENCY"), "empty sections are missing")
    assert(rowNames(section(sheet, "BEFORE")) == "Weapon", "first learned alternative")
    assert(rowNames(section(Model.Build(list, context({1, 3})), "SINGLE")) == "Bolt,Strike", "without only applies once learned")
end)

test("later spells only appear under coming up, sorted by level and at most three", function()
    local list = {single = {{8, "READY", level = 30, talent = true}, {1, "OPEN", level = 4}, {2, "READY", level = 8}},
        before = {{{5, 4}, "WEAPON", level = 25}}, soon = {{7, "TRAVEL", level = 20}, {9, "TRAVEL", level = 40}, {8, "READY", level = 30}}}
    local sheet = Model.Build(list, context({1, 4}))
    local soon = section(sheet, "SOON")
    assert(rowNames(soon) == "Wolf,Better Weapon,Late", rowNames(soon))
    assert(soon.rows[1].level == 20 and soon.rows[3].talent)
    assert(rowNames(section(sheet, "SINGLE")) == "Bolt", "a missed spell is not promised")
end)

test("new spells are marked and listed when the order does not hold them", function()
    local sheet = Model.Build({single = {{1, "OPEN"}, {2, "READY"}}}, context({1, 2, 6}, {new = {Shock = true, Heal = true}}))
    local rows = section(sheet, "SINGLE").rows
    assert(not rows[1].isNew and rows[2].isNew)
    assert(rowNames(section(sheet, "NEW")) == "Heal")
end)

test("without a checked list only new and unassigned spells remain", function()
    local sheet = Model.Build(nil, context({1, 2, 6}, {new = {Heal = true}, keyOf = function(name) if name == "Bolt" then return "1" end return false end}))
    assert(not section(sheet, "SINGLE"))
    assert(rowNames(section(sheet, "NEW")) == "Heal" and rowNames(section(sheet, "UNASSIGNED")) == "Shock")
end)

test("spell names the client does not return are counted, not guessed", function()
    local sheet = Model.Build({single = {{99, "OPEN"}, {1, "OPEN"}}}, context({1}))
    assert(#sheet.unreadable == 1 and sheet.unreadable[1] == 99 and rowNames(section(sheet, "SINGLE")) == "Bolt")
end)

test("situational spells stand apart from the numbered order", function()
    local list = {single = {{1, "OPEN"}, {2, "READY", with = 3}, {2, "FILLER", without = 3}}, occasion = {{6, "MELEE"}, {8, "ELITES", level = 30}}}
    local sheet = Model.Build(list, context({1, 2, 6}))
    assert(rowNames(section(sheet, "SINGLE")) == "Bolt,Shock" and section(sheet, "SINGLE").rows[2].note == "FILLER")
    assert(sheet.sections[2].key == "OCCASION" and not sheet.sections[2].numbered and rowNames(sheet.sections[2]) == "Heal")
    assert(rowNames(section(sheet, "SOON")) == "Late")
    sheet = Model.Build(list, context({1, 2, 3}))
    assert(rowNames(section(sheet, "SINGLE")) == "Bolt,Shock" and section(sheet, "SINGLE").rows[2].note == "READY", "with needs the other spell")
end)

test("hunters see Aspect of the Hawk and only the real order is numbered", function()
    for _, spec in ipairs({"BEAST_MASTERY", "MARKSMANSHIP", "SURVIVAL"}) do
        local list, aspect = Data.For("HUNTER", spec), false
        for _, entry in ipairs(list.before) do aspect = aspect or entry[1] == 14320 end
        assert(aspect, spec)
        for _, entry in ipairs(list.single) do assert(entry[1] ~= 75 and entry[1] ~= 3045 and entry[1] ~= 19577, spec) end
        assert(list.occasion[1][1] == 75)
    end
end)

test("a spell can be limited to a level range", function()
    local list = {single = {{1, "OPEN", till = 25}, {2, "READY", from = 25}, {3, "FILLER"}}}
    local function at(level)
        local ctx = context({1, 2, 3})
        ctx.level = level
        return rowNames(section(Model.Build(list, ctx), "SINGLE"))
    end
    assert(at(24) == "Bolt,Strike" and at(25) == "Shock,Strike")
    assert(at(nil) == "Bolt,Shock,Strike", "an unknown level hides nothing")
end)

test("what runs alongside or needs a certain moment is never numbered", function()
    local situational = {ALONGSIDE = true, AUTO = true, UNDEAD = true, ELITES = true, TOUGH = true, HURT = true, LOW_MANA = true,
        TAUNT = true, PET_HEAL = true, MUCH_MANA = true, INTERRUPT = true}
    for class, specs in pairs(Data.Lists) do
        for spec, list in pairs(specs) do
            for _, entry in ipairs(list.single) do
                assert(entry[1] ~= 6603 and entry[1] ~= 75, class .. " " .. spec .. " numbers the automatic attack")
                assert(not situational[entry[2]] or class == "HUNTER", class .. " " .. spec .. " numbers " .. entry[2])
            end
        end
    end
end)

test("the order follows the guides where it was wrong before", function()
    local function position(class, spec, part, id)
        for index, entry in ipairs(Data.For(class, spec)[part] or {}) do
            if (type(entry[1]) == "table" and entry[1][1] or entry[1]) == id then return index end
        end
    end
    assert(position("WARRIOR", "FURY", "single", 1680) < position("WARRIOR", "FURY", "single", 23894), "Whirlwind before Bloodthirst")
    assert(not position("PALADIN", "HOLY", "single", 20930) and position("PALADIN", "HOLY", "emergency", 20930), "Holy Shock heals")
    assert(position("PRIEST", "DISCIPLINE", "single", 10934) < position("PRIEST", "DISCIPLINE", "single", 10947), "Smite while they approach")
    assert(position("WARLOCK", "DESTRUCTION", "single", 25309) < position("WARLOCK", "DESTRUCTION", "single", 412758), "Immolate before Incinerate")
end)

test("a talent spell is announced no earlier than its tree allows", function()
    local trees = dofile("tests/talent_trees.lua")
    local gates = {HUNTER = {[1293241] = "Summon Hawk"}, ROGUE = {[399956] = "Mutilate"}, DRUID = {[414644] = "Lacerate"},
        PRIEST = {[402174] = "Penance", [18807] = "Mind Flay"}, SHAMAN = {[17364] = "Stormstrike", [1239243] = "Riptide"},
        PALADIN = {[20930] = "Holy Shock", [20920] = "Seal of Command"}, MAGE = {[11958] = "Ice Block"}}
    for class, spells in pairs(gates) do
        local need = {}
        for _, tree in ipairs(trees[class]) do for _, item in ipairs(tree) do need[item[1]] = 10 + item[4] end end
        for _, list in pairs(Data.Lists[class]) do
            for _, part in pairs(list) do
                for _, entry in ipairs(part) do
                    local name = spells[type(entry[1]) == "table" and entry[1][1] or entry[1]]
                    if name then assert(entry.talent and (not entry.level or entry.level >= need[name]), class .. " " .. name) end
                end
            end
        end
    end
end)

test("the card is due after enough days, for new spells and the first time", function()
    local now, day = 1000000, 86400
    local function due(last, count, extra)
        return Model.Due({enabled = extra ~= "off", days = 2, lastPlayed = last}, now, count or 0)
    end
    assert(due(now - 2 * day) and not due(now - 2 * day + 60))
    assert(due(now - 60, 1) and due(nil))
    assert(not due(now - 9 * day, 3, "off") and not due(now + day), "off and clock changes stay quiet")
end)

test("new spells compare against the last seen names", function()
    local found, count = Model.New({A = 1, B = 2}, {A = true})
    assert(count == 1 and found.B and not found.A)
    found, count = Model.New({A = 1}, nil)
    assert(count == 0 and not next(found), "no baseline, nothing is new")
end)

test("action slots map to the bar that shows them", function()
    local command = Model.SlotKeyCommand
    assert(command(1) == "ACTIONBUTTON1" and command(12) == "ACTIONBUTTON12")
    assert(command(13) == nil, "page two has no key of its own")
    assert(command(25) == "MULTIACTIONBAR3BUTTON1" and command(48) == "MULTIACTIONBAR4BUTTON12")
    assert(command(49) == "MULTIACTIONBAR2BUTTON1" and command(72) == "MULTIACTIONBAR1BUTTON12")
    assert(command(73) == "ACTIONBUTTON1" and command(120) == "ACTIONBUTTON12", "stance pages use the main bar keys")
    assert(command(121) == nil and command(145) == "MULTIACTIONBAR5BUTTON1" and command(180) == "MULTIACTIONBAR7BUTTON12")
end)

test("every specialization has a list and every note exists in both languages", function()
    local function length(text) return select(2, text:gsub("[^\128-\191]", "")) end
    for _, locale in ipairs({"enUS", "deDE"}) do
        local words = {}
        withGlobals({GetLocale = function() return locale end}, function() loadAddon("Locales.lua", words) end)
        for class, specs in pairs(ns.CraftWeights.Specs) do
            for _, spec in ipairs(specs.tabs) do
                assert(rawget(words.L.CS_SPEC, spec), spec)
                local list = assert(Data.For(class, spec), class .. " " .. spec)
                assert(#list.single > 1 and #list.emergency > 1 and #list.before > 0, class .. " " .. spec)
                for _, part in pairs(list) do
                    for _, entry in ipairs(part) do
                        local note = words.L["CS_" .. entry[2]]
                        assert(type(note) == "string" and length(note) <= 30, tostring(entry[2]))
                        assert(type(entry[1]) == "number" or #entry[1] > 1, "spell of " .. entry[2])
                    end
                end
            end
        end
    end
end)
