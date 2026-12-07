local _, ns = ...

-- Which character data is missing or old, per character and area.
-- Pure logic, no WoW API.
local Coverage = {}
ns.CraftCoverage = Coverage

local STALE_AFTER = 7 * 86400

-- Gathering professions have no recipes worth tracking; Mining stays (smelting).
local GATHERING = {
    Skinning = true, Herbalism = true, Fishing = true, ["First Aid"] = true,
    ["Kürschnerei"] = true, ["Kräuterkunde"] = true, Angeln = true, ["Erste Hilfe"] = true,
}

local AREA_HINTS = {bags = "CRAFT_HINT_BAGS", bank = "CRAFT_HINT_BANK", mail = "CRAFT_HINT_MAIL"}

local function areaCell(area, scanned)
    local at = scanned and scanned[area]
    if area == "bags" then
        if at then return {area = area, state = "ok", at = at} end
        return {area = area, state = "missing", hint = AREA_HINTS[area]}
    end
    if not at then return {area = area, state = "missing", hint = AREA_HINTS[area]} end
    return {area = area, at = at}
end

local function professionCell(name, info, recipes)
    local entry = recipes and recipes[name]
    if not entry or not entry.scannedAt then
        return {area = name, state = "missing", hint = "CRAFT_HINT_RECIPES"}
    end
    if (tonumber(info and info.skill) or 0) > (tonumber(entry.skill) or 0) then
        return {area = name, state = "stale", at = entry.scannedAt, hint = "CRAFT_HINT_RECIPES"}
    end
    return {area = name, state = "ok", at = entry.scannedAt}
end

function Coverage.Rows(characters, now)
    local keys = {}
    for key in pairs(characters or {}) do keys[#keys + 1] = key end
    table.sort(keys)
    local rows = {}
    for _, key in ipairs(keys) do
        local char = characters[key]
        local cells = {areaCell("bags", char.scanned)}
        for _, area in ipairs({"bank", "mail"}) do
            local cell = areaCell(area, char.scanned)
            if not cell.state then
                cell.state = (now - cell.at > STALE_AFTER) and "stale" or "ok"
                if cell.state == "stale" then cell.hint = AREA_HINTS[area] end
            end
            cells[#cells + 1] = cell
        end
        local names = {}
        for name in pairs(char.professions or {}) do
            if not GATHERING[name] then names[#names + 1] = name end
        end
        table.sort(names)
        for _, name in ipairs(names) do
            cells[#cells + 1] = professionCell(name, char.professions[name], char.recipes)
        end
        rows[#rows + 1] = {key = key, cells = cells}
    end
    return rows
end
