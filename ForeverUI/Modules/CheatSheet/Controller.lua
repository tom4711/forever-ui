local _, ns = ...
-- Reads the spell book, the action bars and the keys for the cheat sheet.
local R, Model = ns.Read, ns.CheatSheetModel
local CheatSheet = {}
ns.CheatSheet = CheatSheet

local START_DELAY, START_ATTEMPTS = 3, 10
local initialised, previousPlayed, pending, dirty = false, nil, false, false
local acknowledged = {}

-- Spells behind Forever UI's own keys (any rank).
local OWN_KEYS = {
    HunterMend = 136, HunterRevive = 982, HunterCall = 883, HunterDismiss = 2641, HunterFeed = 6991, HunterMarkAttack = 1130,
    PaladinProtection = 1022, PaladinFreedom = 1044, PaladinJudgement = 20271, PaladinMight = 19740, PaladinWisdom = 19742,
    PaladinKings = 20217, PaladinHammer = 853,
    WarlockFunnel = 755, WarlockBreath = 5697,
    PriestFortitudeSelf = 1243, PriestShieldSelf = 17, PriestRenewSelf = 139, PriestShadowProtection = 976, PriestSpirit = 14752,
    PriestSilence = 15487,
    MageIntellect = 1459, MageBrilliance = 23028, MageCounterspell = 2139,
    ShamanWaterWalking = 546, ShamanWaterBreathing = 131, ShamanEarthShock = 8042,
    DruidMark = 1126, DruidGift = 21849, DruidThorns = 467, DruidCat = 768, DruidBear = 5487, DruidTravel = 783, DruidAquatic = 1066,
    RogueStealth = 1784, RogueKick = 1766,
    WarriorBattle = 2457, WarriorDefensive = 71, WarriorBerserker = 2458, WarriorPummel = 6552, WarriorShieldBash = 72,
    WarriorBattleShout = 6673, WarriorDemoralizingShout = 1160, WarriorChallengingShout = 1161, WarriorIntimidatingShout = 5246,
}

local function text(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return type(value) == "string" and value ~= "" and value or nil
end

local function spellName(id)
    return text(R.Call(C_Spell and C_Spell.GetSpellName, id))
end

-- {[name] = spellID} of the learned active spells, or nil while the book cannot be read.
local function scanBook()
    local book = C_SpellBook
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    local spellType = Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell
    if not book or bank == nil or spellType == nil then return nil end
    local lines = R.Number(R.Call(book.GetNumSpellBookSkillLines))
    if not lines or lines < 1 then return nil end
    local known = {}
    for index = 1, lines do
        local line = R.Call(book.GetSpellBookSkillLineInfo, index)
        local offset = type(line) == "table" and R.Number(line.itemIndexOffset)
        local count = type(line) == "table" and R.Number(line.numSpellBookItems)
        if not offset or not count then return nil end
        for slot = offset + 1, offset + count do
            local item = R.Call(book.GetSpellBookItemInfo, slot, bank)
            if type(item) == "table" and R.Number(item.itemType) == spellType and R.Boolean(item.isPassive) ~= true
                and R.Boolean(item.isOffSpec) ~= true then
                local id = R.Number(item.spellID)
                local name = id and spellName(id) or text(item.name)
                if name and id then known[name] = id end
            end
        end
    end
    return next(known) and known or nil
end

local function keyText(key)
    return text(R.Call(GetBindingText, key, "KEY_", true)) or key
end

-- The name of the spell in an action slot; second value true if the slot cannot be read.
local function actionSpell(slot)
    local ok, kind, id, subType = pcall(GetActionInfo, slot)
    if not ok or (issecretvalue and (issecretvalue(kind) or issecretvalue(id))) then return nil, true end
    if kind == "macro" and subType ~= "spell" then id = R.Call(GetMacroSpell, id)
    elseif kind ~= "spell" and kind ~= "macro" then return nil end
    id = R.Number(id)
    return id and spellName(id) or nil
end

local function scanKeys()
    local keys, complete = {}, type(GetActionInfo) == "function"
    if complete then
        for slot = 1, Model.SLOTS do
            local name, unreadable = actionSpell(slot)
            if unreadable then complete = false end
            if name and (keys[name] or "") == "" then
                local command = Model.SlotKeyCommand(slot)
                local key = command and text(R.Call(GetBindingKey, command))
                keys[name] = key and keyText(key) or ""
            end
        end
    end
    local function own(id, name)
        local key = ns.db.bindings and ns.db.bindings[id]
        if key and name and (keys[name] or "") == "" and ns.Bindings and ns.Bindings.Status(id) == nil then keys[name] = keyText(key) end
    end
    for id, spellID in pairs(OWN_KEYS) do own(id, spellName(spellID)) end
    local slots = ns.Healing and ns.Healing.Slots and ns.Healing.Slots()
    for index, slot in ipairs(slots or {}) do
        if slot.action and slot.action ~= "target" and slot.action ~= "menu" then own("Heal" .. index, ns.Healing.ActionLabel(slot.action)) end
    end
    return function(name)
        if keys[name] then return keys[name] end
        if complete then return false end
        return nil
    end
end

local function healRows(class, known)
    local H = ns.Healing
    if not (ns.HealingModel and ns.HealingModel.Healers[class] and H and H.Slots and H.Slots()) then return nil end
    local rows = {}
    for index, slot in ipairs(H.Slots()) do
        if slot.action and slot.action ~= "target" and slot.action ~= "menu" and H.IsUsable(slot.action) then
            local name, key = H.ActionLabel(slot.action), ns.db.bindings["Heal" .. index]
            local click = H.IsEnabled() and slot.combo
            if key or click then
                rows[#rows + 1] = {name = name, spellID = known[name], key = key and keyText(key) or "",
                    noteText = click and ns.UI.HealComboLabel(click) or nil}
            end
        end
    end
    return rows
end

local function now()
    return R.Number(R.Call(time))
end

function CheatSheet.Snapshot()
    local className, class
    if type(UnitClass) == "function" then className, class = UnitClass("player") end
    local known = scanBook()
    local level = R.Number(R.Call(UnitLevel, "player"))
    local spec = ns.Crafting and ns.Crafting.DetectSpec and ns.Crafting.DetectSpec(class)
    local specs = ns.CraftWeights.Specs[class]
    local defaultSpec = not spec
    spec = spec or specs and specs.default
    local list = ns.CheatSheetData.For(class, spec)
    local snapshot = {name = text(R.Call(UnitName, "player")), className = className, level = level, spec = spec,
        defaultSpec = defaultSpec, hasList = list ~= nil, readable = known ~= nil, sheet = {sections = {}, unreadable = 0}}
    local stamp = now()
    if previousPlayed and stamp and stamp >= previousPlayed then snapshot.days = math.floor((stamp - previousPlayed) / 86400) end
    if known then
        local new = Model.New(known, ns.db.cheatSheet.seen)
        snapshot.known = known
        snapshot.sheet = Model.Build(list, {level = level, known = known, new = new, nameOf = spellName, keyOf = scanKeys(),
            heal = healRows(class, known)})
    end
    return snapshot
end

local function show()
    local snapshot = CheatSheet.Snapshot()
    for name in pairs(snapshot.known or {}) do acknowledged[name] = true end
    ns.CheatSheetView.Show(snapshot)
end

function CheatSheet.Toggle()
    if ns.CheatSheetView.IsShown() then ns.CheatSheetView.Hide() else show() end
end

function CheatSheet.Refresh()
    if not initialised then return end
    dirty = false
    local bar = ns.db.cheatBar.enabled
    if ns.CheatSheetView.IsShown() then show() end
    ns.CheatSheetView.RefreshBar(bar and CheatSheet.Snapshot() or nil)
end

-- Spell, key and slot events come in bursts; the values may also be hidden in combat.
local function schedule()
    if pending then return end
    if not ns.db.cheatBar.enabled and not ns.CheatSheetView.IsShown() then return end
    if InCombatLockdown() then dirty = true; return end
    pending = true
    C_Timer.After(0.3, function()
        pending = false
        if InCombatLockdown() then dirty = true else ns.Modules.Call("cheatsheet:refresh", CheatSheet.Refresh) end
    end)
end

local function start(attempt)
    local known = scanBook()
    if not known then
        if attempt < START_ATTEMPTS then C_Timer.After(START_DELAY, function() start(attempt + 1) end) end
        return
    end
    local state = ns.db.cheatSheet
    if not state.seen then
        state.seen = {}
        for name in pairs(known) do state.seen[name] = true end
    end
    local _, count = Model.New(known, state.seen)
    if ns.db.cheatBar.enabled then CheatSheet.Refresh() end
    if not InCombatLockdown() and not ns.CheatSheetView.IsShown() and Model.Due(state, now(), count) then show() end
end

function CheatSheet.Init()
    if initialised or not (C_Timer and C_Timer.After) then return end
    initialised = true
    previousPlayed = ns.db.cheatSheet.lastPlayed
    local events = CreateFrame("Frame")
    for _, event in ipairs({"PLAYER_LOGOUT", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "SPELLS_CHANGED", "PLAYER_LEVEL_UP",
        "ACTIONBAR_SLOT_CHANGED", "UPDATE_BINDINGS"}) do
        pcall(events.RegisterEvent, events, event)
    end
    events:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_LOGOUT" then
            local state = ns.db.cheatSheet
            state.lastPlayed = now() or state.lastPlayed
            state.seen = state.seen or next(acknowledged) and {} or nil
            for name in pairs(acknowledged) do state.seen[name] = true end
        elseif event == "PLAYER_REGEN_DISABLED" then
            ns.CheatSheetView.Hide()
        elseif event ~= "PLAYER_REGEN_ENABLED" or dirty then
            schedule()
        end
    end)
    C_Timer.After(START_DELAY, function() start(1) end)
end
