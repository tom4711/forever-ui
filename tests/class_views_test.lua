local methods = {}
local function widget(kind, parent, template)
    return setmetatable({kind = kind, parent = parent, template = template, attributes = {}, shown = true},
        {__index = methods})
end

for _, name in ipairs({
    "EnableMouse", "SetAlpha", "RegisterEvent", "RegisterForDrag", "SetAllPoints", "SetClampedToScreen",
    "SetColorTexture", "SetFont", "SetHeight", "SetJustifyH", "SetMinMaxValues", "SetMovable", "SetRotation",
    "SetScale", "SetScript", "SetShadowColor", "SetShadowOffset", "SetStatusBarColor", "SetStatusBarTexture",
    "SetTexCoord", "SetTextColor", "SetValue", "SetVertexColor", "SetWidth",
}) do
    methods[name] = function() end
end

function methods:GetParent() return self.parent end
function methods:SetSize(width, height) self.width, self.height = width, height end
function methods:SetPoint(...) self.point = {...} end
function methods:ClearAllPoints() self.point = nil end
function methods:SetText(text) self.text = text end
function methods:SetTexture(value) self.texture = value end
function methods:GetStringWidth() return #self.text * 5 end
function methods:SetAttribute(key, value) self.attributes[key] = value end
function methods:RegisterForClicks(...) self.clicks = {...} end
function methods:SetShown(shown) self.shown = shown end
function methods:Show() self:SetShown(true) end
function methods:Hide() self:SetShown(false) end
function methods:SetColorTexture(...) self.color = {...} end
function methods:CreateTexture()
    local texture = widget("Texture", self)
    self.textures = self.textures or {}
    self.textures[#self.textures + 1] = texture
    return texture
end
function methods:CreateFontString()
    local font = widget("FontString", self)
    self.labels = self.labels or {}
    self.labels[#self.labels + 1] = font
    return font
end

local function findSpell(frames, root, spellID)
    for _, frame in ipairs(frames) do
        if frame.spellID == spellID and frame.parent and frame.parent.parent == root then return frame end
    end
end

local function assertSpellPreview(frames, live, preview, spellID)
    local action = assert(findSpell(frames, live.frame, spellID), "live action must be present")
    assert(action.template == "SecureActionButtonTemplate")
    assert(action.attributes.type1 == "spell" and action.attributes.spell == spellID)

    local sample = assert(findSpell(frames, preview.frame, spellID), "preview action must be present")
    assert(sample.template == nil and next(sample.attributes) == nil, "preview must not receive secure attributes")
    assert(action.cooldownTracked and action.powerTracked)
    assert(not sample.cooldownTracked and not sample.powerTracked)
    return action
end

test("class preview mode is fixed at view creation and live actions stay secure", function()
    local frames = {}
    withGlobals({
        UIParent = {},
        GetLocale = function() return "enUS" end,
        InCombatLockdown = function() return false end,
        C_Spell = false,
        GetSpellTexture = function(id) return id end,
        GetSpellInfo = function(id) return "Spell " .. id end,
        CreateFrame = function(kind, _, parent, template)
            local frame = widget(kind, parent, template)
            frames[#frames + 1] = frame
            return frame
        end,
    }, function()
        local ns = {}
        for _, file in ipairs({
            "Locales.lua", "Core/Read.lua", "Core/Format.lua", "Core/Bindings.lua", "Core/Settings.lua", "Core/FriendlyBuffs.lua",
            "UI/Theme.lua", "UI/Widgets.lua", "Modules/Paladin/Model.lua",
            "Modules/Paladin/View.lua", "Modules/Warlock/View.lua",
        }) do
            loadAddon(file, ns)
        end
        ns.db = ns.Settings.Load({companion = {enabled = false}})
        ns.UI.TrackSpellCooldown = function(button) button.cooldownTracked = true end
        ns.UI.TrackSpellPower = function(button) button.powerTracked = true end

        local aura = {key = "devotion", kind = "aura", spellID = 465}
        local loadout = "/equipset [equipped:shield] Two Hand; Shield Set"
        local paladin, paladinPreview = ns.PaladinView.Create("LivePaladin", false), ns.PaladinView.Create("PreviewPaladin", true)
        paladin.RenderStatus({activeAura = "unknown", shieldState = "unknown"})
        paladin.RenderActions({visible = true}, {aura}, loadout, true)
        paladinPreview.RenderActions({visible = true}, {aura}, loadout, false)
        assertSpellPreview(frames, paladin, paladinPreview, 465)
        local spell = ns.PaladinModel.JudgementSpellID
        local cast, reseal = ns.PaladinModel.JudgementMacros("Judgement", "Seal of Righteousness")
        local data = {visible = true, judgement = {spellID = spell, cast = cast, reseal = reseal}}
        paladin.RenderActions(data, {aura}, loadout, false)
        paladinPreview.RenderActions(data, {aura}, loadout, true)
        local button = assert(findSpell(frames, paladin.frame, spell))
        local sample = assert(findSpell(frames, paladinPreview.frame, spell))
        assert(button.attributes.type1 == "macro" and button.attributes.macrotext1 == cast)
        assert(button.attributes.type2 == "macro" and button.attributes.macrotext2 == reseal)
        assert(sample.template == nil and next(sample.attributes) == nil)
        data.judgement.reseal = nil
        paladin.RenderActions(data, {aura}, loadout, false)
        assert(button.attributes.type2 == nil and button.attributes.macrotext2 == nil)
        for _, frame in ipairs(frames) do
            if frame.kind == "Button" and frame.parent and frame.parent.parent == paladinPreview.frame then
                assert(frame.template == nil and next(frame.attributes) == nil)
                assert(not frame.cooldownTracked and not frame.powerTracked)
            end
        end

        local warlock, warlockPreview = ns.WarlockView.Create("LiveWarlock", false), ns.WarlockView.Create("PreviewWarlock", true)
        local data = {visible = true, demon = {state = "living", name = "Imp", health = 5, maxHealth = 10}, shards = 0}
        local summons = {{key = "imp", spellID = 688}}
        warlock.RenderStatus(data)
        warlock.RenderActions(data, summons, true)
        warlockPreview.RenderActions(data, summons, false)
        local summon = assertSpellPreview(frames, warlock, warlockPreview, 688)

        local healthBar
        for _, frame in ipairs(frames) do
            if frame.kind == "StatusBar" and frame.parent == warlock.frame then healthBar = frame end
        end
        assert(healthBar and healthBar.shown, "living demon should show its fallback health bar")
        local healthBottom = healthBar.point[3] - healthBar.height
        local summonTop = summon.parent.point[5] + summon.point[5]
        assert(healthBottom > summonTop, "the fallback health bar must not overlap the summon buttons")
        ns.db.companion.enabled = true
        warlock.RenderStatus(data)
        assert(not healthBar.shown, "the companion frame should replace the fallback health bar")
    end)
end)

test("accent borders update in place independently of the panel background", function()
    withGlobals({
        UnitClass = function() return "Magier", "MAGE" end,
        C_ClassColor = {GetClassColor = function(class)
            if class == "MAGE" then return {r = 0.25, g = 0.78, b = 0.92} end
        end},
        RAID_CLASS_COLORS = false,
    }, function()
        local ns = {}
        loadAddon("Core/Read.lua", ns)
        loadAddon("UI/Theme.lua", ns)
        loadAddon("UI/Widgets.lua", ns)
        local panel = widget("Frame")
        ns.UI.Decorate(panel)
        local background = panel.textures[1]
        local accent = panel.textures[10]
        assert(accent.color[1] == ns.Theme.gold[1])
        ns.Theme.SetClassAccent(true)
        assert(accent.color[1] == 0.25 and accent.color[3] == 0.92)
        assert(background.color[1] == ns.Theme.background[1])
        ns.Theme.SetClassAccent(false)
        assert(accent.color[1] == ns.Theme.gold[1] and accent.color[3] == ns.Theme.gold[3])
    end)
end)

test("a mage action group keeps its saved class anchor without a standalone title panel", function()
    local frames = {}
    local dragModifiers = {shift = true}
    withGlobals({
        UIParent = {},
        GetLocale = function() return "enUS" end,
        InCombatLockdown = function() return false end,
        IsAltKeyDown = function() return true end,
        IsShiftKeyDown = function() return dragModifiers.shift end,
        UnitClass = function() return "Mage", "MAGE" end,
        IsPlayerSpell = function(id) return id == 168 end,
        C_SpellBook = false, C_Spell = false, IsSpellKnown = false,
        GetSpellTexture = function(id) return id end,
        GetSpellInfo = function(id) return "Spell " .. id end,
        CreateFrame = function(kind, _, parent, template)
            local frame = widget(kind, parent, template)
            function frame:SetScript(event, callback) self[event] = callback end
            function frame:StartMoving() self.moving = true end
            function frame:StopMovingOrSizing() self.moving = false end
            function frame:GetPoint() return unpack(self.point) end
            frames[#frames + 1] = frame
            return frame
        end,
    }, function()
        local ns = {}
        for _, file in ipairs({
            "Locales.lua", "Core/Read.lua", "Core/CombatQueue.lua", "Core/Bindings.lua", "Core/Settings.lua",
            "UI/Theme.lua", "UI/Widgets.lua", "Modules/ClassSupport.lua",
        }) do
            loadAddon(file, ns)
        end
        ns.db = ns.Settings.Load({locked = false})
        ns.Preview = {IsEnabled = function() return false end}
        ns.Refresh = ns.ClassSupport.Refresh
        ns.Bindings.Refresh = function() end
        ns.UI.TrackSpellCooldown = function() end
        ns.UI.TrackSpellPower = function() end
        ns.ClassSupport.Init()

        local root = frames[1]
        assert(root.shown and root.width == 250 and not root.labels and not root.textures,
            "the pure class title should not draw a panel")
        local action = assert(findSpell(frames, root, 168))
        local group = action.parent
        assert(group.shown and action.shown)
        assert(group.point[4] == 166 and group.point[5] == -39)

        group.dragGrip.OnDragStart()
        assert(root.moving and not group.moving)
        root:SetPoint("CENTER", UIParent, "CENTER", 25, -100)
        group.dragGrip.OnDragStop()
        assert(not root.moving and ns.db.mage.position.x == 25 and ns.db.mage.position.y == -100)
        assert(ns.db.mage.utilityGroup.position.x == 166)

        dragModifiers.shift = false
        group.dragGrip.OnDragStart()
        assert(group.moving and not root.moving)
        group:SetPoint("TOPLEFT", root, "TOPLEFT", 178, -54)
        group.dragGrip.OnDragStop()
        assert(not group.moving and ns.db.mage.utilityGroup.position.x == 178 and ns.db.mage.utilityGroup.position.y == -54)
    end)
end)

test("brilliance and gift are friendly macros and rebirth targets the current unit", function()
    local function withClass(classToken, known, check)
        local frames = {}
        withGlobals({
            UIParent = {},
            GetLocale = function() return "enUS" end,
            InCombatLockdown = function() return false end,
            IsAltKeyDown = function() return false end,
            IsShiftKeyDown = function() return false end,
            UnitClass = function() return classToken, classToken end,
            IsPlayerSpell = function(id) return known[id] == true end,
            C_SpellBook = false, C_Spell = false, IsSpellKnown = false,
            GetSpellTexture = function(id) return id end,
            GetSpellInfo = function(id) return "Spell " .. id end,
            CreateFrame = function(kind, _, parent, template)
                local frame = widget(kind, parent, template)
                function frame:SetScript(event, callback) self[event] = callback end
                function frame:RegisterUnitEvent() end
                function frame:GetPoint() return unpack(self.point or {}) end
                frames[#frames + 1] = frame
                return frame
            end,
        }, function()
            local ns = {}
            for _, file in ipairs({
                "Locales.lua", "Core/Read.lua", "Core/CombatQueue.lua", "Core/Bindings.lua", "Core/FriendlyBuffs.lua",
                "Core/Settings.lua", "UI/Theme.lua", "UI/Widgets.lua", "Modules/ClassSupport.lua",
            }) do
                loadAddon(file, ns)
            end
            ns.db = ns.Settings.Load(nil)
            ns.Preview = {IsEnabled = function() return false end}
            ns.Refresh = ns.ClassSupport.Refresh
            ns.Bindings.Refresh = function() end
            ns.UI.TrackSpellCooldown = function() end
            ns.UI.TrackSpellPower = function() end
            ns.ClassSupport.Init()
            check(ns, frames, frames[1])
        end)
    end

    withClass("MAGE", {[23028] = true, [27126] = true}, function(_, frames, root)
        local intellect = assert(findSpell(frames, root, 27126), "intellect rank is not a brilliance rank")
        assert(intellect.attributes.macrotext1:find("Spell 27126", 1, true))
        local brilliance = assert(findSpell(frames, root, 23028), "brilliance stays on its own rank")
        assert(brilliance.attributes.macrotext1:find("Spell 23028", 1, true))
        assert(brilliance.attributes.macrotext1:find("[@mouseover,help,nodead]", 1, true))
    end)

    withClass("DRUID", {[21849] = true, [21850] = true, [20748] = true, [20484] = true}, function(ns, frames, root)
        local gift = assert(findSpell(frames, root, 21850), "highest known gift rank")
        assert(gift.attributes.type1 == "macro")
        assert(gift.attributes.macrotext1:find("Spell 21850", 1, true))
        local rebirth = assert(findSpell(frames, root, 20748), "highest known rebirth rank")
        assert(rebirth.attributes.type1 == "spell" and rebirth.attributes.spell == 20748)
        assert(rebirth.attributes.macrotext1 == nil and rebirth.attributes.unit == nil)
        assert(ns.db.druid.supportGroup and ns.db.druid.supportGroup.position.x == 166)
    end)
end)

local function withClass(classToken, known, extra, check)
    local frames = {}
    local globals = {
        UIParent = {},
        GetLocale = function() return "enUS" end,
        InCombatLockdown = function() return false end,
        IsAltKeyDown = function() return false end,
        IsShiftKeyDown = function() return false end,
        UnitClass = function() return classToken, classToken end,
        IsPlayerSpell = function(id) return known[id] == true end,
        C_SpellBook = false, C_Spell = false, IsSpellKnown = false,
        GetSpellTexture = function(id) return id end,
        GetSpellInfo = function(id) return "Spell " .. id end,
        CreateFrame = function(kind, _, parent, template)
            local frame = widget(kind, parent, template)
            function frame:SetScript(event, callback) self[event] = callback end
            function frame:RegisterUnitEvent() end
            function frame:GetPoint() return unpack(self.point or {}) end
            function frame:SetTexture(value) self.texture = value end
            frames[#frames + 1] = frame
            return frame
        end,
    }
    for key, value in pairs(extra or {}) do globals[key] = value end
    withGlobals(globals, function()
        local ns = {}
        for _, file in ipairs({
            "Locales.lua", "Core/Read.lua", "Core/CombatQueue.lua", "Core/Bindings.lua", "Core/FriendlyBuffs.lua",
            "Core/Settings.lua", "UI/Theme.lua", "UI/Widgets.lua", "Modules/Totems.lua", "Modules/ClassSupport.lua",
        }) do
            loadAddon(file, ns)
        end
        ns.db = ns.Settings.Load(nil)
        ns.Preview = {IsEnabled = function() return false end}
        ns.Refresh = ns.ClassSupport.Refresh
        ns.Bindings.Refresh = function() end
        ns.UI.TrackSpellCooldown = function() end
        ns.UI.TrackSpellPower = function() end
        ns.ClassSupport.Init()
        check(ns, frames, frames[1])
    end)
end

test("a class action without a spell texture stays empty", function()
    withClass("MAGE", {[168] = true}, {
        GetSpellTexture = function() return nil end,
    }, function(_, frames, root)
        local action = assert(findSpell(frames, root, 168), "the action remains without a texture")
        for _, texture in ipairs(action.textures) do
            assert(texture.texture ~= 134400, "a class action without a texture stays empty")
        end
    end)
end)

local function classEvent(frames)
    for index = #frames, 1, -1 do
        if frames[index].OnEvent then return frames[index] end
    end
end

local function outlineActive(button)
    if not button.activeOutline then return false end
    for _, texture in ipairs(button.activeOutline) do
        if not texture.shown then return false end
    end
    return true
end

test("druid forms keep the highest rank and combo points only in cat form", function()
    local formSpell = 768
    local points = 2
    local shapeshift = {
        GetShapeshiftForm = function() return 1 end,
        GetShapeshiftFormInfo = function() return "texture", true, true, formSpell end,
        GetComboPoints = function() return points end,
    }
    withClass("DRUID", {[768] = true, [5487] = true, [9634] = true}, shapeshift, function(ns, frames, root)
        local bear = assert(findSpell(frames, root, 9634), "dire bear replaces bear")
        assert(findSpell(frames, root, 5487) == nil)
        assert(ns.db.druid.formGroup.position.x == 14 and ns.db.druid.formGroup.position.y == -107)
        local cat = assert(findSpell(frames, root, 768))
        classEvent(frames).OnEvent(classEvent(frames), "UPDATE_SHAPESHIFT_FORM")
        local status
        for _, label in ipairs(root.labels or {}) do
            if label.text and label.text:find("Combo points", 1, true) then status = label end
        end
        assert(status and status.text == "Combo points 2/5")
        assert(outlineActive(cat) and not outlineActive(bear))
        formSpell = 9634
        classEvent(frames).OnEvent(classEvent(frames), "UPDATE_SHAPESHIFT_FORM")
        assert(outlineActive(bear) and not outlineActive(cat))
        assert(not status.text:find("Combo points", 1, true) and status.text == "Spell 9634")
        formSpell = nil
        classEvent(frames).OnEvent(classEvent(frames), "UPDATE_SHAPESHIFT_FORM")
        assert(status.text == "")
        local bound = false
        for _, action in ipairs(ns.Bindings.Actions()) do
            if action[1] == "DruidCat" then bound = true end
        end
        assert(bound, "cat form has a keybind")
    end)
    withClass("DRUID", {[5487] = true}, nil, function(_, frames, root)
        assert(findSpell(frames, root, 5487), "bear alone stays the bear button")
        assert(findSpell(frames, root, 9634) == nil)
    end)
    withClass("DRUID", {}, nil, function(_, _, root)
        assert(root.shown, "the druid bar stays up while the module is on")
    end)
end)

test("a secret cat combo value still reaches the druid status", function()
    local secret = {}
    withClass("DRUID", {[768] = true}, {
        GetShapeshiftForm = function() return 1 end,
        GetShapeshiftFormInfo = function() return "texture", true, true, 768 end,
        GetComboPoints = function() return secret end,
        issecretvalue = function(value) return value == secret end,
    }, function(_, frames, root)
        classEvent(frames).OnEvent(classEvent(frames), "UPDATE_SHAPESHIFT_FORM")
        local status
        for _, label in ipairs(root.labels or {}) do
            if label.text and label.text:find("Combo points", 1, true) then status = label end
        end
        assert(status, "secret combo points still produce the combo label")
    end)
end)

test("rogue stealth lights up for any stealth rank", function()
    local formSpell = 1784
    withClass("ROGUE", {[1784] = true, [1787] = true}, {
        GetShapeshiftForm = function() return 1 end,
        GetShapeshiftFormInfo = function() return "texture", true, true, formSpell end,
        GetComboPoints = function() return 1 end,
    }, function(ns, frames, root)
        local stealth = assert(findSpell(frames, root, 1787), "the highest stealth rank is the button")
        assert(ns.db.rogue.stealthGroup.position.x == 90 and ns.db.rogue.stealthGroup.position.y == -39)
        classEvent(frames).OnEvent(classEvent(frames), "UPDATE_SHAPESHIFT_FORM")
        assert(outlineActive(stealth), "rank 1784 still lights the stealth button")
        local status
        for _, label in ipairs(root.labels or {}) do
            if label.text and label.text:find("Combo points", 1, true) then status = label end
        end
        assert(status, "stealth does not replace combo points")
        formSpell = 768
        classEvent(frames).OnEvent(classEvent(frames), "UPDATE_SHAPESHIFT_FORM")
        assert(not outlineActive(stealth))
    end)
end)

local function findMacro(frames, root, needle)
    for _, frame in ipairs(frames) do
        local macro = frame.attributes and frame.attributes.macrotext1
        if frame.shown ~= false and frame.parent and frame.parent.parent == root and type(macro) == "string"
            and macro:find(needle, 1, true) then
            return frame
        end
    end
end

test("rogue poison buttons use the best bag item and light either weapon", function()
    local bags = {[2892] = 1, [43233] = 1}
    local enchantMain, enchantOff = nil, 3771
    local lines = {}
    withClass("ROGUE", {}, {
        GetItemCount = function(id, includeBank)
            if includeBank ~= false then return 0 end
            return bags[id] or 0
        end,
        GetItemIcon = function(id) return id end,
        GetItemInfo = function(id) return "Item " .. id end,
        GetWeaponEnchantInfo = function() return true, 0, 0, enchantMain, true, 0, 0, enchantOff end,
        GetComboPoints = function() return 0 end,
        GameTooltip = {
            SetOwner = function() end,
            SetText = function() end,
            AddLine = function(_, text) lines[#lines + 1] = text end,
            Show = function() end,
            Hide = function() end,
        },
    }, function(ns, frames, root)
        local deadly = assert(findMacro(frames, root, "item:43233"), "the highest deadly item in the bags wins")
        assert(findMacro(frames, root, "item:2892") == nil)
        assert(deadly.attributes.macrotext1 == "/use item:43233\n/use 16")
        assert(deadly.attributes.macrotext2 == "/use item:43233\n/use 17")
        assert(deadly.attributes.type2 == "macro")
        local right = false
        for _, click in ipairs(deadly.clicks) do
            if click == "RightButtonUp" then right = true end
        end
        assert(right, "the poison button accepts a right click")
        deadly:OnEnter()
        assert(lines[#lines] == "Left-click main hand, right-click off-hand.",
            "the poison hover names both hands")
        local icon = false
        for _, texture in ipairs(deadly.textures or {}) do
            if texture.texture == 43233 then icon = true end
        end
        assert(icon, "the button icon is the item icon")
        for _, id in ipairs({"RogueInstantPoison", "RogueDeadlyPoison", "RogueWoundPoison",
            "RogueAnestheticPoison", "RogueCripplingPoison", "RogueMindNumbingPoison"}) do
            local found = false
            for _, action in ipairs(ns.Bindings.Actions()) do
                if action[1] == id then found = true end
            end
            assert(found, id .. " is a rogue binding")
        end
        assert(ns.L.POISON_HAND_HINT == "Left-click main hand, right-click off-hand.")
        assert(ns.L.BIND_DEADLY_POISON == "Deadly Poison")
        assert(findMacro(frames, root, "item:6947") == nil, "an absent family has no button")
        assert(ns.db.rogue.poisonGroup.position.x == 14 and ns.db.rogue.poisonGroup.position.y == -107)
        classEvent(frames).OnEvent(classEvent(frames), "UNIT_INVENTORY_CHANGED", "player")
        assert(outlineActive(deadly), "an off-hand deadly enchant lights the button")
        enchantOff = nil
        enchantMain = 3771
        classEvent(frames).OnEvent(classEvent(frames), "UNIT_INVENTORY_CHANGED", "player")
        assert(outlineActive(deadly), "a main-hand deadly enchant lights the button")
        enchantMain = nil
        classEvent(frames).OnEvent(classEvent(frames), "UNIT_INVENTORY_CHANGED", "player")
        assert(not outlineActive(deadly))
        bags[43233] = nil
        classEvent(frames).OnEvent(classEvent(frames), "BAG_UPDATE")
        assert(findMacro(frames, root, "item:43233") == nil, "removing the item removes the button")
    end)
    local secret = {}
    withClass("ROGUE", {}, {
        GetItemCount = function(id, includeBank)
            if includeBank ~= false then return 0 end
            return id == 43233 and 1 or 0
        end,
        GetItemIcon = function(id) return id end,
        GetItemInfo = function(id) return "Item " .. id end,
        GetWeaponEnchantInfo = function() return true, 0, 0, secret end,
        GetComboPoints = function() return 0 end,
        issecretvalue = function(value) return value == secret end,
    }, function(_, frames, root)
        local deadly = assert(findMacro(frames, root, "item:43233"))
        classEvent(frames).OnEvent(classEvent(frames), "UNIT_INVENTORY_CHANGED", "player")
        assert(not outlineActive(deadly), "a secret enchant highlights nothing")
    end)
end)

test("a poison key presses the left button", function()
    local seen
    withGlobals({
        InCombatLockdown = function() return false end,
        GetLocale = function() return "enUS" end,
        GetBindingAction = function() return "" end,
        SetOverrideBindingClick = function(_, _, key, name, button)
            seen = {key = key, name = name, button = button}
            return true
        end,
        ClearOverrideBindings = function() end,
        CreateFrame = function()
            return {RegisterEvent = function() end, SetScript = function() end}
        end,
    }, function()
        local ns = {}
        loadAddon("Locales.lua", ns)
        loadAddon("Core/Read.lua", ns)
        loadAddon("Core/CombatQueue.lua", ns)
        loadAddon("Core/Settings.lua", ns)
        loadAddon("Core/Bindings.lua", ns)
        ns.db = ns.Settings.Load(nil)
        ns.Bindings.Init()
        ns.Bindings.Watch("RogueDeadlyPoison", {
            IsVisible = function() return true end,
            GetName = function() return "ForeverUI_Bind_RogueDeadlyPoison" end,
        })
        assert(ns.Bindings.Set("RogueDeadlyPoison", "P"))
        assert(seen and seen.key == "P" and seen.name == "ForeverUI_Bind_RogueDeadlyPoison"
            and seen.button == "LeftButton")
    end)
    withGlobals({GetLocale = function() return "deDE" end}, function()
        local ns = {}
        loadAddon("Locales.lua", ns)
        assert(ns.L.POISON_HAND_HINT == "Linksklick Haupthand, Rechtsklick Schildhand.")
        assert(ns.L.BIND_INSTANT_POISON == "Sofort wirkendes Gift")
        assert(ns.L.BIND_DEADLY_POISON == "Tödliches Gift")
        assert(ns.L.BIND_WOUND_POISON == "Wundgift")
        assert(ns.L.BIND_ANESTHETIC_POISON == "Betäubungsgift")
        assert(ns.L.BIND_CRIPPLING_POISON == "Verkrüppelndes Gift")
        assert(ns.L.BIND_MIND_NUMBING_POISON == "Gedankenbenebelndes Gift")
    end)
end)

test("warrior shouts cast the highest rank on the player", function()
    local function bound(ns, id)
        for _, action in ipairs(ns.Bindings.Actions()) do
            if action[1] == id then return true end
        end
    end
    withClass("WARRIOR", {
        [6673] = true, [47436] = true, [469] = true, [47440] = true,
        [11556] = true, [47437] = true, [1161] = true, [5246] = true,
    }, nil, function(ns, frames, root)
        local battle = assert(findSpell(frames, root, 47436), "the highest battle shout is the button")
        assert(battle.attributes.type1 == "spell" and battle.attributes.spell == 47436)
        assert(battle.attributes.unit == "player" and battle.attributes.macrotext1 == nil)
        assert(findSpell(frames, root, 6673) == nil)
        assert(battle.clicks[1] == "LeftButtonDown" and battle.clicks[2] == "LeftButtonUp" and battle.clicks[3] == nil,
            "a shout does not register the right button")
        local commanding = assert(findSpell(frames, root, 47440))
        assert(commanding.attributes.unit == "player" and commanding.attributes.macrotext1 == nil)
        local demoralizing = assert(findSpell(frames, root, 47437), "the highest demoralizing shout is the button")
        assert(demoralizing.attributes.type1 == "spell" and demoralizing.attributes.spell == 47437)
        assert(demoralizing.attributes.unit == "player" and demoralizing.attributes.macrotext1 == nil)
        assert(demoralizing.activeOutline == nil)
        assert(findSpell(frames, root, 11556) == nil)
        local challenging = assert(findSpell(frames, root, 1161))
        local intimidating = assert(findSpell(frames, root, 5246))
        assert(challenging.attributes.unit == "player" and challenging.attributes.macrotext1 == nil)
        assert(intimidating.attributes.unit == "player" and intimidating.attributes.macrotext1 == nil)
        assert(ns.db.warrior.shoutGroup.position.x == 14 and ns.db.warrior.shoutGroup.position.y == -107)
        assert(battle.activeOutline == nil, "shouts have no active outline")
        assert(bound(ns, "WarriorBattleShout"))
        assert(bound(ns, "WarriorDemoralizingShout") and bound(ns, "WarriorChallengingShout")
            and bound(ns, "WarriorIntimidatingShout"))
        assert(ns.L.BIND_DEMORALIZING_SHOUT == "Demoralizing Shout")
        assert(ns.L.BIND_CHALLENGING_SHOUT == "Challenging Shout")
        assert(ns.L.BIND_INTIMIDATING_SHOUT == "Intimidating Shout")
    end)
    withGlobals({GetLocale = function() return "deDE" end}, function()
        local ns = {}
        loadAddon("Locales.lua", ns)
        assert(ns.L.BIND_DEMORALIZING_SHOUT == "Demoralisierender Ruf")
        assert(ns.L.BIND_CHALLENGING_SHOUT == "Herausfordernder Ruf")
        assert(ns.L.BIND_INTIMIDATING_SHOUT == "Drohruf")
    end)
    withClass("WARRIOR", {[25289] = true, [2048] = true}, nil, function(_, frames, root)
        assert(findSpell(frames, root, 2048), "rank order keeps battle shout 8 ahead of rank 7")
        assert(findSpell(frames, root, 25289) == nil)
    end)
    withClass("WARRIOR", {[1160] = true}, nil, function(_, frames, root)
        assert(findSpell(frames, root, 1160), "the only known demoralizing rank is the button")
        assert(findSpell(frames, root, 47437) == nil)
        assert(findSpell(frames, root, 1161) == nil, "an unknown shout has no button")
    end)
end)

test("the active totem display moves on its own grip and keeps its saved place", function()
    local held, refreshed = {alt = true}, false
    withClass("SHAMAN", {[8075] = true}, {
        IsAltKeyDown = function() return held.alt end,
        IsShiftKeyDown = function() return held.shift end,
        GetTime = function() return 0 end,
        GetTotemInfo = function() return false end,
        issecretvalue = false,
    }, function(ns, frames, root)
        local display
        for _, frame in ipairs(frames) do
            for _, label in ipairs(frame.labels or {}) do
                if label.text == ns.L.ACTIVE_TOTEMS then display = frame end
            end
        end
        assert(display and display.shown and display.parent == root)
        assert(display.point[4] == 14 and display.point[5] == 72, "the default place stays above the class groups")
        local grip = assert(display.dragGrip, "the display needs a grip like the class groups")
        for _, frame in ipairs(frames) do
            if frame.parent == display and frame.kind == "Frame" and frame.point then
                assert(frame.point[2] >= 17, "a totem tile must not cover the grip")
            end
        end

        function display:StartMoving() self.moving = true end
        function display:StopMovingOrSizing() self.moving = false end
        function root:StartMoving() self.moving = true end
        function root:StopMovingOrSizing() self.moving = false end
        ns.Refresh = function() refreshed = true ns.ClassSupport.Refresh() end

        grip.OnDragStart()
        assert(not display.moving, "locked positions stay put")

        ns.db.locked = false
        grip.OnDragStart()
        assert(display.moving and not root.moving)
        display:SetPoint("TOPLEFT", root, "TOPLEFT", 120, 200)
        ns.ClassSupport.Refresh()
        assert(display.point[4] == 120, "a refresh must not pull the display back while it is dragged")
        grip.OnDragStop()
        assert(refreshed and not display.moving)
        local saved = ns.db.shaman.totemStatus.position
        assert(saved.x == 120 and saved.y == 200)
        assert(display.point[4] == 120 and display.point[5] == 200)
        local reloaded = ns.Settings.Load(ns.db).shaman.totemStatus.position
        assert(reloaded.x == 120 and reloaded.y == 200, "the place must survive a reload")

        held.shift = true
        grip.OnDragStart()
        assert(root.moving and not display.moving, "shift moves the whole class layout")
        root:SetPoint("CENTER", UIParent, "CENTER", 5, -5)
        grip.OnDragStop()
        assert(ns.db.shaman.position.x == 5)
    end)
end)
