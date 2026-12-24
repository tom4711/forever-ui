local function load(language)
    local ns = {Read = {}, L = language == "de"
        and {CRAFT_PATTERN_BAG_SLOTS = "(%d+) Platz", CRAFT_PATTERN_HEAL = "Gesundheit", CRAFT_PATTERN_MANA = "Mana", CRAFT_PATTERN_WELL_FED = "Satt",
            CRAFT_STATS = {ITEM_MOD_AGILITY_SHORT = {"Bew", "Beweglichkeit"}, ITEM_MOD_INTELLECT_SHORT = {"Int", "Intelligenz"}},
            CRAFT_PATTERN_SPEED = "Tempo (%d+[,.]%d+)"}
        or {CRAFT_PATTERN_BAG_SLOTS = "(%d+) Slot", CRAFT_PATTERN_HEAL = "health", CRAFT_PATTERN_MANA = "mana", CRAFT_PATTERN_WELL_FED = "Well Fed"}}
    loadAddon("Core/Read.lua", ns)
    loadAddon("Modules/Crafting/Items.lua", ns)
    return ns.CraftItems
end

-- name, link, quality, itemLevel, minLevel, type, subType, stack, equipLoc, icon, price, classID, subclassID, bindType
local function row(name, level, minLevel, equipLoc, class, subclass, bind)
    return {name, "|Hitem:x|h", 1, level, minLevel, "", "", 1, equipLoc or "", 0, 0, class, subclass, bind}
end
local function fakeItem(rows, stats, requests)
    return {
        GetItemInfo = function(id) if rows[id] then return (table.unpack or unpack)(rows[id], 1, 14) end end,
        GetItemStats = stats and function(link) return stats end,
        RequestLoadItemDataByID = function(id) requests[#requests + 1] = id end,
    }
end
local function tooltip(linesById)
    return {GetItemByID = function(id)
        local lines = {}
        for i, t in ipairs(linesById[id] or {}) do lines[i] = {leftText = t} end
        return {lines = lines}
    end}
end

test("an unloaded item gives nil and requests loading once", function()
    local requests = {}
    withGlobals({C_Item = fakeItem({}, nil, requests)}, function()
        local I = load()
        assert(I.Info(99) == nil and I.Info(99) == nil)
        assert(#requests == 1 and requests[1] == 99)
    end)
end)

test("a loaded item is requested again only after it was nil", function()
    local requests, rows = {}, {}
    withGlobals({C_Item = fakeItem(rows, {}, requests)}, function()
        local I = load()
        assert(I.Info(5) == nil)
        rows[5] = row("Ring", 10, 5, "INVTYPE_FINGER", 4, 0, 0)
        local info = I.Info(5)
        assert(info and info.subclass == "MISC" and info.bind == nil and #requests == 1)
        rows[5] = nil
        assert(I.Info(5) == info)
    end)
end)

test("a leather vest is armor with stats and bind type", function()
    withGlobals({C_Item = fakeItem({[7] = row("Weste", 15, 10, "INVTYPE_CHEST", 4, 2, 1)},
        {ITEM_MOD_AGILITY_SHORT = 3, RESISTANCE0_NAME = 60}, {})}, function()
        local info = load().Info(7)
        assert(info.kind == "armor" and info.subclass == "LEATHER" and info.slot == "INVTYPE_CHEST")
        assert(info.stats.ITEM_MOD_AGILITY_SHORT == 3 and info.stats.RESISTANCE0_NAME == 60)
        assert(info.bind == "pickup" and info.level == 15 and info.minLevel == 10 and info.faction == nil)
    end)
end)

test("weapons map subclass ids and read dps", function()
    withGlobals({C_Item = fakeItem({[8] = row("Bogen", 20, 15, "INVTYPE_RANGED", 2, 2, 2),
        [9] = row("Streitaxt", 20, 15, "INVTYPE_2HWEAPON", 2, 1, 0)},
        {ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 12.5}, {})}, function()
        local I = load()
        local bow = I.Info(8)
        assert(bow.kind == "weapon" and bow.subclass == "BOW" and bow.dps == 12.5 and bow.bind == "equip")
        local axe = I.Info(9)
        assert(axe.subclass == "AXE" and axe.slot == "INVTYPE_2HWEAPON")
    end)
end)

test("a health potion is HEAL from the German tooltip", function()
    withGlobals({C_Item = fakeItem({[10] = row("Trank", 1, 1, "", 0, 1, 0), [11] = row("Elixier", 1, 1, "", 0, 2, 0)}, {}, {}),
        C_TooltipInfo = tooltip({[10] = {"Trank", "Stellt 70 bis 90 Gesundheit wieder her"}, [11] = {"Elixier", "Benutzen: Unbekannt."}})}, function()
        local I = load("de")
        assert(I.Info(10).consumable == "HEAL" and I.Info(10).kind == "consumable")
        assert(I.Info(11).consumable == nil)
    end)
end)

test("potions, food and a plain potion are told apart by tooltip", function()
    withGlobals({C_Item = fakeItem({[1] = row("Mana", 1, 1, "", 0, 1, 0), [2] = row("Both", 1, 1, "", 0, 1, 0),
        [3] = row("Odd", 1, 1, "", 0, 1, 0), [4] = row("Steak", 1, 1, "", 0, 5, 0), [5] = row("Water", 1, 1, "", 0, 5, 0)}, {}, {}),
        C_TooltipInfo = tooltip({[1] = {"Trank", "Restores 100 mana."}, [2] = {"Trank", "Restores health and mana."}, [3] = {"Trank", "Does a thing."},
            [4] = {"Steak", "Restores health.", "Well Fed: +2 Stamina"}, [5] = {"Water", "Restores mana."}})}, function()
        local I = load()
        assert(I.Info(1).consumable == "MANA" and I.Info(2).consumable == "HEAL" and I.Info(3).consumable == nil)
        assert(I.Info(4).consumable == "STAT_FOOD" and I.Info(5).consumable == "FOOD")
    end)
end)

test("bags, quivers and ammunition", function()
    withGlobals({C_Item = fakeItem({[20] = row("Beutel", 1, 1, "INVTYPE_BAG", 1, 0, 0), [21] = row("Köcher", 1, 1, "INVTYPE_QUIVER", 11, 2, 0),
        [22] = row("Pfeil", 1, 1, "", 6, 2, 0), [23] = row("Kugel", 1, 1, "", 6, 3, 0), [24] = row("Kräuter", 1, 1, "INVTYPE_BAG", 1, 2, 0)}, {}, {}),
        C_TooltipInfo = tooltip({[20] = {"Beutel", "6 Platz Tasche"}, [21] = {"Köcher", "10 Platz Köcher"}})}, function()
        local I = load("de")
        local bag = I.Info(20)
        assert(bag.kind == "bag" and bag.bagSlots == 6 and bag.bagFamily == "NORMAL")
        assert(I.Info(21).bagFamily == "QUIVER" and I.Info(21).bagSlots == 10)
        assert(I.Info(22).consumable == "ARROW" and I.Info(23).consumable == "BULLET")
        assert(I.Info(22).kind == "consumable" and I.Info(23).kind == "consumable")
        assert(I.Info(24).kind == "other" and I.Info(24).bagFamily == nil)
    end)
end)

test("without GetItemStats and tooltip data Info does not throw and stats are empty", function()
    withGlobals({C_Item = fakeItem({[30] = row("Weste", 1, 1, "INVTYPE_CHEST", 4, 1, 0), [31] = row("Beutel", 1, 1, "", 1, 0, 0)}, nil, {}),
        C_TooltipInfo = false}, function()
        local I = load()
        local info = I.Info(30)
        assert(info.kind == "armor" and next(info.stats) == nil and info.dps == nil)
        assert(I.Info(31).bagSlots == nil)
    end)
end)

test("tooltip present but empty gives nil and is not cached; later with lines it is classified", function()
    local requests, lines = {}, {}
    local rows = {[40] = row("Beutel", 1, 1, "INVTYPE_BAG", 1, 0, 0), [41] = row("Trank", 1, 1, "", 0, 1, 0)}
    withGlobals({C_Item = fakeItem(rows, {}, requests),
        C_TooltipInfo = {GetItemByID = function(id)
            local out = {}
            for i, t in ipairs(lines[id] or {}) do out[i] = {leftText = t} end
            return {lines = out}
        end}}, function()
        local I = load()
        assert(I.Info(40) == nil and I.Info(41) == nil)
        assert(#requests == 2)
        lines[40], lines[41] = {"Beutel", "6 Slot Bag"}, {"Trank", "Restores 50 health."}
        local bag, potion = I.Info(40), I.Info(41)
        assert(bag and bag.bagSlots == 6 and potion and potion.consumable == "HEAL")
        assert(I.Info(40) == bag)
    end)
end)

test("the item name on tooltip line 1 is not scanned for patterns", function()
    withGlobals({C_Item = fakeItem({[50] = row("Heal", 1, 1, "", 0, 1, 0)}, {}, {}),
        C_TooltipInfo = tooltip({[50] = {"Potion of health", "Use: does a thing."}})}, function()
        assert(load().Info(50).consumable == nil)
    end)
end)

test("Info accepts an item link and reads the stats of that link, not of the base item", function()
    local statsByLink = {["|Hitem:7::::::::|h"] = {ITEM_MOD_AGILITY_SHORT = 3},
        ["|Hitem:7:0:0:0:0:0:-12:5|h"] = {ITEM_MOD_AGILITY_SHORT = 9, ITEM_MOD_STAMINA_SHORT = 4}}
    local item = fakeItem({[7] = {"Weste", "|Hitem:7::::::::|h", 1, 15, 10, "", "", 1, "INVTYPE_CHEST", 0, 0, 4, 2, 0}}, nil, {})
    item.GetItemStats = function(link) return statsByLink[link] end
    withGlobals({C_Item = item}, function()
        local I = load()
        assert(I.Info(7).stats.ITEM_MOD_AGILITY_SHORT == 3)
        local suffixed = I.Info("|Hitem:7:0:0:0:0:0:-12:5|h")
        assert(suffixed.id == 7 and suffixed.kind == "armor" and suffixed.slot == "INVTYPE_CHEST")
        assert(suffixed.stats.ITEM_MOD_AGILITY_SHORT == 9 and suffixed.stats.ITEM_MOD_STAMINA_SHORT == 4)
        assert(I.Info(7).stats.ITEM_MOD_AGILITY_SHORT == 3, "the base item stays untouched")
        assert(I.InfoForLink("|Hitem:7:0:0:0:0:0:-12:5|h") == suffixed, "cached")
        assert(I.InfoForLink("garbage") == nil)
    end)
end)

test("a link of an unloaded item gives nil and requests the id", function()
    local requests = {}
    withGlobals({C_Item = fakeItem({}, {}, requests)}, function()
        assert(load().Info("|Hitem:55:0:0:0|h") == nil)
        assert(requests[1] == 55)
    end)
end)

test("stats fall back to the global GetItemStats when C_Item has none", function()
    local item = fakeItem({[7] = row("Weste", 15, 10, "INVTYPE_CHEST", 4, 2, 0)}, nil, {})
    withGlobals({C_Item = item, GetItemStats = function() return {ITEM_MOD_AGILITY_SHORT = 6} end}, function()
        assert(load().Info(7).stats.ITEM_MOD_AGILITY_SHORT == 6)
    end)
end)

test("an elixir names the stat and amount from its tooltip", function()
    withGlobals({C_Item = fakeItem({[20] = row("Elixier der Beweglichkeit", 20, 15, "", 0, 2, 0),
        [21] = row("Elixier der Seelenruhe", 20, 15, "", 0, 2, 0), [22] = row("Fläschchen", 50, 45, "", 0, 3, 0)}, {}, {}),
        C_TooltipInfo = tooltip({[20] = {"Elixier", "Benutzen: Erhöht Beweglichkeit um 8 für 1 Std."},
            [21] = {"Elixier", "Benutzen: Etwas Seltsames."}, [22] = {"Flask", "Benutzen: Erhöht Intelligenz um 25 für 2 Std."}})}, function()
        local I = load("de")
        local agi = I.Info(20)
        assert(agi.consumable == "ELIXIR" and agi.elixirStat == "ITEM_MOD_AGILITY_SHORT" and agi.elixirAmount == 8)
        assert(I.Info(21).consumable == nil, "an elixir without a known stat is not offered")
        assert(I.Info(22).elixirStat == "ITEM_MOD_INTELLECT_SHORT", "flasks count as elixirs")
    end)
end)

test("weapon speed is read from the tooltip", function()
    withGlobals({C_Item = fakeItem({[30] = row("Axt", 20, 15, "INVTYPE_2HWEAPON", 2, 1, 2)}, {}, {}),
        C_TooltipInfo = tooltip({[30] = {"Axt", "Zweihändig", "25 - 38 Schaden   Tempo 2,90"}})}, function()
        local I = load("de")
        assert(I.Info(30).speed == 2.9, tostring(I.Info(30).speed))
    end)
end)

test("item facts name class, quality and quest items", function()
    local cloth = row("Stoff", 5, 0, "", 7, 5, 0)
    withGlobals({C_Item = fakeItem({[1] = cloth, [2] = row("Brief", 1, 0, "", 12, 0, 0), [3] = row("Erbe", 1, 0, "", 15, 0, 4)},
        {}, {})}, function()
        local I = load()
        assert(I.Info(1).classID == 7 and I.Info(1).subclassID == 5 and I.Info(1).quality == 1 and not I.Info(1).quest)
        assert(I.Info(2).quest and I.Info(3).quest)
    end)
end)
