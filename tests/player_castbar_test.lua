local noop = function() end

local function widget(parent)
    local frame = {shown = true, parent = parent, alpha = 1, layers = {}, scripts = {}, children = {}}
    if parent then parent.children[#parent.children + 1] = frame end
    function frame:SetScript(event, callback) self.scripts[event] = callback end
    function frame:HookScript(event, callback)
        local original = self.scripts[event] or noop
        self.scripts[event] = function(...)
            original(...)
            callback(...)
        end
    end
    function frame:IsShown() return self.shown end
    function frame:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
    function frame:Show() self.shown = true end
    function frame:Hide()
        if not self.shown then return end
        self.shown = false
        if self.scripts.OnHide then self.scripts.OnHide(self) end
    end
    function frame:SetShown(value) if value then self:Show() else self:Hide() end end
    function frame:GetParent() return self.parent end
    function frame:SetParent(value) self.parent = value end
    function frame:SetAlpha(value) self.alpha = value end
    function frame:GetAlpha() return self.alpha end
    function frame:CreateTexture() return widget() end
    function frame:GetChildren() return unpack(self.children) end
    function frame:IsDrawLayerEnabled(layer) return self.layers[layer] ~= false end
    function frame:DisableDrawLayer(layer) self.layers[layer] = false end
    function frame:EnableDrawLayer(layer) self.layers[layer] = true end
    function frame:IsMouseClickEnabled() return self.click end
    function frame:IsMouseMotionEnabled() return self.motion end
    function frame:SetMouseClickEnabled(value) self.click = value end
    function frame:SetMouseMotionEnabled(value) self.motion = value end
    return setmetatable(frame, {__index = function(_, method)
        if method:match("^[A-Z]") then return noop end
    end})
end

local function withPlayer(body, auraAPI, secret, native)
    local stock = widget()
    local uiParent = widget()
    local nativeBuffs, nativeDebuffs = widget(uiParent), widget(uiParent)
    stock.click, stock.motion = true, true
    stock.PlayerFrameContainer = widget(stock)
    stock.PlayerFrameContent = widget(stock)
    local pet, stockCast = widget(stock), widget(stock)
    pet:SetMouseClickEnabled(true)
    local events, data, preview, inCombat
    local wallet, displayedMoney = 123456
    local registered = {}
    local ns = {
        db = {player = {enabled = true}},
        PlayerView = {Create = function()
            return {
                frame = {}, Render = function(update) data = update end,
                RenderMoney = function(amount) displayedMoney = amount end,
                nativeBuffs = native and true or nil, nativeDebuffs = native and true or nil,
                RefreshDispels = noop,
                SetAuraCounts = function(...) return native and native(...) or false end,
            }
        end},
        Preview = {IsEnabled = function() return preview == true end},
        UI = {Place = noop},
    }
    withGlobals({
        PlayerFrame = stock,
        UIParent = uiParent,
        BuffFrame = nativeBuffs,
        DebuffFrame = nativeDebuffs,
        PetFrame = pet,
        PlayerCastingBarFrame = stockCast,
        InCombatLockdown = function() return inCombat == true end,
        GetMoney = function() return wallet end,
        C_UnitAuras = auraAPI or false,
        issecretvalue = secret or false,
        CreateFrame = function(_, _, parent)
            if parent then return widget(parent) end
            events = widget()
            function events:RegisterEvent(event) registered[event] = true end
            return events
        end,
    }, function()
        loadAddon("Core/Read.lua", ns)
        loadAddon("Modules/Player/Controller.lua", ns)
        body(ns.Player, stock, pet, stockCast, function() return data end, function(value)
            preview = value
            ns.Player.Refresh()
        end, function(value)
            inCombat = value
            if not value then events.scripts.OnEvent(events, "PLAYER_REGEN_ENABLED") end
        end, function() return displayedMoney end, function(value)
            wallet = value
            assert(registered.PLAYER_MONEY, "player frame must listen for money changes")
            events.scripts.OnEvent(events, "PLAYER_MONEY")
        end, function(value)
            ns.db.player.hideBlizzardAuras = value
            ns.Player.Refresh()
        end, function(ids)
            ns.db.player.priorityAuras = ids
            ns.Player.Refresh()
        end, function()
            assert(registered.UNIT_AURA, "fallback auras must update on aura changes")
            events.scripts.OnEvent(events, "UNIT_AURA", "player")
        end)
    end)
end

test("player replacement keeps the native pet and attached cast bar usable", function()
    withPlayer(function(player, stock, pet, stockCast, data)
        player.Init()
        assert(pet:IsVisible() and pet:IsMouseClickEnabled(), "native pet menu must remain clickable")
        assert(stockCast:IsVisible(), "an attached stock cast bar must remain visible")
        assert(not stock.PlayerFrameContainer:IsVisible() and not stock.PlayerFrameContent:IsVisible(), "stock player art must be suppressed")
        assert(not stock:IsMouseClickEnabled() and not stock:IsMouseMotionEnabled(), "stock player hit area must not intercept the mouse")
        assert(data().visible)
        player.SetReplacementEnabled(false)
        assert(stock.PlayerFrameContainer:IsVisible() and stock.PlayerFrameContent:IsVisible(), "stock player art must return on opt-out")
        assert(stock:IsMouseClickEnabled() and stock:IsMouseMotionEnabled(), "stock player interaction must return on opt-out")
        assert(not data().visible)
    end)
end)

test("player preview preserves the pet without taking over stock visibility in combat", function()
    withPlayer(function(player, stock, pet, stockCast, data, preview, combat)
        player.SetReplacementEnabled(false)
        stock.PlayerFrameContent:Hide()
        stock:SetMouseMotionEnabled(false)
        player.Init()
        preview(true)
        assert(pet:IsVisible() and stockCast:IsVisible(), "the preview must keep the native pet and cast bar visible")
        assert(not stock.PlayerFrameContainer:IsVisible() and not data().visible)
        combat(true)
        preview(false)
        assert(not stock.PlayerFrameContainer:IsVisible() and not stock:IsMouseClickEnabled())
        combat(false)
        assert(stock.PlayerFrameContainer:IsVisible() and stock:IsMouseClickEnabled())
        assert(not stock.PlayerFrameContent:IsShown() and not stock:IsMouseMotionEnabled(), "restore the captured art and input states")
    end)
end)

test("opting out leaves stock player visibility under native or external ownership", function()
    withPlayer(function(player, stock)
        player.Init()
        stock:Hide()
        player.SetReplacementEnabled(false)
        assert(not stock:IsShown(), "an externally hidden PlayerFrame must stay hidden")
    end)
end)

test("stock player auras can be hidden reversibly while the live replacement is enabled", function()
    withPlayer(function(player, _, _, _, _, preview, combat, _, _, hideAuras)
        local buffs, debuffs = BuffFrame, DebuffFrame
        local stockParent = buffs:GetParent()
        hideAuras(true)
        player.Init()
        assert(not buffs:IsVisible() and not debuffs:IsVisible(), "saved option applies at login")
        buffs:Show()
        assert(not buffs:IsVisible(), "stock visibility updates must not bring back duplicate auras")

        debuffs:Hide()
        combat(true)
        hideAuras(false)
        assert(not buffs:IsVisible(), "out-of-combat parent changes must be deferred")
        combat(false)
        assert(buffs:IsVisible() and buffs:GetParent() == stockParent)
        assert(not debuffs:IsShown() and debuffs:GetParent() == stockParent)

        debuffs:Show()
        hideAuras(true)
        assert(not buffs:IsVisible() and not debuffs:IsVisible())
        player.SetReplacementEnabled(false)
        assert(buffs:IsVisible() and debuffs:IsVisible())
        preview(true)
        assert(buffs:IsVisible() and debuffs:IsVisible(), "preview alone must not hide stock auras")
    end)
end)

test("player money updates at login and on wallet changes", function()
    withPlayer(function(player, _, _, _, data, _, _, money, changeMoney)
        player.Init()
        assert(money() == 123456, "player frame must read the character's balance on initialization")
        local before = data()
        changeMoney(125055)
        assert(money() == 125055 and data() == before, "the money event should update only the balance")
        changeMoney(0)
        assert(money() == 0, "a zero balance is valid")
        changeMoney(nil)
        assert(money() == nil, "an unreadable balance should clear the display")
    end)
end)

test("player fallback moves selected buffs forward and refreshes them in combat", function()
    local protected = {}
    local auras = {
        {name = "Routine", spellId = 30, sourceUnit = "player"},
        {name = "Shared from an ally", spellId = 40, sourceUnit = "party1"},
        {name = "Own aspect", spellId = 40, isFromPlayerOrPlayerPet = true},
        {name = "Private ID", spellId = protected, sourceUnit = "player"},
    }
    withPlayer(function(player, _, _, _, data, _, combat, _, _, _, priorities, changed)
        local ids = {40}
        priorities(ids)
        player.Init()
        assert(data().buffs[1].name == "Shared from an ally", "the selected ally buff belongs in the first slot")
        assert(data().buffs[2].name == "Own aspect" and data().buffs[3].name == "Routine")
        assert(data().buffs[4].name == "Private ID")
        combat(true)
        table.remove(auras, 2)
        table.remove(auras, 2)
        changed()
        assert(#data().buffs == 2 and data().buffs[1].name == "Routine", "a removed buff must leave the priority slot")
        table.insert(auras, 2, {name = "Own aspect", spellId = 40, sourceUnit = "player"})
        changed()
        assert(data().buffs[1].name == "Own aspect")
        ids[1] = nil
        player.Refresh()
        assert(data().buffs[1].name == "Routine" and data().buffs[2].name == "Own aspect")
    end, {GetAuraDataByIndex = function(_, index, filter)
        return filter == "HELPFUL" and auras[index] or nil
    end}, function(value) return value == protected end)
end)

test("the player frame follows the aura count out of combat and keeps its rows while auras are secret", function()
    local count, hidden, secret = 11, {}, false
    local shown, calls = nil, 0
    withPlayer(function(player, _, _, _, _, _, combat, _, _, _, _, changed)
        withGlobals({C_Secrets = {ShouldAurasBeSecret = function() return secret end}}, function()
            player.Init()
            assert(shown[1] == 11 and shown[2] == 0)
            combat(true)
            count, calls = 17, 0
            changed()
            assert(calls == 0, "docked class buttons lock the frame size in combat")
            combat(false)
            assert(shown[1] == 17, "the size follows after combat")
            secret, count = true, 0
            changed()
            assert(shown[1] == 17, "an incomplete count must not take rows away")
            secret, count = false, 3
            changed()
            assert(shown[1] == 3)
        end)
    end, {GetAuraDataByIndex = function(_, index, filter)
        if filter ~= "HELPFUL" or index > count then return nil end
        return index == 2 and hidden or {name = "Buff"}
    end}, function(value) return value == hidden end, function(buffs, debuffs)
        shown, calls = {buffs, debuffs}, calls + 1
        return true
    end)
end)

test("player native priorities share the existing buff flow and preserve unpinned auras", function()
    local buffContainer
    local ns = {
        L = {}, Theme = {good = {1, 1, 1}, teal = {1, 1, 1}},
        UI = {
            CreatePanel = widget, CreateIconButton = function(parent)
                local icon = widget(parent)
                icon.icon = widget(icon)
                return icon
            end,
            Text = widget, Rect = widget, DecorateGroup = noop, DecorateActionButton = noop,
            ActionOutline = function() return {} end, SetActionState = noop, MakeMovable = noop, Tooltip = noop,
        },
    }
    withGlobals({
        UIParent = widget(),
        CreateFrame = function(kind, _, parent)
            local frame = widget(parent)
            function frame:GetFrameLevel() return 1 end
            if kind == "AuraContainer" then
                frame.groups = {}
                function frame:AddAuraGroup(key, filter, options)
                    options.initializeFrame(CreateFrame("AuraButton", nil, frame))
                    self.groups[key] = {filter = filter, options = options}
                    if filter == "HELPFUL" then buffContainer = self end
                end
                function frame:SetAuraGroupCandidateFilters(key, filters)
                    self.groups[key].options.candidateFilters = filters
                end
            end
            return frame
        end,
    }, function()
        loadAddon("Modules/Player/View.lua", ns)
        local view = ns.PlayerView.Create("PriorityPlayer")
        assert(view.nativeBuffs and buffContainer)
        local group, priorityGroup
        for _, nativeGroup in pairs(buffContainer.groups) do
            if nativeGroup.options.candidateFilters then priorityGroup = nativeGroup else group = nativeGroup end
        end
        assert(group and priorityGroup and priorityGroup.options.layout.layoutIndex < group.options.layout.layoutIndex)
        assert(priorityGroup.filter == "HELPFUL")
        assert(view.SetPriorityAuras({[40] = true}))
        assert(priorityGroup.options.candidateFilters.includeSpellIDs[40] == true)
        local excluded = group.options.candidateFilters.excludeSpellIDs
        assert(excluded[40] and not excluded[30])
        assert(view.SetPriorityAuras(nil))
        assert(next(priorityGroup.options.candidateFilters.includeSpellIDs) == nil)
        assert(not group.options.candidateFilters)
    end)
end)

local function withCast(body)
    local stock = widget()
    stock:Hide()
    local active, preview, events, replacement, timer
    local inCombat = false
    local ns = {
        db = {castBar = {enabled = true}},
        L = {}, Theme = {},
        Preview = {IsEnabled = function() return preview == true end},
        UI = {Rect = function() return widget() end, Text = function() return widget() end, MakeMovable = noop, Place = noop},
    }
    local function nativeStart(kind)
        active = kind or "cast"
        stock.casting = active ~= "channel"
        stock.channeling = active == "channel"
        stock.fading = false
        stock:SetAlpha(1)
        stock:Show()
        local event = stock.channeling and "UNIT_SPELLCAST_CHANNEL_START" or "UNIT_SPELLCAST_START"
        if stock.scripts.OnEvent then stock.scripts.OnEvent(stock, event) end
        events.scripts.OnEvent(events, event)
    end
    local function nativeStop()
        local event = stock.channeling and "UNIT_SPELLCAST_CHANNEL_STOP" or "UNIT_SPELLCAST_STOP"
        -- Forever's native fade starts only while the bar is visible and has positive alpha.
        stock.fading = stock:IsVisible() and stock:GetAlpha() > 0
        stock.casting, stock.channeling, active = nil, nil, nil
        if stock.scripts.OnEvent then stock.scripts.OnEvent(stock, event) end
        events.scripts.OnEvent(events, event)
        if timer then
            local callback = timer
            timer = nil
            callback()
        end
    end
    stock.FadeOutAnim = {IsPlaying = function() return stock.fading end}
    local function finishFade()
        if not stock.fading then return end
        stock.fading = false
        stock:SetAlpha(0)
        stock:Hide()
    end
    function stock:HasVisibleFill()
        return self:IsVisible() and self:GetAlpha() > 0 and self:IsDrawLayerEnabled("ARTWORK")
    end
    withGlobals({
        InCombatLockdown = function() return inCombat end,
        GetTime = function() return 2 end,
        UnitCastingInfo = function()
            if active == "cast" then return "Fireball", "Fireball", 1, 1000, 4000 end
        end,
        UnitChannelInfo = function()
            if active == "channel" then return "Drain Life", "Drain Life", 1, 1000, 4000 end
        end,
        CreateFrame = function(kind, name)
            local frame = widget()
            if name == "ForeverUI_CastBar" then replacement = frame end
            events = frame
            return frame
        end,
        PlayerCastingBarFrame = stock,
        hooksecurefunc = function(object, method, callback)
            local original = object[method]
            object[method] = function(self, ...) original(self, ...); callback(self, ...) end
        end,
        C_Timer = {After = function(_, handler) timer = handler end},
    }, function()
        loadAddon("Core/Read.lua", ns)
        loadAddon("Modules/CastBar.lua", ns)
        ns.CastBar.Init()
        body(stock, replacement, nativeStart, nativeStop, finishFade, function(enabled)
            ns.db.castBar.enabled = enabled
            ns.CastBar.Refresh()
        end, function(value)
            preview = value
            ns.CastBar.Refresh()
        end, function() inCombat = true end)
    end)
end

test("disabling the replacement leaves a completed native cast hidden and permits the next cast", function()
    withCast(function(stock, replacement, start, stop, finishFade, enable)
        stock:DisableDrawLayer("HIGHLIGHT")
        start()
        assert(replacement:IsShown() and not stock:HasVisibleFill())
        stop()
        finishFade()
        enable(false)
        assert(not stock:HasVisibleFill() and not stock:IsShown(), "a completed stock cast must stay hidden")
        start()
        assert(stock:HasVisibleFill() and not replacement:IsShown())
        assert(not stock:IsDrawLayerEnabled("HIGHLIGHT"), "preserve a layer originally disabled by another owner")
    end)
end)

test("preview does not reveal a native cast finishing its fade", function()
    withCast(function(stock, replacement, start, stop, finishFade, _, preview)
        start("channel")
        stop()
        preview(true)
        assert(replacement:IsShown() and not stock:HasVisibleFill(), "preview must keep the completed cast masked during its fade")
        finishFade()
        start("channel")
        assert(stock:HasVisibleFill(), "the next real channel must use the native cast bar during preview")
    end)
end)

test("disabling the replacement preserves an active stock channel and its current alpha in combat", function()
    withCast(function(stock, replacement, start, _, _, enable, _, combat)
        combat()
        start("channel")
        assert(replacement:IsShown() and not stock:HasVisibleFill())
        stock:SetAlpha(0.75)
        assert(stock:GetAlpha() == 0.75, "the native bar must keep its own alpha while suppressed")
        enable(false)
        assert(stock:HasVisibleFill() and stock:GetAlpha() == 0.75 and not replacement:IsShown())
    end)
end)

test("the cast bar leaves fishing to Forever Fishing while its bar is shown", function()
    local ns = {UI = {}, Theme = {}, L = {}}
    local shown = true
    withGlobals({
        ForeverFishing = {bar = {IsShown = function() return shown end}},
        C_Spell = {GetSpellName = function(id) return id == 7620 and "Fishing" or nil end},
    }, function()
        loadAddon("Core/Read.lua", ns)
        loadAddon("Modules/CastBar.lua", ns)
        local owns = ns.CastBar.ForeverFishingOwns
        assert(owns(7620, "Fishing") and owns(nil, "Fishing"), "fishing belongs to Forever Fishing")
        local secretName = {}
        withGlobals({issecretvalue = function(value) return value == secretName end}, function()
            assert(not owns(nil, secretName), "a secret channel name is not compared")
        end)
        assert(not owns(5143, "Arcane Missiles"), "other channels stay on the Forever UI bar")
        shown = false
        assert(not owns(7620, "Fishing"), "without the Forever Fishing bar the channel is shown here")
    end)
end)

test("the player portrait keeps its fallback and a buff without an icon stays empty", function()
    local widgets = {}
    local function widget(parent)
        local frame = {parent = parent, children = {}, shown = true}
        widgets[#widgets + 1] = frame
        function frame:GetFrameLevel() return 1 end
        function frame:SetTexture(value) self.texture = value end
        function frame:CreateTexture() return widget(self) end
        function frame:CreateFontString() return widget(self) end
        return setmetatable(frame, {__index = function(_, key)
            if type(key) == "string" and key:match("^%u") then return function() end end
        end})
    end
    local function count(value)
        local found = 0
        for _, child in ipairs(widgets) do
            if child.texture == value then found = found + 1 end
        end
        return found
    end
    withGlobals({
        UIParent = widget(),
        GetLocale = function() return "enUS" end,
        GetTime = function() return 0 end,
        CreateFrame = function(kind, _, parent)
            if kind == "AuraContainer" then error("no native auras") end
            return widget(parent)
        end,
    }, function()
        local ns = {}
        loadAddon("Locales.lua", ns)
        loadAddon("Core/Read.lua", ns)
        loadAddon("Core/Format.lua", ns)
        loadAddon("UI/Theme.lua", ns)
        loadAddon("UI/Widgets.lua", ns)
        loadAddon("Modules/Player/View.lua", ns)
        local live = ns.PlayerView.Create("PortraitPlayer", false)
        live.Render({visible = true, buffs = {{name = "Food"}}})
        assert(count(134400) == 1, "only the live portrait keeps the question mark")
        local preview = ns.PlayerView.Create("PortraitPreview", true)
        preview.Render({visible = true})
        assert(count(ns.Theme.icons.hunter) == 1, "the player preview uses the hunter icon")
        assert(count(134400) == 1, "the preview does not add a question mark")
    end)
end)

test("the player frame grows by whole rows so every buff is visible", function()
    local scrolls = {}
    local function frameStub(parent)
        local frame = widget(parent)
        function frame:GetFrameLevel() return 1 end
        function frame:SetSize(width, height) self.width, self.height = width, height end
        function frame:SetHeight(height) self.height = height end
        function frame:SetPoint(...) self.point = {...} end
        function frame:SetVerticalScroll(value) self.offset = value end
        function frame:CreateFontString() return frameStub() end
        return frame
    end
    withGlobals({
        UIParent = frameStub(),
        GetLocale = function() return "enUS" end,
        GetTime = function() return 0 end,
        CreateFrame = function(kind, _, parent)
            local frame = frameStub(parent)
            if kind == "ScrollFrame" then scrolls[#scrolls + 1] = frame end
            if kind == "AuraContainer" then
                function frame:AddAuraGroup(_, _, options)
                    options.initializeFrame(CreateFrame("AuraButton", nil, frame))
                end
            end
            return frame
        end,
    }, function()
        local ns = {}
        for _, path in ipairs({"Locales.lua", "Core/Read.lua", "Core/Format.lua", "UI/Theme.lua", "UI/Widgets.lua",
            "Modules/Player/View.lua"}) do loadAddon(path, ns) end
        local view = ns.PlayerView.Create("GrowingPlayer")
        local buffs, debuffs = scrolls[1], scrolls[2]
        local height, debuffTop = view.frame.height, debuffs.parent.point[3]
        assert(view.nativeBuffs and buffs.height == 40)
        assert(not view.SetAuraCounts(8, 0), "one full row needs no change")
        assert(view.SetAuraCounts(11, 0))
        assert(buffs.height == 80 and debuffs.height == 40, "eleven buffs need two rows")
        assert(view.frame.height == height + 40 and debuffs.parent.point[3] == debuffTop - 40)
        assert(not view.SetAuraCounts(12, 1), "the same rows need no layout")
        assert(view.SetAuraCounts(40, 9))
        assert(buffs.height == 200 and debuffs.height == 80 and view.frame.height == height + 200)
        buffs.scripts.OnMouseWheel(buffs, -1)
        assert(buffs.offset == 0, "nothing is left to scroll to")
        view.SetAuraCounts(0, 0)
        assert(view.frame.height == height and buffs.height == 40)
        buffs.scripts.OnMouseWheel(buffs, -1)
        assert(buffs.offset == 40, "buffs gained in combat stay reachable by mouse wheel")
        view.SetAuraCounts(40, 0)
        assert(buffs.offset == 0, "a grown box starts at its first row again")
    end)
end)
