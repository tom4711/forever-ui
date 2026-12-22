local _, ns = ...

-- Builds the list of things other characters can craft for one recipient:
-- upgrades, items that become wearable within a few levels, and consumables.
-- Pure logic, no WoW API; item data comes from the injected info function.
local List = {}
ns.CraftList = List

local SOON_LEVELS = 5
local keepPerSlot

local function sortedKeys(t)
    local keys = {}
    for key in pairs(t) do keys[#keys + 1] = key end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    return keys
end

local function professionOf(characters, crafter, recipe)
    local recipes = characters[crafter] and characters[crafter].recipes or {}
    for _, profession in ipairs(sortedKeys(recipes)) do
        for _, candidate in ipairs(recipes[profession].list or {}) do
            if candidate == recipe then return profession end
        end
    end
end

-- Within one state gear comes before bags; gear by score gain, bags by extra slots.
local function gainValue(entry)
    if entry.extraSlots then return entry.extraSlots end
    return entry.gain and (entry.gain.score - entry.gain.old) or 0
end

local function byUpgrade(a, b)
    if a.status.state ~= b.status.state then return a.status.state < b.status.state end
    local bagA, bagB = a.extraSlots ~= nil, b.extraSlots ~= nil
    if bagA ~= bagB then return bagB end
    local va, vb = gainValue(a), gainValue(b)
    if va ~= vb then return va > vb end
    if a.item.id ~= b.item.id then return a.item.id < b.item.id end
    return a.crafter < b.crafter
end

local function bySoon(a, b)
    local ma, mb = a.item.minLevel or 0, b.item.minLevel or 0
    if ma ~= mb then return ma < mb end
    if a.item.id ~= b.item.id then return a.item.id < b.item.id end
    return a.crafter < b.crafter
end

local function byConsumable(a, b)
    if a.status.state ~= b.status.state then return a.status.state < b.status.state end
    if a.group ~= b.group then return a.group < b.group end
    if a.item.id ~= b.item.id then return a.item.id < b.item.id end
    return a.crafter < b.crafter
end

-- One entry per item: the first (best sorted) crafter leads, the others are listed with it.
local function mergeCrafters(entries)
    local byId, merged = {}, {}
    for _, entry in ipairs(entries) do
        local lead = byId[entry.item.id]
        if lead then
            lead.others[#lead.others + 1] = {crafter = entry.crafter, profession = entry.profession,
                state = entry.status and entry.status.state}
            if entry.own then lead.own = true end
        else
            entry.others = {}
            byId[entry.item.id] = entry
            merged[#merged + 1] = entry
        end
    end
    return merged
end

local BAG_GROUP = {QUIVER = "AMMO_BAG", AMMO = "AMMO_BAG"}

local function slotGroup(entry)
    if entry.extraSlots or entry.item.kind == "bag" then
        local family = entry.item.bagFamily or "NORMAL"
        return "bag:" .. (BAG_GROUP[family] or family)
    end
    return "slot:" .. tostring(entry.item.slot)
end

-- Per slot keep the best upgrade and, if different, the best one that can be crafted now;
-- for soon items (upgrades = false) only the first per slot. Keeps the sorted order.
keepPerSlot = function(entries, upgrades)
    local keep, best = {}, {}
    for _, entry in ipairs(entries) do
        local group = slotGroup(entry)
        local slot = best[group]
        if not slot then slot = {}; best[group] = slot end
        if upgrades then
            if not slot.gain or gainValue(entry) > gainValue(slot.gain) then slot.gain = entry end
            if not slot.now and entry.status and entry.status.state == 1 then slot.now = entry end
        elseif not slot.gain then
            slot.gain = entry
        end
    end
    for _, slot in pairs(best) do
        if slot.gain then keep[slot.gain] = true end
        if slot.now then keep[slot.now] = true end
    end
    local result = {}
    for _, entry in ipairs(entries) do
        if keep[entry] then result[#result + 1] = entry end
    end
    return result
end

local ENCHANTING = {Enchanting = true, Verzauberkunst = true}

-- Characters other than the recipient who know Enchanting.
local function enchantersFor(characters, recipientKey)
    local found = {}
    for _, key in ipairs(sortedKeys(characters)) do
        local char = characters[key]
        if key ~= recipientKey and type(char) == "table" then
            for name in pairs(ENCHANTING) do
                if (type(char.professions) == "table" and char.professions[name])
                    or (type(char.recipes) == "table" and char.recipes[name]) then
                    found[#found + 1] = key
                    break
                end
            end
        end
    end
    return found
end

function List.Build(characters, recipientKey, info, now)
    local result = {upgrades = {}, soon = {}, consumables = {}, loading = 0}
    characters = characters or {}
    local stored = characters[recipientKey]
    if type(stored) ~= "table" or type(info) ~= "function" then return result end

    local Rules, Materials = ns.CraftRules, ns.CraftMaterials
    local equipped = type(stored.equipped) == "table" and stored.equipped or {}
    local recipient = {}
    for key, value in pairs(stored) do recipient[key] = value end
    local ranged = equipped[18] and info(equipped[18])
    recipient.rangedSubclass = ranged and ranged.subclass or nil
    local level = type(recipient.level) == "number" and recipient.level or nil

    local loadingIds = {}
    local function equippedInfo(slot)
        return equipped[slot] and info(equipped[slot]) or nil
    end
    -- An equipped id whose info is missing is loading, not an empty slot.
    local function slotsLoading(item)
        local pending = false
        for _, slot in ipairs(Rules.SlotsFor(item.slot, recipient.class)) do
            local id = equipped[slot]
            if id and not info(id) then loadingIds[id] = true; pending = true end
        end
        return pending
    end

    local enchanters = enchantersFor(characters, recipientKey)
    -- Best enchant any enchanter knows for this item; without captured enchants only who can enchant.
    local function enchantHint(entry, item, who)
        if #enchanters == 0 then return end
        local best, bestValue, known = nil, 0, true
        for _, key in ipairs(enchanters) do
            local list = characters[key].enchants
            if type(list) ~= "table" then
                known = false
            elseif #list > 0 then
                local enchant = Rules.BestEnchant(item, list, who.class, who.spec)
                local value = enchant and Rules.EnchantValue(enchant, item, who.class, who.spec)
                if enchant and type(value) == "number" and value > bestValue then
                    best, bestValue = {crafter = key, name = enchant.name}, value
                end
            end
        end
        if best then
            entry.enchanters, entry.enchant = {best.crafter}, best
        elseif not known then
            entry.enchanters = enchanters
        end
    end
    local byItem = Materials.ByItem(characters)
    local consumables = {}
    local seen = {}
    for _, itemID in ipairs(sortedKeys(byItem)) do
        local item = info(itemID)
        if not item then
            loadingIds[itemID] = true
        else
            for _, source in ipairs(byItem[itemID]) do
                local crafter = source.crafter
                local seenKey = itemID .. "\0" .. crafter
                -- One entry per (item, crafter), even if listed twice.
                if not seen[seenKey] and not Rules.Bound(item, crafter, recipientKey) then
                    seen[seenKey] = true
                    local entry = {item = item, crafter = crafter, own = crafter == recipientKey,
                        profession = professionOf(characters, crafter, source.recipe)}
                    local function finish()
                        entry.status = Materials.Status(source.recipe, crafter, characters, byItem, now)
                        return entry
                    end
                    if item.kind == "armor" or item.kind == "weapon" then
                        local minLevel = item.minLevel or 0
                        if level and minLevel <= level then
                            if not slotsLoading(item) then
                                local gain = Rules.Upgrade(item, recipient, equippedInfo)
                                if gain then
                                    entry.gain = gain
                                    entry.diff = Rules.StatDiff(item, gain.replaced, recipient.class, recipient.spec)
                                    entry.replaced = gain.replaced
                                    -- Not bound yet: it can be mailed to an enchanter before it is worn.
                                    if item.bind == "equip" then enchantHint(entry, item, recipient) end
                                    result.upgrades[#result.upgrades + 1] = finish()
                                end
                            end
                        elseif level and minLevel <= level + SOON_LEVELS then
                            local future = {}
                            for key, value in pairs(recipient) do future[key] = value end
                            future.level = minLevel
                            local gain = not slotsLoading(item) and Rules.Upgrade(item, future, equippedInfo)
                            if gain then
                                entry.diff = Rules.StatDiff(item, gain.replaced, recipient.class, recipient.spec)
                                    entry.replaced = gain.replaced
                                    -- Not bound yet: it can be mailed to an enchanter before it is worn.
                                    if item.bind == "equip" then enchantHint(entry, item, recipient) end
                                result.soon[#result.soon + 1] = finish()
                            end
                        end
                    elseif item.kind == "bag" then
                        local minLevel = item.minLevel or 0
                        if level and minLevel <= level then
                            local extra = Rules.BagUpgrade(item, recipient)
                            if extra then
                                entry.extraSlots = extra
                                result.upgrades[#result.upgrades + 1] = finish()
                            end
                        elseif level and minLevel <= level + SOON_LEVELS then
                            local future = {}
                            for key, value in pairs(recipient) do future[key] = value end
                            future.level = minLevel
                            if Rules.BagUpgrade(item, future) then
                                result.soon[#result.soon + 1] = finish()
                            end
                        end
                    elseif item.kind == "consumable" then
                        local group = Rules.Consumable(item, recipient)
                        if group then
                            entry.group = group
                            consumables[#consumables + 1] = entry
                        end
                    end
                end
            end
        end
    end

    -- Keep the best item per group; every crafter of that item stays listed.
    local best = {}
    for _, entry in ipairs(Rules.BestPerGroup(consumables)) do best[entry.group] = entry.item.id end
    for _, entry in ipairs(consumables) do
        if best[entry.group] == entry.item.id then
            local source
            for _, candidate in ipairs(byItem[entry.item.id]) do
                if candidate.crafter == entry.crafter then source = candidate.recipe; break end
            end
            entry.status = Materials.Status(source, entry.crafter, characters, byItem, now)
            result.consumables[#result.consumables + 1] = entry
        end
    end

    table.sort(result.upgrades, byUpgrade)
    table.sort(result.soon, bySoon)
    table.sort(result.consumables, byConsumable)
    result.upgrades = keepPerSlot(mergeCrafters(result.upgrades), true)
    result.soon = keepPerSlot(mergeCrafters(result.soon), false)
    result.consumables = mergeCrafters(result.consumables)
    for _ in pairs(loadingIds) do result.loading = result.loading + 1 end
    return result
end
