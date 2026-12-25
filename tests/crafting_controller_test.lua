local function withCrafting(globals, body)
    local db
    local base = {
        UnitName = function() return "Ylva" end,
        GetRealmName = function() return "Realm" end,
        UnitClass = function() return "Shaman", "SHAMAN" end,
        UnitLevel = function() return 33 end,
        UnitFactionGroup = function() return "Alliance" end,
        time = function() return 1700000000 end,
        CreateFrame = function()
            local f = {registered = {}, scripts = {}}
            function f:RegisterEvent(event) self.registered[event] = true end
            function f:SetScript(name, fn) self.scripts[name] = fn end
            return f
        end,
    }
    for name, value in pairs(globals) do base[name] = value end
    local ns = {}
    loadAddon("Core/Read.lua", ns)
    loadAddon("Core/Modules.lua", ns)
    loadAddon("Modules/Crafting/Store.lua", ns)
    loadAddon("Modules/Crafting/Weights.lua", ns)
    loadAddon("Modules/Crafting/Rules.lua", ns)
    db = ns.CraftStore.Load(nil)
    base.ForeverUIAltsDB = db
    withGlobals(base, function()
        loadAddon("Modules/Crafting/Controller.lua", ns)
        body(ns, db.characters["Ylva-Realm"] or ns.CraftStore.Character(db, "Ylva-Realm"), db)
    end)
end

local function tradeskill(opts)
    opts = opts or {}
    local recipes = {
        {name = "Header", type = "header", expanded = 1},
        {name = "Boots", type = "optimal", item = "item:2300", made = {1, 1}, reagents = {{"item:2318", 6}, {"item:2320", 1}}},
        {name = "Enchant Bracer", type = "optimal"},
        {name = "Belt", type = "easy", item = "item:2301", made = {2, 4}, reagents = {{"item:2318", 3}}},
    }
    return {
        GetTradeSkillLine = function() return "Leatherworking", 105, 150 end,
        GetNumTradeSkills = function() return #recipes end,
        GetTradeSkillInfo = function(i) return recipes[i].name, recipes[i].type, 1, recipes[i].expanded end,
        GetTradeSkillItemLink = function(i) return recipes[i].item end,
        GetTradeSkillNumMade = function(i) if recipes[i].made then return unpack(recipes[i].made) end end,
        GetTradeSkillNumReagents = function(i) return recipes[i].reagents and #recipes[i].reagents or 0 end,
        GetTradeSkillReagentInfo = function(i, r)
            if opts.failAt == i then error("boom") end
            return "x", "icon", recipes[i].reagents[r][2], 0
        end,
        GetTradeSkillReagentItemLink = function(i, r) return recipes[i].reagents[r][1] end,
    }
end

test("crafting scans a tradeskill window into recipes", function()
    withCrafting(tradeskill(), function(ns, character)
        ns.Crafting.ScanRecipes()
        local entry = character.recipes.Leatherworking
        assert(entry.skill == 105 and entry.scannedAt == 1700000000)
        assert(#entry.list == 2, "header and link-less enchant are skipped")
        assert(entry.list[1].item == 2300 and entry.list[1].made == 1)
        assert(#entry.list[1].reagents == 2 and entry.list[1].reagents[1].item == 2318
            and entry.list[1].reagents[1].count == 6)
        assert(entry.list[2].item == 2301 and entry.list[2].made == 2)
    end)
end)

test("crafting keeps the previous recipe list when a read fails", function()
    local globals = tradeskill({failAt = 4})
    withCrafting(globals, function(ns, character)
        local previous = {skill = 100, scannedAt = 1, list = {{item = 1, made = 1, reagents = {}}}}
        character.recipes.Leatherworking = previous
        ns.Crafting.ScanRecipes()
        assert(character.recipes.Leatherworking == previous and #previous.list == 1)
    end)
end)

test("crafting keeps the previous list when a header is collapsed", function()
    local globals = tradeskill()
    local info = globals.GetTradeSkillInfo
    globals.GetTradeSkillInfo = function(i)
        if i == 1 then return "Header", "header", 0, nil end
        return info(i)
    end
    withCrafting(globals, function(ns, character)
        local previous = {skill = 100, scannedAt = 1, list = {}}
        character.recipes.Leatherworking = previous
        ns.Crafting.ScanRecipes()
        assert(character.recipes.Leatherworking == previous and previous.scannedAt == 1)
    end)
    local crafts = {
        GetCraftDisplaySkillLine = function() return "Enchanting", 50, 75 end,
        GetNumCrafts = function() return 1 end,
        GetCraftInfo = function() return "Header", "", "header", 0, nil end,
    }
    withCrafting(crafts, function(ns, character)
        ns.Crafting.ScanRecipes()
        assert(character.recipes.Enchanting == nil)
    end)
    local kept = {
        GetCraftDisplaySkillLine = function() return "Enchanting", 50, 75 end,
        GetNumCrafts = function() return 1 end,
        GetCraftInfo = function() return "Header", "", "header", 0, nil end,
    }
    withCrafting(kept, function(ns, character)
        local previous = {skill = 40, scannedAt = 1, list = {}}
        character.recipes.Enchanting = previous
        ns.Crafting.ScanRecipes()
        assert(character.recipes.Enchanting == previous and previous.scannedAt == 1)
    end)
end)

test("crafting treats an expanded flag of 1 as expanded", function()
    withCrafting(tradeskill(), function(ns, character)
        ns.Crafting.ScanRecipes()
        assert(character.recipes.Leatherworking.scannedAt == 1700000000)
    end)
end)

test("crafting reads the enchanting window through Craft functions", function()
    withCrafting({
        GetCraftDisplaySkillLine = function() return "Enchanting", 50, 75 end,
        GetNumCrafts = function() return 1 end,
        GetCraftInfo = function() return "Rod", "", "optimal" end,
        GetCraftItemLink = function() return "item:6339" end,
        GetCraftNumReagents = function() return 1 end,
        GetCraftReagentInfo = function() return "x", "i", 2, 0 end,
        GetCraftReagentItemLink = function() return "item:6217" end,
    }, function(ns, character)
        ns.Crafting.ScanRecipes()
        local list = character.recipes.Enchanting.list
        assert(#list == 1 and list[1].item == 6339 and list[1].made == 1 and list[1].reagents[1].count == 2)
    end)
end)

local function containers(bags)
    return {
        GetContainerNumSlots = function(bag) return bags[bag] and #bags[bag] or 0 end,
        GetContainerItemInfo = function(bag, slot)
            local entry = bags[bag] and bags[bag][slot]
            if entry then return {itemID = entry[1], stackCount = entry[2]} end
        end,
    }
end

test("crafting counts bag and bank stacks of one item together", function()
    local bags = {[0] = {{2318, 5}, {2318, 3}, false}, [1] = {{2320, 1}}, [-1] = {{2318, 7}}, [5] = {{2320, 2}}}
    withCrafting({C_Container = containers(bags), NUM_BANKBAGSLOTS = 7}, function(ns, character)
        ns.Crafting.Init()
        assert(character.items.bags[2318] == 8 and character.items.bags[2320] == 1)
        assert(character.scanned.bags == 1700000000)
        ns.Crafting.ScanBank()
        assert(character.scanned.bank == nil, "bank is only read while open")
    end)
end)

test("crafting scans the bank while it is open", function()
    local bags = {[-1] = {{2318, 7}, {2318, 1}}, [5] = {{2320, 2}}}
    local frames = {}
    withCrafting({
        C_Container = containers(bags), NUM_BANKBAGSLOTS = 7,
        CreateFrame = function()
            local f = {registered = {}}
            function f:RegisterEvent(e) self.registered[e] = true end
            function f:SetScript(_, fn) self.onEvent = fn end
            frames[#frames + 1] = f
            return f
        end,
    }, function(ns, character)
        ns.Crafting.Init()
        frames[1].onEvent(frames[1], "BANKFRAME_OPENED")
        assert(character.items.bank[2318] == 8 and character.items.bank[2320] == 2)
        assert(character.scanned.bank == 1700000000)
    end)
end)

-- The Forever client: bank tabs are containers 6 and up, 5 is the reagent bag, -1 is no bank.
local function tabClient(bags)
    local api = containers(bags)
    local slots = api.GetContainerNumSlots
    api.GetContainerNumSlots = function(bag) if bag >= 0 then return slots(bag) end end
    local index = {ReagentBag = 5}
    for tab = 1, 9 do index["CharacterBankTab_" .. tab] = 5 + tab end
    return {C_Container = api, Enum = {BagIndex = index}, NUM_BANKBAGSLOTS = false}
end

test("crafting reads the bank tabs and the reagent bag of the Forever client", function()
    local bags = {[0] = {{2318, 1}}, [5] = {{2320, 2}}, [6] = {{2318, 7}, false}, [7] = {{2318, 1}}, [14] = {{2589, 3}}}
    withCrafting(tabClient(bags), function(ns, character)
        local frame
        CreateFrame = function()
            frame = {RegisterEvent = function() end, SetScript = function(self, _, fn) self.onEvent = fn end}
            return frame
        end
        ns.Crafting.Init()
        assert(character.items.bags[2320] == 2, "the reagent bag counts as a bag")
        frame.onEvent(frame, "BANKFRAME_OPENED")
        assert(character.scanned.bank == 1700000000)
        assert(character.items.bank[2318] == 8 and character.items.bank[2589] == 3 and character.items.bank[2320] == nil)
    end)
end)

test("a client without realms stores everything under the bare name", function()
    for _, realm in ipairs({"", false}) do
        local client = tabClient({[0] = {{2318, 1}}, [6] = {{2589, 3}}})
        client.GetRealmName = function() return realm or nil end
        client.GetInboxNumItems, client.GetInboxItemLink, client.GetInboxItem = function() return 0 end, function() end, function() end
        withCrafting(client, function(ns, _, db)
            local frame
            CreateFrame = function()
                frame = {RegisterEvent = function() end, SetScript = function(self, _, fn) self.onEvent = fn end}
                return frame
            end
            -- Stored by an earlier version under the same key.
            ns.CraftStore.Character(db, "Ylva").professions.Skinning = {skill = 5, max = 75}
            ns.Crafting.Init()
            frame.onEvent(frame, "BANKFRAME_OPENED")
            frame.onEvent(frame, "MAIL_INBOX_UPDATE")
            local character = db.characters.Ylva
            assert(ns.Crafting.CurrentKey() == "Ylva" and character.professions.Skinning)
            assert(character.items.bags[2318] == 1 and character.items.bank[2589] == 3)
            assert(character.scanned.character and character.scanned.bank and character.scanned.mail)
        end)
    end
end)

test("an empty bank counts as read, a bank that has not loaded does not", function()
    for _, case in ipairs({{tab = {false, false}, at = 1700000000}, {tab = {}, at = nil}}) do
        withCrafting(tabClient({[6] = case.tab}), function(ns, character)
            local frame
            CreateFrame = function()
                frame = {RegisterEvent = function() end, SetScript = function(self, _, fn) self.onEvent = fn end}
                return frame
            end
            ns.Crafting.Init()
            frame.onEvent(frame, "BANKFRAME_OPENED")
            assert(character.scanned.bank == case.at and next(character.items.bank) == nil)
        end)
    end
end)

test("bank scans from before the tabs were known are dropped, newer ones stay", function()
    withCrafting(tabClient({[6] = {false}}), function(ns, character, db)
        local other = ns.CraftStore.Character(db, "Otto-Realm")
        other.items.bank, other.scanned.bank, other.scanned.mail = {[1] = 2}, 5, 6
        character.items.bank, character.scanned.bank, character.bankTabs = {[3] = 4}, 7, true
        ns.Crafting.Init()
        assert(other.scanned.bank == nil and next(other.items.bank) == nil and other.scanned.mail == 6)
        assert(character.scanned.bank == 7 and character.items.bank[3] == 4)
    end)
end)

test("crafting falls back to the talent tree with most points", function()
    local points = {0, 5, 20}
    local globals = {
        GetNumTalentTabs = function() return 3 end,
        GetTalentTabInfo = function(i) return "Tab" .. i, "icon", points[i] end,
    }
    withCrafting(globals, function(ns, character)
        ns.Crafting.ScanCharacter()
        assert(character.spec == ns.CraftWeights.Specs.SHAMAN.tabs[3])
        assert(character.class == "SHAMAN" and character.level == 33 and character.faction == "Alliance")
        points = {0, 0, 0}
        ns.Crafting.ScanCharacter()
        assert(character.spec == nil)
    end)
end)

test("crafting uses GetSpecialization when the client has it", function()
    withCrafting({GetSpecialization = function() return 2 end}, function(ns, character)
        ns.Crafting.ScanCharacter()
        assert(character.spec == ns.CraftWeights.Specs.SHAMAN.tabs[2])
    end)
end)

test("crafting records known professions, gear and bags", function()
    local lines = {
        {"Professions", true}, {"Leatherworking", false, 1, 105, 0, 0, 150}, {"Swords", false, 1, 80, 0, 0, 300},
        {"Cooking", false, 1, 20, 0, 0, 75},
    }
    local inventory = {[5] = 777, [20] = 4496}
    withCrafting({
        GetNumSkillLines = function() return #lines end,
        GetSkillLineInfo = function(i) return unpack(lines[i]) end,
        GetInventoryItemLink = function() return nil end,
        GetInventoryItemID = function(_, slot) return inventory[slot] end,
        C_Container = {GetContainerNumSlots = function() return 6 end},
    }, function(ns, character)
        ns.Crafting.ScanCharacter()
        assert(character.professions.Leatherworking.skill == 105 and character.professions.Leatherworking.max == 150)
        assert(character.professions.Cooking.skill == 20 and character.professions.Swords == nil)
        assert(character.equipped[5] == 777)
        assert(#character.bags == 1 and character.bags[1].item == 4496 and character.bags[1].slots == 6
            and character.bags[1].family == nil, "an uncached bag has no invented family")
        assert(character.scanned.character == 1700000000)
    end)
end)

test("crafting records professions through the modern profession api", function()
    -- GetProfessions returns prof1, prof2, archaeology, fishing, cooking; empty slots are nil.
    local info = {
        [7] = {"Lederverarbeitung", "icon", 105, 150},
        [9] = {"Kürschnerei", "icon", 120, 150},
        [12] = {"Kochkunst", "icon", 20, 75},
    }
    withCrafting({
        GetProfessions = function() return 7, 9, nil, nil, 12 end,
        GetProfessionInfo = function(i) return unpack(info[i]) end,
    }, function(ns, character)
        ns.Crafting.ScanCharacter()
        local p = character.professions
        assert(p["Lederverarbeitung"] and p["Lederverarbeitung"].skill == 105 and p["Lederverarbeitung"].max == 150)
        assert(p["Kürschnerei"].skill == 120 and p["Kochkunst"].max == 75)
    end)
end)

test("crafting keeps stored professions when the modern api fails", function()
    withCrafting({
        GetProfessions = function() error("boom") end,
        GetProfessionInfo = function() end,
    }, function(ns, character)
        character.professions = {Alchemy = {skill = 50, max = 75}}
        ns.Crafting.ScanCharacter()
        assert(character.professions.Alchemy.skill == 50)
    end)
end)

test("crafting stores the item link of equipped gear and falls back to the id", function()
    local link = "|cff1eff00|Hitem:777:0:0:0:0:0:-12:5|h[Weste of the Monkey]|h|r"
    withCrafting({
        GetInventoryItemID = function(_, slot) return ({[5] = 777, [6] = 888})[slot] end,
        GetInventoryItemLink = function(_, slot) return ({[5] = link})[slot] end,
    }, function(ns, character)
        ns.Crafting.ScanCharacter()
        assert(character.equipped[5] == link, "the link keeps the random suffix")
        assert(character.equipped[6] == 888, "no link: the id")
        assert(character.equipped[7] == nil)
    end)
end)

test("crafting stores the family of a loaded bag and refreshes bags on bag updates", function()
    local queued, frame, bagId = {}, nil, 4496
    local info = {[4496] = {bagFamily = "QUIVER"}}
    withCrafting({
        GetInventoryItemLink = function() return nil end,
        GetInventoryItemID = function(_, slot) if slot == 20 then return bagId end end,
        C_Container = {GetContainerNumSlots = function() return 8 end},
        C_Timer = {After = function(_, fn) queued[#queued + 1] = fn end},
        CreateFrame = function()
            frame = {}
            function frame:RegisterEvent() end
            function frame:SetScript(_, fn) self.onEvent = fn end
            return frame
        end,
    }, function(ns, character)
        ns.CraftItems = {Info = function(id) return info[id] end}
        ns.Crafting.Init()
        assert(character.bags[1].family == "QUIVER")
        bagId = 4497
        frame.onEvent(frame, "BAG_UPDATE")
        queued[1]()
        assert(character.bags[1].item == 4497 and character.bags[1].family == nil, "a swapped bag is picked up")
        info[4497] = {bagFamily = "SOUL"}
        frame.onEvent(frame, "GET_ITEM_INFO_RECEIVED")
        assert(#queued == 2, "loaded item data schedules a bag refresh")
        queued[2]()
        assert(character.bags[1].family == "SOUL")
        frame.onEvent(frame, "GET_ITEM_INFO_RECEIVED")
        assert(#queued == 2, "nothing unknown any more")
    end)
end)

test("crafting counts mail attachments in both client layouts", function()
    withCrafting({
        GetInboxNumItems = function() return 1 end,
        ATTACHMENTS_MAX_RECEIVE = 2,
        GetInboxItemLink = function(_, a) return a == 1 and "item:2318" or nil end,
        GetInboxItem = function(_, a) if a == 1 then return "Silk", 2318, "icon", 4, 1 end end,
    }, function(ns, character)
        ns.Crafting.ScanMail()
        assert(character.items.mail[2318] == 4 and character.scanned.mail == 1700000000)
    end)
    withCrafting({
        GetInboxNumItems = function() return 1 end,
        ATTACHMENTS_MAX_RECEIVE = 1,
        GetInboxItemLink = function() return "item:2318" end,
        GetInboxItem = function() return "Silk", "icon", 3, 1 end,
    }, function(ns, character)
        ns.Crafting.ScanMail()
        assert(character.items.mail[2318] == 3)
    end)
end)

test("crafting remembers when the first letter with contents expires", function()
    local function scan(list, days)
        local character_
        withCrafting({
            GetInboxNumItems = function() return #list end, ATTACHMENTS_MAX_RECEIVE = 1,
            GetInboxItemLink = function() return nil end, GetInboxItem = function() end,
            GetInboxHeaderInfo = days == false and function() error("secret") end or function(i)
                local mail = list[i]
                return "icon", "stationery", "Otto", "Subject", mail.money or 0, mail.cod or 0, mail.days, mail.items
            end,
        }, function(ns, character)
            character.mailExpires = 1
            ns.Crafting.ScanMail()
            character_ = character
        end)
        assert(character_.scanned.mail == 1700000000, "the counts are stored either way")
        return character_.mailExpires
    end
    assert(scan({{days = 1}, {days = 9.5, items = 2}, {days = 3, money = 50}, {days = 2, items = 1, cod = 100}})
        == 1700000000 + 3 * 86400, "empty and COD letters do not count")
    assert(scan({}) == nil, "an empty mailbox clears the old date")
    assert(scan({{items = 2}}) == nil, "no remaining time, no date")
    assert(scan({{days = 3, items = 1}}, false) == nil)
end)

test("crafting leaves mail data alone when it cannot be read", function()
    local function check(globals)
        withCrafting(globals, function(ns, character)
            local previous = {[1] = 9}
            character.items.mail = previous
            character.scanned.mail = 5
            ns.Crafting.ScanMail()
            assert(character.items.mail == previous and character.scanned.mail == 5)
        end)
    end
    check({GetInboxNumItems = function() return 1 end, GetInboxItem = function() return "S", 1, 1 end})
    check({GetInboxNumItems = function() return 1 end, GetInboxItemLink = function() error("boom") end,
        GetInboxItem = function() return "S", 1, 1 end})
    check({GetInboxNumItems = function() return nil end, GetInboxItemLink = function() end,
        GetInboxItem = function() end})
    check({GetInboxNumItems = function() return 1 end, ATTACHMENTS_MAX_RECEIVE = 1,
        GetInboxItemLink = function() return "item:2318" end})
end)

-- Opens the mailbox by `event`, with timers that run on demand.
local function withMailbox(globals, body)
    local timers = {}
    globals.Enum = {PlayerInteractionType = {MailInfo = 17, Banker = 8}}
    globals.C_Timer = {After = function(_, fn) timers[#timers + 1] = fn end}
    withCrafting(globals, function(ns, character)
        local frame
        CreateFrame = function()
            frame = {RegisterEvent = function() end, SetScript = function(self, _, fn) self.onEvent = fn end}
            return frame
        end
        ns.Crafting.Init()
        timers[1] = nil
        body(ns, character, function(...) frame.onEvent(frame, ...) end, function()
            local due = timers
            timers = {}
            for _, fn in ipairs(due) do fn() end
            return #due
        end)
    end)
end

local NO_LETTERS = {GetInboxNumItems = function() return 0, 0 end, GetInboxItemLink = function() end, GetInboxItem = function() end}

test("an empty mailbox is read although the client reports no change", function()
    for _, open in ipairs({{"MAIL_SHOW"}, {"PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 17}}) do
        withMailbox({GetInboxNumItems = NO_LETTERS.GetInboxNumItems, GetInboxItemLink = NO_LETTERS.GetInboxItemLink,
            GetInboxItem = NO_LETTERS.GetInboxItem}, function(_, character, event, run)
            event(open[1], open[2])
            assert(character.scanned.mail == nil, "the list may still be on its way")
            run()
            assert(character.scanned.mail == 1700000000 and next(character.items.mail) == nil)
        end)
    end
end)

test("another window or a mailbox closed at once reads nothing", function()
    withMailbox({GetInboxNumItems = NO_LETTERS.GetInboxNumItems, GetInboxItemLink = NO_LETTERS.GetInboxItemLink,
        GetInboxItem = NO_LETTERS.GetInboxItem}, function(_, character, event, run)
        event("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 8)
        run()
        event("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 17)
        event("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 17)
        run()
        assert(character.scanned.mail == nil)
    end)
end)

test("an attachment without a link yet is not skipped but read again a few times", function()
    local link
    withMailbox({GetInboxNumItems = function() return 1 end, ATTACHMENTS_MAX_RECEIVE = 1,
        GetInboxItemLink = function() return link end,
        GetInboxItem = function() return nil, 2318, "icon", 4, 1 end}, function(_, character, event, run)
        event("MAIL_SHOW")
        event("MAIL_INBOX_UPDATE")
        assert(character.scanned.mail == nil, "an incomplete count is not stored")
        run()
        link = "item:2318"
        run()
        assert(character.items.mail[2318] == 4 and character.scanned.mail == 1700000000)
        link = nil
        event("MAIL_CLOSED")
        event("MAIL_SHOW")
        local rounds = 0
        while run() > 0 do rounds = rounds + 1; assert(rounds < 20, "retries end") end
        assert(rounds > 1)
    end)
end)

test("crafting bundles bag updates into one scan", function()
    local queued, scans, frame = {}, 0, nil
    local bags = {[0] = {{2318, 1}}}
    local api = containers(bags)
    local original = api.GetContainerNumSlots
    api.GetContainerNumSlots = function(bag) scans = scans + (bag == 0 and 1 or 0); return original(bag) end
    withCrafting({
        C_Container = api,
        C_Timer = {After = function(_, fn) queued[#queued + 1] = fn end},
        CreateFrame = function()
            frame = {}
            function frame:RegisterEvent() end
            function frame:SetScript(_, fn) self.onEvent = fn end
            return frame
        end,
    }, function(ns, character)
        ns.Crafting.Init()
        scans = 0
        for _ = 1, 5 do frame.onEvent(frame, "BAG_UPDATE") end
        assert(#queued == 1 and scans == 0)
        queued[1]()
        assert(scans == 1)
        frame.onEvent(frame, "BAG_UPDATE")
        assert(#queued == 2, "a later update schedules again")
    end)
end)

test("crafting bundles recipe window updates into one scan", function()
    local queued, scans, frame = {}, 0, nil
    local globals = tradeskill()
    local line = globals.GetTradeSkillLine
    globals.GetTradeSkillLine = function() scans = scans + 1; return line() end
    globals.C_Timer = {After = function(_, fn) queued[#queued + 1] = fn end}
    globals.CreateFrame = function()
        frame = {}
        function frame:RegisterEvent() end
        function frame:SetScript(_, fn) self.onEvent = fn end
        return frame
    end
    withCrafting(globals, function(ns, character)
        ns.Crafting.Init()
        scans = 0
        for _ = 1, 5 do frame.onEvent(frame, "TRADE_SKILL_UPDATE") end
        frame.onEvent(frame, "CRAFT_UPDATE")
        assert(#queued == 1 and scans == 0)
        queued[1]()
        assert(scans == 1 and character.recipes.Leatherworking)
        frame.onEvent(frame, "TRADE_SKILL_SHOW")
        assert(scans == 2, "opening the window scans at once")
        frame.onEvent(frame, "TRADE_SKILL_UPDATE")
        assert(#queued == 2, "a later update schedules again")
    end)
end)

test("only the window whose event fired is scanned", function()
    local globals = tradeskill()
    local frame
    globals.GetCraftDisplaySkillLine = function() return "Enchanting", 50, 150 end
    globals.GetNumCrafts = function() return 0 end
    globals.GetCraftInfo = function() end
    globals.CreateFrame = function()
        frame = {}
        function frame:RegisterEvent() end
        function frame:SetScript(_, fn) self.onEvent = fn end
        return frame
    end
    withCrafting(globals, function(ns, character)
        ns.Crafting.Init()
        local stored = {skill = 40, scannedAt = 1, list = {{item = 5, made = 1, reagents = {}}}}
        character.recipes.Enchanting = stored
        frame.onEvent(frame, "TRADE_SKILL_SHOW")
        assert(character.recipes.Leatherworking and character.recipes.Enchanting == stored,
            "a closed craft window must not overwrite Enchanting")
        frame.onEvent(frame, "CRAFT_SHOW")
        assert(character.recipes.Enchanting ~= stored and #character.recipes.Enchanting.list == 0, "craft event scans the craft window")
    end)
    local function recorded(event, expected)
        local calls = {}
        local only = tradeskill()
        only.GetTradeSkillLine = function() calls.trade = true end
        only.GetCraftDisplaySkillLine = function() calls.craft = true end
        only.CreateFrame = globals.CreateFrame
        only.C_Timer = {After = function(_, fn) calls.run = fn end}
        withCrafting(only, function(ns)
            ns.Crafting.Init()
            calls.trade, calls.craft = nil, nil
            frame.onEvent(frame, event)
            if calls.run then calls.run() end
            assert(calls.trade == expected.trade and calls.craft == expected.craft, event)
        end)
    end
    recorded("TRADE_SKILL_UPDATE", {trade = true})
    recorded("CRAFT_UPDATE", {craft = true})
end)

test("timer callbacks run through the module guard", function()
    local queued, frame, keys = {}, nil, {}
    withCrafting({
        C_Container = {GetContainerNumSlots = function() return 0 end},
        C_Timer = {After = function(_, fn) queued[#queued + 1] = fn end},
        CreateFrame = function()
            frame = {}
            function frame:RegisterEvent() end
            function frame:SetScript(_, fn) self.onEvent = fn end
            return frame
        end,
    }, function(ns)
        local call = ns.Modules.Call
        ns.Modules.Call = function(key, fn, ...) keys[#keys + 1] = key; return call(key, fn, ...) end
        ns.Crafting.Init()
        keys = {}
        frame.onEvent(frame, "BAG_UPDATE")
        frame.onEvent(frame, "TRADE_SKILL_UPDATE")
        for _, fn in ipairs(queued) do fn() end
        local joined = table.concat(keys, ",")
        assert(joined:find("crafting:bags", 1, true) and joined:find("crafting:recipes", 1, true), joined)
    end)
end)

test("crafting notifies listeners and survives a failing one", function()
    withCrafting({}, function(ns)
        local calls = 0
        ns.Modules.SetReporter(function() end)
        ns.Crafting.OnChange(function() error("bad listener") end)
        ns.Crafting.OnChange(function() calls = calls + 1 end)
        ns.Crafting.ScanCharacter()
        assert(calls == 1)
    end)
end)

test("crafting keys by name and realm and skips without a database", function()
    withCrafting({GetRealmName = function() return "Forever" end}, function(ns)
        assert(ns.Crafting.CurrentKey() == "Ylva-Forever")
    end)
    withCrafting({ForeverUIAltsDB = false}, function(ns)
        ns.Crafting.ScanCharacter()
    end)
end)

local function modernTradeskill(opts)
    opts = opts or {}
    local recipes = {
        [101] = {learned = true, schematic = {outputItemID = 2300, quantityMin = 1, quantityMax = 1,
            reagentSlotSchematics = {
                {reagentType = 1, quantityRequired = 6, reagents = {{itemID = 2318}}},
                {reagentType = 1, quantityRequired = 1, reagents = {{itemID = 2320}}},
                {reagentType = 0, quantityRequired = 1, reagents = {{itemID = 9999}}},
            }}},
        [102] = {learned = false, schematic = {outputItemID = 2302, quantityMin = 1, quantityMax = 1,
            reagentSlotSchematics = {}}},
        [103] = {learned = true, schematic = {quantityMin = 1, quantityMax = 1, reagentSlotSchematics = {}}},
        [104] = {learned = true, schematic = {outputItemID = 2301, quantityMin = 2, quantityMax = 4,
            reagentSlotSchematics = {{reagentType = 1, quantityRequired = 3, reagents = {{itemID = 2318}}}}}},
    }
    local ids = opts.ids or {101, 102, 103, 104}
    return {
        Enum = {CraftingReagentType = {Basic = 1}},
        C_TradeSkillUI = {
            GetBaseProfessionInfo = function() return {professionName = "Lederverarbeitung", skillLevel = 0} end,
            GetChildProfessionInfo = function() return {professionName = "Lederverarbeitung", skillLevel = 105} end,
            GetAllRecipeIDs = function() return ids end,
            GetRecipeInfo = function(id) return {recipeID = id, learned = recipes[id].learned} end,
            GetRecipeSchematic = function(id)
                if opts.failAt == id then error("boom") end
                return recipes[id].schematic
            end,
            IsTradeSkillLinked = function() return opts.linked or false end,
            IsTradeSkillGuild = function() return false end,
            IsNPCCrafting = function() return false end,
        },
    }
end

test("crafting scans an open profession through C_TradeSkillUI", function()
    withCrafting(modernTradeskill(), function(ns, character)
        ns.Crafting.ScanRecipes("trade")
        local entry = character.recipes["Lederverarbeitung"]
        assert(entry and entry.skill == 105 and entry.scannedAt == 1700000000)
        assert(#entry.list == 2, "unlearned and item-less recipes are skipped")
        local boots, belt = entry.list[1], entry.list[2]
        assert(boots.item == 2300 and boots.made == 1)
        assert(#boots.reagents == 2 and boots.reagents[1].item == 2318 and boots.reagents[1].count == 6,
            "only basic reagents count")
        assert(belt.item == 2301 and belt.made == 2)
    end)
end)

test("crafting keeps the stored list when the modern scan fails or is empty", function()
    for _, opts in ipairs({{failAt = 104}, {ids = {}}, {linked = true}}) do
        withCrafting(modernTradeskill(opts), function(ns, character)
            local previous = {skill = 100, scannedAt = 1, list = {{item = 1, made = 1, reagents = {}}}}
            character.recipes["Lederverarbeitung"] = previous
            ns.Crafting.ScanRecipes("trade")
            assert(character.recipes["Lederverarbeitung"] == previous)
        end)
    end
end)

test("the modern recipe list update schedules a scan", function()
    local globals, frame, queued = modernTradeskill(), nil, {}
    globals.C_Timer = {After = function(_, fn) queued[#queued + 1] = fn end}
    globals.CreateFrame = function()
        frame = {registered = {}}
        function frame:RegisterEvent(e) self.registered[e] = true end
        function frame:SetScript(_, fn) self.onEvent = fn end
        return frame
    end
    withCrafting(globals, function(ns, character)
        ns.Crafting.Init()
        assert(frame.registered.TRADE_SKILL_LIST_UPDATE and frame.registered.TRADE_SKILL_DATA_SOURCE_CHANGED)
        frame.onEvent(frame, "TRADE_SKILL_LIST_UPDATE")
        for _, fn in ipairs(queued) do fn() end
        assert(character.recipes["Lederverarbeitung"])
    end)
end)

test("a modern recipe scan also records the profession for the coverage overview", function()
    withCrafting(modernTradeskill(), function(ns, character)
        character.professions = {}
        ns.Crafting.ScanRecipes("trade")
        local p = character.professions["Lederverarbeitung"]
        assert(p and p.skill == 105, "the scanned profession appears with its skill")
    end)
end)

test("an empty GetProfessions answer at login keeps the stored professions", function()
    withCrafting({
        GetProfessions = function() return nil end,
        GetProfessionInfo = function() end,
    }, function(ns, character)
        character.professions = {Alchemie = {skill = 50, max = 75}}
        ns.Crafting.ScanCharacter()
        assert(character.professions.Alchemie and character.professions.Alchemie.skill == 50)
    end)
end)

test("a modern scan stores learned enchants that have no item", function()
    local globals = modernTradeskill()
    local api = globals.C_TradeSkillUI
    local ids = {101, 900}
    api.GetAllRecipeIDs = function() return ids end
    local info, schematic = api.GetRecipeInfo, api.GetRecipeSchematic
    api.GetRecipeInfo = function(id)
        if id == 900 then return {recipeID = 900, learned = true, name = "Brust - Minderwertige Ausdauer"} end
        return info(id)
    end
    api.GetRecipeSchematic = function(id)
        if id == 900 then return {quantityMin = 1, quantityMax = 1, reagentSlotSchematics = {}} end
        return schematic(id)
    end
    api.GetRecipeDescription = function(id, reagents)
        assert(type(reagents) == "table", "the client needs a reagents table")
        return "Eine Brustrüstung dauerhaft so verzaubern, dass sie die Ausdauer des Trägers um 2 erhöht."
    end
    globals.GetLocale = function() return "deDE" end
    withCrafting(globals, function(ns, character)
        ns.L = {CRAFT_STATS = {ITEM_MOD_STAMINA_SHORT = {"Ausd", "Ausdauer"}}}
        ns.Crafting.ScanRecipes("trade")
        local enchants = character.enchants
        assert(enchants and #enchants == 1 and enchants[1].slot == "CHEST" and enchants[1].amount == 2)
        assert(#character.recipes["Lederverarbeitung"].list == 1, "the item recipe list is unchanged")
    end)
end)

test("a scan of another profession keeps the stored enchants", function()
    withCrafting(modernTradeskill(), function(ns, character)
        local stored = {{slot = "CHEST", amount = 2}}
        character.enchants = stored
        ns.Crafting.ScanRecipes("trade")
        assert(character.recipes["Lederverarbeitung"], "the open profession is stored")
        assert(character.enchants == stored)
    end)
end)

test("an enchanting scan without readable enchants marks the list as known but empty", function()
    for _, profession in ipairs({"Verzauberkunst", "Enchanting"}) do
        local globals = modernTradeskill()
        globals.C_TradeSkillUI.GetBaseProfessionInfo = function() return {professionName = profession, skillLevel = 10} end
        withCrafting(globals, function(ns, character)
            character.enchants = {{slot = "CHEST", amount = 2}}
            ns.Crafting.ScanRecipes("trade")
            assert(type(character.enchants) == "table" and #character.enchants == 0, profession)
        end)
    end
end)

test("the surname is stored for addressing mail", function()
    withCrafting({UnitName = function() return "Ylva", "Sturmwolf" end}, function(ns, character)
        ns.Crafting.ScanCharacter()
        assert(character.surname == "Sturmwolf")
    end)
    withCrafting({}, function(ns, character)
        ns.Crafting.ScanCharacter()
        assert(character.surname == false, "known to have none")
    end)
end)
