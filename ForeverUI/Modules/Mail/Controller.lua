local _, ns = ...
local R, L = ns.Read, ns.L

-- Mail helper: reads the bags at the mailbox, asks the model who should get what and
-- fills in one letter per click. It never sends: that button stays with the player.
local Mail = {}
ns.Mail = Mail

local MAX_ATTACHMENTS = 12
local CHECK_DELAY = 0.7
local frame, open, outgoing
local listeners = {}

local function store()
    local db = ForeverUIAltsDB
    if type(db) == "table" and type(db.characters) == "table" and type(db.mail) == "table" then return db end
end

local function now() return R.Number(R.Call(time)) end

local function text(value)
    if type(value) ~= "string" or issecretvalue and issecretvalue(value) or value == "" then return nil end
    return value
end

local function changed()
    for _, listener in ipairs(listeners) do ns.Modules.Call("mail:listener", listener) end
end

function Mail.OnChange(listener) listeners[#listeners + 1] = listener end
function Mail.IsOpen() return open == true end

-- Every stack in the bags, or nil when a bag cannot be read completely.
local function readStacks()
    local api = C_Container
    if not api then return nil end
    local stacks = {}
    for _, bag in ipairs(ns.Crafting.BagContainers()) do
        local slots = R.Number(R.Call(api.GetContainerNumSlots, bag))
        if not slots then return nil end
        for slot = 1, slots do
            local ok, info = R.Try(api.GetContainerItemInfo, bag, slot)
            if not ok then return nil end
            if type(info) == "table" then
                local id, count = R.Number(info.itemID), R.Number(info.stackCount)
                if id and count then
                    stacks[#stacks + 1] = {bag = bag, slot = slot, item = id, count = count, link = text(info.hyperlink),
                        bound = R.Boolean(info.isBound), locked = R.Boolean(info.isLocked), quality = R.Number(info.quality)}
                end
            end
        end
    end
    return stacks
end

-- Reagents of the current class; they are bought or made for this character's own spells.
local function classReagents()
    local found = {}
    local class = R.Call(function() return (select(2, UnitClass("player"))) end)
    for _, group in ipairs(class and ns.Reagents and ns.Reagents.Groups[class] or {}) do
        for _, rank in ipairs(group.ranks) do found[rank.item] = true end
    end
    return found
end

-- Mastercraft loads after this addon, so its prices are looked up each time.
local function prices(stamp)
    local faction = R.Call(UnitFactionGroup, "player")
    return ns.MailPrices.Reader(MastercraftDB, text(faction), stamp)
end

-- Returns the plan of the model and the stacks it is based on, or nil when unreadable.
function Mail.Plan()
    local db, stamp = store(), now()
    local current = ns.Crafting and ns.Crafting.CurrentKey()
    local stacks = readStacks()
    if not db or not stamp or not current or not stacks then return nil end
    local lists = {}
    if ns.db.comfort.crafting then
        for key in pairs(db.characters) do lists[key] = ns.CraftList.Build(db.characters, key, ns.CraftItems.Info, stamp) end
    end
    return ns.MailModel.Plan({current = current, characters = db.characters, stacks = stacks, lists = lists,
        info = ns.CraftItems.Info, rules = db.mail, reagents = classReagents(),
        disenchant = ns.db.comfort.mailDisenchant, price = prices(stamp)}), stacks
end

-- First name and surname, or nil while the surname was never captured: a first name
-- alone can reach somebody else's character.
function Mail.Address(key)
    local db = store()
    local character = db and db.characters[key]
    if not character or character.surname == nil then return nil end
    local name = tostring(key):match("^([^%-]+)")
    return character.surname and name .. " " .. character.surname or name
end

local function maxAttachments() return R.Number(ATTACHMENTS_MAX_SEND) or MAX_ATTACHMENTS end

local function letterEmpty()
    if type(HasSendMailItem) ~= "function" then return nil end
    for index = 1, maxAttachments() do
        local ok, used = R.Try(HasSendMailItem, index)
        if not ok or issecretvalue and issecretvalue(used) then return nil end
        if used then return false end
    end
    return true
end

-- Gold or COD typed into the letter, or nil when it cannot be told.
local function hasMoney()
    if type(MoneyInputFrame_GetCopper) ~= "function" or not SendMailMoney then return nil end
    local copper = R.Number(R.Call(MoneyInputFrame_GetCopper, SendMailMoney))
    if copper == nil then return nil end
    return copper > 0
end

local function sameLetter(a, b)
    if not a or not b or a.to ~= b.to or #a.items ~= #b.items then return false end
    for index, row in ipairs(a.items) do
        local other = b.items[index]
        if row.item ~= other.item or row.count ~= other.count then return false end
    end
    return true
end

local function totals(letter)
    local counts, order = {}, {}
    for _, row in ipairs(letter.items) do
        if not counts[row.item] then order[#order + 1] = row.item end
        counts[row.item] = (counts[row.item] or 0) + row.count
    end
    return counts, order
end

local function attached()
    local counts = {}
    if type(GetSendMailItem) ~= "function" then return nil end
    for index = 1, maxAttachments() do
        local ok, result = pcall(function() return {GetSendMailItem(index)} end)
        if not ok then return nil end
        -- Retail returns name, item id, icon, count; other layouts are not understood.
        local id, count = R.Number(result[2]), R.Number(result[4])
        if text(result[1]) then
            if not id or not count then return nil end
            counts[id] = (counts[id] or 0) + count
        end
    end
    return counts
end

local function attach(pick, index)
    if pick.split then
        R.Try(C_Container.SplitContainerItem, pick.bag, pick.slot, pick.count)
    else
        R.Try(C_Container.PickupContainerItem, pick.bag, pick.slot)
    end
    if R.Call(GetCursorInfo) == nil then return false end
    R.Try(ClickSendMailItemButton, index)
    if R.Call(GetCursorInfo) ~= nil then
        R.Try(ClearCursor)
        return false
    end
    return true
end

-- Shortly after attaching, compares the letter with what was meant to be in it.
local function verifyLater(planned, name)
    if not C_Timer or type(C_Timer.After) ~= "function" then return end
    C_Timer.After(CHECK_DELAY, function()
        ns.Modules.Call("mail:verify", function()
            if not open then return end
            local counts = attached()
            for id, count in pairs(planned) do
                if not counts or counts[id] ~= count then ns.Print(L.MAIL_CHECK:format(name)); return end
            end
        end)
    end)
end

-- Fills recipient, subject and attachments. Returns ok and a message for the panel.
function Mail.Prepare(letter)
    if not open or InCombatLockdown() then return false, L.MAIL_NOT_OPEN end
    local plan, stacks = Mail.Plan()
    local fresh
    for _, candidate in ipairs(plan and plan.letters or {}) do
        if candidate.to == letter.to then fresh = candidate end
    end
    if not sameLetter(letter, fresh) then
        changed()
        return false, L.MAIL_CHANGED
    end
    local address, name = Mail.Address(letter.to), tostring(letter.to):match("^([^%-]+)")
    if not address then return false, L.MAIL_NO_NAME:format(name) end
    if type(ClickSendMailItemButton) ~= "function" or type(ClearCursor) ~= "function" or type(GetCursorInfo) ~= "function"
        or not SendMailNameEditBox or not SendMailSubjectEditBox or not MailFrameTab2 then
        return false, L.MAIL_UNSUPPORTED
    end
    if not R.Try(MailFrameTab2.Click, MailFrameTab2) then return false, L.MAIL_UNSUPPORTED end
    if letterEmpty() ~= true then return false, L.MAIL_NOT_EMPTY end
    if hasMoney() ~= false then return false, L.MAIL_MONEY end
    local readable, cursor = R.Try(GetCursorInfo)
    if not readable or cursor ~= nil then return false, L.MAIL_CURSOR end

    local counts, order = totals(letter)
    local picks, limit, partial = {}, maxAttachments(), false
    for _, id in ipairs(order) do
        for _, pick in ipairs(ns.MailModel.Pick(stacks, id, counts[id]) or {}) do
            if #picks < limit then picks[#picks + 1] = pick else partial = true end
        end
    end
    if #picks == 0 then return false, L.MAIL_CHANGED end
    SendMailNameEditBox:SetText(address)
    SendMailSubjectEditBox:SetText(L.MAIL_SUBJECT)
    local planned, failed = {}, false
    for index, pick in ipairs(picks) do
        if attach(pick, index) then
            planned[pick.item] = (planned[pick.item] or 0) + pick.count
        else
            failed = true
            break
        end
    end
    verifyLater(planned, name)
    if failed then return false, L.MAIL_ATTACH_FAILED:format(name) end
    return true, (partial and L.MAIL_READY_PARTIAL or L.MAIL_READY):format(name)
end

function Mail.SetNever(item, value)
    local db = store()
    if not db then return end
    db.mail.never[item] = value and true or nil
    if value then db.mail.always[item] = nil end
    changed()
end

function Mail.SetAlways(item, key)
    local db = store()
    if not db then return end
    db.mail.always[item] = key
    if key then db.mail.never[item] = nil end
    changed()
end

function Mail.Bank()
    local db = store()
    return db and db.mail.bank and db.characters[db.mail.bank] and db.mail.bank or nil
end

function Mail.SetBank(key)
    local db = store()
    if db then db.mail.bank = key; changed() end
end

-- Steps through "none" and every captured character.
function Mail.NextBank()
    local db = store()
    if not db then return end
    local keys, bank = ns.CraftStore.List(db), Mail.Bank()
    local following = keys[1]
    for index, key in ipairs(keys) do if key == bank then following = keys[index + 1] end end
    Mail.SetBank(following)
end

function Mail.HasRule(item)
    local db = store()
    return db and (db.mail.never[item] or db.mail.always[item]) ~= nil
end

-- What leaves for an own character is its mail from now on, so the next list does not
-- ask for the same material again.
local function onSend(recipient)
    outgoing = nil
    local db = store()
    recipient = text(recipient)
    if not db or not recipient then return end
    for key in pairs(db.characters) do
        local address = Mail.Address(key)
        if address and address:lower() == recipient:lower() then
            local counts = attached()
            if counts and next(counts) then outgoing = {key = key, counts = counts} end
            return
        end
    end
end

local function onSent()
    local db, sent = store(), outgoing
    outgoing = nil
    local character = db and sent and db.characters[sent.key]
    if not character then return end
    for id, count in pairs(sent.counts) do character.items.mail[id] = (character.items.mail[id] or 0) + count end
    changed()
end

local function setOpen(value)
    if open == value then return end
    open = value
    changed()
end

function Mail.Init()
    if frame then return end
    frame = CreateFrame("Frame")
    for _, event in ipairs({"MAIL_SHOW", "MAIL_CLOSED", "MAIL_SEND_SUCCESS", "MAIL_FAILED",
        "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE"}) do
        pcall(frame.RegisterEvent, frame, event)
    end
    frame:SetScript("OnEvent", function(_, event, kind)
        ns.Modules.Call("mail:event", function()
            if event == "MAIL_SHOW" then setOpen(true)
            elseif event == "MAIL_CLOSED" then setOpen(false)
            elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
                if ns.Crafting.IsMailbox(kind) then setOpen(true) end
            elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
                if ns.Crafting.IsMailbox(kind) then setOpen(false) end
            elseif event == "MAIL_SEND_SUCCESS" then
                if ns.MailView then ns.MailView.ClearStatus() end
                onSent()
            else outgoing = nil end
        end)
    end)
    -- Newer clients may announce the mailbox through another event; the window itself is certain.
    if MailFrame and type(MailFrame.HookScript) == "function" then
        MailFrame:HookScript("OnShow", function() ns.Modules.Call("mail:show", setOpen, true) end)
        MailFrame:HookScript("OnHide", function() ns.Modules.Call("mail:hide", setOpen, false) end)
    end
    if type(hooksecurefunc) == "function" and type(SendMail) == "function" then
        hooksecurefunc("SendMail", function(recipient) ns.Modules.Call("mail:send", onSend, recipient) end)
    end
    if ns.Crafting then ns.Crafting.OnChange(function() if open then changed() end end) end
    if ns.MailView then ns.MailView.Init() end
end
