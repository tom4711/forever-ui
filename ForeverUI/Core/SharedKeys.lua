local _, ns = ...
-- Account-wide keys by task: "interrupt" is the same key on every class. Each task has a
-- hidden secure button whose macro casts this character's spell, so it works without the
-- class bar. Core/Bindings.lua applies the keys after the character's own ones.
local R = ns.Read
local Shared = {}
ns.SharedKeys = Shared

local HEAL_SLOTS = 8
local SELF, FRIEND = "[@player] ", "[@mouseover,help,nodead][@target,help,nodead][@player] "

-- Any rank's spell IDs per class; the first learned one is used. Hunters and druids have
-- no interrupt in Forever (Blizzard's class deep dive, news article 24301515).
local TASKS = {
    {id = "interrupt", label = "SHARED_INTERRUPT", spells = {MAGE = {2139}, ROGUE = {1766}, SHAMAN = {8042}, PRIEST = {15487},
        PALADIN = {853}, WARLOCK = {19244, pet = true}, WARRIOR = {6552, 72, stances = true}}},
    {id = "petHeal", label = "SHARED_PET_HEAL", spells = {HUNTER = {136}, WARLOCK = {755}}},
    {id = "protect", label = "SHARED_PROTECT", target = SELF, spells = {PRIEST = {17}, PALADIN = {1022, 498}, MAGE = {11426, 1463},
        ROGUE = {5277}, DRUID = {22812}}},
    {id = "buff", label = "SHARED_BUFF", target = FRIEND, spells = {PRIEST = {1243}, MAGE = {1459}, DRUID = {1126}, PALADIN = {19740},
        WARRIOR = {6673, plain = true}, SHAMAN = {324, plain = true}, WARLOCK = {706, 687, plain = true}, HUNTER = {13165, plain = true}}},
    {id = "form1", label = "SHARED_FORM", number = 1, spells = {WARRIOR = {2457}, DRUID = {9634, 5487}, ROGUE = {1784}, PRIEST = {15473}, SHAMAN = {2645}}},
    {id = "form2", label = "SHARED_FORM", number = 2, spells = {WARRIOR = {71}, DRUID = {768}}},
    {id = "form3", label = "SHARED_FORM", number = 3, spells = {WARRIOR = {2458}, DRUID = {783}}},
}
local byID = {}
for index = 1, HEAL_SLOTS do TASKS[#TASKS + 1] = {id = "heal" .. index, label = "SHARED_HEAL", number = index, slot = index} end
for _, task in ipairs(TASKS) do byID[task.id] = task end

local store = {version = 1, keys = {}}
local buttons, macros, casts = {}, {}, {}
local class, book
local initialised = false

function Shared.Load(saved)
    store = {version = 1, keys = {}}
    local keys, used = type(saved) == "table" and type(saved.keys) == "table" and saved.keys or {}, {}
    for _, task in ipairs(TASKS) do
        local key = keys[task.id]
        if ns.Bindings.ValidKey(key) and not used[key] then store.keys[task.id], used[key] = key, true end
    end
    return store
end

-- The tasks to offer: heal slots only make sense for healers.
function Shared.Tasks()
    local healer = ns.HealingModel and ns.HealingModel.Healers[class]
    local result = {}
    for _, task in ipairs(TASKS) do
        if not task.slot or healer then result[#result + 1] = task.id end
    end
    return result
end

local function learned(id, pet)
    if pet then return R.PetSpellKnown(id) end
    local name = R.SpellName(id)
    return name ~= nil and (book and book[name] ~= nil or R.SpellKnown(id))
end

-- Returns the macro and the names of the spells it casts, or nil.
local function resolve(task)
    local spells = task.spells and task.spells[class]
    if not spells then return nil end
    local names = {}
    for _, id in ipairs(spells) do
        if learned(id, spells.pet) then names[#names + 1] = R.SpellName(id) end
    end
    if not names[1] then return nil end
    if spells.stances and names[2] then return "/cast [stance:3] " .. names[1] .. "; " .. names[2], names end
    return "/cast " .. (not spells.plain and task.target or "") .. names[1], {names[1]}
end

local function buttonOf(task)
    if task.slot then return ns.Bindings.Button("Heal" .. task.slot) end
    return buttons[task.id]
end

-- {[key] = button} for Core/Bindings.lua.
function Shared.Targets()
    local result = {}
    for id, key in pairs(store.keys) do
        local button = buttonOf(byID[id])
        if button then result[key] = button end
    end
    return result
end

function Shared.Label(id)
    local task = byID[id]
    return task.number and ns.L[task.label]:format(task.number) or ns.L[task.label]
end

function Shared.Key(id) return store.keys[id] end
function Shared.Macro(id) return macros[id] end

-- What the task does on this character.
function Shared.Effect(id)
    local task, L = byID[id], ns.L
    if task.slot then
        local slot = ns.Healing and ns.Healing.Slots and ns.Healing.Slots()
        slot = slot and slot[task.slot]
        return ns.Healing and ns.Healing.ActionLabel and ns.Healing.ActionLabel(slot and slot.action) or L.HEAL_ACTION_NONE
    end
    if casts[id] then return table.concat(casts[id], " / ") end
    local spells = task.spells[class]
    if not spells then return L.SHARED_NONE end
    return L.SHARED_NOT_LEARNED:format(R.SpellName(spells[1]) or L.STATUS_UNKNOWN)
end

-- Why the key does not work right now, or nil.
function Shared.Status(id)
    local key, B, L = store.keys[id], ns.Bindings, ns.L
    if not key then return nil end
    if not B.IsReady() then return L.BIND_UNAVAILABLE end
    if B.IsOwn(key) then return L.SHARED_OWN_KEY end
    if not B.IsFree(key) then return L.BIND_CONFLICT end
    if not B.IsApplied(key) then return L.SHARED_IDLE end
end

-- {[spell name] = key} of the keys that work right now.
function Shared.SpellKeys()
    local result = {}
    for id, names in pairs(casts) do
        if store.keys[id] and Shared.Status(id) == nil then
            for _, name in ipairs(names) do result[name] = store.keys[id] end
        end
    end
    return result
end

function Shared.Set(id, key)
    local B, L = ns.Bindings, ns.L
    if InCombatLockdown() then return false, L.BIND_COMBAT end
    if not byID[id] or not B.IsReady() then return false, L.BIND_UNAVAILABLE end
    if key then
        if not B.ValidKey(key) then return false, L.BIND_UNAVAILABLE end
        for other, assigned in pairs(store.keys) do
            if other ~= id and assigned == key then return false, L.SHARED_TAKEN end
        end
        if not B.IsFree(key) then return false, L.BIND_CONFLICT end
    end
    store.keys[id] = key
    B.Refresh()
    return true
end

local function apply()
    book = R.SpellBook()
    for id, button in pairs(buttons) do
        macros[id], casts[id] = resolve(byID[id])
        button:SetAttribute("macrotext", macros[id])
        button:SetShown(macros[id] ~= nil)
    end
    ns.Bindings.Refresh()
end

function Shared.Refresh()
    if initialised then ns.CombatQueue.Request("sharedKeys", apply) end
end

function Shared.Init()
    if initialised then return end
    local _, token = UnitClass("player")
    class = token
    for _, task in ipairs(TASKS) do
        if not task.slot then
            local button = CreateFrame("Button", "ForeverUI_Shared_" .. task.id, UIParent, "SecureActionButtonTemplate")
            button:SetSize(1, 1)
            button:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
            button:EnableMouse(false)
            button:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
            button:SetAttribute("useOnKeyDown", false)
            button:SetAttribute("type", "macro")
            button:Hide()
            buttons[task.id] = button
        end
    end
    local events = CreateFrame("Frame")
    for _, event in ipairs({"SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE", "UNIT_PET"}) do pcall(events.RegisterEvent, events, event) end
    events:SetScript("OnEvent", function() Shared.Refresh() end)
    initialised = true
    Shared.Refresh()
end
