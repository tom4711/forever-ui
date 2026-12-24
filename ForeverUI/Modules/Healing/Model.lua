local _, ns = ...
local M = {}
ns.HealingModel = M

M.SlotCount = 8
M.Healers = {PRIEST = true, PALADIN = true, SHAMAN = true, DRUID = true}

-- Rank 1 spell IDs; the client casts the highest learned rank by name.
local function catalog(list)
    local result = {}
    for index = 1, #list, 2 do result[#result + 1] = {key = list[index], spellID = list[index + 1]} end
    return result
end
M.Catalog = {
    PRIEST = catalog({"lesserHeal", 2050, "heal", 2054, "flashHeal", 2061, "greaterHeal", 2060, "renew", 139,
        "shield", 17, "dispel", 527, "cureDisease", 528, "resurrection", 2006}),
    PALADIN = catalog({"holyLight", 635, "flashOfLight", 19750, "layOnHands", 633, "protection", 1022,
        "purify", 1152, "cleanse", 4987, "redemption", 7328}),
    SHAMAN = catalog({"healingWave", 331, "lesserHealingWave", 8004, "chainHeal", 1064, "curePoison", 526,
        "cureDisease", 2870, "ancestralSpirit", 2008}),
    DRUID = catalog({"healingTouch", 5185, "rejuvenation", 774, "regrowth", 8936, "removeCurse", 2782,
        "curePoison", 8946, "rebirth", 20484}),
}

local validActions = {target = true, menu = true}
for _, entries in pairs(M.Catalog) do
    for _, entry in ipairs(entries) do validActions[entry.key] = true end
end

M.Modifiers = {"", "shift-", "ctrl-", "alt-"}
M.Combos = {}
local validCombos = {}
for _, modifier in ipairs(M.Modifiers) do
    for button = 1, 5 do
        local combo = modifier .. button
        M.Combos[#M.Combos + 1] = combo
        validCombos[combo] = {modifier = modifier, button = button}
    end
end

function M.SplitCombo(combo)
    local parts = validCombos[combo]
    if parts then return parts.modifier, parts.button end
end

local defaults = {
    PRIEST = {"lesserHeal", "renew", "shield"},
    PALADIN = {"holyLight"},
    SHAMAN = {"healingWave"},
    DRUID = {"healingTouch", "rejuvenation"},
}

function M.Defaults(class)
    local spells = defaults[class]
    if not spells then return nil end
    local slots = {
        {action = "target", combo = "1"},
        {action = spells[1], combo = "2"},
        spells[2] and {action = spells[2], combo = "shift-2"} or {},
        spells[3] and {action = spells[3], combo = "ctrl-2"} or {},
        {action = "menu", combo = "alt-2"},
    }
    for index = #slots + 1, M.SlotCount do slots[index] = {} end
    return slots
end

function M.Load(saved)
    saved = type(saved) == "table" and saved or {}
    local result = {enabled = saved.enabled ~= false}
    if type(saved.slots) ~= "table" then return result end
    local slots, used = {}, {}
    for index = 1, M.SlotCount do
        local entry = type(saved.slots[index]) == "table" and saved.slots[index] or {}
        local slot = {}
        if type(entry.action) == "string" and validActions[entry.action] then slot.action = entry.action end
        if type(entry.combo) == "string" and validCombos[entry.combo] and not used[entry.combo] then
            slot.combo, used[entry.combo] = entry.combo, true
        end
        slots[index] = slot
    end
    result.slots = slots
    return result
end

function M.Assign(slots, index, combo)
    if combo ~= nil and not validCombos[combo] then return false, "invalid" end
    for other, slot in ipairs(slots) do
        if other ~= index and combo ~= nil and slot.combo == combo then return false, "conflict" end
    end
    slots[index].combo = combo
    return true
end

local function safe(text)
    return type(text) == "string" and text ~= "" and not text:find("[%c;%[%]]")
end

local deadActions = {resurrection = true, redemption = true, ancestralSpirit = true, rebirth = true}

function M.NeedsDead(action)
    return deadActions[action] == true
end

function M.ClickMacro(unit, name, dead)
    if not (safe(unit) and safe(name)) then return end
    if dead then return "/cast [@" .. unit .. ",help,dead] " .. name end
    return "/cast [@" .. unit .. ",help,nodead] " .. name
end

function M.KeyMacro(name, dead)
    if not safe(name) then return end
    if dead then return "/cast [@mouseover,help,dead][@target,help,dead] " .. name end
    return "/cast [@mouseover,help,nodead][@target,help,nodead][@player] " .. name
end

function M.Attributes(slots, names, unit, menuType)
    local result, hasMenu = {}, false
    for _, combo in ipairs(M.Combos) do
        local modifier, button = M.SplitCombo(combo)
        result[modifier .. "type" .. button] = false
        result[modifier .. "macrotext" .. button] = false
    end
    for _, slot in ipairs(slots) do
        local modifier, button = M.SplitCombo(slot.combo)
        if modifier and slot.action then
            local typeKey, textKey = modifier .. "type" .. button, modifier .. "macrotext" .. button
            if slot.action == "target" then
                result[typeKey] = "target"
            elseif slot.action == "menu" then
                result[typeKey], hasMenu = menuType, true
            else
                local macro = M.ClickMacro(unit, names[slot.action], M.NeedsDead(slot.action))
                if macro then result[typeKey], result[textKey] = "macro", macro end
            end
        end
    end
    if not hasMenu then
        result["alt-type2"], result["alt-macrotext2"] = menuType, false
    end
    return result
end
