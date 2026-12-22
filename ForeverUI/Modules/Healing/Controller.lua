local _, ns = ...
local R, M = ns.Read, ns.HealingModel
local Healing = {}
ns.Healing = Healing

local class, config, catalog
local frames, keyButtons, names, usable = {}, {}, {}, {}
local initialised = false

local function boolean(fn, ...) return R.Boolean(R.Call(fn, ...)) end

local function known(spellID)
    local spellbook = C_SpellBook
    if spellbook and type(spellbook.IsSpellKnown) == "function" and boolean(spellbook.IsSpellKnown, spellID) == true then
        return true
    end
    return boolean(IsPlayerSpell, spellID) == true or boolean(IsSpellKnown, spellID) == true
end

local function spellName(spellID)
    local name = R.Call(C_Spell and C_Spell.GetSpellName, spellID)
    if type(name) ~= "string" then
        local info = R.Call(C_Spell and C_Spell.GetSpellInfo, spellID)
        name = type(info) == "table" and info.name or R.Call(GetSpellInfo, spellID)
    end
    return type(name) == "string" and name ~= "" and name or nil
end

local function readSpells()
    names, usable = {}, {}
    for _, entry in ipairs(catalog) do
        local name = spellName(entry.spellID)
        usable[entry.key] = name ~= nil and known(entry.spellID)
        if usable[entry.key] then names[entry.key] = name end
    end
end

local allNames = {}
local function catalogName(action)
    if allNames[action] then return allNames[action] end
    for _, entry in ipairs(catalog or {}) do
        if entry.key == action then
            local name = spellName(entry.spellID)
            if name then allNames[action] = name end
            return name
        end
    end
end

local function applyFrame(button)
    local attributes
    if config.enabled then
        local unit = button:GetAttribute("unit") or button.unit
        local menuType = button:GetAttribute("*type2") or "togglemenu"
        attributes = M.Attributes(config.slots, names, unit, menuType)
    else
        attributes = M.Attributes({}, {}, nil, false)
    end
    for key, value in pairs(attributes) do
        button:SetAttribute(key, value or nil)
    end
end

local function apply()
    for _, button in ipairs(frames) do applyFrame(button) end
    for index, button in ipairs(keyButtons) do
        local slot = config.slots[index]
        local macro = slot and slot.action and M.KeyMacro(names[slot.action], M.NeedsDead(slot.action))
        button:SetAttribute("macrotext", macro or nil)
        button:SetShown(macro ~= nil)
    end
    if ns.Bindings and ns.Bindings.Refresh then ns.Bindings.Refresh() end
end

function Healing.Refresh()
    if not initialised then return end
    readSpells()
    ns.CombatQueue.Request("healing", apply)
end

function Healing.Register(button)
    if not button then return end
    for _, existing in ipairs(frames) do if existing == button then return end end
    frames[#frames + 1] = button
    if initialised then ns.CombatQueue.Request("healing", apply) end
end

local function editable()
    if not initialised then return false, ns.L.BIND_UNAVAILABLE end
    if InCombatLockdown() then return false, ns.L.BIND_COMBAT end
    return true
end

function Healing.SetEnabled(value)
    local ok, message = editable()
    if not ok then return false, message end
    config.enabled = value == true
    Healing.Refresh()
    return true
end

function Healing.SetCombo(index, combo)
    local ok, message = editable()
    if not ok then return false, message end
    if not config.slots[index] then return false, ns.L.BIND_UNAVAILABLE end
    local assigned, reason = M.Assign(config.slots, index, combo)
    if not assigned then
        return false, reason == "conflict" and ns.L.HEAL_COMBO_CONFLICT or ns.L.BIND_UNAVAILABLE
    end
    Healing.Refresh()
    return true
end

local function validAction(action)
    if action == nil or action == "target" or action == "menu" then return true end
    for _, entry in ipairs(catalog) do if entry.key == action then return true end end
    return false
end

function Healing.SetAction(index, action)
    local ok, message = editable()
    if not ok then return false, message end
    if not config.slots[index] or not validAction(action) then return false, ns.L.BIND_UNAVAILABLE end
    config.slots[index].action = action
    Healing.Refresh()
    return true
end

function Healing.ActionLabel(action)
    local L = ns.L
    if action == nil then return L.HEAL_ACTION_NONE end
    if action == "target" then return L.HEAL_ACTION_TARGET end
    if action == "menu" then return L.HEAL_ACTION_MENU end
    return names[action] or catalogName(action) or L.STATUS_UNKNOWN
end

function Healing.IsUsable(action)
    if action == nil or action == "target" or action == "menu" then return true end
    return usable[action] == true
end

function Healing.SlotLabel(index)
    local slot = config and config.slots[index]
    return ns.L.BIND_HEAL_SLOT:format(index, Healing.ActionLabel(slot and slot.action))
end

function Healing.Slots() return config and config.slots end
function Healing.Catalog() return catalog end
function Healing.IsEnabled() return config ~= nil and config.enabled == true end

function Healing.Init()
    if initialised then return end
    local _, token = UnitClass("player")
    if not M.Healers[token] then return end
    class, catalog = token, M.Catalog[token]
    config = ns.db.healing
    if config.enabled == nil then config.enabled = true end
    if type(config.slots) ~= "table" then config.slots = M.Defaults(class) end
    for index = 1, M.SlotCount do
        local id = "Heal" .. index
        local name = ns.Bindings and ns.Bindings.ButtonName(id)
        local button = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
        button:SetSize(1, 1)
        button:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
        button:EnableMouse(false)
        button:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
        button:SetAttribute("useOnKeyDown", false)
        button:SetAttribute("type", "macro")
        button:Hide()
        keyButtons[index] = button
        if ns.Bindings then ns.Bindings.Watch(id, button) end
    end
    local events = CreateFrame("Frame")
    events:RegisterEvent("SPELLS_CHANGED")
    events:RegisterEvent("LEARNED_SPELL_IN_SKILL_LINE")
    events:SetScript("OnEvent", function() Healing.Refresh() end)
    initialised = true
    Healing.Refresh()
end
