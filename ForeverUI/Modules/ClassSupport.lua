local _, ns = ...
local UI, T, R = ns.UI, ns.Theme, ns.Read
local S = {}
ns.ClassSupport = S

local groupBuffRanks = {
    MAGE = {1459, 1460, 1461, 10156, 10157},
    DRUID = {1126, 5232, 6756, 5234, 8907, 9884, 9885},
}

function S.GroupBuffRanks(classToken)
    return groupBuffRanks[classToken]
end

local classes = {
    MAGE = {module = "mage", label = "MAGE", groups = {
        {key = "buffGroup", label = "FRIENDLY_BUFFS", spells = {
            {friendlyBinding = "MageIntellect", ranks = groupBuffRanks.MAGE},
            {friendlyBinding = "MageBrilliance", ranks = {23028, 27126, 27127, 42995, 43002}},
        }},
        {key = "utilityGroup", label = "CLASS_UTILITY", spells = {
            {key = "frostArmor", self = true, ranks = {168, 7300, 7301, 7302, 7320, 10219, 10220}},
            {key = "mageArmor", self = true, ranks = {6117, 22782, 22783}},
            {key = "conjureWater", ranks = {5504, 5505, 5506, 6127, 10138, 10139, 10140}},
            {key = "conjureFood", ranks = {587, 597, 990, 6129, 10144, 10145, 28612}},
            {key = "removeCurse", ranks = {475}},
        }},
        {key = "interruptGroup", label = "INTERRUPTS", spells = {
            {key = "counterspell", binding = "MageCounterspell", interrupt = true, ranks = {2139}},
        }},
    }},
    SHAMAN = {module = "shaman", label = "SHAMAN", groups = {
        {key = "totemGroup", label = "SHAMAN_TOTEMS", spells = {
            {key = "callElements", ranks = {66842}},
            {key = "callAncestors", ranks = {66843}},
            {key = "callSpirits", ranks = {66844}},
            {key = "recallTotems", ranks = {36936}},
            {key = "strengthTotem", ranks = {8075, 8160, 8161, 10442, 25361}},
            {key = "searingTotem", ranks = {3599, 6363, 6364, 6365, 10437, 10438}},
            {key = "healingTotem", ranks = {5394, 6375, 6377, 10462, 10463}},
            {key = "manaTotem", ranks = {5675, 10495, 10496, 10497}},
            {key = "windfuryTotem", ranks = {8512, 10613, 10614}},
            {key = "tremorTotem", ranks = {8143}},
        }},
        {key = "buffGroup", label = "FRIENDLY_BUFFS", spells = {
            {friendlyBinding = "ShamanWaterWalking", ranks = {546}},
            {friendlyBinding = "ShamanWaterBreathing", ranks = {131}},
        }},
        {key = "utilityGroup", label = "CLASS_UTILITY", spells = {
            {key = "lightningShield", self = true, ranks = {324, 325, 905, 945, 8134, 10431, 10432}},
            {key = "ghostWolf", ranks = {2645}},
            {key = "curePoison", ranks = {526}},
            {key = "cureDisease", ranks = {2870}},
        }},
        {key = "interruptGroup", label = "INTERRUPTS", spells = {
            {key = "earthShock", binding = "ShamanEarthShock", interrupt = true,
                ranks = {8042, 8044, 8045, 8046, 10412, 10413, 10414}},
        }},
    }},
    DRUID = {module = "druid", label = "DRUID", groups = {
        {key = "buffGroup", label = "FRIENDLY_BUFFS", spells = {
            {friendlyBinding = "DruidMark", ranks = groupBuffRanks.DRUID},
            {friendlyBinding = "DruidGift", ranks = {21849, 21850, 26990, 26991, 48469, 48470}},
            {friendlyBinding = "DruidThorns", ranks = {467, 782, 1075, 8914, 9756, 9910}},
        }},
        {key = "supportGroup", label = "DRUID_REBIRTH", spells = {
            {key = "rebirth", ranks = {20484, 20739, 20742, 20747, 20748}},
        }},
        {key = "formGroup", label = "DRUID_FORMS", spells = {
            {key = "cat", binding = "DruidCat", ranks = {768}},
            {key = "bear", binding = "DruidBear", ranks = {5487, 9634}},
            {key = "travel", binding = "DruidTravel", ranks = {783}},
            {key = "aquatic", binding = "DruidAquatic", ranks = {1066}},
            {key = "flight", binding = "DruidFlight", ranks = {33943, 40120}},
            {key = "moonkin", binding = "DruidMoonkin", ranks = {24858}},
            {key = "tree", binding = "DruidTree", ranks = {33891}},
        }},
    }},
    ROGUE = {module = "rogue", label = "ROGUE", groups = {
        {key = "stealthGroup", label = "ROGUE_STEALTH", spells = {
            {key = "stealth", binding = "RogueStealth", ranks = {1784, 1785, 1786, 1787}},
        }},
        {key = "interruptGroup", label = "INTERRUPTS", spells = {
            {key = "kick", binding = "RogueKick", interrupt = true, ranks = {1766, 1767, 1768, 1769}},
        }},
        {key = "poisonGroup", label = "ROGUE_POISONS", spells = {}},
    }},
    WARRIOR = {module = "warrior", label = "WARRIOR", groups = {
        {key = "stanceGroup", label = "STANCES", spells = {
            {key = "battle", binding = "WarriorBattle", ranks = {2457}},
            {key = "defensive", binding = "WarriorDefensive", ranks = {71}},
            {key = "berserker", binding = "WarriorBerserker", ranks = {2458}},
        }},
        {key = "interruptGroup", label = "INTERRUPTS", spells = {
            {key = "pummel", binding = "WarriorPummel", interrupt = true, ranks = {6552, 6554}},
            {key = "shieldBash", binding = "WarriorShieldBash", interrupt = true, ranks = {72, 1671, 1672}},
        }},
        {key = "shoutGroup", label = "WARRIOR_SHOUTS", spells = {
            {key = "battle", binding = "WarriorBattleShout", self = true,
                ranks = {6673, 5242, 6192, 11549, 11550, 11551, 25289, 2048, 47436}},
            {key = "commanding", binding = "WarriorCommandingShout", self = true,
                ranks = {469, 47439, 47440}},
            {key = "demoralizing", binding = "WarriorDemoralizingShout", self = true,
                ranks = {1160, 6190, 11554, 11555, 11556, 25202, 25203, 47437}},
            {key = "challenging", binding = "WarriorChallengingShout", self = true, ranks = {1161}},
            {key = "intimidating", binding = "WarriorIntimidatingShout", self = true, ranks = {5246}},
        }},
    }},
}

local stanceNames = {[2457] = "BATTLE_STANCE", [71] = "DEFENSIVE_STANCE", [2458] = "BERSERKER_STANCE"}
local formSpellIDs = {}
for _, id in ipairs({768, 5487, 9634, 783, 1066, 33943, 40120, 24858, 33891}) do formSpellIDs[id] = true end
local stealthSpellIDs = {[1784] = true, [1785] = true, [1786] = true, [1787] = true}
local comboPower = Enum and Enum.PowerType and Enum.PowerType.ComboPoints or 4

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

local function pointValue(fn, ...)
    local ok, value = pcall(fn, ...)
    if not ok then return end
    if secret(value) then return value end
    return R.Number(value)
end

local function comboPoints()
    local current = pointValue(GetComboPoints, "player", "target")
    if not secret(current) and current == nil then current = pointValue(UnitPower, "player", comboPower) end
    local maximum = pointValue(UnitPowerMax, "player", comboPower)
    if not secret(maximum) and (not maximum or maximum <= 0) then maximum = 5 end
    return current, maximum
end

local function activeStance()
    local index = R.Number(R.Call(GetShapeshiftForm))
    if not index or index < 1 or not GetShapeshiftFormInfo then return end
    local ok, _, active, _, spellID = pcall(GetShapeshiftFormInfo, index)
    if ok and R.Boolean(active) == true then return R.Number(spellID) end
end

local function actions(group, preview)
    local entries = {}
    for _, spell in ipairs(group.spells) do
        for rank = #spell.ranks, 1, -1 do
            local id = spell.ranks[rank]
            if preview or R.SpellKnown(id) then
                local entry
                if spell.friendlyBinding then
                    entry = ns.FriendlyBuffs.Entry(spell.friendlyBinding, id, preview)
                else
                    entry = {key = spell.key, spellID = id, bindingID = spell.binding,
                        unit = spell.self and "player" or nil, interrupt = spell.interrupt}
                end
                if entry then entries[#entries + 1] = entry end
                break
            end
        end
    end
    return entries
end

local poisonFamilies = {
    {key = "instant", binding = "RogueInstantPoison", items = {6947, 6949, 6950, 8926, 8927, 8928, 21927, 43230, 43231},
        enchants = {323, 324, 325, 623, 624, 625, 2641, 3768, 3769}},
    {key = "deadly", binding = "RogueDeadlyPoison", items = {2892, 2893, 8984, 8985, 20844, 22053, 22054, 43232, 43233},
        enchants = {7, 8, 626, 627, 2630, 2642, 2643, 3770, 3771}},
    {key = "wound", binding = "RogueWoundPoison", items = {10918, 10920, 10921, 10922, 22055, 43234, 43235},
        enchants = {703, 704, 705, 706, 2644, 3772, 3773}},
    {key = "anesthetic", binding = "RogueAnestheticPoison", items = {21835, 43237}, enchants = {2640, 3774}},
    {key = "crippling", binding = "RogueCripplingPoison", items = {3775, 3776}, enchants = {22, 603}},
    {key = "mindNumbing", binding = "RogueMindNumbingPoison", items = {5237, 6951, 9186}, enchants = {35, 23, 643}},
}

local function poisonActions()
    local entries = {}
    local countOf = C_Item and C_Item.GetItemCount or GetItemCount
    for _, family in ipairs(poisonFamilies) do
        local itemID
        for index = #family.items, 1, -1 do
            local id = family.items[index]
            local count = R.Number(R.Call(countOf, id, false, false))
            if count and count > 0 then itemID = id break end
        end
        if itemID then
            entries[#entries + 1] = {key = family.key, itemID = itemID, enchants = family.enchants,
                bindingID = family.binding,
                macro = "/use item:" .. itemID .. "\n/use 16",
                macro2 = "/use item:" .. itemID .. "\n/use 17"}
        end
    end
    return entries
end

local function plainEnchant(id)
    return R.Number(id)
end

local function weaponEnchants()
    if type(GetWeaponEnchantInfo) ~= "function" then return end
    local ok, _, _, _, mainID, _, _, _, offID = pcall(GetWeaponEnchantInfo)
    if not ok then return end
    return plainEnchant(mainID), plainEnchant(offID)
end

local function createView(class, preview)
    local L = ns.L
    local hasStatus = class.module == "rogue" or class.module == "warrior" or class.module == "druid"
    local root
    if hasStatus then
        root = UI.CreatePanel(UIParent)
        root:SetSize(250, 31)
        UI.MakeMovable(root, class.module)
    else
        root = UI.CreateClassAnchor(nil, class.module, 250, 31)
    end
    root:Hide()
    local groups = {}
    for _, group in ipairs(class.groups) do
        groups[group.key] = UI.CreateClassGroup(root, class.module, group.key, L[group.label])
    end

    local status
    if hasStatus then
        status = UI.Text(root, 11, T.teal)
        status:SetPoint("LEFT", 12, 0)
    end

    local function makeButton(parent, entry)
        local hint = L.CLASS_ACTION_HINT
        if entry.macro2 then hint = L.POISON_HAND_HINT
        elseif entry.macro and not entry.itemID then hint = L.PRIEST_MACRO_NEAR_HINT end
        local button = UI.CreateClassAction(parent, entry, preview, T.icons.xp, L[class.label], hint)
        if entry.enchants then button.enchants = entry.enchants end
        if entry.enchants or stanceNames[entry.spellID] or formSpellIDs[entry.spellID] or stealthSpellIDs[entry.spellID] then
            button.activeOutline = UI.ActionOutline(button)
        end
        return button
    end

    local function writeCombo(target, previewValues)
        local current, maximum
        if previewValues then current, maximum = 3, 5 else current, maximum = comboPoints() end
        if secret(current) or secret(maximum) then
            if pcall(target.SetFormattedText, target, "%s %s/%s", L.COMBO_POINTS, current, maximum) then return end
            target:SetText(L.COMBO_POINTS .. " –")
        else
            local amount = current and (current .. "/" .. maximum) or "–"
            target:SetText(L.COMBO_POINTS .. " " .. amount)
        end
    end

    local function updateStatus()
        if class.module == "rogue" then
            writeCombo(status, preview)
            local id = preview and 1787 or activeStance()
            local state = id and stealthSpellIDs[id] and "active" or "inactive"
            for _, button in pairs(groups.stealthGroup.buttons) do
                UI.SetActionState(button.activeOutline, state)
            end
            local mainID, offID = weaponEnchants()
            for _, button in pairs(groups.poisonGroup.buttons) do
                local lit = false
                for _, id in ipairs(button.enchants or {}) do
                    if id == mainID or id == offID then lit = true break end
                end
                UI.SetActionState(button.activeOutline, lit and "active" or "inactive")
            end
        elseif class.module == "druid" then
            local id = preview and 768 or activeStance()
            if id == 768 then
                writeCombo(status, preview)
            elseif id then
                local name = R.Call(GetSpellInfo, id)
                status:SetText(type(name) == "string" and name or "")
            else
                status:SetText("")
            end
            for _, button in pairs(groups.formGroup.buttons) do
                UI.SetActionState(button.activeOutline, button.spellID == id and "active" or "inactive")
            end
        elseif class.module == "warrior" then
            local id = preview and 2457 or activeStance()
            local name = id and L[stanceNames[id]]
            status:SetText(name or L.NO_ACTIVE_STANCE)
            for _, button in pairs(groups.stanceGroup.buttons) do
                UI.SetActionState(button.activeOutline, button.spellID == id and "active" or "inactive")
            end
        end
    end

    local totems
    if class.module == "shaman" then
        totems = ns.Totems.Create(root, preview)
        totems.frame:SetPoint("TOPLEFT", root, "TOPLEFT", 14, 72)
    end

    local function renderView(show)
        local config = ns.db[class.module]
        local visible = show and config.enabled
        local showRoot = false
        for _, group in ipairs(class.groups) do
            local settings = config[group.key]
            local entries = visible and settings.enabled
                and (group.key == "poisonGroup" and poisonActions() or actions(group, preview)) or {}
            UI.RenderClassGroup(groups[group.key], settings, entries, visible, makeButton)
            showRoot = showRoot or #entries > 0
        end
        local showTotems = totems and visible and config.showTotemStatus
        if totems then totems.Render(showTotems == true) end
        updateStatus()
        if not root.dragging then UI.Place(root, class.module) end
        root:SetShown(showRoot or (visible and status ~= nil) or showTotems == true)
        if not preview then ns.Bindings.Refresh() end
    end
    return renderView, updateStatus
end

local render, previewRender
function S.Refresh()
    if not render then return end
    ns.CombatQueue.Request("classSupport", function()
        render(not ns.Preview.IsEnabled())
    end)
end

function S.Preview(enabled, classToken)
    local class = classes[classToken]
    if not previewRender and enabled and class then previewRender = createView(class, true) end
    if previewRender then previewRender(enabled) end
end

function S.Init()
    local _, classToken = UnitClass("player")
    local class = classes[classToken]
    if not class then return end
    local updateStatus
    render, updateStatus = createView(class, false)
    local events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    events:RegisterEvent("SPELLS_CHANGED")
    events:RegisterEvent("LEARNED_SPELL_IN_SKILL_LINE")
    if classToken == "ROGUE" then
        events:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
        events:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
        events:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
        events:RegisterUnitEvent("UNIT_MAXPOWER", "player")
        events:RegisterEvent("PLAYER_TARGET_CHANGED")
        events:RegisterEvent("BAG_UPDATE")
        events:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
    elseif classToken == "WARRIOR" then
        events:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
        events:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
    elseif classToken == "DRUID" then
        events:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
        events:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
        events:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
        events:RegisterUnitEvent("UNIT_MAXPOWER", "player")
        events:RegisterEvent("PLAYER_TARGET_CHANGED")
    end
    events:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_ENTERING_WORLD" or event == "SPELLS_CHANGED"
            or event == "LEARNED_SPELL_IN_SKILL_LINE" or event == "UPDATE_SHAPESHIFT_FORMS"
            or event == "BAG_UPDATE" then
            S.Refresh()
        else
            updateStatus()
        end
    end)
    S.Refresh()
end
