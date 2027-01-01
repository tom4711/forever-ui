local _, ns = ...
local UI,T=ns.UI,ns.Theme
ns.Options={}
local frame,refreshers
local function check(parent,label,y,read,write)
    local button=CreateFrame("CheckButton",nil,parent)
    button:SetSize(22,22);button:SetPoint("TOPLEFT",24,y);UI.DecorateControl(button)
    button:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
    local tick=button:GetCheckedTexture();tick:ClearAllPoints();tick:SetPoint("TOPLEFT",1,-1);tick:SetPoint("BOTTOMRIGHT",-1,1)
    tick:SetVertexColor(1,0.85,0.5)
    local text=UI.Text(parent,13,T.text);text:SetPoint("LEFT",button,"RIGHT",10,0);text:SetText(label)
    refreshers[#refreshers+1]=function() button:SetChecked(read()) end
    button:SetScript("OnClick",function()
        write(not read());ns.Refresh();ns.Options.Refresh()
    end)
end
local function scale(parent,moduleName,label,y)
    local text=UI.Text(parent,13,T.text);text:SetPoint("TOPLEFT",24,y);text:SetText(label)
    local value=UI.Text(parent,13,T.goldLight);value:SetPoint("TOPRIGHT",-65,y)
    refreshers[#refreshers+1]=function() value:SetText(math.floor(ns.db[moduleName].scale*100+0.5).." %") end
    for _,direction in ipairs({-1,1}) do
        local b=UI.Button(parent,direction==-1 and "-" or "+",25)
        b:SetSize(25,24);b:SetPoint("TOPRIGHT",direction==-1 and -130 or -25,y+5)
        b:SetScript("OnClick",function()
            ns.db[moduleName].scale=math.max(0.5,math.min(2,ns.db[moduleName].scale+direction*0.05))
            ns.Refresh();ns.Options.Refresh()
        end)
    end
end
local function opacity(parent, config, y, apply, text)
    local label = UI.Text(parent, 13, T.text)
    label:SetPoint("TOPLEFT", 24, y)
    label:SetText(text or ns.L.BACKGROUND_OPACITY)
    local value = UI.Text(parent, 13, T.goldLight)
    value:SetPoint("TOPRIGHT", -24, y)
    local slider = CreateFrame("Slider", nil, parent)
    slider:SetOrientation("HORIZONTAL")
    slider:SetHeight(20)
    slider:SetPoint("TOPLEFT", 24, y - 20)
    slider:SetPoint("TOPRIGHT", -24, y - 20)
    slider:SetMinMaxValues(0, 100)
    slider:SetValueStep(1)
    slider:SetObeyStepOnDrag(true)
    local track = UI.Rect(slider, T.inset, "BACKGROUND")
    track:SetPoint("LEFT", 4, 0)
    track:SetPoint("RIGHT", -4, 0)
    track:SetHeight(4)
    local thumb = UI.Rect(slider, "edge", "OVERLAY")
    thumb:SetSize(10, 14)
    slider:SetThumbTexture(thumb)

    local syncing = false
    slider:SetScript("OnValueChanged", function(_, percent)
        percent = math.floor(percent + 0.5)
        value:SetText(percent .. " %")
        if syncing or config.opacity == percent / 100 then return end
        config.opacity = percent / 100
        apply()
    end)
    refreshers[#refreshers + 1] = function()
        local percent = math.floor(config.opacity * 100 + 0.5)
        syncing = true
        slider:SetValue(percent)
        value:SetText(percent .. " %")
        syncing = false
    end
end

local function choice(parent,label,key,y)
    local text=UI.Text(parent,13,T.text);text:SetPoint("TOPLEFT",24,y);text:SetText(label)
    local value=UI.Text(parent,13,T.goldLight);value:SetPoint("TOPRIGHT",-65,y)
    refreshers[#refreshers+1]=function() value:SetText(ns.db.xp[key]=="percent" and ns.L.DISPLAY_PERCENT or ns.L.DISPLAY_XP) end
    local button=UI.Button(parent,">",26);button:SetSize(25,24);button:SetPoint("TOPRIGHT",-25,y+5)
    button:SetScript("OnClick",function()
        ns.db.xp[key]=ns.db.xp[key]=="xp" and "percent" or "xp"
        ns.Refresh();ns.Options.Refresh()
    end)
end
local function equipmentSet(parent,key,label,y)
    local text=UI.Text(parent,13,T.text);text:SetPoint("TOPLEFT",24,y);text:SetText(label)
    local value=UI.Text(parent,12,T.goldLight);value:SetPoint("TOPRIGHT",-65,y);value:SetJustifyH("RIGHT")
    value:SetWidth(150);value:SetWordWrap(false)
    local function setIDs()
        local api=C_EquipmentSet
        if not api or type(api.GetEquipmentSetIDs)~="function"or type(api.GetEquipmentSetInfo)~="function"then return nil end
        local ok,ids=pcall(api.GetEquipmentSetIDs)
        return ok and type(ids)=="table"and ids or nil
    end
    local function selectedName()
        local id=ns.db.paladin.weaponSets[key]
        if id==nil then return ns.L.SET_NONE end
        local ids=setIDs()
        if not ids then return ns.L.SET_UNAVAILABLE end
        local exists=false
        for _,candidate in ipairs(ids)do if candidate==id then exists=true;break end end
        if not exists then return ns.L.SET_NONE end
        local ok,name=pcall(C_EquipmentSet.GetEquipmentSetInfo,id)
        if ok and type(name)=="string"and name~=""then return name end
        return ns.L.SET_UNAVAILABLE
    end
    refreshers[#refreshers+1]=function()value:SetText(selectedName())end
    local button=UI.Button(parent,">",25);button:SetSize(25,24);button:SetPoint("TOPRIGHT",-25,y+5)
    button:SetScript("OnClick",function()
        if not MenuUtil or not MenuUtil.CreateContextMenu then ns.Print(ns.L.SET_MENU_UNAVAILABLE);return end
        MenuUtil.CreateContextMenu(button,function(_,root)
            root:CreateTitle(label)
            root:CreateRadio(ns.L.SET_NONE,function()return ns.db.paladin.weaponSets[key]==nil end,function()
                ns.db.paladin.weaponSets[key]=nil;ns.Refresh();ns.Options.Refresh()
            end)
            local api=C_EquipmentSet
            local ids=setIDs()or {}
            for _,id in ipairs(ids)do
                local ok,name=pcall(api.GetEquipmentSetInfo,id)
                if not ok then name=nil end
                if type(name)=="string" and name~="" then
                    local setID=id
                    root:CreateRadio(name,function()return ns.db.paladin.weaponSets[key]==setID end,function()
                        ns.db.paladin.weaponSets[key]=setID;ns.Refresh();ns.Options.Refresh()
                    end)
                end
            end
            if not C_EquipmentSet or type(C_EquipmentSet.GetEquipmentSetIDs)~="function"or type(C_EquipmentSet.GetEquipmentSetInfo)~="function"then root:CreateButton(ns.L.SET_UNAVAILABLE):SetEnabled(false)
            elseif #ids==0 then root:CreateButton(ns.L.SET_EMPTY):SetEnabled(false)end
        end)
    end)
end
local classOptions = {
    HUNTER = {enable = "ENABLE_HUNTER", groups = {
        {"aspectGroup", "SHOW_ASPECTS"},
        {"petGroup", "SHOW_PET_ACTIONS"},
    }},
    PALADIN = {enable = "ENABLE_PALADIN", scale = "PALADIN_SCALE", groups = {
        {"auraGroup", "SHOW_PALADIN_AURAS"},
        {"blessingGroup", "SHOW_PALADIN_BLESSINGS"},
        {"weaponGroup", "SHOW_PALADIN_WEAPONS"},
        {"macroGroup", "SHOW_QUICK_CASTS"},
        {"friendlyGroup", "SHOW_FRIENDLY_BUFFS"},
    }},
    WARLOCK = {enable = "ENABLE_WARLOCK", scale = "WARLOCK_SCALE", groups = {
        {"summonGroup", "SHOW_WARLOCK_SUMMONS"},
        {"macroGroup", "SHOW_QUICK_CASTS"},
        {"friendlyGroup", "SHOW_FRIENDLY_BUFFS"},
    }},
    PRIEST = {enable = "ENABLE_PRIEST", groups = {
        {"buffGroup", "SHOW_PRIEST_BUFFS"},
        {"supportGroup", "SHOW_PRIEST_SUPPORT"},
        {"macroGroup", "SHOW_PRIEST_MACROS"},
    }},
    MAGE = {enable = "ENABLE_MAGE", groups = {
        {"buffGroup", "SHOW_FRIENDLY_BUFFS"},
        {"utilityGroup", "SHOW_CLASS_UTILITY"},
        {"interruptGroup", "SHOW_INTERRUPTS"},
    }},
    SHAMAN = {enable = "ENABLE_SHAMAN", groups = {
        {"totemGroup", "SHOW_SHAMAN_TOTEMS"},
        {"buffGroup", "SHOW_FRIENDLY_BUFFS"},
        {"utilityGroup", "SHOW_CLASS_UTILITY"},
        {"interruptGroup", "SHOW_INTERRUPTS"},
    }},
    DRUID = {enable = "ENABLE_DRUID", groups = {
        {"buffGroup", "SHOW_FRIENDLY_BUFFS"},
        {"supportGroup", "SHOW_DRUID_REBIRTH"},
        {"formGroup", "SHOW_DRUID_FORMS"},
    }},
    ROGUE = {enable = "ENABLE_ROGUE", groups = {
        {"stealthGroup", "SHOW_ROGUE_STEALTH"}, {"interruptGroup", "SHOW_INTERRUPTS"},
        {"poisonGroup", "SHOW_ROGUE_POISONS"},
    }},
    WARRIOR = {enable = "ENABLE_WARRIOR", groups = {
        {"stanceGroup", "SHOW_WARRIOR_STANCES"}, {"interruptGroup", "SHOW_INTERRUPTS"},
        {"shoutGroup", "SHOW_WARRIOR_SHOUTS"},
    }},
}

-- Window geometry. Each tab shows two columns, as in Forever Fishing. Controls anchor to
-- both edges of their column frame, so the column width decides where they sit.
local WIDTH, HEIGHT = 880, 700
local CONTENT_WIDTH = WIDTH - 70
local COLUMN_GAP = 30
local COLUMN_WIDTH = (CONTENT_WIDTH - COLUMN_GAP) / 2
local SECTION_LINE = {0.24, 0.42, 0.45, 0.8}

-- Two column frames inside a scroll page. Each keeps a cursor (col.y) for stacked rows.
local function columns(content)
    local function column(x)
        local col = CreateFrame("Frame", nil, content)
        col:SetPoint("TOPLEFT", x, 0)
        col:SetSize(COLUMN_WIDTH, 1)
        col.y = -4
        return col
    end
    return column(0), column(COLUMN_WIDTH + COLUMN_GAP)
end

-- Size the columns and the scroll content to the taller column.
local function fitColumns(content, ...)
    local height = 1
    for index = 1, select("#", ...) do
        local col = select(index, ...)
        local used = math.max(1, -col.y + 10)
        col:SetHeight(used)
        height = math.max(height, used)
    end
    content:SetHeight(height)
end

-- Section title with a rule running to the right edge, as in Forever Fishing.
local function heading(parent, label, y)
    local text = UI.Text(parent, 15, T.goldLight)
    text:SetPoint("TOPLEFT", 6, y)
    text:SetText(label)
    local line = UI.Rect(parent, SECTION_LINE, "BORDER")
    line:SetPoint("LEFT", text, "RIGHT", 12, 0)
    line:SetPoint("RIGHT", parent, "RIGHT", -6, 0)
    line:SetHeight(1)
end

local function auraPinOption(parent, y)
    local L, R = ns.L, ns.Read
    local button = UI.Button(parent, L.AURA_PINS, 220)
    button:SetPoint("TOPLEFT", 24, y)
    local count = UI.Text(parent, 12, T.muted)
    count:SetPoint("LEFT", button, "RIGHT", 10, 0)
    refreshers[#refreshers + 1] = function()
        count:SetFormattedText("%d / 8", #ns.db.player.priorityAuras)
    end

    local function spellLabel(id, name)
        name = name or R.Call(C_Spell and C_Spell.GetSpellName, id)
        return type(name) == "string" and name or L.AURA_SPELL:format(id)
    end
    local function changed()
        ns.Refresh()
        ns.Options.Refresh()
    end

    button:SetScript("OnClick", function(self)
        if not MenuUtil or not MenuUtil.CreateContextMenu then return end
        MenuUtil.CreateContextMenu(self, function(_, menu)
            local pinned = ns.db.player.priorityAuras
            local shown = {}
            for _, id in ipairs(pinned) do
                local spell = id
                shown[spell] = true
                menu:CreateButton(L.AURA_UNPIN:format(spellLabel(spell)), function()
                    for index, selected in ipairs(ns.db.player.priorityAuras) do
                        if selected == spell then
                            table.remove(ns.db.player.priorityAuras, index)
                            changed()
                            return
                        end
                    end
                end)
            end
            if #pinned >= 8 then
                menu:CreateTitle(L.AURA_PIN_LIMIT)
                return
            end

            local readAura = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
            local found = false
            for index = 1, 40 do
                local ok, aura = R.Try(readAura, "player", index, "HELPFUL")
                if ok and not aura then break end
                local id = type(aura) == "table" and R.Number(aura.spellId)
                if id and id > 0 and not shown[id] then
                    local spell = id
                    shown[spell], found = true, true
                    local name = R.Call(function() return aura.name end)
                    menu:CreateButton(L.AURA_PIN:format(spellLabel(spell, name)), function()
                        local selected = ns.db.player.priorityAuras
                        if #selected < 8 then
                            for _, other in ipairs(selected) do if other == spell then return end end
                            selected[#selected + 1] = spell
                            changed()
                        end
                    end)
                end
            end
            if not found then menu:CreateTitle(L.AURA_PIN_EMPTY) end
        end)
    end)
end

local function judgementSealOption(parent, y)
    local L = ns.L
    local config = ns.db.paladin
    local label = UI.Text(parent, 13, T.text)
    label:SetPoint("TOPLEFT", 24, y)
    label:SetText(L.PALADIN_JUDGEMENT_SEAL)
    local button = UI.Button(parent, L.SET_NONE, 162)
    button:SetPoint("TOPRIGHT", -16, y + 6)
    button.label:SetWidth(150)
    button.label:SetWordWrap(false)
    button.label:SetJustifyH("CENTER")
    local function selected(seals) return ns.PaladinModel.SelectSeal(seals, config.judgementSeal) end
    refreshers[#refreshers + 1] = function()
        local seal = selected(ns.Paladin.Seals())
        button.label:SetText(seal and seal.name or L.SET_NONE)
    end
    button:SetScript("OnClick", function()
        if not MenuUtil or not MenuUtil.CreateContextMenu then return end
        local seals = ns.Paladin.Seals()
        MenuUtil.CreateContextMenu(button, function(_, root)
            root:CreateTitle(L.PALADIN_JUDGEMENT_SEAL)
            local current = selected(seals)
            for _, seal in ipairs(seals) do
                root:CreateRadio(seal.name, function() return current == seal end, function()
                    config.judgementSeal = seal.id
                    ns.Refresh()
                    ns.Options.Refresh()
                end)
            end
        end)
    end)
end

local function numberOption(parent, y, text, minimum, maximum, invalid, read, write)
    local label = UI.Text(parent, 12, T.text)
    label:SetPoint("TOPLEFT", 24, y)
    label:SetText(text)
    label:SetWidth(COLUMN_WIDTH - 100)
    local input = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    input:SetSize(50, 24)
    input:SetPoint("TOPRIGHT", -10, y + 8)
    input:SetAutoFocus(false)
    input:SetNumeric(true)
    input:SetMaxLetters(2)
    refreshers[#refreshers + 1] = function()
        if not input:HasFocus() then input:SetText(read()) end
    end
    input:SetScript("OnEnterPressed", function(self)
        local value = tonumber(self:GetText())
        if not value or value < minimum or value > maximum then ns.Print(invalid); return end
        write(math.floor(value))
        self:ClearFocus()
        ns.Refresh()
        ns.Options.Refresh()
    end)
    input:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
        ns.Options.Refresh()
    end)
end

local function ammoOptions(parent, y)
    local label = UI.Text(parent, 12, T.text)
    label:SetPoint("TOPLEFT", 24, y)
    label:SetText(ns.L.AMMO_WARNING)
    local input = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    input:SetSize(75, 24)
    input:SetPoint("TOPRIGHT", -10, y + 8)
    input:SetAutoFocus(false)
    input:SetNumeric(true)
    input:SetMaxLetters(6)
    refreshers[#refreshers + 1] = function()
        if not input:HasFocus() then input:SetText(ns.db.hunter.ammoWarning) end
    end
    input:SetScript("OnEnterPressed", function(self)
        local value = tonumber(self:GetText())
        if not value or value < 0 or value > 100000 then ns.Print(ns.L.INVALID_AMMO); return end
        ns.db.hunter.ammoWarning = math.floor(value)
        self:ClearFocus()
        ns.Refresh()
        ns.Options.Refresh()
    end)
    input:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
        ns.Options.Refresh()
    end)
    return input
end

local function buildClassOptions(parent)
    local L = ns.L
    local name, class = UnitClass("player")
    heading(parent, name or L.TAB_CLASSES, -4)
    local options = classOptions[class]
    local talents = ns.TalentGuide and ns.TalentGuide.Order[class]
    if not options and not talents then
        local message = UI.Text(parent, 13, T.muted)
        message:SetPoint("TOPLEFT", 6, -34)
        message:SetText(L.CLASS_SETTINGS_EMPTY)
        return 76
    end

    local y, input
    if options then
        local moduleName = class:lower()
        local config = ns.db[moduleName]
        check(parent, L[options.enable], -32, function() return config.enabled end,
            function(value) config.enabled = value end)
        scale(parent, moduleName, L[options.scale] or name .. " · " .. L.SCALE, -64)

        y = -98
        if class == "HUNTER" then
            input = ammoOptions(parent, y)
            heading(parent, L.HUNTER_GROUPS, y - 34)
            y = y - 62
        elseif class == "PALADIN" then
            equipmentSet(parent, "shield", L.SHIELD_SET, y)
            equipmentSet(parent, "twoHand", L.TWO_HAND_SET, y - 33)
            judgementSealOption(parent, y - 70)
            y = y - 108
        end
        for _, group in ipairs(options.groups) do
            local settings = config[group[1]]
            check(parent, L[group[2]], y, function() return settings.enabled end,
                function(value) settings.enabled = value end)
            y = y - 32
        end
        if class == "SHAMAN" then
            check(parent, L.SHOW_TOTEM_STATUS, y, function() return config.showTotemStatus end,
                function(value) config.showTotemStatus = value end)
            y = y - 32
        elseif class == "HUNTER" or class == "WARLOCK" then
            heading(parent, L.COMPANION, y - 4)
            check(parent, L.SHOW_COMPANION_FRAME, y - 30, function() return ns.db.companion.enabled end,
                function(value) ns.db.companion.enabled = value end)
            scale(parent, "companion", L.COMPANION .. " · " .. L.SCALE, y - 62)
            y = y - 94
        end
    end
    local H = ns.Healing
    if ns.HealingModel and ns.HealingModel.Healers[class] and H and H.Slots and H.Slots() then
        y = y or -34
        heading(parent, L.HEALING, y - 4)
        check(parent, L.HEALING_ENABLE, y - 30, function() return H.IsEnabled() end, function(value)
            local ok, message = H.SetEnabled(value)
            if not ok and message then ns.Print(message) end
        end)
        y = y - 62
        y = y - UI.BuildHealingOptions(parent, y, refreshers)
    end
    if talents then
        local button = UI.Button(parent, L.RECOMMENDED_TALENTS, 220)
        button:SetPoint("TOPLEFT", 6, y or -34)
        button:SetScript("OnClick", function() ns.TalentGuide.Toggle() end)
        y = (y or -34) - 44
    end
    return -y + 10, input
end

local function buildProfileOptions(parent)
    local L, profiles = ns.L, ns.Profiles
    local left, right = columns(parent)
    local description = UI.Text(right, 12, T.muted)
    description:SetPoint("TOPLEFT", 24, -6)
    description:SetWidth(COLUMN_WIDTH - 40)
    description:SetText(L.PROFILE_SCOPE)

    local label = UI.Text(left, 13, T.text)
    label:SetPoint("TOPLEFT", 24, -6)
    label:SetText(L.PROFILE_NAME)
    local input = CreateFrame("EditBox", nil, left, "InputBoxTemplate")
    input:SetSize(182, 26)
    input:SetPoint("TOPLEFT", 24, -28)
    input:SetAutoFocus(false)
    input:SetMaxBytes(64)
    input:SetScript("OnEnterPressed", input.ClearFocus)
    input:SetScript("OnEscapePressed", input.ClearFocus)

    local picker = UI.Button(left, L.PROFILE_PICK, 131)
    picker:SetPoint("TOPRIGHT", -14, -27)
    local save = UI.Button(left, L.PROFILE_SAVE, 150)
    save:SetPoint("TOPLEFT", 24, -76)
    local load = UI.Button(left, L.PROFILE_LOAD, 150)
    load:SetPoint("TOPRIGHT", -14, -76)
    local status = UI.Text(left, 12, T.muted)
    status:SetPoint("TOPLEFT", 24, -125)
    status:SetWidth(COLUMN_WIDTH - 40)
    left.y, right.y = -180, -60

    local pending = false
    local function refresh()
        local name = profiles.Name(input:GetText())
        local exists = profiles.Exists(name)
        save.label:SetText(exists and L.PROFILE_UPDATE or L.PROFILE_SAVE)
        save:SetEnabled(name ~= nil and not pending)
        load:SetEnabled(exists and not pending)
        picker:SetEnabled(not pending and MenuUtil ~= nil and #profiles.List() > 0)
    end
    refreshers[#refreshers + 1] = refresh
    input:SetScript("OnTextChanged", refresh)

    picker:SetScript("OnClick", function()
        MenuUtil.CreateContextMenu(picker, function(_, menu)
            for _, name in ipairs(profiles.List()) do
                menu:CreateRadio(name, function() return profiles.Name(input:GetText()) == name end, function()
                    input:SetText(name)
                    input:ClearFocus()
                end)
            end
        end)
    end)
    save:SetScript("OnClick", function()
        local name = profiles.Save(input:GetText(), ns.db)
        if not name then return end
        input:SetText(name)
        input:ClearFocus()
        status:SetText(L.PROFILE_SAVED:format(name))
        refresh()
    end)
    load:SetScript("OnClick", function()
        local name = profiles.Name(input:GetText())
        if not profiles.Exists(name) then return end
        input:ClearFocus()
        if InCombatLockdown() then
            pending = true
            status:SetText(L.PROFILE_PENDING)
            refresh()
        end
        ns.CombatQueue.Request("load-profile", function()
            pending = false
            if profiles.Apply(name, ns.db) then
                T.SetClassAccent(ns.db.classAccent)
                ns.MinimapButton.Refresh()
                ns.Refresh()
                status:SetText(L.PROFILE_LOADED:format(name))
            end
            ns.Options.Refresh()
        end)
    end)
    fitColumns(parent, left, right)
    return input
end

local function setFade(texture, alphaTop, alphaBottom)
    local r, g, b = T.background[1], T.background[2], T.background[3]
    texture:SetColorTexture(1, 1, 1, 1)
    if CreateColor and texture.SetGradient then
        local ok = pcall(texture.SetGradient, texture, "VERTICAL", CreateColor(r, g, b, alphaBottom), CreateColor(r, g, b, alphaTop))
        if ok then return end
    end
    if texture.SetGradientAlpha then
        texture:SetGradientAlpha("VERTICAL", r, g, b, alphaBottom, r, g, b, alphaTop)
    else
        texture:SetColorTexture(r, g, b, (alphaTop + alphaBottom) / 2)
    end
end

local function scrollPage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints(parent)
    local scroll = CreateFrame("ScrollFrame", nil, page)
    scroll:SetPoint("TOPLEFT", 30, -132)
    scroll:SetPoint("BOTTOMRIGHT", -40, 124)
    scroll:EnableMouseWheel(true)
    if scroll.SetPropagateMouseWheel then scroll:SetPropagateMouseWheel(true) end
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(CONTENT_WIDTH, 1)
    scroll:SetScrollChild(content)

    -- Thin rule between the two columns, fixed to the visible area.
    local split = UI.Rect(page, {SECTION_LINE[1], SECTION_LINE[2], SECTION_LINE[3], 0.45}, "BORDER")
    split:SetWidth(1)
    split:SetPoint("TOP", scroll, "TOPLEFT", COLUMN_WIDTH + COLUMN_GAP / 2, -4)
    split:SetPoint("BOTTOM", scroll, "BOTTOMLEFT", COLUMN_WIDTH + COLUMN_GAP / 2, 4)

    -- Always-visible scroll bar: a dark track with a gold thumb sized to the visible share.
    local bar = CreateFrame("Slider", nil, page)
    bar:SetOrientation("VERTICAL")
    bar:SetWidth(10)
    bar:SetPoint("TOPRIGHT", -24, -132)
    bar:SetPoint("BOTTOMRIGHT", -24, 124)
    local track = UI.Rect(bar, {0.07, 0.13, 0.15, 1}, "BACKGROUND")
    track:SetAllPoints()
    local trackEdge = UI.Rect(bar, SECTION_LINE, "BORDER")
    trackEdge:SetPoint("TOPLEFT", -1, 1)
    trackEdge:SetPoint("BOTTOMRIGHT", 1, -1)
    trackEdge:SetDrawLayer("BACKGROUND", -1)
    local thumb = UI.Rect(bar, T.gold, "OVERLAY")
    thumb:SetSize(10, 42)
    bar:SetThumbTexture(thumb)
    bar:SetValueStep(1)
    bar:SetObeyStepOnDrag(true)

    -- Fade and hint over the lower edge while more settings are below.
    local more = CreateFrame("Button", nil, page)
    more:SetFrameLevel(scroll:GetFrameLevel() + 10)
    more:SetPoint("BOTTOMLEFT", scroll, "BOTTOMLEFT", 0, 0)
    more:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", 0, 0)
    more:SetHeight(40)
    local fade = more:CreateTexture(nil, "BACKGROUND")
    fade:SetAllPoints()
    setFade(fade, 0, 0.95)
    local moreText = UI.Text(more, 11, T.goldLight)
    moreText:SetPoint("BOTTOM", 8, 4)
    moreText:SetText(ns.L.SCROLL_MORE)
    local arrow = more:CreateTexture(nil, "OVERLAY")
    arrow:SetSize(18, 18)
    arrow:SetPoint("RIGHT", moreText, "LEFT", -2, 0)
    arrow:SetTexture("Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up")
    more:Hide()

    local function updateHint()
        local _, maximum = bar:GetMinMaxValues()
        more:SetShown(maximum > 0 and bar:GetValue() < maximum - 4)
    end
    local function scrollTo(value)
        local _, maximum = bar:GetMinMaxValues()
        bar:SetValue(math.max(0, math.min(maximum, value)))
    end
    bar:SetScript("OnValueChanged", function(_, value)
        scroll:SetVerticalScroll(value)
        updateHint()
    end)
    more:SetScript("OnClick", function() scrollTo(bar:GetValue() + scroll:GetHeight() * 0.8) end)

    local function updateRange()
        local maximum = scroll:GetVerticalScrollRange()
        bar:SetMinMaxValues(0, maximum)
        bar:SetShown(maximum > 0)
        local visible = scroll:GetHeight()
        if visible and visible > 0 then
            thumb:SetHeight(math.max(28, visible * visible / (visible + maximum)))
        end
        if bar:GetValue() > maximum then bar:SetValue(maximum) end
        updateHint()
    end
    scroll:SetScript("OnScrollRangeChanged", updateRange)
    scroll:SetScript("OnShow", updateRange)
    scroll:SetScript("OnMouseWheel", function(_, delta) scrollTo(bar:GetValue() - delta * 48) end)
    updateRange()
    return content, page
end

local function build()
    local L=ns.L
    refreshers={}
    frame=UI.CreatePanel(UIParent,"ForeverUI_Options");frame:SetSize(WIDTH,HEIGHT);frame:SetPoint("CENTER")
    -- Escape closes the window like other game panels.
    if type(UISpecialFrames)=="table" then table.insert(UISpecialFrames,"ForeverUI_Options") end
    frame:SetFrameStrata("DIALOG");frame:SetMovable(true);frame:EnableMouse(true);frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart",function(self) if not InCombatLockdown() then self:StartMoving() end end)
    frame:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    local emblem=UI.CreateIconButton(frame,nil,true);emblem:SetSize(46,46);emblem:SetPoint("TOPLEFT",20,-16)
    emblem.icon:SetTexture(T.icons.settings);emblem:EnableMouse(false)
    local title=UI.Text(frame,22,T.goldLight);title:SetPoint("TOPLEFT",78,-20);title:SetText(L.TITLE)
    local subtitle=UI.Text(frame,11,T.gold);subtitle:SetPoint("TOPLEFT",78,-48);subtitle:SetText(L.OPTIONS_SUBTITLE)
    UI.CloseButton(frame,function() frame:Hide() end)
    -- Inset panel behind every page's scroll area.
    local inset=CreateFrame("Frame",nil,frame)
    inset:SetPoint("TOPLEFT",18,-120);inset:SetPoint("BOTTOMRIGHT",-18,112)
    local insetFill=UI.Rect(inset,T.inset,"BACKGROUND");insetFill:SetAllPoints()
    for _,edge in ipairs({{"TOPLEFT","TOPRIGHT",true},{"BOTTOMLEFT","BOTTOMRIGHT",true},{"TOPLEFT","BOTTOMLEFT"},{"TOPRIGHT","BOTTOMRIGHT"}})do
        local line=UI.Rect(inset,{0.55,0.36,0.16,0.85},"BORDER")
        line:SetPoint(edge[1]);line:SetPoint(edge[2])
        if edge[3] then line:SetHeight(1) else line:SetWidth(1) end
    end

    local general, generalPage = scrollPage(frame)
    local appearance, appearancePage = scrollPage(frame)
    local classes, classesPage = scrollPage(frame)
    local profiles, profilesPage = scrollPage(frame)
    local profileInput = buildProfileOptions(profiles)
    -- Classes tab: class module options on the left, key bindings on the right.
    local classColumn, bindingColumn = columns(classes)
    local classHeight, input = buildClassOptions(classColumn)
    classColumn.y = -classHeight
    bindingColumn.y = -UI.BuildBindingOptions(bindingColumn, frame, refreshers)
    fitColumns(classes, classColumn, bindingColumn)

    local tabs = {
        {key = "general", label = L.TAB_GENERAL, page = generalPage},
        {key = "classes", label = L.TAB_CLASSES, page = classesPage},
        {key = "appearance", label = L.TAB_APPEARANCE, page = appearancePage},
        {key = "profiles", label = L.TAB_PROFILES, page = profilesPage},
    }
    local function selectTab(selected)
        if selected ~= "classes" and input and input:HasFocus() then input:ClearFocus() end
        if selected ~= "profiles" and profileInput:HasFocus() then profileInput:ClearFocus() end
        for _, tab in ipairs(tabs) do
            local active = tab.key == selected
            tab.page:SetShown(active)
            tab.button.label:SetTextColor(unpack(active and T.goldLight or T.text))
            tab.button.underline:SetColorTexture(unpack(active and T.goldLight or SECTION_LINE))
            tab.button.underline:SetHeight(active and 3 or 2)
        end
    end
    -- Flat tabs with an underline; the active one is gold.
    local tabWidth = (WIDTH - 48 - (#tabs - 1) * 12) / #tabs
    for index, tab in ipairs(tabs) do
        local button = CreateFrame("Button", nil, frame)
        button:SetSize(tabWidth, 30)
        button:SetPoint("TOPLEFT", 24 + (index - 1) * (tabWidth + 12), -78)
        button.label = UI.Text(button, 14, T.text)
        button.label:SetPoint("CENTER", 0, 2)
        button.label:SetText(tab.label)
        button.underline = button:CreateTexture(nil, "ARTWORK")
        button.underline:SetPoint("BOTTOMLEFT")
        button.underline:SetPoint("BOTTOMRIGHT")
        button:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2", "ADD")
        button:GetHighlightTexture():SetAlpha(0.18)
        button:SetScript("OnClick", function() selectTab(tab.key) end)
        tab.button = button
    end

    -- Stacked rows: each helper draws at the column cursor and moves it down.
    local function add(col, height, draw) draw(col, col.y); col.y = col.y - height end
    local function section(col, label)
        if col.y < -4 then col.y = col.y - 16 end
        heading(col, label, col.y)
        col.y = col.y - 28
    end
    local function addCheck(col, label, read, write)
        add(col, 32, function(p, y) check(p, label, y, read, write) end)
    end
    local function addScale(col, moduleName, label)
        add(col, 34, function(p, y) scale(p, moduleName, label, y) end)
    end
    local function addNumber(col, ...)
        local args = {...}
        add(col, 44, function(p, y) numberOption(p, y - 8, unpack(args)) end)
    end
    local function addButton(col, label, onClick)
        add(col, 44, function(p, y)
            local button = UI.Button(p, label, 220)
            button:SetPoint("TOPLEFT", 24, y)
            button:SetScript("OnClick", onClick)
        end)
    end

    -- General, left column: player, target and party frames, cast bar.
    local unitColumn, comfortColumn = columns(general)
    local col = unitColumn
    section(col, L.PLAYER_FRAME)
    addCheck(col, L.ENABLE_PLAYER_FRAME, function() return ns.db.player.enabled end,
        function(value) ns.Player.SetReplacementEnabled(value) end)
    addCheck(col, L.HIDE_BLIZZARD_AURAS, function() return ns.db.player.hideBlizzardAuras end,
        function(value) ns.db.player.hideBlizzardAuras = value end)
    addCheck(col, L.PLAYER_CLICK, function() return ns.db.player.clickTarget end,
        function(value) ns.db.player.clickTarget = value end)
    addScale(col, "player", L.PLAYER_FRAME_SCALE)
    add(col, 44, auraPinOption)

    section(col, L.TARGET_FRAME)
    addCheck(col, L.ENABLE_TARGET_FRAME, function() return ns.db.target.enabled end,
        function(value) ns.db.target.enabled = value end)
    addCheck(col, L.TARGET_OWN_AURA_TIMERS, function() return ns.db.target.showOwnAuraTimers end,
        function(value) ns.db.target.showOwnAuraTimers = value end)
    addCheck(col, L.SHOW_TARGET_THREAT, function() return ns.db.target.showThreat end,
        function(value) ns.db.target.showThreat = value end)
    addScale(col, "target", L.TARGET_FRAME .. " · " .. L.SCALE)

    section(col, L.PARTY_FRAMES)
    addCheck(col, L.SHOW_PARTY_FRAMES, function() return ns.db.party.enabled end,
        function(value) ns.db.party.enabled = value end)
    addCheck(col, L.REPLACE_BLIZZARD_PARTY, function() return ns.db.party.replaceBlizzard end,
        function(value) ns.db.party.replaceBlizzard = value end)
    addCheck(col, L.PARTY_COMPACT, function() return ns.db.party.compact end,
        function(value) ns.db.party.compact = value end)
    addCheck(col, L.PARTY_SHOW_PORTRAITS, function() return ns.db.party.showPortrait end,
        function(value) ns.db.party.showPortrait = value end)
    addCheck(col, L.PARTY_SHOW_MISSING_BUFF, function() return ns.db.party.showMissingBuff end,
        function(value) ns.db.party.showMissingBuff = value end)
    addCheck(col, L.PARTY_SHOW_CASTS, function() return ns.db.party.showCasts end,
        function(value) ns.db.party.showCasts = value end)
    addCheck(col, L.PARTY_SHOW_THREAT, function() return ns.db.party.showThreat end,
        function(value) ns.db.party.showThreat = value end)
    addCheck(col, L.PARTY_SHOW_PETS, function() return ns.db.party.showPets end,
        function(value) ns.db.party.showPets = value end)
    addScale(col, "party", L.PARTY_FRAMES .. " · " .. L.SCALE)
    section(col, L.RAID_FRAMES)
    addCheck(col, L.RAID_ENABLE, function() return ns.db.raid.enabled end,
        function(value) ns.db.raid.enabled = value end)
    addCheck(col, L.RAID_REPLACE, function() return ns.db.raid.replaceBlizzard end,
        function(value) ns.db.raid.replaceBlizzard = value end)
    addCheck(col, L.PARTY_SHOW_MISSING_BUFF, function() return ns.db.raid.showMissingBuff end,
        function(value) ns.db.raid.showMissingBuff = value end)
    addCheck(col, L.RAID_SHOW_THREAT, function() return ns.db.raid.showThreat end,
        function(value) ns.db.raid.showThreat = value end)
    addScale(col, "raid", L.RAID_FRAMES .. " · " .. L.SCALE)

    section(col, L.CAST_BAR)
    addCheck(col, L.ENABLE_CAST_BAR, function() return ns.db.castBar.enabled end,
        function(value) ns.db.castBar.enabled = value end)
    addScale(col, "castBar", L.CAST_BAR_SCALE)

    -- General, right column: experience, layout, comfort.
    col = comfortColumn
    section(col, L.EXPERIENCE)
    addCheck(col, L.ENABLE_XP, function() return ns.db.xp.enabled end, function(value) ns.db.xp.enabled = value end)
    addCheck(col, L.SHOW_AT_CAP, function() return ns.db.xp.showAtCap end, function(value) ns.db.xp.showAtCap = value end)
    addScale(col, "xp", L.EXPERIENCE .. " · " .. L.SCALE)
    add(col, 34, function(p, y)
        local widthLabel = UI.Text(p, 13, T.text); widthLabel:SetPoint("TOPLEFT", 24, y); widthLabel:SetText(L.XP_WIDTH)
        local widthValue = UI.Text(p, 13, T.goldLight); widthValue:SetPoint("TOPRIGHT", -65, y)
        refreshers[#refreshers + 1] = function() widthValue:SetText(ns.db.xp.width .. " px") end
        for _, direction in ipairs({-1, 1}) do
            local step = UI.Button(p, direction == -1 and "-" or "+", 25)
            step:SetSize(25, 24); step:SetPoint("TOPRIGHT", direction == -1 and -130 or -25, y + 5)
            step:SetScript("OnClick", function()
                ns.db.xp.width = math.max(620, math.min(1600, ns.db.xp.width + direction * 40))
                ns.Refresh(); ns.Options.Refresh()
            end)
        end
    end)
    add(col, 34, function(p, y) choice(p, L.QUEST_DISPLAY, "questDisplay", y) end)
    add(col, 34, function(p, y) choice(p, L.RESTED_DISPLAY, "restedDisplay", y) end)
    addCheck(col, L.RESTED_SHOW_OTHERS, function() return ns.db.xp.showOthers end,
        function(value) ns.db.xp.showOthers = value end)
    if ns.Rested then
        addNumber(col, L.RESTED_RANK_CURRENT, 0, 5, L.INVALID_RESTED_RANK,
            function()
                local rank, source = ns.Rested.CurrentRank()
                return source == "manual" and tostring(rank) or ""
            end,
            function(value) ns.Rested.SetCurrentRank(value) end)
    end

    section(col, L.LAYOUT)
    addCheck(col, L.LOCK, function() return ns.db.locked end, function(value) ns.db.locked = value end)
    addCheck(col, L.LAYOUT_GRID, function() return ns.db.layout.grid end, function(value) ns.db.layout.grid = value end)
    addCheck(col, L.LAYOUT_SNAP, function() return ns.db.layout.snap end, function(value) ns.db.layout.snap = value end)
    addCheck(col, L.LAYOUT_DOCK_CLASS, function() return ns.db.layout.attachClass end,
        function(value) ns.db.layout.attachClass = value end)
    addButton(col, L.LAYOUT_EDIT, function()
        if ns.Layout.SetEditing(true) then frame:Hide() end
    end)

    section(col, L.COMFORT)
    addCheck(col, L.AUTO_REPAIR, function() return ns.db.comfort.autoRepair end,
        function(value) ns.db.comfort.autoRepair = value; if value then ns.Options.WarnExternalMerchant("repair") end end)
    addCheck(col, L.SELL_JUNK, function() return ns.db.comfort.sellJunk end,
        function(value) ns.db.comfort.sellJunk = value; if value then ns.Options.WarnExternalMerchant("sale") end end)
    addCheck(col, L.SHOW_TOOLTIP_ITEM_LEVEL, function() return ns.db.comfort.tooltipItemLevel end,
        function(value) ns.db.comfort.tooltipItemLevel = value end)
    addCheck(col, L.CRAFT_ENABLE, function() return ns.db.comfort.crafting end,
        function(value) ns.db.comfort.crafting = value end)
    addCheck(col, L.OV_LINE_ENABLE, function() return ns.db.comfort.overviewLine end,
        function(value) ns.db.comfort.overviewLine = value end)
    addCheck(col, L.MAIL_ENABLE, function() return ns.db.comfort.mailHelper end,
        function(value)
            ns.db.comfort.mailHelper = value
            if ns.MailView then ns.MailView.Refresh() end
        end)
    addCheck(col, L.MAIL_DISENCHANT_ENABLE, function() return ns.db.comfort.mailDisenchant end,
        function(value)
            ns.db.comfort.mailDisenchant = value
            if ns.MailView then ns.MailView.Refresh() end
        end)
    add(col, 44, function(p, y)
        local button = UI.Button(p, "", 220)
        button:SetPoint("TOPLEFT", 24, y)
        local function show()
            local bank = ns.Mail and ns.Mail.Bank()
            button.label:SetText(L.MAIL_BANK_CHOICE:format(bank and bank:match("^([^%-]+)") or "–"))
        end
        button:SetScript("OnClick", function() if ns.Mail then ns.Mail.NextBank() end; show() end)
        refreshers[#refreshers + 1] = show
        show()
    end)
    addCheck(col, L.SHOW_CRAFT_TOOLTIP_BY, function() return ns.db.comfort.tooltipCraftedBy end,
        function(value) ns.db.comfort.tooltipCraftedBy = value end)
    addCheck(col, L.SHOW_CRAFT_TOOLTIP_OWNED, function() return ns.db.comfort.tooltipOwned end,
        function(value) ns.db.comfort.tooltipOwned = value end)
    addButton(col, L.CRAFT_MANAGE, function() ns.CraftManage.Toggle() end)
    addCheck(col, L.CS_ENABLE, function() return ns.db.cheatSheet.enabled end,
        function(value) ns.db.cheatSheet.enabled = value end)
    addNumber(col, L.CS_DAYS, 1, 60, L.CS_INVALID_DAYS,
        function() return ns.db.cheatSheet.days end, function(value) ns.db.cheatSheet.days = value end)
    addCheck(col, L.JN_ENABLE, function() return ns.db.journey.enabled end,
        function(value) ns.db.journey.enabled = value end)
    addNumber(col, L.JN_HOURS, 1, 99, L.JN_INVALID_HOURS,
        function() return ns.db.journey.hours end, function(value) ns.db.journey.hours = value end)
    addCheck(col, L.CS_BAR_ENABLE, function() return ns.db.cheatBar.enabled end,
        function(value) ns.db.cheatBar.enabled = value end)
    addScale(col, "cheatBar", L.CS_TITLE .. " · " .. L.SCALE)
    addButton(col, L.CS_OPEN_CARD, function() ns.CheatSheet.Toggle() end)
    addCheck(col, L.REAGENTS_WARN, function() return ns.db.reagents.enabled end,
        function(value) ns.db.reagents.enabled = value end)
    addNumber(col, L.REAGENTS_THRESHOLD, 0, 50, L.INVALID_REAGENTS,
        function() return ns.db.reagents.threshold end, function(value) ns.db.reagents.threshold = value end)
    addCheck(col, L.DURABILITY_WARN, function() return ns.db.durability.warn end,
        function(value) ns.db.durability.warn = value end)
    addNumber(col, L.DURABILITY_THRESHOLD, 5, 90, L.INVALID_DURABILITY,
        function() return ns.db.durability.threshold end, function(value) ns.db.durability.threshold = value end)
    fitColumns(general, unitColumn, comfortColumn)

    -- Appearance: class accent, action bars and minimap left; inventory and unit frames right.
    local styleColumn, frameColumn = columns(appearance)
    col = styleColumn
    addCheck(col, L.CLASS_ACCENT, function() return ns.db.classAccent end,
        function(value)
            ns.db.classAccent = value
            T.SetClassAccent(value)
        end)
    section(col, L.ACTION_BARS)
    addCheck(col, L.STYLE_ACTION_BARS, function() return ns.db.actionBars.enabled end,
        function(value) ns.db.actionBars.enabled = value end)
    addCheck(col, L.HIDE_EMPTY_ACTION_SLOTS, function() return ns.db.actionBars.hideEmpty end,
        function(value) ns.db.actionBars.hideEmpty = value end)
    add(col, 52, function(p, y) opacity(p, ns.db.actionBars, y - 6, ns.ActionBars.Refresh) end)
    section(col, L.MINIMAP)
    addCheck(col, L.STYLE_MINIMAP, function() return ns.db.minimap.enabled end,
        function(value) ns.db.minimap.enabled = value end)
    addCheck(col, L.MINIMAP_HIDE_BUTTONS, function() return ns.db.minimap.hideButtons end,
        function(value) ns.db.minimap.hideButtons = value end)
    add(col, 52, function(p, y)
        opacity(p, ns.db.minimap, y - 6, function() if ns.MinimapSkin then ns.MinimapSkin.Refresh() end end, L.MINIMAP_OPACITY)
    end)
    addCheck(col, L.MINIMAP_COLLECT_ADDONS, function() return ns.db.minimapButton.collect end,
        function(value) ns.db.minimapButton.collect = value end)

    col = frameColumn
    section(col, L.INVENTORY)
    addCheck(col, L.STYLE_INVENTORY, function() return ns.db.inventory.enabled end,
        function(value) ns.db.inventory.enabled = value end)
    add(col, 52, function(p, y) opacity(p, ns.db.inventory, y - 6, ns.Inventory.Refresh) end)
    section(col, L.UNIT_FRAME_APPEARANCE)
    addCheck(col, L.STYLE_RAID_FRAMES, function() return ns.db.raidFrameStyle end,
        function(value) ns.db.raidFrameStyle = value end)
    addCheck(col, L.STYLE_ENEMY_FRAMES, function() return ns.db.enemyFrameStyle end,
        function(value) ns.db.enemyFrameStyle = value end)
    fitColumns(appearance, styleColumn, frameColumn)

    local preview=UI.Button(frame,L.PREVIEW_SHOW,200);preview:SetPoint("BOTTOMLEFT",24,66)
    preview:SetScript("OnClick",function() ns.Preview.SetEnabled(not ns.Preview.IsEnabled()) end)
    refreshers[#refreshers+1]=function()preview.label:SetText(ns.Preview.IsEnabled() and L.PREVIEW_HIDE or L.PREVIEW_SHOW)end
    local reset=UI.Button(frame,L.RESET,200);reset:SetPoint("BOTTOMRIGHT",-24,66)
    reset:SetScript("OnClick",function()
        local fresh=ns.Settings.Load(nil)
        ns.db.castBar.position=fresh.castBar.position
        ns.db.target.position = fresh.target.position
        ns.db.cheatBar.position = fresh.cheatBar.position
        ns.db.party.position = fresh.party.position
        ns.db.raid.position = fresh.raid.position
        ns.db.companion.position = fresh.companion.position
        ns.db.player.position=fresh.player.position;ns.db.hunter.position=fresh.hunter.position;ns.db.xp.position=fresh.xp.position
        ns.db.paladin.position=fresh.paladin.position;ns.db.warlock.position=fresh.warlock.position
        ns.db.priest.position=fresh.priest.position
        for _, moduleName in ipairs({"hunter", "paladin", "warlock", "priest", "mage", "shaman", "druid", "rogue", "warrior"}) do
            ns.db[moduleName].dockPosition = fresh[moduleName].dockPosition
        end
        for _, moduleName in ipairs({"mage", "shaman", "druid", "rogue", "warrior"}) do
            local current, defaults = ns.db[moduleName], fresh[moduleName]
            current.position = defaults.position
            for _, key in ipairs({"totemGroup", "totemStatus", "buffGroup", "supportGroup", "utilityGroup", "formGroup", "stealthGroup", "poisonGroup", "stanceGroup", "interruptGroup", "shoutGroup"}) do
                if defaults[key] then current[key].position = defaults[key].position end
            end
        end
        for _, key in ipairs({"auraGroup", "blessingGroup", "weaponGroup", "macroGroup", "friendlyGroup"}) do
            ns.db.paladin[key].position = fresh.paladin[key].position
        end
        for _, key in ipairs({"summonGroup", "macroGroup", "friendlyGroup"}) do
            ns.db.warlock[key].position = fresh.warlock[key].position
        end
        ns.db.hunter.aspectGroup.position=fresh.hunter.aspectGroup.position
        ns.db.hunter.petGroup.position=fresh.hunter.petGroup.position
        ns.db.priest.buffGroup.position=fresh.priest.buffGroup.position
        ns.db.priest.supportGroup.position=fresh.priest.supportGroup.position
        ns.db.priest.macroGroup.position=fresh.priest.macroGroup.position
        ns.Refresh();ns.Options.Refresh()
    end)
    local hint=UI.Text(frame,11,T.muted);hint:SetPoint("BOTTOMLEFT",24,42);hint:SetText(IsMacClient and IsMacClient() and L.MOVE_HINT_MAC or L.MOVE_HINT)
    local saved=UI.Text(frame,11,T.muted);saved:SetPoint("BOTTOMLEFT",24,20);saved:SetText(L.AUTO_SAVED)
    local note=UI.Text(frame,11,T.muted);note:SetPoint("BOTTOMRIGHT",-24,20);note:SetJustifyH("RIGHT");note:SetText(L.ALPHA_NOTE)
    selectTab("general")
    frame:Hide()
end
function ns.Options.WarnExternalMerchant(kind)
    local owner = ns.Merchant and ns.Merchant.ExternalOwner and ns.Merchant.ExternalOwner(kind)
    if owner then ns.Print(ns.L.MERCHANT_EXTERNAL:format(owner, owner)) end
end
function ns.Options.Refresh()
    if refreshers then for _,refresh in ipairs(refreshers)do refresh()end end
end
function ns.Options.Toggle()
    if not frame then build() end
    frame:SetShown(not frame:IsShown());ns.Options.Refresh()
end
