local _, ns = ...
local UI, T, R, L = ns.UI, ns.Theme, ns.Read, ns.L
ns.PartyView = {}

local width, headerHeight = 244, 22
local auraSize, auraGap, auraLimit = 17, 4, 4
local auraFilter = "HARMFUL|RAID"
local statusTexture = [[Interface\TargetingFrame\UI-StatusBar]]
local roleLabels = {TANK = "PARTY_TANK", HEALER = "PARTY_HEALER", DAMAGER = "PARTY_DAMAGE"}
local iconSize, iconStep = 12, 14
local manaClasses = {HUNTER = true, PALADIN = true, SHAMAN = true, MAGE = true,
    WARLOCK = true, PRIEST = true, DRUID = true}
local familyOrder = {"fortitude", "spirit", "shadow", "intellect", "mark", "blessing"}
local manaFamilies = {spirit = true, intellect = true}
local groupRanks = {
    fortitude = {21562, 21564, 25392, 48161, 48162},
    spirit = {27681, 32999, 48073, 48074},
    shadow = {27683, 39374, 48169, 48170},
    intellect = {23028, 27126, 27127, 42995, 43002},
    mark = {21849, 21850, 26990, 26991, 48469, 48470},
    blessing = {25895},
}
local priestFamilies = {fortitude = "fortitude", spirit = "divineSpirit", shadow = "shadowProtection"}
local classFamilies = {intellect = "MAGE", mark = "DRUID"}
local blessingKeys = {might = true, greaterMight = true, wisdom = true, greaterWisdom = true,
    kings = true, greaterKings = true, salvation = true}
local blessingLines = {
    {25782, 25916},
    {19740, 19834, 19835, 19836, 19837, 19838, 25291, 27140, 48931, 48932},
    {25894, 25918},
    {19742, 19850, 19852, 19853, 19854, 25290, 27142, 48935, 48936},
    {25898},
    {20217},
    {25895},
    {1038},
}
local previewSpells = {fortitude = 1243, spirit = 14752, shadow = 976}

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

local function readDisplay(api, ...)
    if type(api) ~= "function" then return nil end
    local ok, value = pcall(api, ...)
    if ok then return value end
end

local function setDisplay(object, setter, value, fallback)
    if (secret(value) or value ~= nil) and pcall(setter, object, value) then return end
    setter(object, fallback)
end

local function setBar(bar, current, maximum)
    local numericMax = R.Number(maximum)
    if not ((secret(maximum) or (numericMax and numericMax > 0)) and pcall(bar.SetMinMaxValues, bar, 0, maximum)) then
        bar:SetMinMaxValues(0, 1)
    end
    setDisplay(bar, bar.SetValue, current, 0)
end

local function createBar(parent)
    local track = UI.Rect(parent, T.inset, "ARTWORK")
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetAllPoints(track)
    bar:SetStatusBarTexture(statusTexture)
    return bar, track
end

local function portraitFallback(portrait, class)
    local coords = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
    if coords then
        portrait:SetTexture([[Interface\Glues\CharacterCreate\UI-CharacterCreate-Classes]])
        portrait:SetTexCoord(unpack(coords))
    else
        portrait:SetTexture(T.icons.settings)
        portrait:SetTexCoord(0, 1, 0, 1)
    end
end

local function auraRegions(button)
    UI.DecorateActionButton(button)
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", -2, 2)
    local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    cooldown:SetAllPoints(icon)
    cooldown:SetReverse(true)
    cooldown:SetDrawBling(false)
    cooldown:SetHideCountdownNumbers(true)
    UI.SetActionState(UI.ActionOutline(button), "active")
    return icon, cooldown
end

local function nativeAuras(dock, unit, limit, size)
    local ok, container = pcall(CreateFrame, "AuraContainer", nil, dock, "CustomAuraContainerTemplate")
    if not ok or not container then return end
    ok = pcall(function()
        container:SetPoint("TOPLEFT")
        container:SetFlowLayoutMaximumLineSize(limit * (size + auraGap))
        container:AddAuraGroup("Dispellable", auraFilter, {
            maxFrameCount = limit,
            layout = {elementWidth = size, elementHeight = size, elementSpacing = auraGap},
            initializeFrame = function(button)
                local icon, cooldown = auraRegions(button)
                button:SetIcon(icon)
                button:SetDurationCooldown(cooldown)
                button:SetTooltipAnchorPoint("ANCHOR_RIGHT")
                if button.SetMouseClickEnabled then button:SetMouseClickEnabled(false) end
                if button.EnableMouseMotion then button:EnableMouseMotion(true) end
                if button.SetPropagateMouseMotion then button:SetPropagateMouseMotion(true) end
            end,
        })
        container:SetUnit(unit)
    end)
    if ok then return container end
    container:Hide()
end

local function fallbackAuras(dock, limit, size)
    local buttons = {}
    for index = 1, limit do
        local button = CreateFrame("Frame", nil, dock)
        button:SetSize(size, size)
        button:SetPoint("TOPLEFT", (index - 1) * (size + auraGap), 0)
        button.icon, button.cooldown = auraRegions(button)
        button:Hide()
        button:EnableMouse(true)
        button:SetScript("OnEnter", function(self)
            if not self.aura or not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if self.aura.spellId and GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(self.aura.spellId)
            elseif self.aura.name then GameTooltip:SetText(self.aura.name) end
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function(self)
            if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
        buttons[index] = button
    end
    return buttons
end

local function updateAuras(card)
    if not card.auras then return end
    local api = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    for index, button in ipairs(card.auras) do
        local aura = R.Call(api, card.unit, index, auraFilter)
        if type(aura) == "table" then
            button.aura = aura
            setDisplay(button.icon, button.icon.SetTexture, aura.icon, nil)
            local duration, expiry = R.Number(aura.duration), R.Number(aura.expirationTime)
            if duration and duration > 0 and expiry and expiry > GetTime() then
                button.cooldown:SetCooldown(expiry - duration, duration, R.Number(aura.timeMod) or 1)
            else
                button.cooldown:Clear()
            end
            button:Show()
        else
            button.aura = nil
            button:Hide()
        end
    end
end

local function openMenu(frame, unit, ...)
    if type(CompactUnitFrame_OpenMenu) == "function" then
        CompactUnitFrame_OpenMenu(frame, unit, ...)
    elseif type(UnitPopup_OpenMenu) == "function" then
        UnitPopup_OpenMenu("PARTY", {ownerFrame = frame, unit = unit})
    end
end

local function showUnitTooltip(card)
    local tooltip, button, unit = GameTooltip, card.button, card.unit
    if not tooltip or R.Boolean(R.Call(UnitExists, unit)) ~= true then return end
    if GameTooltip_SetDefaultAnchor then GameTooltip_SetDefaultAnchor(tooltip, button)
    else tooltip:SetOwner(button, "ANCHOR_RIGHT") end
    local ok, shown = pcall(tooltip.SetUnit, tooltip, unit)
    if ok and (secret(shown) or shown) then
        local unnamed
        for _, icon in ipairs(card.buffIcons) do
            if icon:IsShown() then
                if icon.spellName then tooltip:AddLine(icon.spellName, unpack(T.goldLight))
                else unnamed = true end
            end
        end
        if unnamed and L.PARTY_MISSING_BUFF then
            tooltip:AddLine(L.PARTY_MISSING_BUFF, unpack(T.goldLight))
        end
        tooltip:Show()
    end
end

local function hideUnitTooltip(button)
    if GameTooltip and GameTooltip:IsOwned(button) then GameTooltip:Hide() end
end

local function inCombat()
    return type(InCombatLockdown) == "function" and InCombatLockdown()
end

local function createCard(root, index, preview)
    local unit = "party" .. index
    local holder = CreateFrame("Frame", nil, root)
    local button = CreateFrame("Button", nil, holder, not preview and "SecureUnitButtonTemplate" or nil)
    button:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
    UI.DecorateGroup(button)
    button:Hide()

    local portraitFrame = CreateFrame("Frame", nil, button)
    UI.DecorateActionButton(portraitFrame)
    local portrait = portraitFrame:CreateTexture(nil, "ARTWORK")
    portrait:SetPoint("TOPLEFT", 4, -4)
    portrait:SetPoint("BOTTOMRIGHT", -4, 4)

    local name = UI.Text(button, 13, T.goldLight)
    name:SetWordWrap(false)
    local role = UI.Text(button, 9, T.muted)
    local threat = UI.Text(button, 11, T.teal)
    threat:SetPoint("RIGHT", role, "LEFT", -4, 0)
    threat:Hide()
    threat.partyThreat = true
    local buffIcons = {}
    for position, family in ipairs(familyOrder) do
        local icon = button:CreateTexture(nil, "OVERLAY")
        icon:SetSize(iconSize, iconSize)
        icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        icon:Hide()
        icon.family = family
        buffIcons[position] = icon
    end
    local health, healthTrack = createBar(button)
    health:SetStatusBarColor(unpack(T.good))
    local amount = UI.Text(health, 9, T.text)
    amount:SetJustifyH("RIGHT")
    amount:SetPoint("RIGHT", -4, 0)
    local power, powerTrack = createBar(button)

    local castRow = CreateFrame("Frame", nil, button)
    castRow:SetHeight(16)
    castRow:Hide()
    local castBackdrop = UI.Rect(castRow, {T.inset[1], T.inset[2], T.inset[3], 1}, "BACKGROUND")
    castBackdrop:SetAllPoints()
    castBackdrop:Hide()
    castBackdrop.partyCastBackdrop = true
    local castIcon = castRow:CreateTexture(nil, "ARTWORK")
    castIcon:SetSize(16, 16)
    castIcon:SetPoint("LEFT", 0, 0)
    castIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    castIcon.partyCastIcon = true
    local castName = UI.Text(castRow, 11, T.text)
    castName:SetPoint("TOPLEFT", 20, 0)
    castName:SetPoint("TOPRIGHT", 0, 0)
    castName:SetWordWrap(false)
    castName.partyCastName = true
    local castTrack = UI.Rect(castRow, T.inset, "BACKGROUND")
    castTrack:SetPoint("BOTTOMLEFT", 20, 0)
    castTrack:SetPoint("BOTTOMRIGHT", 0, 0)
    castTrack:SetHeight(3)
    local castBar = CreateFrame("StatusBar", nil, castRow)
    castBar:SetAllPoints(castTrack)
    castBar:SetStatusBarTexture(statusTexture)
    castBar:SetMinMaxValues(0, 1)
    castBar.partyCast = true

    local dock = CreateFrame("Frame", nil, button)
    dock:SetSize(auraLimit * (auraSize + auraGap), auraSize)
    local native = not preview and nativeAuras(dock, unit, auraLimit, auraSize)
    local card = {button = button, holder = holder, unit = unit, portraitFrame = portraitFrame, portrait = portrait,
        name = name, role = role, threat = threat, buffIcons = buffIcons,
        health = health, healthTrack = healthTrack, amount = amount, power = power, powerTrack = powerTrack,
        castRow = castRow, castBackdrop = castBackdrop, castIcon = castIcon, castName = castName, castBar = castBar,
        dock = dock, outline = UI.ActionOutline(button),
        auras = not native and fallbackAuras(dock, auraLimit, auraSize) or nil,
    }
    local pet = CreateFrame("Button", nil, holder, not preview and "SecureUnitButtonTemplate" or nil)
    pet:SetHeight(18)
    pet:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, 0)
    pet:SetPoint("TOPRIGHT", button, "BOTTOMRIGHT", 0, 0)
    pet:Hide()
    pet.partyPet = true
    local petHealth, petTrack = createBar(pet)
    petHealth:SetStatusBarColor(unpack(T.good))
    petTrack:ClearAllPoints()
    petTrack:SetPoint("RIGHT", -4, 0)
    petTrack:SetSize(80, 8)
    local petName = UI.Text(pet, 11, T.text)
    petName:SetPoint("LEFT", 4, 0)
    petName:SetPoint("RIGHT", petTrack, "LEFT", -4, 0)
    petName:SetWordWrap(false)
    card.pet, card.petName, card.petHealth = pet, petName, petHealth
    card.petUnit = "partypet" .. index
    card.petShown = false
    if not preview then
        SecureUnitButton_OnLoad(pet, card.petUnit)
        pet:EnableMouse(true)
        if ns.Healing then ns.Healing.Register(pet) end
    end
    if not preview then
        SecureUnitButton_OnLoad(button, unit, openMenu)
        button.unit = unit
        if ns.Healing then ns.Healing.Register(button) end
        button:EnableMouse(true)
        button:SetScript("OnEnter", function() showUnitTooltip(card) end)
        button:SetScript("OnLeave", hideUnitTooltip)
        button:SetScript("OnHide", hideUnitTooltip)
        card.portraitMenu = UI.UnitMenuButton(portraitFrame, unit, openMenu,
            function() showUnitTooltip(card) end, function() hideUnitTooltip(button) end)
    end
    return card
end

local function placeTrack(track, left, right, y, height)
    track:ClearAllPoints()
    track:SetPoint("TOPLEFT", left, y)
    track:SetPoint("TOPRIGHT", right, y)
    track:SetHeight(height)
end

local function placeBuffIcons(card)
    local shown = 0
    for _, icon in ipairs(card.buffIcons) do
        icon:ClearAllPoints()
        if icon:IsShown() then
            icon:SetPoint("TOPRIGHT", -10 - shown * iconStep, card.iconY)
            shown = shown + 1
        end
    end
end

local function placeIdentity(card)
    local shown = 0
    for _, icon in ipairs(card.buffIcons) do
        if icon:IsShown() then shown = shown + 1 end
    end
    local nameX, roleX = -66, -11
    if shown > 0 then
        local shift = (3 - shown) * iconStep
        nameX, roleX = -111 + shift, -55 + shift
    end
    local nameY = card.nameY
    card.name:ClearAllPoints()
    card.name:SetPoint("TOPLEFT", card.nameLeft, nameY)
    card.name:SetPoint("TOPRIGHT", nameX, nameY)
    card.role:ClearAllPoints()
    card.role:SetPoint("TOPRIGHT", roleX, nameY - 2)
end

local function layoutCard(card, y, compact, showPortrait, showMissingBuff, height, gap)
    local left = showPortrait and (compact and 43 or 56) or 11
    local nameY = compact and -4 or -8
    local barRight = compact and -99 or -11
    local button = card.button
    local holder = card.holder
    if not inCombat() then
        holder:SetSize(width, height + (card.petShown and 18 or 0))
        holder:ClearAllPoints()
        holder:SetPoint("TOPLEFT", 0, -y)
        button:SetSize(width, height)
        card.laidHeight = height
    end
    card.castRow:ClearAllPoints()
    local pending = card.castShown and card.laidHeight ~= (compact and 66 or 94)
    card.castBackdrop:SetShown(pending)
    if pending then
        card.castRow:SetFrameLevel((button:GetFrameLevel() or 0) + 5)
        if compact then
            card.castRow:SetPoint("TOPLEFT", 8, -4)
            card.castRow:SetPoint("TOPRIGHT", -8, -4)
        else
            card.castRow:SetPoint("TOPLEFT", left, -49)
            card.castRow:SetPoint("TOPRIGHT", barRight, -49)
        end
    else
        card.castRow:SetPoint("BOTTOMLEFT", 8, 4)
        card.castRow:SetPoint("BOTTOMRIGHT", -8, 4)
    end
    if inCombat() then return end

    card.portraitFrame:ClearAllPoints()
    card.portraitFrame:SetSize(compact and 27 or 38, compact and 27 or 38)
    card.portraitFrame:SetPoint("TOPLEFT", compact and 8 or 10, compact and -7 or -10)
    card.portraitFrame:SetShown(showPortrait)
    card.nameLeft, card.nameY = left, nameY
    card.iconY = nameY - 1
    placeBuffIcons(card)
    placeIdentity(card)

    placeTrack(card.healthTrack, left, barRight, compact and -22 or -26, compact and 8 or 11)
    placeTrack(card.powerTrack, left, barRight, compact and -34 or -41, compact and 3 or 4)
    card.dock:ClearAllPoints()
    if compact then card.dock:SetPoint("TOPRIGHT", -10, -22)
    else card.dock:SetPoint("TOPLEFT", left, -49) end
end

local function layoutCards(root, cards, compact, showPortrait, showMissingBuff)
    local base, gap = compact and 44 or 72, compact and 4 or 6
    local y, bottom = headerHeight + gap, headerHeight
    for _, card in ipairs(cards) do
        local height = base + (card.castShown and 22 or 0)
        layoutCard(card, y, compact, showPortrait, showMissingBuff, height, gap)
        bottom = y + height + (card.petShown and 18 or 0)
        y = bottom + gap
    end
    if not inCombat() then
        root:SetSize(width, bottom)
        root:SetHitRectInsets(0, 0, 0, bottom - headerHeight)
    end
end

local function amount(value)
    if secret(value) then return value end
    local number = R.Number(value)
    return number and ns.Format.Number(number) or "–"
end

local function updateHealth(card, current, maximum)
    setBar(card.health, current, maximum)
    if not pcall(card.amount.SetFormattedText, card.amount, "%s / %s", amount(current), amount(maximum)) then
        card.amount:SetText("– / –")
    end
end

local function updatePower(card, current, maximum, powerType)
    local color = PowerBarColor and PowerBarColor[powerType]
    if color then card.power:SetStatusBarColor(color.r, color.g, color.b)
    else card.power:SetStatusBarColor(unpack(T.teal)) end
    setBar(card.power, current, maximum)
end

local function updateIdentity(card)
    local unit = card.unit
    setDisplay(card.name, card.name.SetText, readDisplay(UnitName, unit), L.PARTY_MEMBER)
    if not card.portraitFrame:IsShown() then return end
    card.portrait:SetTexCoord(0, 1, 0, 1)
    if not SetPortraitTexture or not pcall(SetPortraitTexture, card.portrait, unit) then
        portraitFallback(card.portrait)
    end
end

local function updateState(card)
    local unit = card.unit
    local label
    if R.Boolean(R.Call(UnitIsConnected, unit)) == false then label = "PARTY_OFFLINE"
    elseif R.Boolean(R.Call(UnitIsDeadOrGhost, unit)) == true then label = "PARTY_DEAD"
    else label = roleLabels[R.Call(UnitGroupRolesAssigned, unit)] end
    card.role:SetText(L[label] or "")
end

local threatWarning = {0.80, 0.30, 0.25, 1}
local threatEvents = {
    UNIT_THREAT_LIST_UPDATE = true, UNIT_THREAT_SITUATION_UPDATE = true,
    PLAYER_TARGET_CHANGED = true, PLAYER_REGEN_DISABLED = true, PLAYER_REGEN_ENABLED = true,
}

local function paintThreat(label, data)
    if not data then label:Hide(); return end
    local color = T.teal
    if data.state == "warning" then color = threatWarning
    elseif data.state == "attention" then color = T.goldLight
    elseif data.state == "tanking" then color = T.good end
    label:SetTextColor(unpack(color))
    local percent = R.Number(data.percent)
    if percent then
        label:SetText(("%d%%"):format(math.floor(percent + 0.5)))
    elseif not (ns.TargetModel and ns.TargetModel.Present(data.percent))
        or not pcall(label.SetFormattedText, label, "%s%%", data.percent) then
        label:SetText("–")
    end
    label:Show()
end

local function updateRange(card)
    local dim = false
    if type(UnitInRange) == "function" and R.Boolean(R.Call(UnitIsConnected, card.unit)) == true then
        local ok, inRange, checkedRange = pcall(UnitInRange, card.unit)
        dim = ok and R.Boolean(checkedRange) == true and R.Boolean(inRange) == false
    end
    card.button:SetAlpha(dim and 0.55 or 1)
end

local function spellName(id)
    local info = R.Call(C_Spell and C_Spell.GetSpellInfo or GetSpellInfo, id)
    if type(info) == "table" then info = info.name end
    return type(info) == "string" and info ~= "" and info or nil
end

local function spellTexture(id)
    return R.Call(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture, id)
end

local function familySpells(family)
    local lists = {groupRanks[family]}
    if priestFamilies[family] then
        for _, entry in ipairs(ns.PriestModel and ns.PriestModel.SpellActions or {}) do
            if entry.key == priestFamilies[family] then lists[#lists + 1] = entry.spells end
        end
    elseif classFamilies[family] then
        lists[#lists + 1] = ns.ClassSupport and ns.ClassSupport.GroupBuffRanks(classFamilies[family])
    elseif family == "blessing" then
        for _, entry in ipairs(ns.PaladinModel and ns.PaladinModel.SpellGroups or {}) do
            if blessingKeys[entry.key] then lists[#lists + 1] = entry.spells end
        end
    end
    return lists
end

local function knownBlessing(ids)
    for _, line in ipairs(blessingLines) do
        local known
        for _, id in ipairs(line) do
            if ids[id] and R.SpellKnown(id) then known = id end
        end
        if known then return known end
    end
end

local function learnedFamilies()
    local result = {}
    for _, family in ipairs(familyOrder) do
        local ids, best = {}, nil
        for _, list in ipairs(familySpells(family)) do
            for _, id in ipairs(list) do
                ids[id] = true
                if R.SpellKnown(id) and (not best or id > best) then best = id end
            end
        end
        if family == "blessing" then best = knownBlessing(ids) end
        if best then
            result[#result + 1] = {family = family, ids = ids, spellName = spellName(best),
                texture = spellTexture(best), manaOnly = manaFamilies[family] == true}
        end
    end
    if #result > 0 then return result end
end

local function memberUsesMana(unit)
    local class = R.Call(function()
        local _, token = UnitClass(unit)
        return token
    end)
    return type(class) == "string" and manaClasses[class] == true
end

local function missingFamilies(unit, families)
    local missing = {}
    if not families or R.Boolean(R.Call(UnitIsConnected, unit)) ~= true
        or R.Boolean(R.Call(UnitIsDeadOrGhost, unit)) ~= false
        or R.Boolean(R.Call(UnitIsVisible, unit)) ~= true then return missing end
    local isRestricted = C_Secrets and C_Secrets.ShouldAurasBeSecret
    if isRestricted and R.Boolean(R.Call(isRestricted)) ~= false then return missing end
    local getter = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    local present, complete = {}, false
    for index = 1, 80 do
        local ok, aura = R.Try(getter, unit, index, "HELPFUL")
        if not ok or (aura ~= nil and type(aura) ~= "table") then return missing end
        if aura == nil then complete = true break end
        local id = R.Number(R.Call(function() return aura.spellId end))
        if not id then return missing end
        present[id] = true
    end
    if not complete then return missing end
    local mana
    for _, entry in ipairs(families) do
        local covered = false
        for id in pairs(entry.ids) do
            if present[id] then covered = true break end
        end
        if not covered and entry.manaOnly then
            if mana == nil then mana = memberUsesMana(unit) end
            covered = not mana
        end
        if not covered then missing[entry.family] = entry end
    end
    return missing
end

local function showMissingBuffs(card, missing)
    local changed = false
    for _, icon in ipairs(card.buffIcons) do
        local entry = missing and missing[icon.family]
        local name = entry and entry.spellName or false
        if (entry ~= nil) ~= icon:IsShown() or name ~= icon.spellName then changed = true end
        icon.spellName = name
        if entry then
            icon.texture = entry.texture
            icon:SetTexture(entry.texture)
        end
        icon:SetShown(entry ~= nil)
    end
    placeBuffIcons(card)
    placeIdentity(card)
    if changed and GameTooltip and GameTooltip:IsOwned(card.button) then showUnitTooltip(card) end
end

local function hideCast(card)
    card.castShown = false
    card.castRow:SetScript("OnUpdate", nil)
    card.castRow:Hide()
end

local function paintCast(card, cast, progress)
    card.castShown = true
    card.castRow:Show()
    setDisplay(card.castName, card.castName.SetText, cast.name, L.TARGET_CAST)
    setDisplay(card.castIcon, card.castIcon.SetTexture, cast.icon, nil)
    local color = T.gold
    if cast.interruptible == false then color = T.muted
    elseif cast.channel then color = T.teal end
    card.castBar:SetStatusBarColor(unpack(color))
    setBar(card.castBar, progress or 0, 1)
    card.cast = cast
    if cast.endTime then
        card.castRow:SetScript("OnUpdate", function()
            local value = ns.TargetModel.CastProgress(card.cast, GetTime())
            if value == nil then
                card.castRow:SetScript("OnUpdate", nil)
                hideCast(card)
                if card.relayout then card.relayout() end
            else
                setBar(card.castBar, value, 1)
            end
        end)
    else
        card.castRow:SetScript("OnUpdate", nil)
    end
end

local function updateCast(card, enabled)
    local show = enabled
    if show then
        local dead = R.Boolean(R.Call(UnitIsDeadOrGhost, card.unit)) == true
        local offline = R.Boolean(R.Call(UnitIsConnected, card.unit)) == false
        local cast = (not dead and not offline) and ns.TargetModel.Cast(card.unit) or nil
        show = cast ~= nil
        if show then
            local progress = ns.TargetModel.CastProgress(cast, GetTime())
            if cast.endTime and progress == nil then show = false end
            if show then paintCast(card, cast, progress) end
        end
    end
    if not show then hideCast(card) end
    return show
end

local castEvents = {UNIT_SPELLCAST_START = true, UNIT_SPELLCAST_DELAYED = true,
    UNIT_SPELLCAST_CHANNEL_START = true, UNIT_SPELLCAST_CHANNEL_UPDATE = true,
    UNIT_SPELLCAST_EMPOWER_START = true, UNIT_SPELLCAST_EMPOWER_UPDATE = true,
    UNIT_SPELLCAST_INTERRUPTIBLE = true, UNIT_SPELLCAST_NOT_INTERRUPTIBLE = true,
    UNIT_SPELLCAST_STOP = true, UNIT_SPELLCAST_CHANNEL_STOP = true, UNIT_SPELLCAST_EMPOWER_STOP = true,
    UNIT_SPELLCAST_FAILED = true, UNIT_SPELLCAST_FAILED_QUIET = true, UNIT_SPELLCAST_INTERRUPTED = true,
    UNIT_CONNECTION = true, UNIT_FLAGS = true}
local rangeEvents = {UNIT_IN_RANGE_UPDATE = true, UNIT_CONNECTION = true, UNIT_PHASE = true,
    PLAYER_REGEN_DISABLED = true, PLAYER_REGEN_ENABLED = true}
local spellEvents = {SPELLS_CHANGED = true, LEARNED_SPELL_IN_SKILL_LINE = true}

-- Shared with the raid tiles. A tile is a table with unit, button and auras like a card.
local shared = ns.PartyView
shared.SetDisplay, shared.ReadDisplay, shared.SetBar = setDisplay, readDisplay, setBar
shared.NativeAuras, shared.FallbackAuras, shared.UpdateAuras = nativeAuras, fallbackAuras, updateAuras
shared.LearnedFamilies, shared.MissingFamilies = learnedFamilies, missingFamilies
shared.UpdateRange, shared.OpenMenu = updateRange, openMenu

function ns.PartyView.Create(preview)
    local root = CreateFrame("Frame", nil, UIParent, not preview and "SecureHandlerStateTemplate" or nil)
    root:SetClampedToScreen(true)
    UI.MakeMovable(root, "party")
    root:Hide()
    local title = CreateFrame("Frame", nil, root)
    title:SetSize(width, headerHeight)
    title:SetPoint("TOPLEFT")
    UI.DecorateGroup(title)
    local label = UI.Text(title, 12, T.goldLight)
    label:SetPoint("LEFT", 10, 0)
    label:SetText(L.PARTY_MEMBERS)

    if not preview then
        local addons = C_AddOns
        if addons and addons.LoadAddOn and addons.IsAddOnLoaded and not addons.IsAddOnLoaded("Blizzard_AuraContainer") then
            pcall(addons.LoadAddOn, "Blizzard_AuraContainer")
        end
    end
    local cards = {}
    for index = 1, 4 do cards[index] = createCard(root, index, preview) end
    local live, compact, portraitEnabled, buffHintEnabled, castsEnabled, families = false
    local threatEnabled = true
    local petsEnabled = true
    local function updateThreat(card)
        local data
        if threatEnabled and ns.TargetModel and ns.TargetModel.UnitThreat then
            data = ns.TargetModel.UnitThreat(card.unit)
        end
        paintThreat(card.threat, data)
    end
    local petEvents = {
        UNIT_PET = true, UNIT_HEALTH = true, UNIT_MAXHEALTH = true,
        UNIT_NAME_UPDATE = true, PLAYER_REGEN_ENABLED = true,
    }
    local function paintPet(card)
        local exists = R.Boolean(R.Call(UnitExists, card.petUnit))
        if exists == nil then return nil end
        if exists ~= true then
            card.petName:SetText("")
            setBar(card.petHealth, 0, 1)
            return false
        end
        setDisplay(card.petName, card.petName.SetText, readDisplay(UnitName, card.petUnit), "")
        setBar(card.petHealth, readDisplay(UnitHealth, card.petUnit), readDisplay(UnitHealthMax, card.petUnit))
        return true
    end
    local function syncPet(card)
        if inCombat() then
            if card.pet:IsShown() then paintPet(card) end
            return false
        end
        local painted = paintPet(card)
        if painted == nil then return false end
        local show = petsEnabled and painted
        local changed = show ~= (card.petShown == true)
        card.petShown = show == true
        card.pet:SetShown(show == true)
        return changed
    end
    local function relayout()
        layoutCards(root, cards, compact, portraitEnabled, buffHintEnabled)
    end
    for _, card in ipairs(cards) do card.relayout = relayout end

    local view = {frame = root}
    function view.ApplySettings(config)
        local nextCompact = config.compact == true
        local nextPortrait = config.showPortrait ~= false
        local nextBuffHint = config.showMissingBuff == true
        local nextCasts = config.showCasts ~= false
        local nextThreat = config.showThreat ~= false
        local nextPets = config.showPets ~= false
        if compact == nextCompact and portraitEnabled == nextPortrait and buffHintEnabled == nextBuffHint
            and castsEnabled == nextCasts and threatEnabled == nextThreat and petsEnabled == nextPets then return end
        compact, portraitEnabled, buffHintEnabled, castsEnabled, threatEnabled, petsEnabled =
            nextCompact, nextPortrait, nextBuffHint, nextCasts, nextThreat, nextPets
        if not castsEnabled then
            for _, card in ipairs(cards) do hideCast(card) end
        end
        if not inCombat() then
            for _, card in ipairs(cards) do syncPet(card) end
        end
        layoutCards(root, cards, compact, portraitEnabled, buffHintEnabled)
    end

    function view.SetLive(enabled)
        if live == enabled then return end
        live = enabled
        if enabled then
            for _, card in ipairs(cards) do RegisterUnitWatch(card.button) end
            RegisterStateDriver(root, "visibility", "[group:raid] hide; [group:party] show; hide")
        else
            UnregisterStateDriver(root, "visibility")
            root:Hide()
            for _, card in ipairs(cards) do
                UnregisterUnitWatch(card.button)
                card.button:Hide()
                card.button:SetAlpha(1)
                showMissingBuffs(card, nil)
            end
        end
    end

    function view.Render(event, changedUnit)
        if not live then return end
        if not event or spellEvents[event] then families = buffHintEnabled and learnedFamilies() or nil end
        local castChanged, petChanged = false, false
        for _, card in ipairs(cards) do
            local unit = card.unit
            local matchesUnit = not changedUnit or changedUnit == unit
            if (matchesUnit or changedUnit == card.petUnit) and (not event or petEvents[event]) then
                if syncPet(card) then petChanged = true end
            end
            local exists = matchesUnit and R.Boolean(R.Call(UnitExists, unit)) == true
            if exists then
                if not event or event == "UNIT_NAME_UPDATE" or event == "UNIT_PORTRAIT_UPDATE" or event == "UNIT_CONNECTION" then
                    updateIdentity(card)
                end
                if not event or event == "UNIT_CONNECTION" or event == "UNIT_FLAGS" or event == "UNIT_HEALTH" then
                    updateState(card)
                end
                if not event or threatEvents[event] then updateThreat(card) end
                if not event or event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
                    updateHealth(card, readDisplay(UnitHealth, unit), readDisplay(UnitHealthMax, unit))
                end
                if not event or event == "UNIT_POWER_UPDATE" or event == "UNIT_MAXPOWER" or event == "UNIT_DISPLAYPOWER" then
                    updatePower(card, readDisplay(UnitPower, unit), readDisplay(UnitPowerMax, unit),
                        R.Number(R.Call(UnitPowerType, unit)))
                end
                if not event or event == "UNIT_AURA" then updateAuras(card) end
                if not event or rangeEvents[event] then updateRange(card) end
                if not event or rangeEvents[event] or spellEvents[event] or event == "UNIT_AURA" or event == "UNIT_FLAGS" then
                    showMissingBuffs(card, missingFamilies(unit, families))
                end
                if not event or castEvents[event] then
                    local before = card.castShown == true
                    if updateCast(card, castsEnabled) ~= before then castChanged = true end
                end
                if not event or event == "PLAYER_TARGET_CHANGED" then
                    local selected = R.Boolean(R.Call(UnitIsUnit, unit, "target")) == true
                    UI.SetActionState(card.outline, selected and "active" or "inactive")
                end
            elseif matchesUnit then
                card.button:SetAlpha(1)
                showMissingBuffs(card, nil)
                paintThreat(card.threat, nil)
                if card.castShown then castChanged = true end
                hideCast(card)
            end
        end
        if petChanged or castChanged or event == "PLAYER_REGEN_ENABLED" then
            layoutCards(root, cards, compact, portraitEnabled, buffHintEnabled)
        end
    end

    function view.ShowPreview()
        local classes = {"WARRIOR", "PRIEST", "ROGUE", "MAGE"}
        local names = {"Brom", "Liora", "Mara", "Tavin"}
        local roles = {"PARTY_TANK", "PARTY_HEALER", "PARTY_DAMAGE", "PARTY_DAMAGE"}
        local health = {2450, 1900, 1080, 2200}
        local powers = {1, 0, 3, 0}
        for index, card in ipairs(cards) do
            card.name:SetText(names[index])
            card.role:SetText(L[roles[index]])
            paintThreat(card.threat, threatEnabled and index == 2 and {percent = 92, state = "warning"} or nil)
            portraitFallback(card.portrait, classes[index])
            updateHealth(card, health[index], 2500)
            updatePower(card, 90 - index * 10, 100, powers[index])
            card.button:SetAlpha(index == 4 and 0.55 or 1)
            local missing
            if buffHintEnabled and index == 2 then
                missing = {}
                for family, id in pairs(previewSpells) do
                    missing[family] = {texture = spellTexture(id), spellName = spellName(id)}
                end
            end
            showMissingBuffs(card, missing)
            UI.SetActionState(card.outline, index == 2 and "active" or "inactive")
            card.button:Show()
            local samplePet = petsEnabled and index == 2
            card.petShown = samplePet == true
            card.pet:SetShown(samplePet == true)
            if samplePet then
                card.petName:SetText("Wolf")
                setBar(card.petHealth, 60, 100)
            end
        end
        for _, card in ipairs(cards) do hideCast(card) end
        if castsEnabled then
            paintCast(cards[2], {name = L.TARGET_CAST_DEMO, icon = 135812, interruptible = true}, 0.5)
        end
        layoutCards(root, cards, compact, portraitEnabled, buffHintEnabled)
        local sample = cards[3].auras[1]
        sample.icon:SetTexture(136016)
        sample:Show()
        root:Show()
    end

    view.ApplySettings(ns.db and ns.db.party or {})
    return view
end
