local _, ns = ...
local R = ns.Read
local CraftTooltip = {}
ns.CraftTooltip = CraftTooltip

local registered
local tooltipNames = {
    "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2",
    "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2",
}

local function field(value, key)
    return R.Call(function() return value and value[key] end)
end

local function sortedKeys(characters)
    local keys = {}
    for key in pairs(characters) do keys[#keys + 1] = key end
    table.sort(keys)
    return keys
end

local function displayName(key, character)
    if type(character.name) == "string" and character.name ~= "" then return character.name end
    return key
end

local function craftedBy(characters, keys, itemID)
    local parts = {}
    for _, key in ipairs(keys) do
        local character = characters[key]
        local recipes = type(character) == "table" and type(character.recipes) == "table" and character.recipes
        if recipes then
            local professions = {}
            for profession in pairs(recipes) do professions[#professions + 1] = profession end
            table.sort(professions)
            for _, profession in ipairs(professions) do
                local list = type(recipes[profession]) == "table" and recipes[profession].list
                for _, recipe in ipairs(type(list) == "table" and list or {}) do
                    if type(recipe) == "table" and recipe.item == itemID then
                        parts[#parts + 1] = displayName(key, character) .. " (" .. profession .. ")"
                        break
                    end
                end
            end
        end
    end
    return table.concat(parts, ", ")
end

local STALE_AFTER = 7 * 86400

-- Bank and mail counts are old news after a week or without a scan time.
local function staleStock(character, itemID, now)
    for _, container in ipairs({"bank", "mail"}) do
        local count = type(character.items[container]) == "table" and character.items[container][itemID]
        if type(count) == "number" and count > 0 then
            local scanned = type(character.scanned) == "table" and character.scanned[container]
            if type(scanned) ~= "number" or type(now) ~= "number" or now - scanned > STALE_AFTER then return true end
        end
    end
    return false
end

local function owned(characters, keys, itemID, currentKey, now)
    local entries = {}
    for _, key in ipairs(keys) do
        local character = characters[key]
        if key ~= currentKey and type(character) == "table" and type(character.items) == "table" then
            local total = 0
            for _, container in ipairs({"bags", "bank", "mail"}) do
        local scanned = type(character.scanned) == "table" and character.scanned[container]
        if container == "bags" or type(scanned) == "number" then
            local count = type(character.items[container]) == "table" and character.items[container][itemID]
            if type(count) == "number" then total = total + count end
        end
            end
            if total > 0 then
                entries[#entries + 1] = {key = key, name = displayName(key, character), count = total,
                    stale = staleStock(character, itemID, now)}
            end
        end
    end
    table.sort(entries, function(a, b)
        if a.count ~= b.count then return a.count > b.count end
        return a.key < b.key
    end)
    local parts = {}
    for _, entry in ipairs(entries) do parts[#parts + 1] = entry.name .. " " .. entry.count .. (entry.stale and "!" or "") end
    return table.concat(parts, ", ")
end

-- Pure: returns {{kind, label, value}} for the "craftable by" and "owned by" rows; empty rows are omitted.
function CraftTooltip.Lines(characters, itemID, currentKey, now)
    local result = {}
    if type(characters) ~= "table" or type(itemID) ~= "number" then return result end
    local keys = sortedKeys(characters)
    local by = craftedBy(characters, keys, itemID)
    if by ~= "" then result[#result + 1] = {kind = "crafters", label = ns.L.CRAFT_TOOLTIP_BY, value = by} end
    local have = owned(characters, keys, itemID, currentKey, now)
    if have ~= "" then result[#result + 1] = {kind = "owners", label = ns.L.CRAFT_TOOLTIP_OWNED, value = have} end
    return result
end

local function supportedTooltip(tooltip)
    for _, name in ipairs(tooltipNames) do
        if _G[name] == tooltip then return true end
    end
end

local function itemID(tooltip, data)
    local link = field(data, "hyperlink")
    if type(link) ~= "string" or link == "" then
        link = R.Call(function()
            local _, activeLink = tooltip:GetItem()
            return activeLink
        end)
    end
    local id = type(link) == "string" and link:match("item:(%d+)")
    if id then return tonumber(id) end
    return R.Number(field(data, "id"))
end

local function decorate(tooltip, data)
    local comfort = ns.db and ns.db.comfort
    if not comfort or not comfort.crafting or not supportedTooltip(tooltip) then return end

    local processing = R.Call(tooltip.GetProcessingTooltipInfo, tooltip)
    if field(processing, "append") == true then return end

    local db = ForeverUIAltsDB
    local id = itemID(tooltip, data)
    if type(db) ~= "table" or type(db.characters) ~= "table" or not id then return end

    local currentKey = ns.Crafting and ns.Crafting.CurrentKey and R.Call(ns.Crafting.CurrentKey)
    local color = ns.Theme.muted
    for _, line in ipairs(CraftTooltip.Lines(db.characters, id, currentKey, R.Number(R.Call(time)))) do
        local enabled = line.kind == "crafters" and comfort.tooltipCraftedBy
            or line.kind == "owners" and comfort.tooltipOwned
        if enabled then
            tooltip:AddDoubleLine(line.label, line.value, color[1], color[2], color[3], 1, 1, 1)
        end
    end
end

function CraftTooltip.Init()
    if registered then return end
    local processor = TooltipDataProcessor
    local item = Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item
    if not processor or not processor.AddTooltipPostCall or item == nil then return end
    processor.AddTooltipPostCall(item, decorate)
    registered = true
end
