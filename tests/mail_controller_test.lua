-- A mailbox with a cursor: picking up, splitting and attaching move real counts around.
local function withMail(options, body)
    local bags = options.bags or {[1] = {item = 1, count = 20}, [2] = {item = 1, count = 5}}
    local cursor, letter, printed, hooks, timers, boxes, all = nil, {}, {}, {}, {}, {}, {}
    local events
    local ns = {db = {comfort = {crafting = true, mailHelper = true}}, Print = function(m) printed[#printed + 1] = m end}
    local color = {1, 1, 1}
    ns.Theme = setmetatable({}, {__index = function() return color end})
    local function widget(text)
        local self = {shown = true, text = text}
        all[#all + 1] = self
        return setmetatable(self, {__index = function(t, key)
            if key == "SetText" then return function(_, value) t.text = value end
            elseif key == "Show" then return function() t.shown = true end
            elseif key == "Hide" then return function() t.shown = false end
            elseif key == "IsShown" then return function() return t.shown end
            elseif key == "SetScript" then return function(_, name, fn) t[name] = fn end
            elseif key == "GetStringHeight" then return function() return 12 end
            elseif type(key) == "string" and key:find("^%u") then return function() end end
        end})
    end
    ns.UI = {Text = function() return widget() end, CreatePanel = function() ns.panel = ns.panel or widget(); return ns.panel end,
        CloseButton = function() return widget() end,
        Button = function(_, text) local b = widget(); b.label = widget(text); return b end}
    local db = {characters = {["Ylva-R"] = {items = {mail = {}}, surname = "Sturmwolf"},
        ["Nixie-R"] = {items = {mail = {[1] = 2}}, surname = "Nachtzahnrad"}}, mail = {never = {}, always = {}}}
    withGlobals({
        GetLocale = function() return "deDE" end, issecretvalue = false, ForeverUIAltsDB = db, time = function() return 5 end,
        CreateFrame = function() local f = widget(); events = events or f; return f end, InCombatLockdown = function() return false end,
        UnitClass = function() return "Jäger", "HUNTER" end, UIParent = widget(), MailFrame = widget(), GameTooltip = widget(),
        C_AddOns = {IsAddOnLoaded = function() return false end}, C_Timer = {After = function(_, fn) timers[#timers + 1] = fn end},
        C_Container = {
            GetContainerNumSlots = function(bag) return bag == 0 and 4 or 0 end,
            GetContainerItemInfo = function(_, slot)
                local s = bags[slot]
                return s and {itemID = s.item, stackCount = s.count, isBound = false, isLocked = s.locked or false, quality = 1}
            end,
            PickupContainerItem = function(_, slot) cursor = {item = bags[slot].item, count = bags[slot].count}; bags[slot].locked = true end,
            SplitContainerItem = function(_, slot, count) cursor = {item = bags[slot].item, count = count}; bags[slot].locked = true end,
        },
        GetCursorInfo = function() if cursor then return "item", cursor.item end end, ClearCursor = function() cursor = nil end,
        ATTACHMENTS_MAX_SEND = options.max or 12,
        ClickSendMailItemButton = function(index) if not options.refuse then letter[index], cursor = cursor, nil end end,
        HasSendMailItem = function(index) if letter[index] then return true end end,
        GetSendMailItem = function(index) local a = letter[index]; if a then return "Stoff", a.item, "icon", a.count, 1 end end,
        MoneyInputFrame_GetCopper = function() return options.copper or 0 end, SendMailMoney = {},
        SendMailNameEditBox = {SetText = function(_, v) boxes.name = v end},
        SendMailSubjectEditBox = {SetText = function(_, v) boxes.subject = v end},
        MailFrameTab2 = {Click = function() boxes.tab = true end},
        SendMail = function() error("the addon must never send") end, hooksecurefunc = function(name, fn) hooks[name] = fn end,
    }, function()
        for _, file in ipairs({"Locales.lua", "Core/Read.lua", "Core/Modules.lua", "Core/Format.lua", "Modules/Crafting/Store.lua", "Modules/Mail/Prices.lua"}) do loadAddon(file, ns) end
        ns.Crafting = {CurrentKey = function() return "Ylva-R" end, BagContainers = function() return {0, 1, 2, 3, 4} end, OnChange = function() end}
        ns.CraftList = {Build = function() return {} end}
        ns.CraftItems = {Info = function(id) return {id = id, name = "Leinenstoff"} end}
        loadAddon("Modules/Mail/Model.lua", ns)
        ns.MailModel.Plan = function(input)
            ns.input = input
            local total = 0
            for _, s in ipairs(input.stacks) do if not s.locked then total = total + s.count end end
            local letters = {}
            if total > 0 then
                letters[1] = {to = "Nixie-R", items = {{item = 1, count = options.count or total, reason = {kind = "profession", profession = "Schneiderei"}}}}
            end
            return {letters = letters, holds = options.holds or {}, kept = {}, loading = 0}
        end
        loadAddon("Modules/Mail/Controller.lua", ns)
        loadAddon("Modules/Mail/View.lua", ns)
        ns.Mail.Init()
        local function event(name) events.OnEvent(events, name) end
        body(ns, {db = db, bags = bags, letter = letter, boxes = boxes, printed = printed, hooks = hooks, timers = timers, event = event,
            shows = function(text)
                for _, w in ipairs(all) do
                    if w.shown and type(w.text) == "string" and w.text:find(text, 1, true) then return w end
                end
            end})
    end)
end

test("a click prepares recipient, subject and attachments but never sends", function()
    withMail({count = 22}, function(ns, box)
        box.event("MAIL_SHOW")
        assert(ns.panel.shown and box.shows("An Nixie") and box.shows("Beruf: Schneiderei"))
        local ok, message = ns.Mail.Prepare(ns.Mail.Plan().letters[1])
        assert(ok and message:find("Nixie", 1, true), message)
        assert(box.boxes.tab and box.boxes.name == "Nixie Nachtzahnrad" and box.boxes.subject == "Nachschub")
        assert(box.letter[1].count == 20 and box.letter[2].count == 2 and not box.letter[3], "the last stack is split")
        box.timers[#box.timers]()
        assert(#box.printed == 0, "the letter holds what was planned")
        box.event("MAIL_CLOSED")
        assert(not ns.panel.shown)
    end)
end)

test("a letter is refused when bags changed, gold is entered or something is attached", function()
    withMail({}, function(ns, box)
        box.event("MAIL_SHOW")
        local letter = ns.Mail.Plan().letters[1]
        box.bags[2] = nil
        local ok, message = ns.Mail.Prepare(letter)
        assert(not ok and message == ns.L.MAIL_CHANGED and not box.letter[1] and not box.boxes.name)
        box.letter[3] = {item = 9, count = 1}
        ok, message = ns.Mail.Prepare(ns.Mail.Plan().letters[1])
        assert(not ok and message == ns.L.MAIL_NOT_EMPTY)
    end)
    withMail({copper = 100}, function(ns, box)
        box.event("MAIL_SHOW")
        local ok, message = ns.Mail.Prepare(ns.Mail.Plan().letters[1])
        assert(not ok and message == ns.L.MAIL_MONEY and not box.letter[1])
    end)
end)

test("without the full name of the recipient nothing is prepared", function()
    withMail({}, function(ns, box)
        box.event("MAIL_SHOW")
        box.db.characters["Nixie-R"].surname = nil
        local ok, message = ns.Mail.Prepare(ns.Mail.Plan().letters[1])
        assert(not ok and message == ns.L.MAIL_NO_NAME:format("Nixie") and not box.letter[1])
        box.db.characters["Nixie-R"].surname = false
        assert(ns.Mail.Address("Nixie-R") == "Nixie", "a client without surnames uses the name")
    end)
end)

test("a full letter says that the rest follows and a refused item is reported", function()
    withMail({max = 1}, function(ns, box)
        box.event("MAIL_SHOW")
        local ok, message = ns.Mail.Prepare(ns.Mail.Plan().letters[1])
        assert(ok and message == ns.L.MAIL_READY_PARTIAL:format("Nixie") and box.letter[1].count == 20 and not box.letter[2])
    end)
    withMail({refuse = true}, function(ns, box)
        box.event("MAIL_SHOW")
        local ok, message = ns.Mail.Prepare(ns.Mail.Plan().letters[1])
        assert(not ok and message == ns.L.MAIL_ATTACH_FAILED:format("Nixie") and GetCursorInfo() == nil, "the cursor is cleared")
    end)
end)

test("sent items count as the recipient's mail once the server confirms", function()
    withMail({}, function(ns, box)
        box.event("MAIL_SHOW")
        ns.Mail.Prepare(ns.Mail.Plan().letters[1])
        local mail = box.db.characters["Nixie-R"].items.mail
        box.hooks.SendMail("nixie nachtzahnrad")
        assert(mail[1] == 2)
        box.event("MAIL_SEND_SUCCESS")
        assert(mail[1] == 27 and not box.shows("ist vorbereitet"))
        box.hooks.SendMail("Nixie Nachtzahnrad")
        box.event("MAIL_FAILED")
        box.event("MAIL_SEND_SUCCESS")
        assert(mail[1] == 27, "a failed letter does not count")
        box.hooks.SendMail("Fremder Mensch")
        box.event("MAIL_SEND_SUCCESS")
        assert(mail[1] == 27)
    end)
end)

test("rules are stored, exclude each other and can be removed", function()
    withMail({holds = {{item = 3, count = 5, key = "Nixie-R", profession = "Alchemie"}}}, function(ns, box)
        box.event("MAIL_SHOW")
        assert(box.shows("Nixie braucht es vielleicht: dort einmal Alchemie öffnen"))
        ns.Mail.SetAlways(1, "Nixie-R")
        ns.Mail.SetNever(1, true)
        assert(box.db.mail.never[1] and box.db.mail.always[1] == nil and ns.Mail.HasRule(1))
        ns.Mail.SetNever(1, false)
        assert(not ns.Mail.HasRule(1))
        assert(ns.Mail.Bank() == nil)
        ns.Mail.NextBank()
        assert(ns.Mail.Bank() ~= nil)
        ns.Mail.NextBank(); ns.Mail.NextBank()
        assert(ns.Mail.Bank() == nil, "after the last character comes none")
    end)
end)

test("switched off, the panel never opens", function()
    withMail({}, function(ns, box)
        ns.db.comfort.mailHelper = false
        box.event("MAIL_SHOW")
        assert(not ns.panel)
    end)
end)

test("the plan gets the switch and Mastercraft's prices of the own faction", function()
    withMail({}, function(ns, box)
        box.event("MAIL_SHOW")
        assert(ns.Mail.Plan() and ns.input.disenchant == nil and ns.input.price(7) == nil, "without Mastercraft")
        withGlobals({UnitFactionGroup = function() return "Alliance", "Allianz" end,
            MastercraftDB = {prices = {["eu-normal-Alliance"] = {items = {[7] = {p = 135, t = 5, n = 40}}}}}}, function()
            ns.db.comfort.mailDisenchant = true
            ns.Mail.Plan()
            assert(ns.input.disenchant == true and ns.input.price(7) == 135)
        end)
    end)
end)

test("the row names both values or says that a price is unknown", function()
    withMail({}, function(ns)
        ns.Format.Coins = function(copper) return copper .. "c" end
        local reason = ns.MailView.Reason
        assert(reason({kind = "disenchant", materials = 171, sale = 90}) == "zum Entzaubern: etwa 200c, Verkauf 90c")
        assert(reason({kind = "disenchant", materials = 171}) == "zum Entzaubern: etwa 200c, Verkaufspreis unbekannt")
        assert(reason({kind = "disenchant", sale = 90}) == "zum Entzaubern, Preis unbekannt")
        assert(reason({kind = "sell", sale = 380, materials = 171}) == "besser verkaufen: etwa 400c, Entzaubern 200c")
        assert(reason({kind = "sell", sale = 380, materials = 171, vendor = true}) == "besser zum Händler: 400c, Entzaubern etwa 200c")
    end)
end)
