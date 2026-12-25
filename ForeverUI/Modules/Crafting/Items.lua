local _, ns = ...
local R = ns.Read
local CraftItems = {}
ns.CraftItems = CraftItems

local WEAPON = {
    [0] = "AXE", [1] = "AXE", [2] = "BOW", [3] = "GUN", [4] = "MACE", [5] = "MACE", [6] = "POLEARM",
    [7] = "SWORD", [8] = "SWORD", [10] = "STAFF", [13] = "FIST", [15] = "DAGGER", [16] = "THROWN",
    [18] = "CROSSBOW", [19] = "WAND",
}
local ARMOR = {[1] = "CLOTH", [2] = "LEATHER", [3] = "MAIL", [4] = "PLATE", [6] = "SHIELD"}
local DPS_KEY = "ITEM_MOD_DAMAGE_PER_SECOND_SHORT"

local cache, requested = {}, {}

local function text(value)
    if type(value) ~= "string" or (issecretvalue and issecretvalue(value)) then return nil end
    return value
end

-- Returns nil when there is no tooltip API at all, otherwise the lines after the
-- item name (line 1); the table is empty while the tooltip data is not loaded.
local function tooltipLines(id)
    local api = C_TooltipInfo and C_TooltipInfo.GetItemByID
    if type(api) ~= "function" then return nil end
    local data = R.Call(api, id)
    local lines, out = type(data) == "table" and data.lines, {}
    if type(lines) ~= "table" then return out end
    for index, line in ipairs(lines) do
        local left = index > 1 and type(line) == "table" and text(line.leftText)
        if left then out[#out + 1] = left end
    end
    return out
end

local function matches(line, pattern)
    return type(pattern) == "string" and line:lower():find(pattern:lower()) ~= nil
end

local function bagSlots(lines)
    for _, line in ipairs(lines) do
        local count = R.Number(tonumber(line:match(ns.L.CRAFT_PATTERN_BAG_SLOTS)))
        if count then return count end
    end
end

local function consumableKind(subclass, lines)
    if subclass == 1 then
        local heal, mana
        for _, line in ipairs(lines) do
            heal = heal or matches(line, ns.L.CRAFT_PATTERN_HEAL)
            mana = mana or matches(line, ns.L.CRAFT_PATTERN_MANA)
        end
        return heal and "HEAL" or mana and "MANA" or nil
    elseif subclass == 5 then
        for _, line in ipairs(lines) do
            if matches(line, ns.L.CRAFT_PATTERN_WELL_FED) then return "STAT_FOOD" end
        end
        return "FOOD"
    end
end

-- An elixir or flask raises one stat; its key and amount come from the tooltip,
-- matched against the long stat names in Locales. Unknown effects give nil.
local function elixirStat(lines)
    local names = ns.L and ns.L.CRAFT_STATS
    if type(names) ~= "table" then return nil end
    for _, line in ipairs(lines) do
        local lower = line:lower()
        for key, pair in pairs(names) do
            local long = type(pair) == "table" and pair[2]
            if type(long) == "string" and lower:find(long:lower(), 1, true) then
                local amount = tonumber(line:match("(%d+)"))
                if amount then return key, amount end
            end
        end
    end
end

local function readStats(link, id)
    local api = C_Item and C_Item.GetItemStats
    -- Some clients only have the global function; whichever exists is used.
    if type(api) ~= "function" and type(GetItemStats) == "function" then api = GetItemStats end
    local raw = R.Call(api, link or id)
    local stats = {}
    if type(raw) == "table" then
        for key, value in pairs(raw) do
            local number = type(key) == "string" and R.Number(value)
            if number then stats[key] = number end
        end
    end
    return stats
end

-- GetItemInfo order: name, link, quality, itemLevel, minLevel, type, subType, stack, equipLoc, icon, price, classID, subclassID, bindType
local function build(id)
    local api = C_Item and C_Item.GetItemInfo
    local result = {R.Call(function() return {api(id)} end)}
    result = result[1]
    if type(result) ~= "table" then return nil end
    local name, class = text(result[1]), R.Number(result[12])
    if not name or not class then return nil end
    local subclass = R.Number(result[13])
    local equipLoc = text(result[9])
    local bindType = R.Number(result[14])
    local info = {
        id = id, name = name, kind = "other",
        slot = equipLoc ~= "" and equipLoc or nil,
        level = R.Number(result[4]), sell = R.Number(result[11]), minLevel = R.Number(result[5]),
        bind = bindType == 1 and "pickup" or bindType == 2 and "equip" or nil,
        stats = readStats(text(result[2]), id),
        classID = class, subclassID = subclass, quality = R.Number(result[3]),
        quest = class == 12 or bindType == 4,
    }
    info.dps = info.stats[DPS_KEY]

    if class == 2 then
        info.kind, info.subclass = "weapon", WEAPON[subclass]
        -- Speed is only in the tooltip ("Tempo 2,90"); unknown stays nil.
        local lines = tooltipLines(id)
        local pattern = ns.L and ns.L.CRAFT_PATTERN_SPEED
        for _, line in ipairs(lines or {}) do
            local speed = type(pattern) == "string" and line:match(pattern)
            if speed then info.speed = tonumber((speed:gsub(",", "."))); break end
        end
    elseif class == 4 then
        info.kind, info.subclass = "armor", ARMOR[subclass] or "MISC"
    elseif class == 1 and (subclass == 0 or subclass == 1) then
        info.kind, info.bagFamily = "bag", subclass == 0 and "NORMAL" or "SOUL"
        local lines = tooltipLines(id)
        if lines then
            info.bagSlots = bagSlots(lines)
            if not info.bagSlots then return nil end
        end
    elseif class == 11 and (subclass == 2 or subclass == 3) then
        info.kind, info.bagFamily = "bag", subclass == 2 and "QUIVER" or "AMMO"
        local lines = tooltipLines(id)
        if lines then
            info.bagSlots = bagSlots(lines)
            if not info.bagSlots then return nil end
        end
    elseif class == 6 and (subclass == 2 or subclass == 3) then
        info.kind, info.consumable = "consumable", subclass == 2 and "ARROW" or "BULLET"
    elseif class == 0 and (subclass == 2 or subclass == 3) then
        info.kind = "consumable"
        local lines = tooltipLines(id)
        if lines then
            if #lines == 0 then return nil end
            local key, amount = elixirStat(lines)
            if key then info.consumable, info.elixirStat, info.elixirAmount = "ELIXIR", key, amount end
        end
    elseif class == 0 then
        info.kind = "consumable"
        if subclass == 1 or subclass == 5 then
            local lines = tooltipLines(id)
            if lines then
                if #lines == 0 then return nil end
                info.consumable = consumableKind(subclass, lines)
            end
        end
    end
    return info
end

function CraftItems.Request(id)
    if requested[id] then return end
    requested[id] = true
    local api = C_Item and C_Item.RequestLoadItemDataByID
    R.Call(api, id)
end

local linkCache = {}

-- Like Info for one concrete item link: random-suffix items ("of the Monkey")
-- carry their own stats in the link. Nil while the base item is not loaded.
function CraftItems.InfoForLink(link)
    link = text(link)
    local id = link and tonumber(link:match("item:(%d+)"))
    if not id then return nil end
    local base = CraftItems.Info(id)
    if not base then return nil end
    if linkCache[link] then return linkCache[link] end
    local info = {}
    for key, value in pairs(base) do info[key] = value end
    local stats = readStats(link, id)
    if next(stats) then
        info.stats = stats
        info.dps = stats[DPS_KEY]
    end
    linkCache[link] = info
    return info
end

-- Accepts an item id or an item link.
function CraftItems.Info(id)
    if type(id) == "string" then return CraftItems.InfoForLink(id) end
    if cache[id] then return cache[id] end
    local info = build(id)
    if not info then
        CraftItems.Request(id)
        return nil
    end
    requested[id] = nil
    cache[id] = info
    return info
end
