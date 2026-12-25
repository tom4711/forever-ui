local _, ns = ...
-- Pure logic of the cheat sheet: which spells to show, in which order, and when.
local Model = {}
ns.CheatSheetModel = Model

local DAY = 86400
local SOON_LIMIT, EXTRA_LIMIT = 3, 6

-- Bars by their first action slot. Stance and form pages share the main bar's keys.
local BARS = {
    {1, 12, "ACTIONBUTTON"}, {25, 36, "MULTIACTIONBAR3BUTTON"}, {37, 48, "MULTIACTIONBAR4BUTTON"},
    {49, 60, "MULTIACTIONBAR2BUTTON"}, {61, 72, "MULTIACTIONBAR1BUTTON"}, {73, 120, "ACTIONBUTTON"},
    {145, 156, "MULTIACTIONBAR5BUTTON"}, {157, 168, "MULTIACTIONBAR6BUTTON"}, {169, 180, "MULTIACTIONBAR7BUTTON"},
}
Model.SLOTS = 180

function Model.SlotKeyCommand(slot)
    for _, bar in ipairs(BARS) do
        if slot >= bar[1] and slot <= bar[2] then return bar[3] .. ((slot - bar[1]) % 12 + 1) end
    end
end

function Model.Due(state, now, newCount)
    if not state.enabled then return false end
    if not state.lastPlayed or newCount > 0 then return true end
    return now ~= nil and now - state.lastPlayed >= state.days * DAY
end

function Model.New(known, seen)
    local found, count = {}, 0
    if type(seen) ~= "table" then return found, count end
    for name in pairs(known) do
        if not seen[name] then found[name], count = true, count + 1 end
    end
    return found, count
end

local function spellIDs(entry)
    return type(entry[1]) == "table" and entry[1] or {entry[1]}
end

local function row(name, ctx, note)
    return {name = name, spellID = ctx.known[name], note = note, key = ctx.keyOf(name), isNew = ctx.new[name] == true}
end

local function learned(entry, ctx)
    local readable = false
    for _, id in ipairs(spellIDs(entry)) do
        local name = ctx.nameOf(id)
        if name then
            readable = true
            if ctx.known[name] then return name, true end
        end
    end
    return nil, readable
end

local function filter(entries, ctx, sheet, shown)
    local rows = {}
    for _, entry in ipairs(entries or {}) do
        local replacement = entry.without and ctx.nameOf(entry.without)
        local required = entry.with and ctx.nameOf(entry.with)
        local inRange = not ctx.level or (ctx.level >= (entry.from or 0) and ctx.level < (entry.till or math.huge))
        if inRange and not (replacement and ctx.known[replacement]) and (not entry.with or required and ctx.known[required]) then
            local name, readable = learned(entry, ctx)
            if name then
                rows[#rows + 1] = row(name, ctx, entry[2])
                shown[name] = true
            elseif not readable then
                sheet.unreadable[#sheet.unreadable + 1] = spellIDs(entry)[1]
            end
        end
    end
    return rows
end

local function soon(list, ctx)
    local rows, taken = {}, {}
    if not ctx.level then return rows end
    for _, part in ipairs({"soon", "single", "occasion", "aoe", "before", "emergency"}) do
        for _, entry in ipairs(list[part] or {}) do
            local id = spellIDs(entry)[1]
            local name = entry.level and entry.level > ctx.level and ctx.nameOf(id)
            if name and not ctx.known[name] then
                if taken[name] then
                    taken[name].talent = taken[name].talent or entry.talent
                else
                    taken[name] = {name = name, spellID = id, level = entry.level, talent = entry.talent, order = #rows}
                    rows[#rows + 1] = taken[name]
                end
            end
        end
    end
    table.sort(rows, function(a, b)
        if a.level ~= b.level then return a.level < b.level end
        return a.order < b.order
    end)
    for index = #rows, SOON_LIMIT + 1, -1 do rows[index] = nil end
    return rows
end

local function sortedNames(known)
    local names = {}
    for name in pairs(known) do names[#names + 1] = name end
    table.sort(names)
    return names
end

-- ctx = {level, known = {[name] = spellID}, new = {[name] = true}, heal = rows or nil,
--   nameOf(spellID) -> name or nil,
--   keyOf(name) -> key text, "" (on a bar without a key), false (on no bar) or nil (unreadable)}
function Model.Build(list, ctx)
    local sheet, shown = {sections = {}, unreadable = {}}, {}
    local function add(key, rows, numbered)
        if #rows > 0 then sheet.sections[#sheet.sections + 1] = {key = key, rows = rows, numbered = numbered or false} end
    end
    if list then
        add("SINGLE", filter(list.single, ctx, sheet, shown), true)
        add("OCCASION", filter(list.occasion, ctx, sheet, shown))
        add("AOE", filter(list.aoe, ctx, sheet, shown), true)
        add("BEFORE", filter(list.before, ctx, sheet, shown))
        add("EMERGENCY", filter(list.emergency, ctx, sheet, shown))
    end
    for _, heal in ipairs(ctx.heal or {}) do shown[heal.name] = true end
    add("HEALING", ctx.heal or {})

    local fresh, unassigned = {}, {}
    for _, name in ipairs(sortedNames(ctx.known)) do
        if not shown[name] then
            if ctx.new[name] then
                if #fresh < EXTRA_LIMIT then fresh[#fresh + 1] = row(name, ctx) end
            elseif not list and #unassigned < EXTRA_LIMIT and ctx.keyOf(name) == false then
                unassigned[#unassigned + 1] = row(name, ctx)
            end
        end
    end
    add("NEW", fresh)
    add("UNASSIGNED", unassigned)
    if list then add("SOON", soon(list, ctx)) end
    return sheet
end
