local _, ns = ...

-- Material status of a recipe across all known characters: who holds what,
-- what a vendor sells, and what one intermediate craft could supply.
-- Pure logic, no WoW API.
local Materials = {}
ns.CraftMaterials = Materials

local STALE_AFTER = 7 * 86400
local PLACES = {"bags", "bank", "mail"}

-- Reagents sold by vendors; they never count as missing. IDs were checked
-- against Wowhead Classic item pages; unverified ones are left out.
Materials.Vendor = {
    [2320] = true, -- Coarse Thread
    [2321] = true, -- Fine Thread
    [4291] = true, -- Silken Thread
    [8343] = true, -- Heavy Silken Thread
    [14341] = true, -- Rune Thread
    [2880] = true, -- Weak Flux
    [3466] = true, -- Strong Flux
    [2678] = true, -- Mild Spices
    [2692] = true, -- Hot Spices
    [3713] = true, -- Soothing Spices
    [2604] = true, -- Red Dye
    [2605] = true, -- Green Dye
    [4340] = true, -- Gray Dye
    [4341] = true, -- Yellow Dye
    [6260] = true, -- Blue Dye
    [2325] = true, -- Black Dye
    [3371] = true, -- Empty Vial
    [3372] = true, -- Leaded Vial
}

local function sortedKeys(characters)
    local keys = {}
    for key in pairs(characters or {}) do keys[#keys + 1] = key end
    table.sort(keys)
    return keys
end

-- recipesByItem[itemID] = {{crafter = key, recipe = recipe}, ...}, characters in key order.
function Materials.ByItem(characters)
    local byItem = {}
    for _, key in ipairs(sortedKeys(characters)) do
        local recipes = characters[key].recipes or {}
        local professions = {}
        for profession in pairs(recipes) do professions[#professions + 1] = profession end
        table.sort(professions)
        for _, profession in ipairs(professions) do
            for _, recipe in ipairs(recipes[profession].list or {}) do
                if recipe.item then
                    local list = byItem[recipe.item]
                    if not list then list = {}; byItem[recipe.item] = list end
                    list[#list + 1] = {crafter = key, recipe = recipe}
                end
            end
        end
    end
    return byItem
end

local function sourcesFor(item, order, characters, now)
    local sources, total, own, unknown = {}, 0, 0, false
    for index, key in ipairs(order) do
        local character = characters[key]
        for _, place in ipairs(PLACES) do
            if place ~= "bags" and not (character.scanned and character.scanned[place]) then unknown = true end
            local count = character.items and character.items[place] and character.items[place][item] or 0
            if count > 0 then
                local stale
                if place ~= "bags" then
                    local scanned = character.scanned and character.scanned[place]
                    stale = (not scanned) or (now - scanned > STALE_AFTER)
                end
                sources[#sources + 1] = {char = key, place = place, count = count, stale = stale or nil}
                total = total + count
                if index == 1 then own = own + count end
            end
        end
    end
    return sources, total, own, unknown
end

local function totalOf(item, order, characters)
    local _, total = sourcesFor(item, order, characters, 0)
    return total
end

-- The first recipe for the part whose non-vendor reagents cover the rest.
local function intermediate(item, rest, order, characters, recipesByItem, now)
    for _, entry in ipairs(recipesByItem[item] or {}) do
        local crafts = math.ceil(rest / (entry.recipe.made or 1))
        local covered, parts = true, {}
        for _, reagent in ipairs(entry.recipe.reagents or {}) do
            if not Materials.Vendor[reagent.item] then
                if totalOf(reagent.item, order, characters) < reagent.count * crafts then
                    covered = false
                    break
                end
                -- Where the raw material lies, for the "via" hint.
                local sources = sourcesFor(reagent.item, order, characters, now)
                parts[#parts + 1] = {item = reagent.item, need = reagent.count * crafts, sources = sources}
            end
        end
        if covered then return {crafter = entry.crafter, recipe = entry.recipe, parts = parts} end
    end
end

function Materials.Status(recipe, crafterKey, characters, recipesByItem, now)
    characters = characters or {}
    recipesByItem = recipesByItem or {}
    local order = {}
    if characters[crafterKey] then order[1] = crafterKey end
    for _, key in ipairs(sortedKeys(characters)) do
        if key ~= crafterKey then order[#order + 1] = key end
    end

    local parts, state = {}, 1
    for _, reagent in ipairs(recipe.reagents or {}) do
        local part = {item = reagent.item, need = reagent.count, vendor = Materials.Vendor[reagent.item] == true}
        if not part.vendor then
            local sources, total, own, unknown = sourcesFor(reagent.item, order, characters, now)
            part.sources = sources
            if own < reagent.count then state = math.max(state, 2) end
            if total < reagent.count then
                local rest = reagent.count - total
                part.via = intermediate(reagent.item, rest, order, characters, recipesByItem, now)
                if part.via then
                    state = math.max(state, 2)
                elseif unknown then
                    -- The rest may lie in a bank or mailbox that was never scanned.
                    part.unknown = true
                    state = math.max(state, 2)
                else
                    part.missing = rest
                    state = 3
                end
            end
        else
            part.sources = {}
        end
        parts[#parts + 1] = part
    end
    return {state = state, parts = parts}
end

-- Splits what a recipe needs over the characters that hold it: the crafter's own stock
-- first, then the others in order, never more than needed. `to` is who needs the item,
-- which for an intermediate product is the character that makes it.
function Materials.Shares(status, crafter)
    local shares = {}
    local function split(parts, to)
        for _, part in ipairs(parts or {}) do
            local rest = part.need or 0
            local function take(own)
                for _, source in ipairs(part.sources or {}) do
                    if rest > 0 and (source.char == to) == own then
                        local count = math.min(rest, source.count)
                        rest = rest - count
                        shares[#shares + 1] = {char = source.char, place = source.place, item = part.item,
                            count = count, to = to, stale = source.stale}
                    end
                end
            end
            take(true)
            take(false)
            if part.via then split(part.via.parts, part.via.crafter) end
        end
    end
    split(status and status.parts, crafter)
    return shares
end
