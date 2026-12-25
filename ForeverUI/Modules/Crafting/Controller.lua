local _, ns = ...
local R = ns.Read

-- Captures the current character (professions, recipes, gear, bags, bank, mail)
-- into ForeverUIAltsDB. Runs regardless of comfort.crafting so that data is
-- complete when the module is switched on later.
local Crafting = {}
ns.Crafting = Crafting

local PROFESSIONS = {}
for _, name in ipairs({
    "Alchemy", "Blacksmithing", "Enchanting", "Engineering", "Leatherworking", "Tailoring",
    "Mining", "Herbalism", "Skinning", "Cooking", "First Aid", "Fishing",
    "Alchemie", "Schmiedekunst", "Verzauberkunst", "Ingenieurskunst", "Lederverarbeitung",
    "Schneiderei", "Bergbau", "Kräuterkunde", "Kürschnerei", "Kochkunst", "Erste Hilfe", "Angeln",
}) do PROFESSIONS[name] = true end

local DEBOUNCE = 0.5
local DEFAULT_MAIL_ATTACHMENTS = 16
local MAIL_WAIT, MAIL_TRIES = 1.5, 4
local frame, pending, bankOpen, mailOpening = nil, false, false, nil
local listeners = {}

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

local function text(value)
    if type(value) ~= "string" or secret(value) then return nil end
    return value
end

-- Calls fn and returns all its results in a table, or nil on error or missing function.
local function results(fn, ...)
    if type(fn) ~= "function" then return nil end
    local packed = {pcall(fn, ...)}
    if not packed[1] then return nil end
    table.remove(packed, 1)
    return packed
end

local function first(fn, ...)
    local packed = results(fn, ...)
    return packed and packed[1]
end

local function itemID(link)
    link = text(link)
    return link and tonumber(link:match("item:(%d+)")) or nil
end

local function now()
    return R.Number(R.Call(time))
end

local function database()
    local db = ForeverUIAltsDB
    if type(db) == "table" and type(db.characters) == "table" then return db end
    return nil
end

function Crafting.CurrentKey()
    local name = text(R.Call(UnitName, "player"))
    if not name or name == "" then return nil end
    return ns.CraftStore.Key(name, text(R.Call(GetRealmName)))
end

-- Returns the stored table of the current character, or nil without a database or name.
local function current()
    local db, key = database(), Crafting.CurrentKey()
    if not db or not key then return nil end
    return ns.CraftStore.Character(db, key)
end

local function notify()
    for _, listener in ipairs(listeners) do
        ns.Modules.Call("crafting:listener", listener)
    end
end

function Crafting.OnChange(fn)
    if type(fn) == "function" then listeners[#listeners + 1] = fn end
end

local function detectSpec(class)
    local specs = ns.CraftWeights.Specs[class]
    if not specs then return nil end
    local index = R.Number(R.Call(GetSpecialization))
    if index and specs.tabs[index] then return specs.tabs[index] end
    local tabs = R.Number(R.Call(GetNumTalentTabs))
    if not tabs then return nil end
    local best, bestPoints = nil, 0
    for tab = 1, tabs do
        local info = results(GetTalentTabInfo, tab)
        local points = info and R.Number(info[3])
        if points and points > bestPoints then best, bestPoints = tab, points end
    end
    return best and specs.tabs[best] or nil
end
Crafting.DetectSpec = detectSpec

local function addProfession(found, name, skill, max)
    name = text(name)
    skill, max = R.Number(skill), R.Number(max)
    if name and PROFESSIONS[name] and skill and max then found[name] = {skill = skill, max = max} end
end

-- Modern clients (the Forever client among them) have GetProfessions instead of skill lines.
local function readModernProfessions()
    local packed = {pcall(GetProfessions)}
    if not packed[1] then return nil end
    -- Right after login the list can still be empty; never overwrite stored professions with that.
    local any = false
    for slot = 2, 6 do if R.Number(packed[slot]) then any = true end end
    if not any then return nil end
    local found = {}
    -- prof1, prof2, archaeology, fishing, cooking; empty slots are nil.
    for slot = 2, 6 do
        local index = R.Number(packed[slot])
        if index then
            local info = results(GetProfessionInfo, index)
            if not info then return nil end
            addProfession(found, info[1], info[3], info[4])
        end
    end
    return found
end

local function readProfessions()
    if type(GetProfessions) == "function" and type(GetProfessionInfo) == "function" then
        return readModernProfessions()
    end
    local count = R.Number(R.Call(GetNumSkillLines))
    if not count then return nil end
    local found = {}
    for line = 1, count do
        local info = results(GetSkillLineInfo, line)
        if info and info[2] ~= true then addProfession(found, info[1], info[4], info[7]) end
    end
    return found
end

local function readEquipped(previous)
    local equipped = {}
    previous = type(previous) == "table" and previous or {}
    for slot = 1, 19 do
        -- The link keeps random-suffix stats; the id alone would lose them.
        local linkOK, linkValue = R.Try(GetInventoryItemLink, "player", slot)
        local idOK, idValue = R.Try(GetInventoryItemID, "player", slot)
        if not linkOK or secret(linkValue) or not idOK or secret(idValue) then
            if previous[slot] ~= nil then equipped[slot] = previous[slot] end
        else
            local link = text(linkValue)
            if link and itemID(link) then
                equipped[slot] = link
            else
                local id = R.Number(idValue)
                if id then equipped[slot] = id end
            end
        end
    end
    return equipped
end

local function bagInventorySlot(bag)
    local api = C_Container and C_Container.ContainerIDToInventoryID
    return R.Number(R.Call(api, bag)) or 19 + bag
end

local bagFamilyUnknown = false

-- A bag whose item data is not loaded yet gets no family (nil), never a guess.
local function readBags()
    local bags = {}
    bagFamilyUnknown = false
    for bag = 1, 4 do
        local id = R.Number(R.Call(GetInventoryItemID, "player", bagInventorySlot(bag)))
        if id then
            local slots = R.Number(R.Call(C_Container and C_Container.GetContainerNumSlots, bag))
            if slots then
                local info = ns.CraftItems and ns.CraftItems.Info(id)
                local family = info and info.bagFamily or nil
                if not family then bagFamilyUnknown = true end
                bags[#bags + 1] = {item = id, slots = slots, family = family}
            end
        end
    end
    return bags
end

function Crafting.ScanCharacter()
    local character = current()
    if not character then return end
    local class = results(UnitClass, "player")
    class = class and text(class[2])
    if class then character.class = class end
    local level = R.Number(R.Call(UnitLevel, "player"))
    if level then character.level = level end
    local faction = text(R.Call(UnitFactionGroup, "player"))
    if faction then character.faction = faction end
    -- Forever returns the surname second; false says that the client names none.
    local names = results(UnitName, "player")
    if names and not secret(names[2]) then character.surname = text(names[2]) or false end
    character.spec = class and detectSpec(class) or nil
    local professions = readProfessions()
    if professions then character.professions = professions end
    character.equipped = readEquipped(character.equipped)
    character.bags = readBags()
    character.scanned.character = now()
    notify()
end

local function bagIndex(name)
    return R.Number(Enum and Enum.BagIndex and Enum.BagIndex[name])
end

-- Bag containers of the character; modern clients have a reagent bag behind the four bags.
function Crafting.BagContainers()
    local containers = {0, 1, 2, 3, 4}
    containers[#containers + 1] = bagIndex("ReagentBag")
    return containers
end

-- Containers of the bank tabs (the Forever client has nine), or nil on clients without tabs.
local function bankTabs()
    local tabs = {}
    while bagIndex("CharacterBankTab_" .. #tabs + 1) do tabs[#tabs + 1] = bagIndex("CharacterBankTab_" .. #tabs + 1) end
    return #tabs > 0 and tabs or nil
end

-- Counts item stacks of the given containers; nil if any container cannot be read.
local function countContainers(containers)
    local api = C_Container
    if not api then return nil end
    local counts = {}
    for _, bag in ipairs(containers) do
        local slots = R.Number(R.Call(api.GetContainerNumSlots, bag))
        if not slots then return nil end
        for slot = 1, slots do
            local ok, info = R.Try(api.GetContainerItemInfo, bag, slot)
            if not ok then return nil end
            if type(info) == "table" then
                local id, stack = R.Number(info.itemID), R.Number(info.stackCount)
                if id and not stack then return nil end
                if id then counts[id] = (counts[id] or 0) + stack end
            end
        end
    end
    return counts
end

function Crafting.ScanBags()
    local character = current()
    if not character then return end
    character.bags = readBags()
    local counts = countContainers(Crafting.BagContainers())
    if not counts then return end
    character.items.bags = counts
    character.scanned.bags = now()
    notify()
end

function Crafting.ScanBank()
    if not bankOpen then return end
    local character = current()
    if not character then return end
    local containers = bankTabs()
    local tabs = containers ~= nil
    if tabs then
        -- The first tab always has slots; without them the bank has not arrived yet.
        local slots = R.Number(R.Call(C_Container and C_Container.GetContainerNumSlots, containers[1]))
        if not slots or slots == 0 then return end
    else
        containers = {-1}
        for bag = 5, 4 + (R.Number(NUM_BANKBAGSLOTS) or 0) do containers[#containers + 1] = bag end
    end
    local counts = countContainers(containers)
    if not counts then return end
    character.bankTabs = tabs or nil
    character.items.bank = counts
    character.scanned.bank = now()
    notify()
end

-- Earliest expiry of a letter that would lose something, or nil when there is none or a
-- letter cannot be read. COD letters go back to the sender and are not counted.
local function mailExpiry(inbox, stamp)
    if not stamp then return nil end
    local earliest
    for mail = 1, inbox do
        local info = results(GetInboxHeaderInfo, mail)
        if not info then return nil end
        local money, cod, days, items = R.Number(info[5]), R.Number(info[6]), R.Number(info[7]), R.Number(info[8])
        if ((items or 0) > 0 or (money or 0) > 0) and (cod or 0) == 0 then
            if not days then return nil end
            local expires = stamp + math.floor(days * 86400)
            if not earliest or expires < earliest then earliest = expires end
        end
    end
    return earliest
end

-- Stores the inbox and returns true; anything unreadable leaves the old state alone.
function Crafting.ScanMail()
    local character = current()
    if not character then return end
    if type(GetInboxNumItems) ~= "function" or type(GetInboxItemLink) ~= "function"
        or type(GetInboxItem) ~= "function" then return end
    local inbox = R.Number(R.Call(GetInboxNumItems))
    if not inbox then return end
    local attachments = R.Number(ATTACHMENTS_MAX_RECEIVE) or DEFAULT_MAIL_ATTACHMENTS
    local counts = {}
    for mail = 1, inbox do
        for attachment = 1, attachments do
            local ok, link = R.Try(GetInboxItemLink, mail, attachment)
            if not ok then return end
            -- An attachment can arrive before its link; skipping it would store too little.
            local info = results(GetInboxItem, mail, attachment)
            if link == nil and info and (info[1] ~= nil or info[2] ~= nil) then return end
            if link ~= nil then
                local id = itemID(link)
                if not id then return end
                if not info then return end
                -- Retail returns the item id second and the count fourth; classic has the count third.
                local count = R.Number(info[2]) == id and R.Number(info[4]) or R.Number(info[3])
                if not count then return end
                counts[id] = (counts[id] or 0) + count
            end
        end
    end
    character.items.mail = counts
    character.mailExpires = mailExpiry(inbox, now())
    character.scanned.mail = now()
    notify()
    return true
end

local WINDOWS = {
    trade = {
        line = "GetTradeSkillLine", count = "GetNumTradeSkills", info = "GetTradeSkillInfo",
        item = "GetTradeSkillItemLink", made = "GetTradeSkillNumMade", reagents = "GetTradeSkillNumReagents",
        reagent = "GetTradeSkillReagentInfo", reagentLink = "GetTradeSkillReagentItemLink", kind = 2, expanded = 4,
    },
    craft = {
        line = "GetCraftDisplaySkillLine", count = "GetNumCrafts", info = "GetCraftInfo",
        item = "GetCraftItemLink", made = "GetCraftNumMade", reagents = "GetCraftNumReagents",
        reagent = "GetCraftReagentInfo", reagentLink = "GetCraftReagentItemLink", kind = 3, expanded = 5,
    },
}

local function api(name)
    local fn = _G[name]
    if type(fn) == "function" then return fn end
    return nil
end

-- Returns the recipe list of one open profession window, or nil if it cannot be read completely.
local function readList(window)
    local count = R.Number(R.Call(api(window.count)))
    if not count then return nil end
    local list = {}
    for index = 1, count do
        local info = results(api(window.info), index)
        if not info then return nil end
        local kind = text(info[window.kind])
        -- Rows below a collapsed header are not listed, so the list would be incomplete.
        local expanded = info[window.expanded]
        if secret(expanded) then return nil end
        if kind == "header" and (not expanded or expanded == 0) then return nil end
        if kind ~= "header" and kind ~= "subheader" then
            local recipeID = itemID(R.Call(api(window.item), index))
            -- Recipes without an item link (enchantments) are skipped.
            if recipeID then
                local made = 1
                local numMade = results(api(window.made), index)
                if numMade then made = math.min(R.Number(numMade[1]) or 1, R.Number(numMade[2]) or 1) end
                local reagentCount = R.Number(R.Call(api(window.reagents), index))
                if not reagentCount then return nil end
                local reagents = {}
                for reagent = 1, reagentCount do
                    local reagentInfo = results(api(window.reagent), index, reagent)
                    local id = itemID(R.Call(api(window.reagentLink), index, reagent))
                    local needed = reagentInfo and R.Number(reagentInfo[3])
                    if not id or not needed then return nil end
                    reagents[#reagents + 1] = {item = id, count = needed}
                end
                list[#list + 1] = {item = recipeID, made = made, reagents = reagents}
            end
        end
    end
    return list
end

local function scanWindow(character, window)
    local line = results(api(window.line))
    local name = line and text(line[1])
    if not name or name == "UNKNOWN" or name == "" then return false end
    local list = readList(window)
    if not list then return false end
    local previous = character.professions[name]
    character.recipes[name] = {
        skill = R.Number(line[2]) or previous and previous.skill, scannedAt = now(), list = list,
    }
    return true
end

local function tradeSkillUI(name)
    local fn = C_TradeSkillUI and C_TradeSkillUI[name]
    if type(fn) == "function" then return fn end
    return nil
end

local function modernTradeSkills()
    return tradeSkillUI("GetAllRecipeIDs") ~= nil and tradeSkillUI("GetRecipeSchematic") ~= nil
        and tradeSkillUI("GetRecipeInfo") ~= nil and tradeSkillUI("GetBaseProfessionInfo") ~= nil
end

local function basicReagentType()
    local types = Enum and Enum.CraftingReagentType
    return types and R.Number(types.Basic) or 1
end

-- Reads one recipe through C_TradeSkillUI. Returns false when the recipe is skipped
-- (not learned, no item such as enchantments) and nil when it cannot be read.
local function readModernRecipe(recipeID)
    local info = first(tradeSkillUI("GetRecipeInfo"), recipeID)
    if type(info) ~= "table" then return nil end
    if secret(info.learned) then return nil end
    if info.learned ~= true then return false end
    local schematic = first(tradeSkillUI("GetRecipeSchematic"), recipeID, false)
    if type(schematic) ~= "table" then return nil end
    local item = R.Number(schematic.outputItemID)
    if not item then
        -- No item: an enchantment. Keep it if its slot and stat can be read.
        local description = first(tradeSkillUI("GetRecipeDescription"), recipeID, {})
        local enchant = ns.CraftRules and ns.CraftRules.ParseEnchant(text(info.name), text(description),
            ns.L and ns.L.CRAFT_STATS, ns.L and ns.L.CRAFT_ENCHANT_WORDS)
        if enchant then
            enchant.recipe, enchant.name = recipeID, text(info.name)
            return false, enchant
        end
        return false
    end
    local made = math.min(R.Number(schematic.quantityMin) or 1, R.Number(schematic.quantityMax) or 1)
    local reagents, basic = {}, basicReagentType()
    for _, slot in ipairs(type(schematic.reagentSlotSchematics) == "table" and schematic.reagentSlotSchematics or {}) do
        -- Only basic reagents are needed; optional and finishing reagents are not.
        if type(slot) == "table" and R.Number(slot.reagentType) == basic then
            local choice = type(slot.reagents) == "table" and slot.reagents[1]
            local id = type(choice) == "table" and R.Number(choice.itemID)
            local count = R.Number(slot.quantityRequired)
            if not id or not count then return nil end
            reagents[#reagents + 1] = {item = id, count = count}
        end
    end
    return {item = item, made = made, reagents = reagents}
end

-- Another player's linked or guild profession, or an NPC crafting order, is not ours.
local function foreignTradeSkill()
    for _, name in ipairs({"IsTradeSkillLinked", "IsTradeSkillGuild", "IsNPCCrafting"}) do
        if first(tradeSkillUI(name)) then return true end
    end
    return false
end

local function scanModern(character)
    if foreignTradeSkill() then return false end
    local base = first(tradeSkillUI("GetBaseProfessionInfo"))
    local child = first(tradeSkillUI("GetChildProfessionInfo"))
    local name = type(base) == "table" and text(base.professionName)
    if not name or name == "" then return false end
    local ids = first(tradeSkillUI("GetAllRecipeIDs"))
    -- An empty list means the window is not loaded yet; never overwrite with it.
    if type(ids) ~= "table" or #ids == 0 then return false end
    local list, enchants = {}, {}
    for _, recipeID in ipairs(ids) do
        local recipe, enchant = readModernRecipe(recipeID)
        if recipe == nil then return false end
        if recipe then list[#list + 1] = recipe end
        if enchant then enchants[#enchants + 1] = enchant end
    end
    -- Every profession window ends up here; only Enchanting may empty the stored enchants.
    if #enchants > 0 or ns.CraftRules.Enchanting[name] then character.enchants = enchants end
    local previous = character.professions[name]
    local skill = type(child) == "table" and R.Number(child.skillLevel)
    if not skill or skill == 0 then skill = R.Number(base.skillLevel) end
    if not skill or skill == 0 then skill = previous and previous.skill end
    character.recipes[name] = {skill = skill, scannedAt = now(), list = list}
    -- The open window names the profession exactly as the recipes are stored, so the
    -- coverage overview finds it even if GetProfessions spelled it differently or was empty.
    local max = type(child) == "table" and R.Number(child.maxSkillLevel)
    if not max or max == 0 then max = R.Number(base.maxSkillLevel) end
    if not max or max == 0 then max = previous and previous.max end
    if skill then character.professions[name] = {skill = skill, max = max or skill} end
    return true
end

-- kind is "trade" or "craft" (the window whose event fired); nil scans both.
-- A closed window must never overwrite its stored list with an empty one.
function Crafting.ScanRecipes(kind)
    local character = current()
    if not character then return end
    if modernTradeSkills() then
        if kind ~= "craft" and scanModern(character) then notify() end
        return
    end
    local changed = false
    for _, key in ipairs({"trade", "craft"}) do
        if (kind == nil or kind == key) and scanWindow(character, WINDOWS[key]) then changed = true end
    end
    if changed then notify() end
end

local recipesWanted = {}

local function scanRecipesLater(kind)
    local queued = next(recipesWanted) ~= nil
    recipesWanted[kind] = true
    if queued then return end
    local function run()
        local wanted = recipesWanted
        recipesWanted = {}
        for _, name in ipairs({"trade", "craft"}) do
            if wanted[name] then Crafting.ScanRecipes(name) end
        end
    end
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(DEBOUNCE, function() ns.Modules.Call("crafting:recipes", run) end)
    else
        run()
    end
end

local function scanBagsLater()
    if pending then return end
    pending = true
    local function run()
        pending = false
        Crafting.ScanBags()
        if bankOpen then Crafting.ScanBank() end
    end
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(DEBOUNCE, function() ns.Modules.Call("crafting:bags", run) end)
    else
        run()
    end
end

-- Reads the inbox a moment after the mailbox opened: an empty one may bring no update event,
-- and right at the start the list can still be on its way. Unreadable letters are tried again.
local function scanMailLater(opening, tries)
    if not C_Timer or type(C_Timer.After) ~= "function" then return end
    C_Timer.After(MAIL_WAIT, function()
        ns.Modules.Call("crafting:mail", function()
            if opening == mailOpening and not Crafting.ScanMail() and tries > 1 then scanMailLater(opening, tries - 1) end
        end)
    end)
end

local function setMailbox(open)
    -- Every opening has its own mark, so that timers of an earlier one end.
    mailOpening = open and {} or nil
    if open then scanMailLater(mailOpening, MAIL_TRIES) end
end

-- True when an interaction event is about the mailbox. On the Forever client these events
-- are the reliable word on it; MAIL_SHOW and MAIL_CLOSED may be missing.
function Crafting.IsMailbox(kind)
    local mailbox = R.Number(Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.MailInfo)
    return mailbox ~= nil and R.Number(kind) == mailbox
end

local HANDLERS = {
    PLAYER_LOGIN = "ScanCharacter", PLAYER_LEVEL_UP = "ScanCharacter", SKILL_LINES_CHANGED = "ScanCharacter",
    CHARACTER_POINTS_CHANGED = "ScanCharacter", PLAYER_EQUIPMENT_CHANGED = "ScanCharacter",
    BANKFRAME_OPENED = "ScanBank", PLAYERBANKSLOTS_CHANGED = "ScanBank",
    MAIL_INBOX_UPDATE = "ScanMail",
}

local function onEvent(_, event, kind)
    if event == "BAG_UPDATE" then
        scanBagsLater()
    elseif event == "TRADE_SKILL_UPDATE" or event == "TRADE_SKILL_LIST_UPDATE"
        or event == "TRADE_SKILL_DATA_SOURCE_CHANGED" then
        scanRecipesLater("trade")
    elseif event == "CRAFT_UPDATE" then
        scanRecipesLater("craft")
    elseif event == "TRADE_SKILL_SHOW" then
        Crafting.ScanRecipes("trade")
    elseif event == "CRAFT_SHOW" then
        Crafting.ScanRecipes("craft")
    elseif event == "BANKFRAME_OPENED" then
        bankOpen = true
        Crafting.ScanBank()
        -- Tabs can arrive a moment after the window.
        scanBagsLater()
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        if bagFamilyUnknown then scanBagsLater() end
    elseif event == "MAIL_SHOW" or event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
        if (event == "MAIL_SHOW" or Crafting.IsMailbox(kind)) and not mailOpening then setMailbox(true) end
    elseif event == "MAIL_CLOSED" or event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
        if event == "MAIL_CLOSED" or Crafting.IsMailbox(kind) then setMailbox(false) end
    elseif event == "BANKFRAME_CLOSED" then
        bankOpen = false
    elseif HANDLERS[event] then
        Crafting[HANDLERS[event]]()
    end
end

-- Earlier versions looked for the bank in the wrong containers on clients with bank tabs,
-- so what they stored says nothing about the bank.
local function dropOldBankScans()
    local db = database()
    if not db or not bankTabs() then return end
    for _, character in pairs(db.characters) do
        if not character.bankTabs then character.items.bank, character.scanned.bank = {}, nil end
    end
end

function Crafting.Init()
    if frame then return end
    dropOldBankScans()
    frame = CreateFrame("Frame")
    local events = {"BAG_UPDATE", "BANKFRAME_CLOSED", "GET_ITEM_INFO_RECEIVED", "MAIL_SHOW", "MAIL_CLOSED",
        "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE"}
    events[#events + 1] = "TRADE_SKILL_UPDATE"
    events[#events + 1] = "CRAFT_UPDATE"
    events[#events + 1] = "TRADE_SKILL_SHOW"
    events[#events + 1] = "CRAFT_SHOW"
    events[#events + 1] = "TRADE_SKILL_LIST_UPDATE"
    events[#events + 1] = "TRADE_SKILL_DATA_SOURCE_CHANGED"
    for event in pairs(HANDLERS) do events[#events + 1] = event end
    for _, event in ipairs(events) do pcall(frame.RegisterEvent, frame, event) end
    frame:SetScript("OnEvent", function(...) ns.Modules.Call("crafting:event", onEvent, ...) end)
    Crafting.ScanCharacter()
    Crafting.ScanBags()
end
