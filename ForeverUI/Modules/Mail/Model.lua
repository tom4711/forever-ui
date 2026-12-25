local _, ns = ...

-- Decides which items in the bags should go to which own character, and why.
-- Pure logic, no WoW API. Whatever is unknown stays in the bags.
local M = {}
ns.MailModel = M

local SOON_LEVELS = 5
local CONSUMABLE, CONTAINER, WEAPON, GEM, ARMOR = 0, 1, 2, 3, 4
local PROJECTILE, TRADE_GOODS, RECIPE, QUIVER = 6, 7, 9, 11
local UNCOMMON = 2
local ENCHANTING_GOODS = 12

-- Client names of the professions, German and English, under one id.
local PROFESSIONS = {
    ALCHEMY = {"Alchemy", "Alchemie"}, SMITHING = {"Blacksmithing", "Schmiedekunst"},
    ENCHANTING = {"Enchanting", "Verzauberkunst"}, ENGINEERING = {"Engineering", "Ingenieurskunst"},
    LEATHER = {"Leatherworking", "Lederverarbeitung"}, TAILORING = {"Tailoring", "Schneiderei"},
    MINING = {"Mining", "Bergbau"}, COOKING = {"Cooking", "Kochkunst"}, FIRST_AID = {"First Aid", "Erste Hilfe"},
    FISHING = {"Fishing", "Angeln"}, HERBALISM = {"Herbalism", "Kräuterkunde"}, SKINNING = {"Skinning", "Kürschnerei"},
}
local PROFESSION_ID = {}
for id, names in pairs(PROFESSIONS) do
    for _, name in ipairs(names) do PROFESSION_ID[name] = id end
end
-- Gathering professions have no recipes that use material.
local NO_RECIPES = {FIRST_AID = true, FISHING = true, HERBALISM = true, SKINNING = true}
local SECONDARY = {COOKING = true, FIRST_AID = true, FISHING = true}

-- Which professions can use a kind of trade goods; a kind not listed could suit any.
local GOODS = {
    [1] = {ENGINEERING = true}, [2] = {ENGINEERING = true}, [3] = {ENGINEERING = true}, [5] = {TAILORING = true},
    [6] = {LEATHER = true}, [7] = {SMITHING = true, ENGINEERING = true, MINING = true},
    [8] = {COOKING = true}, [9] = {ALCHEMY = true}, [ENCHANTING_GOODS] = {ENCHANTING = true},
}
-- Recipe books by item subclass.
local RECIPES = {[1] = "LEATHER", [2] = "TAILORING", [3] = "ENGINEERING", [4] = "SMITHING", [5] = "COOKING",
    [6] = "ALCHEMY", [7] = "FIRST_AID", [8] = "ENCHANTING", [9] = "FISHING"}

-- Tools a profession needs in the bags. They are not soulbound, so nothing else protects them.
local TOOLS = {
    [7005] = true, -- Skinning Knife
    [2901] = true, -- Mining Pick
    [5956] = true, -- Blacksmith Hammer
    [6219] = true, -- Arclight Spanner
    [6256] = true, -- Fishing Pole
    [6218] = true, -- Runed Copper Rod
    [6339] = true, -- Runed Silver Rod
    [11130] = true, -- Runed Golden Rod
    [11145] = true, -- Runed Truesilver Rod
    [16207] = true, -- Runed Arcanite Rod
}

local function sortedKeys(t)
    local keys = {}
    for key in pairs(t or {}) do keys[#keys + 1] = key end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    return keys
end

local function realm(key) return tostring(key):match("%-(.*)$") end

-- Own captured characters the current one can write to.
local function recipients(input)
    local allowed, me = {}, input.characters[input.current] or {}
    for key, character in pairs(input.characters) do
        local otherFaction = me.faction and character.faction and me.faction ~= character.faction
        if key ~= input.current and realm(key) == realm(input.current) and not otherFaction then allowed[key] = true end
    end
    return allowed
end

local function skillOf(character, profession)
    local known = character.professions and character.professions[profession]
    local recipes = character.recipes and character.recipes[profession]
    return tonumber(known and known.skill) or tonumber(recipes and recipes.skill) or 0
end

local function captured(character, profession)
    local recipes = character.recipes and character.recipes[profession]
    return type(recipes) == "table" and type(recipes.list) == "table"
end

-- users[item] = {{key, profession, skill, secondary}, ...} from every captured recipe.
local function usersByItem(characters)
    local users = {}
    for _, key in ipairs(sortedKeys(characters)) do
        local character = characters[key]
        for _, profession in ipairs(sortedKeys(character.recipes)) do
            local seen = {}
            for _, recipe in ipairs(character.recipes[profession].list or {}) do
                for _, reagent in ipairs(recipe.reagents or {}) do
                    if not seen[reagent.item] then
                        seen[reagent.item] = true
                        users[reagent.item] = users[reagent.item] or {}
                        table.insert(users[reagent.item], {key = key, profession = profession,
                            skill = skillOf(character, profession), secondary = SECONDARY[PROFESSION_ID[profession]] == true})
                    end
                end
            end
        end
    end
    return users
end

local function knows(character, wanted)
    for _, source in ipairs({character.professions or {}, character.recipes or {}}) do
        for _, name in ipairs(sortedKeys(source)) do
            if PROFESSION_ID[name] == wanted then return name end
        end
    end
end

local function better(a, b)
    if a.secondary ~= b.secondary then return b.secondary end
    if a.skill ~= b.skill then return a.skill > b.skill end
    return a.key < b.key
end

-- Who disenchants: the best enchanter among the recipients and the current character.
local function enchanter(characters, allowed, current)
    local best
    for _, key in ipairs(sortedKeys(characters)) do
        local name = (allowed[key] or key == current) and knows(characters[key], "ENCHANTING")
        local skill = name and skillOf(characters[key], name)
        if name and (not best or skill > best.skill) then best = {key = key, skill = skill} end
    end
    return best and best.key
end

-- Everyone who can use the material: captured recipes, and for enchanting goods whoever
-- knows enchanting, because enchantments are not captured with their reagents.
local function usersOf(id, item, characters, users)
    local list = {}
    for _, user in ipairs(users[id] or {}) do list[#list + 1] = user end
    local wanted = item.classID == TRADE_GOODS and item.subclassID == ENCHANTING_GOODS and "ENCHANTING"
        or item.classID == RECIPE and RECIPES[item.subclassID]
    if wanted then
        for _, key in ipairs(sortedKeys(characters)) do
            local name = knows(characters[key], wanted)
            if name then
                list[#list + 1] = {key = key, profession = name, skill = skillOf(characters[key], name), secondary = false}
            end
        end
    end
    table.sort(list, better)
    return list
end

-- A profession that might use the item but whose recipes were never captured.
local function uncaptured(character, item)
    if item.classID ~= TRADE_GOODS then return nil end
    local possible = GOODS[item.subclassID]
    for _, name in ipairs(sortedKeys(character.professions)) do
        local id = PROFESSION_ID[name]
        if id and not NO_RECIPES[id] and (not possible or possible[id]) and not captured(character, name) then return name end
    end
end

-- How much better the item is for a character: "now", "soon" or nil, and the gain.
-- The third value is true while equipped items are still loading.
local function wearable(item, character, info)
    local Rules = ns.CraftRules
    local level = tonumber(character.level)
    local minLevel = item.minLevel or 0
    if not level or minLevel > level + SOON_LEVELS then return nil end
    local who = {}
    for key, value in pairs(character) do who[key] = value end
    who.level = math.max(level, minLevel)
    local when = minLevel <= level and "now" or "soon"
    local equipped = character.equipped or {}
    local ranged = equipped[18] and info(equipped[18])
    who.rangedSubclass = ranged and ranged.subclass or nil
    if item.kind == "bag" then
        local slots = Rules.BagUpgrade(item, who)
        if slots then return when, slots end
        return nil
    end
    for _, slot in ipairs(Rules.SlotsFor(item.slot, character.class)) do
        if equipped[slot] and not info(equipped[slot]) then return nil, nil, true end
    end
    local gain = Rules.Upgrade(item, who, function(slot) return equipped[slot] and info(equipped[slot]) or nil end)
    if gain then return when, gain.score - gain.old end
end

local function isGear(item) return item.kind == "armor" or item.kind == "weapon" or item.kind == "bag" end

-- Never leaves the bags, whatever the rules say.
local function banned(stack, item)
    return stack.bound ~= false or stack.locked == true or item.bind == "pickup" or item.quest
        or (stack.quality or item.quality) == nil or (stack.quality or item.quality) == 0
end

-- Stays unless a fixed recipient is set for it.
local function kept(id, item, input)
    return item.classID == PROJECTILE or item.classID == QUIVER or TOOLS[id] or (input.reagents or {})[id]
        or ns.CraftMaterials.Vendor[id]
end

-- input: current, characters, stacks ({bag, slot, item, link, count, bound, quality, locked}), lists
-- ({[key] = CraftList result}), info, rules ({never, always, bank}), reagents (set of item ids),
-- disenchant (true sends green gear to the enchanter unless selling is better), price (item id -> copper, number listed).
function M.Plan(input)
    local info, characters, current = input.info, input.characters, input.current
    local rules = input.rules or {}
    local never, always = rules.never or {}, rules.always or {}
    local me = characters[current]
    local result = {letters = {}, holds = {}, kept = {}, loading = 0}
    if type(me) ~= "table" then return result end
    local allowed, users = recipients(input), usersByItem(characters)
    local disenchanter = input.disenchant and enchanter(characters, allowed, current)

    -- One stock per item; equipment with a random suffix keeps its link.
    local stock, order, loading = {}, {}, {}
    for _, stack in ipairs(input.stacks or {}) do
        local item = info(stack.item)
        if not item then
            loading[stack.item] = true
        elseif not banned(stack, item) then
            local entry = stock[stack.item]
            if not entry then
                entry = {id = stack.item, item = isGear(item) and stack.link and info(stack.link) or item, count = 0}
                stock[stack.item] = entry
                order[#order + 1] = entry
            end
            entry.count = entry.count + stack.count
        end
    end
    table.sort(order, function(a, b)
        if a.item.name ~= b.item.name then return a.item.name < b.item.name end
        return a.id < b.id
    end)

    local letters = {}
    local function send(entry, to, count, reason)
        count = math.min(count, entry.count)
        if count <= 0 then return end
        entry.count = entry.count - count
        local letter = letters[to]
        if not letter then
            letter = {to = to, items = {}}
            letters[to] = letter
            result.letters[#result.letters + 1] = letter
        end
        for _, row in ipairs(letter.items) do
            if row.item == entry.id and row.reason.kind == reason.kind and row.reason.craft == reason.craft then
                row.count = row.count + count
                return
            end
        end
        letter.items[#letter.items + 1] = {item = entry.id, count = count, reason = reason}
    end

    -- Rules of the player first, then what the current character keeps for itself.
    for _, entry in ipairs(order) do
        local to = always[entry.id]
        if never[entry.id] or to == current then
            result.kept[#result.kept + 1] = {item = entry.id, count = entry.count, rule = never[entry.id] and "never" or "always"}
            entry.count = 0
        elseif to and allowed[to] then
            send(entry, to, entry.count, {kind = "always"})
        elseif kept(entry.id, entry.item, input) then
            entry.count = 0
        else
            local own
            for _, user in ipairs(usersOf(entry.id, entry.item, characters, users)) do own = own or user.key == current end
            if own then
                entry.count = 0
            else
                local profession = uncaptured(me, entry.item)
                if profession then
                    result.holds[#result.holds + 1] = {item = entry.id, count = entry.count, key = current, profession = profession}
                    entry.count = 0
                end
            end
        end
    end

    -- Material for crafts on the list. A craft wanted by two recipients is served once.
    local served = {}
    for _, section in ipairs({"upgrades", "consumables"}) do
        for _, key in ipairs(sortedKeys(input.lists)) do
            for _, craft in ipairs(input.lists[key][section] or {}) do
                local id = craft.item.id .. "\0" .. craft.crafter
                local certain = craft.status.state == 1 or craft.status.state == 2
                for _, part in ipairs(craft.status.parts or {}) do certain = certain and not part.unknown end
                if certain and not served[id] then
                    served[id] = true
                    for _, share in ipairs(ns.CraftMaterials.Shares(craft.status, craft.crafter)) do
                        local entry = stock[share.item]
                        if entry and share.char == current and share.place == "bags" and allowed[share.to] then
                            send(entry, share.to, share.count, {kind = "craft", craft = craft.item.id, name = craft.item.name})
                        end
                    end
                end
            end
        end
    end

    for _, entry in ipairs(order) do
        local item = entry.item
        if entry.count > 0 then
            local user
            for _, candidate in ipairs(usersOf(entry.id, item, characters, users)) do
                if not user and allowed[candidate.key] then user = candidate end
            end
            if user then
                send(entry, user.key, entry.count, {kind = "profession", profession = user.profession})
            elseif isGear(item) then
                local mine, _, wait = wearable(item, me, info)
                local best
                for _, key in ipairs(sortedKeys(allowed)) do
                    local when, gain, pending = wearable(item, characters[key], info)
                    wait = wait or pending
                    if when and (not best or (when == "now" and best.when ~= "now")
                        or (when == best.when and gain > best.gain)) then best = {key = key, when = when, gain = gain} end
                end
                if wait then
                    loading[entry.id] = true
                    entry.count = 0
                elseif mine then
                    entry.count = 0
                elseif best then
                    send(entry, best.key, 1, {kind = "upgrade"})
                end
            elseif item.classID == CONSUMABLE then
                -- Only what this character cannot use, and only to someone it is meant for.
                if not ns.CraftRules.Consumable(item, me) then
                    for _, key in ipairs(sortedKeys(allowed)) do
                        for _, craft in ipairs(input.lists[key] and input.lists[key].consumables or {}) do
                            if craft.item.id == entry.id then send(entry, key, entry.count, {kind = "consumable"}) end
                        end
                    end
                end
                entry.count = 0
            end
        end
        local reason = {kind = "bank"}
        if entry.count > 0 and disenchanter and ns.MailDisenchant.Suits(item) then
            reason = ns.MailDisenchant.Judge(item, input.price)
            if reason.kind == "disenchant" then
                if disenchanter ~= current then send(entry, disenchanter, entry.count, reason) end
                entry.count = 0
            end
        end
        if entry.count > 0 then
            local tradeable = item.classID == TRADE_GOODS or item.classID == GEM or item.classID == RECIPE
                or item.classID == CONTAINER
                or (item.classID == WEAPON or item.classID == ARMOR) and (item.quality or 0) >= UNCOMMON
            local holder
            for _, key in ipairs(sortedKeys(allowed)) do
                local profession = uncaptured(characters[key], item)
                if profession and not holder then holder = {key = key, profession = profession} end
            end
            if tradeable and holder then
                result.holds[#result.holds + 1] = {item = entry.id, count = entry.count, key = holder.key, profession = holder.profession}
            elseif tradeable and rules.bank and allowed[rules.bank] then
                send(entry, rules.bank, entry.count, reason)
            end
        end
    end

    table.sort(result.letters, function(a, b)
        local bankA, bankB = a.to == rules.bank, b.to == rules.bank
        if bankA ~= bankB then return bankB end
        return a.to < b.to
    end)
    for _ in pairs(loading) do result.loading = result.loading + 1 end
    return result
end

-- Which stacks make up the amount: whole stacks first, the last one split.
function M.Pick(stacks, id, count)
    local own, picks = {}, {}
    for _, stack in ipairs(stacks) do
        if stack.item == id and stack.bound == false and not stack.locked then own[#own + 1] = stack end
    end
    table.sort(own, function(a, b)
        if a.count ~= b.count then return a.count > b.count end
        if a.bag ~= b.bag then return a.bag < b.bag end
        return a.slot < b.slot
    end)
    local rest, used = count, {}
    for index, stack in ipairs(own) do
        if rest > 0 and stack.count <= rest then
            used[index], rest = true, rest - stack.count
            picks[#picks + 1] = {bag = stack.bag, slot = stack.slot, item = id, count = stack.count}
        end
    end
    -- The smallest stack that still covers the rest is split.
    for index = #own, 1, -1 do
        if rest > 0 and not used[index] and own[index].count > rest then
            picks[#picks + 1] = {bag = own[index].bag, slot = own[index].slot, item = id, count = rest, split = true}
            rest = 0
        end
    end
    return rest == 0 and picks or nil
end
