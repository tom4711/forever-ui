test("target frame clears its destination and follows changes to the target's target", function()
    local selected, destination = false, "Bear"
    local playerTarget, selfTarget = false, false
    local targetClass
    local restricted = {}
    local helpful, harmful = "Fortitude", "Shadow Word: Pain"
    local registered, events = {}, {}
    local name, isPlayer, buffs, debuffs, nativeFallback, debuffsRestricted, ownAuraTimers
    local threat, threatPercent
    local fighting = false
    local frame = {SetScript = function(self, key, callback) self[key] = callback end}
    function events:RegisterEvent() end
    function events:RegisterUnitEvent(event, ...) registered[event] = {...} end
    function events:SetScript(key, callback) self[key] = callback end

    withGlobals({
        TargetFrame = false,
        CreateFrame = function() return events end,
        InCombatLockdown = function() return false end,
        UnitExists = function(unit) return unit == "target" and selected or nil end,
        UnitName = function(unit)
            if unit == "targettarget" then return destination end
            return "Wolf"
        end,
        issecretvalue = function(value) return value == restricted end,
        UnitIsUnit = function(first, second)
            if first == "target" and second == "player" then return selfTarget end
            return first == "targettarget" and second == "player" and destination == "Player"
        end,
        UnitIsPlayer = function(unit) return unit == "target" and playerTarget end,
        UnitIsDead = function() return false end,
        UnitClass = function(unit)
            assert(unit == "target")
            return "Priesterin", "PRIEST"
        end,
        UnitCanAttack = function() return fighting end,
        UnitAffectingCombat = function() return fighting end,
        UnitDetailedThreatSituation = function()
            if fighting then return false, 0, threatPercent, 0, 800 end
        end,
        C_UnitAuras = {GetAuraDataByIndex = function(unit, index, filter)
            assert(unit == "target")
            local aura = filter == "HELPFUL" and helpful or harmful
            if index == 1 and type(aura) == "table" then return aura end
            if index == 1 and aura then return {name = aura} end
        end},
    }, function()
        local noop = function() end
        local ns = {
            db = {target = {enabled = true}},
            UI = {Place = noop},
            TargetView = {Create = function()
                return {
                    frame = frame, SetUnitWatch = noop, Health = noop, Power = noop, Cast = noop, AuraLimit = 10,
                    Identity = function(_, _, className) targetClass = className end,
                    NativeBuffs = true, NativeDebuffs = true, RefreshNativeAuras = noop,
                    Buffs = function(auras, blocked) buffs, nativeFallback = auras, blocked end,
                    Threat = function(value) threat = value end,
                    Debuffs = function(auras, blocked, timers)
                        debuffs, debuffsRestricted, ownAuraTimers = auras, blocked, timers
                    end,
                    Destination = function(value, player) name, isPlayer = value, player end,
                }
            end},
        }
        loadAddon("Core/Read.lua", ns)
        loadAddon("Modules/Target/Model.lua", ns)
        loadAddon("Modules/Target/Controller.lua", ns)
        ns.Target.Init()
        assert(name == nil and #buffs == 0 and #debuffs == 0)
        selected = true
        events.OnEvent(events, "PLAYER_TARGET_CHANGED")
        assert(registered.UNIT_TARGET[1] == "target" and registered.UNIT_NAME_UPDATE[2] == "targettarget")
        assert(registered.UNIT_AURA and registered.UNIT_AURA[1] == "target")
        assert(buffs[1].name == "Fortitude" and debuffs[1].name == "Shadow Word: Pain")
        assert(ownAuraTimers == true, "own debuff timers default to enabled")
        harmful = {name = "Shadow Word: Pain", isFromPlayerOrPlayerPet = true, duration = restricted,
            expirationTime = restricted}
        events.OnEvent(events, "UNIT_AURA", "target")
        assert(debuffs[1].own and debuffsRestricted, "native timers must receive restricted own durations")
        ns.db.target.showOwnAuraTimers = false
        ns.Target.Refresh()
        assert(ownAuraTimers == false, "turning off timers must update the displayed target")
        assert(not debuffsRestricted, "readable aura icons can still use the regular row with timers off")
        assert(name == "Bear" and not isPlayer)
        assert(targetClass == nil)

        playerTarget = true
        events.OnEvent(events, "PLAYER_TARGET_CHANGED")
        assert(targetClass == "Priesterin")
        selfTarget = true
        events.OnEvent(events, "PLAYER_TARGET_CHANGED")
        assert(targetClass == nil)
        selfTarget = false
        events.OnEvent(events, "PLAYER_TARGET_CHANGED")
        assert(targetClass == "Priesterin")
        playerTarget = false
        events.OnEvent(events, "PLAYER_TARGET_CHANGED")
        assert(targetClass == nil)

        helpful = restricted
        events.OnEvent(events, "UNIT_AURA", "target")
        assert(nativeFallback and #buffs == 0)
        helpful = {name = "Fortitude", duration = restricted, expirationTime = restricted}
        events.OnEvent(events, "UNIT_AURA", "target")
        assert(nativeFallback and buffs[1].name == "Fortitude", "restricted buff times use the native caption")
        helpful = "Fortitude"
        events.OnEvent(events, "UNIT_AURA", "target")
        assert(not nativeFallback and buffs[1].name == "Fortitude")

        destination = "Mage"
        frame.OnUpdate(frame, 0.25)
        assert(name == "Mage")

        destination = "Player"
        events.OnEvent(events, "UNIT_TARGET", "target")
        assert(name == "Player" and isPlayer)

        destination = nil
        events.OnEvent(events, "UNIT_TARGET", "target")
        assert(name == nil and not isPlayer)

        destination = "Bear"
        events.OnEvent(events, "UNIT_TARGET", "target")
        assert(name == "Bear")
        fighting = true
        threatPercent = 18
        events.OnEvent(events, "PLAYER_REGEN_DISABLED")
        assert(threat and threat.percent == 18)
        threatPercent = 92
        events.OnEvent(events, "UNIT_THREAT_LIST_UPDATE", "target")
        assert(threat.percent == 92 and threat.state == "warning")
        ns.db.target.showThreat = false
        ns.Target.Refresh()
        assert(threat == nil)
        ns.db.target.showThreat = true
        events.OnEvent(events, "UNIT_THREAT_SITUATION_UPDATE", "player")
        assert(threat and threat.percent == 92)
        selected = false
        events.OnEvent(events, "PLAYER_TARGET_CHANGED")
        assert(name == nil and not isPlayer and threat == nil)
        assert(#buffs == 0 and #debuffs == 0)
    end)
end)

test("interrupt cue pairs the cast and button only when the action can be used", function()
    local usable, active, inRange = true, false, true
    local legacyRange
    local protected = {locked = true}
    local driver = {SetScript = function(self, key, callback) self[key] = callback end}

    withGlobals({
        CreateFrame = function() return driver end,
        issecretvalue = function(value) return value == protected end,
        IsSpellInRange = function(name, unit)
            assert(name == "Tritt" and unit == "target")
            return legacyRange
        end,
        C_Spell = {
            IsSpellUsable = function() return usable end,
            GetSpellCooldown = function() return {duration = protected, isActive = active, isEnabled = true} end,
            IsSpellInRange = function() return inRange end,
            GetSpellName = function() return "Tritt" end,
        },
    }, function()
        local ns = {
            UI = {ActionOutline = function(frame)
                frame.line = {
                    SetVertexColor = function() end,
                    SetAlpha = function(self, alpha) self.alpha = alpha end,
                    SetShown = function(self, shown) self.shown = shown end,
                    SetAlphaFromBoolean = function(self, locked, yes, no)
                        assert(locked == protected)
                        self.alpha = locked.locked and yes or no
                    end,
                }
                return {frame.line}
            end},
            Theme = {goldLight = {1, 0.8, 0.4}},
        }
        loadAddon("Core/Read.lua", ns)
        loadAddon("UI/InterruptCue.lua", ns)
        local button = {IsVisible = function() return true end,
            HookScript = function(self, key, handler) self[key] = handler end}
        local castBar = {}
        local cue = ns.InterruptCue
        local outline = cue.Outline(castBar)
        cue.Track(button, 1766)

        local function expect(shown)
            assert((button.line.shown and button.line.alpha > 0) == shown)
            assert((castBar.line.shown and castBar.line.alpha > 0) == shown)
        end
        local function tick() driver.OnUpdate(driver, 0.2) end

        cue.SetCast(outline, false)
        expect(true)
        active = true
        tick()
        expect(false)
        active, usable = false, false
        tick()
        expect(false)
        usable, inRange = true, false
        tick()
        expect(false)
        inRange = nil
        tick()
        expect(false)
        legacyRange = 1
        tick()
        expect(true)
        inRange = false
        tick()
        expect(false)
        inRange, legacyRange = protected, nil
        tick()
        expect(false)
        inRange = true
        cue.SetCast(outline, true)
        expect(false)
        assert(driver.OnUpdate == nil)

        cue.SetCast(outline, protected)
        expect(false)
        protected.locked = false
        tick()
        expect(true)
        button.OnHide(button)
        tick()
        expect(false)
        cue.SetCast(outline)
        assert(driver.OnUpdate == nil)
    end)
end)

local function withTargetAuraView(native, body)
    local widgets, groups = {}, {}
    local noop = function() end
    local methods = {
        CreateTexture = function(self) return CreateFrame("Texture", nil, self) end,
        SetText = function(self, value) self.text = value end,
        SetFormattedText = function(self, format, ...) self.text = format:format(...) end,
        SetTexture = function(self, value) self.texture = value end,
        SetValue = function(self, value) self.value = value end,
        SetMinMaxValues = function(self, minValue, maxValue) self.min, self.max = minValue, maxValue end,
        SetStatusBarColor = function(self, ...) self.color = {...} end,
        SetScript = function(self, key, callback) self[key] = callback end,
        GetFrameLevel = function() return 1 end,
        Hide = function(self) self.shown = false end,
        Show = function(self) self.shown = true end,
        SetShown = function(self, value) self.shown = value end,
        IsShown = function(self) return self.shown end,
        SetDurationText = function(self, label) self.durationLabel = label end,
        SetDurationCooldown = function(self, cooldown) self.durationCooldown = cooldown end,
        SetHideCountdownNumbers = function(self, hidden) self.hideCountdownNumbers = hidden end,
        SetSize = function(self, width, height) self.width, self.height = width, height end,
        SetPoint = function(self, ...) self.point = {...} end,
        SetClipsChildren = function(self, clipped) self.clipped = clipped end,
        SetFlowLayoutMaximumLineSize = function(self, width) self.lineWidth = width end,
        AddAuraGroup = function(self, _, filter, options)
            local button = CreateFrame("AuraButton", nil, self)
            options.initializeFrame(button)
            groups[filter] = {container = self, button = button, layoutIndex = options.layout.layoutIndex}
        end,
    }
    local function create(kind, _, parent)
        local widget = setmetatable({kind = kind, parent = parent, shown = true}, {
            __index = function(_, key)
                if key:match("^[A-Z]") then return methods[key] or noop end
            end,
        })
        widgets[#widgets + 1] = widget
        return widget
    end
    local now = 100
    local ns = {
        L = {TARGET_THREAT = "Bedrohung", TARGET_THREAT_ON_YOU = "Aggro bei dir"},
        Theme = {teal = {0, 0.7, 0.7}, goldLight = {1, 0.8, 0.4}, good = {0.4, 0.8, 0.4}, gold = {0.83, 0.63, 0.27, 1}},
        InterruptCue = {Outline = noop, SetCast = noop},
        UI = {
            CreatePanel = function(parent) return create("Frame", nil, parent) end,
            Text = function(parent) return create("FontString", nil, parent) end,
            Rect = function(parent) return create("Texture", nil, parent) end,
            MakeMovable = noop, DecorateActionButton = noop, DecorateGroup = noop,
            ActionOutline = noop, SetActionState = noop,
            UnitMenuButton = function(parent, unit, menu)
                local button = create("Button", nil, parent)
                button.unitMenu = {unit = unit, menu = menu}
                return button
            end,
        },
    }
    withGlobals({
        CreateFrame = create, SecureUnitButton_OnLoad = noop,
        C_AddOns = native and {IsAddOnLoaded = function() return true end, LoadAddOn = noop} or false,
        GetTime = function() return now end,
        GameTooltip = {IsOwned = function() return false end},
    }, function()
        loadAddon("Core/Read.lua", ns)
        loadAddon("Modules/Target/Model.lua", ns)
        loadAddon("Modules/Target/View.lua", ns)
        body(ns.TargetView.Create("TestTarget", not native), widgets, groups, function(value) now = value end)
    end)
end

test("target debuff countdown only labels the player's timed effects and clears on reuse", function()
    withTargetAuraView(false, function(view, widgets, _, time)
        local own = {icon = 136207, own = true, duration = 20, expirationTime = 112, timeMod = 2}
        local other = {icon = 132212, own = false, duration = 20, expirationTime = 111}
        local timeless = {icon = 134400, own = true, duration = 0, expirationTime = 0}
        local function countdown(holder, value)
            for _, widget in ipairs(widgets) do
                if widget.kind == "FontString" and widget.parent.parent == holder
                    and widget.shown and widget.text == value then return true end
            end
        end
        local function auraButton(icon)
            for _, widget in ipairs(widgets) do
                if widget.texture == icon then return widget.parent end
            end
        end
        view.Debuffs({own, other, timeless}, false, true)
        local button = assert(auraButton(own.icon))
        assert(countdown(button, "6s"), "a player's timed effect displays its adjusted remaining time")
        assert(not countdown(auraButton(other.icon), "11s"), "other players' effects have no countdown")
        assert(not countdown(auraButton(timeless.icon), "0s"), "permanent effects have no countdown")
        time(104)
        button.parent.OnUpdate(button.parent, 0.25)
        assert(countdown(button, "4s"))
        view.Debuffs({own}, false, false)
        assert(not countdown(button, "4s"), "disabling timers clears the text on the reused button")
        view.Debuffs({own}, false, true)
        view.Debuffs({other}, false, true)
        assert(not countdown(button, "4s"), "another caster's effect must not retain the previous countdown")
        view.Debuffs({own}, false, true)
        time(112)
        button.parent.OnUpdate(button.parent, 0.25)
        assert(not countdown(button, "4s") and not countdown(button, "0s"))
    end)
end)


test("restricted debuffs bind native timers only for own effects in the existing row", function()
    withTargetAuraView(true, function(view, _, groups)
        local own = groups["HARMFUL|PLAYER"]
        local other = groups["HARMFUL|!PLAYER"]
        assert(own and other and own.container == other.container)
        assert(own.container.parent.clipped and own.layoutIndex < other.layoutIndex)
        local label = own.button.durationLabel
        assert(label and not other.button.durationLabel)
        view.Debuffs({}, true, false)
        assert(own.container.shown and not label.shown)
        view.Debuffs({}, true, true)
        assert(own.container.shown and label.shown)
    end)
end)

test("target threat reads the current enemy, scaled pull percentage, and tank state", function()
    local alive, enemy, combat = true, true, true
    local tanking, status, scaled = false, 1, 93.4
    local role, inGroup = "DAMAGER", true
    withGlobals({
        UnitCanAttack = function() return enemy end,
        UnitIsPlayer = function() return false end,
        UnitIsDead = function() return not alive end,
        UnitAffectingCombat = function(unit) assert(unit == "player"); return combat end,
        UnitGroupRolesAssigned = function() return role end,
        IsInGroup = function() return inGroup end,
        UnitExists = function() return false end,
        UnitDetailedThreatSituation = function(unit, target)
            assert(unit == "player" and target == "target")
            return tanking, status, scaled, 79, 23000
        end,
    }, function()
        local ns = {}
        loadAddon("Core/Read.lua", ns)
        loadAddon("Modules/Target/Model.lua", ns)
        local threat = ns.TargetModel.Threat()
        assert(threat.percent == 93.4 and threat.state == "warning" and not threat.tanking)
        tanking, status, scaled = true, 3, 100
        assert(ns.TargetModel.Threat().state == "warning")
        role = "TANK"
        assert(ns.TargetModel.Threat().state == "tanking")
        tanking, status, scaled = false, 0, 26
        assert(ns.TargetModel.Threat().state == "warning")
        role, inGroup = "DAMAGER", false
        tanking, status, scaled = true, 3, 100
        assert(ns.TargetModel.Threat().state == "tanking")
        alive = false
        assert(ns.TargetModel.Threat() == nil)
        alive, enemy = true, false
        assert(ns.TargetModel.Threat() == nil)
        enemy, combat = true, false
        assert(ns.TargetModel.Threat() == nil)
    end)
end)

test("unit threat uses that member's role and the existing combat gate", function()
    local combat, enemy, playerTarget, dead = true, true, false, false
    local roles = {party1 = "DAMAGER"}
    local row = {tanking = false, status = 1, scaled = 93.4}
    local secret = {}
    withGlobals({
        UnitAffectingCombat = function(unit) assert(unit == "player"); return combat end,
        UnitCanAttack = function() return enemy end,
        UnitIsPlayer = function() return playerTarget end,
        UnitIsDead = function() return dead end,
        UnitGroupRolesAssigned = function(unit) return roles[unit] end,
        issecretvalue = function(value) return value == secret end,
        UnitDetailedThreatSituation = function(unit, target)
            assert(unit == "party1" and target == "target")
            return row.tanking, row.status, row.scaled, 0, 100
        end,
    }, function()
        local ns = {}
        loadAddon("Core/Read.lua", ns)
        loadAddon("Modules/Target/Model.lua", ns)
        local threat = ns.TargetModel.UnitThreat("party1")
        assert(threat.percent == 93.4 and threat.state == "warning" and threat.tanking == false,
            "93.4 percent without aggro warns a damage role")
        row.tanking, row.status, row.scaled = true, 3, 100
        roles.party1 = "TANK"
        threat = ns.TargetModel.UnitThreat("party1")
        assert(threat.state == "tanking" and threat.tanking == true, "aggro on the tank role is tanking")
        roles.party1 = "HEALER"
        threat = ns.TargetModel.UnitThreat("party1")
        assert(threat.state == "warning" and threat.tanking == true, "aggro on the healer role warns")
        row.tanking, row.status, row.scaled = false, 0, 26
        roles.party1 = "TANK"
        assert(ns.TargetModel.UnitThreat("party1").state == "warning", "a tank role without aggro warns at 26 percent")
        roles.party1 = "DAMAGER"
        row.scaled = 75
        assert(ns.TargetModel.UnitThreat("party1").state == "attention", "75 percent is attention")
        row.scaled = 26
        assert(ns.TargetModel.UnitThreat("party1").state == "normal", "26 percent at status 0 is normal")
        row.scaled = 0
        assert(ns.TargetModel.UnitThreat("party1").percent == 0, "a readable zero stays zero")
        row.scaled = -5
        threat = ns.TargetModel.UnitThreat("party1")
        assert(threat and threat.percent == nil, "a negative percent is removed and the result remains")
        row.tanking, row.status, row.scaled = secret, secret, secret
        threat = ns.TargetModel.UnitThreat("party1")
        assert(threat.percent == secret and threat.state == "normal" and threat.tanking == nil,
            "a secret percent is returned without a comparison")
        row.tanking, row.status, row.scaled = false, nil, nil
        threat = ns.TargetModel.UnitThreat("party1")
        assert(threat and threat.percent == nil and threat.tanking == false,
            "known false aggro still returns a result without a percent")
        row.tanking, row.status, row.scaled = secret, 3, secret
        threat = ns.TargetModel.UnitThreat("party1")
        assert(threat.state == "normal" and threat.tanking == nil and threat.percent == secret,
            "a secret percent skips the state ladder and status-based tanking")
        row.tanking, row.status, row.scaled = false, 1, 93.4
        combat = false
        assert(ns.TargetModel.UnitThreat("party1") == nil, "no combat returns nil")
        combat, enemy = true, false
        assert(ns.TargetModel.UnitThreat("party1") == nil, "a friendly target returns nil")
        enemy, playerTarget = true, true
        assert(ns.TargetModel.UnitThreat("party1") == nil, "a player target returns nil")
        playerTarget, dead = false, true
        assert(ns.TargetModel.UnitThreat("party1") == nil, "a dead target returns nil")
    end)
end)

test("restricted target threat is forwarded for display without a false warning or ranking", function()
    local secret = {}
    withGlobals({
        issecretvalue = function(value) return value == secret end,
        UnitCanAttack = function() return true end,
        UnitAffectingCombat = function() return true end,
        UnitIsPlayer = function() return false end,
        UnitIsDead = function() return false end,
        UnitDetailedThreatSituation = function() return secret, secret, secret, secret, secret end,
        UnitName = function() return "Test" end,
    }, function()
        local ns = {}
        loadAddon("Core/Read.lua", ns)
        loadAddon("Modules/Target/Model.lua", ns)
        local data = ns.TargetModel.Threat()
        assert(data.percent == secret and data.tanking == nil and data.state == "normal")
        assert(#ns.TargetModel.ThreatRoster() == 0)
    end)
end)

test("threat roster ranks readable party threat and includes companions", function()
    local values = {player = 3000, party1 = 8000, pet = 4800, party2 = 0, partypet1 = 2500}
    withGlobals({
        UnitCanAttack = function() return true end,
        UnitAffectingCombat = function() return true end,
        UnitIsPlayer = function() return false end,
        UnitIsDead = function() return false end,
        UnitExists = function(unit) return values[unit] ~= nil end,
        UnitName = function(unit) return unit end,
        IsInGroup = function() return true end,
        IsInRaid = function() return false end,
        UnitDetailedThreatSituation = function(unit)
            return unit == "party1", 0, 0, 0, values[unit]
        end,
    }, function()
        local ns = {}
        loadAddon("Core/Read.lua", ns)
        loadAddon("Modules/Target/Model.lua", ns)
        local ranked = ns.TargetModel.ThreatRoster()
        assert(#ranked == 4 and ranked[1].unit == "party1" and ranked[1].tanking)
        assert(ranked[2].unit == "pet" and ranked[3].unit == "player" and ranked[4].unit == "partypet1")
    end)
end)

test("the threat bar shows pull percentage, aggro and a bounded fill, then hides", function()
    withTargetAuraView(false, function(view, widgets)
        local function find(key, value, parent)
            for _, widget in ipairs(widgets) do
                if widget[key] == value and (not parent or widget.parent == parent) then return widget end
            end
        end
        local panel = assert(find("text", "Bedrohung")).parent
        assert(not panel:IsShown())
        view.Threat({percent = 91.6, tanking = false, state = "warning"})
        local amount = assert(find("text", "92%", panel))
        local bar = assert(find("kind", "StatusBar", panel))
        assert(panel:IsShown() and bar.value == 91.6 and bar.color[1] > bar.color[2])
        view.Threat({percent = 108, tanking = true, state = "tanking"})
        assert(amount.text == "Aggro bei dir" and bar.value == 100 and bar.color[2] > bar.color[1])
        view.Threat(nil)
        assert(not panel:IsShown())
    end)
end)

test("restricted target buffs use centered captions below their icons instead of stock countdowns", function()
    withTargetAuraView(true, function(view, _, groups)
        local buff = groups.HELPFUL
        local timer = assert(buff.button.durationLabel, "native helpful auras need a duration caption")
        assert(buff.button.durationCooldown.hideCountdownNumbers == true)
        assert(timer.point[1] == "TOPRIGHT" and timer.point[3] == "BOTTOMRIGHT")
        assert(buff.container.parent.height > 24, "the row needs space for the caption")
        view.Buffs({}, true)
        assert(buff.container.shown and timer.shown)
    end)
end)

test("readable target buffs show compact countdowns from other casters and clear on expiry", function()
    withTargetAuraView(false, function(view, widgets, _, time)
        local function find(predicate)
            for _, widget in ipairs(widgets) do if predicate(widget) then return widget end end
        end
        view.Buffs({
            {icon = 1, own = false, duration = 1000, expirationTime = 995},
            {icon = 2, own = false, duration = 0, expirationTime = 0},
        })
        local icon = assert(find(function(widget) return widget.texture == 1 end))
        local timer = assert(find(function(widget) return widget.text == "15m" end))
        assert(timer.parent.parent == icon.parent and timer.point[3] == "BOTTOMRIGHT")
        local cooldown = assert(find(function(widget) return widget.kind == "Cooldown" and widget.parent == icon.parent end))
        assert(cooldown.hideCountdownNumbers == true)
        assert(not find(function(widget) return widget.text == "0s" end))
        time(995)
        local row = icon.parent.parent
        row.OnUpdate(row, 0.25)
        assert(timer.text == "" and rawget(row, "OnUpdate") == nil)
    end)
end)

test("target resource bar shows mana and rage and hides an unreadable power value", function()
    withTargetAuraView(false, function(view, widgets)
        local function powerBar()
            for _, widget in ipairs(widgets) do
                if widget.kind == "StatusBar" and widget.powerBar then return widget end
            end
        end
        view.Power(40, 100, "MANA")
        local bar = assert(powerBar())
        assert(bar.shown and bar.value == 40 and bar.max == 100)
        assert(bar.color[2] > bar.color[1], "mana is not the rage red")
        view.Power(30, 100, "RAGE")
        assert(bar.shown and bar.color[1] > bar.color[2])
        view.Power(nil, nil, nil)
        assert(not bar.shown)
        view.Power(0, 0, "MANA")
        assert(not bar.shown)
        local panel
        for _, widget in ipairs(widgets) do
            if widget.kind == "Frame" and widget.height == 97 then panel = widget end
        end
        assert(panel, "the target panel grows by 12 pixels")
    end)
end)

test("target resource bar passes protected power values through instead of hiding or zeroing", function()
    withTargetAuraView(false, function(view, widgets)
        local bar
        for _, widget in ipairs(widgets) do
            if widget.kind == "StatusBar" and widget.powerBar then bar = widget end
        end
        assert(bar)
        local secret = {}
        withGlobals({issecretvalue = function(value) return value == secret end}, function()
            view.Power(secret, secret, "MANA")
            assert(bar.shown and bar.max == secret and bar.value == secret)
            view.Power(40, secret, "MANA")
            assert(bar.shown and bar.max == secret and bar.value == 40)
            view.Power(nil, 100, "MANA")
            assert(bar.shown and bar.value == 0)
            view.Power(secret, secret, nil)
            assert(not bar.shown, "an unreadable power type still hides the bar")
            view.Power(40, 0, "MANA")
            assert(not bar.shown, "a non-positive maximum still hides the bar")
        end)
    end)
end)

test("a target power type change refreshes the resource bar", function()
    local registered, power = {}, {}
    local events = {}
    function events:RegisterEvent() end
    function events:RegisterUnitEvent(event, unit) registered[event] = unit end
    function events:SetScript(key, callback) self[key] = callback end
    local powerType = "MANA"
    withGlobals({
        CreateFrame = function() return events end,
        InCombatLockdown = function() return false end,
        UnitExists = function(unit) return unit == "target" end,
        UnitName = function() return "Bear" end,
        UnitClass = function() return "Druide", "DRUID" end,
        UnitIsPlayer = function() return true end,
        UnitIsUnit = function() return false end,
        UnitPower = function() return 40 end,
        UnitPowerMax = function() return 100 end,
        UnitPowerType = function() return 0, powerType end,
    }, function()
        local ns = {
            db = {target = {enabled = true}},
            UI = {Place = function() end},
            TargetView = {Create = function()
                return {
                    frame = {SetScript = function() end},
                    SetUnitWatch = function() end,
                    Health = function() end,
                    Power = function(current, maximum, kind)
                        power.current, power.maximum, power.kind = current, maximum, kind
                    end,
                    Cast = function() end,
                    AuraLimit = 0,
                    Identity = function() end,
                    Buffs = function() end,
                    Debuffs = function() end,
                    Threat = function() end,
                    Destination = function() end,
                }
            end},
        }
        loadAddon("Core/Read.lua", ns)
        loadAddon("Modules/Target/Model.lua", ns)
        loadAddon("Modules/Target/Controller.lua", ns)
        ns.Target.Init()
        assert(registered.UNIT_DISPLAYPOWER == "target", "the target power type event should be registered")
        powerType = "ENERGY"
        events.OnEvent(events, "UNIT_DISPLAYPOWER", "target")
        assert(power.kind == "ENERGY" and power.current == 40 and power.maximum == 100,
            "a form change should redraw the resource bar")
    end)
end)

test("a secret target power token falls back to the numeric power id", function()
    local secretToken = "SECRET_POWER_TOKEN"
    local registered, calls = {}, {}
    local events = {}
    function events:RegisterEvent() end
    function events:RegisterUnitEvent(event, unit) registered[event] = unit end
    function events:SetScript(key, callback) self[key] = callback end
    withGlobals({
        CreateFrame = function() return events end,
        InCombatLockdown = function() return false end,
        issecretvalue = function(value) return value == secretToken end,
        UnitExists = function(unit) return unit == "target" end,
        UnitName = function() return "Cat" end,
        UnitClass = function() return "Druide", "DRUID" end,
        UnitIsPlayer = function() return true end,
        UnitIsUnit = function() return false end,
        UnitPower = function() return 40 end,
        UnitPowerMax = function() return 100 end,
        UnitPowerType = function() return 3, secretToken end,
    }, function()
        local ns = {
            db = {target = {enabled = true}},
            UI = {Place = function() end},
            TargetView = {Create = function()
                return {
                    frame = {SetScript = function() end},
                    SetUnitWatch = function() end,
                    Health = function() end,
                    Power = function(current, maximum, kind)
                        calls[#calls + 1] = {current = current, maximum = maximum, kind = kind}
                    end,
                    Cast = function() end,
                    AuraLimit = 0,
                    Identity = function() end,
                    Buffs = function() end,
                    Debuffs = function() end,
                    Threat = function() end,
                    Destination = function() end,
                }
            end},
        }
        loadAddon("Core/Read.lua", ns)
        loadAddon("Modules/Target/Model.lua", ns)
        loadAddon("Modules/Target/Controller.lua", ns)
        ns.Target.Init()
        for _, event in ipairs({"UNIT_POWER_UPDATE", "UNIT_DISPLAYPOWER"}) do
            local before = #calls
            local ok, err = pcall(events.OnEvent, events, event, "target")
            assert(ok, event .. " must not throw on a secret token: " .. tostring(err))
            assert(#calls == before + 1, event .. " must still redraw the resource bar")
            local call = calls[#calls]
            assert(call.kind == "ENERGY", "the power type must come from the numeric id, got " .. tostring(call.kind))
            assert(call.current == 40 and call.maximum == 100)
        end
    end)
end)

test("party cast reader keeps the hostile target rule and follows the unit", function()
    local attack, seen = false, nil
    local secret = {}
    withGlobals({
        UnitCanAttack = function(_, unit) return attack and unit == "target" end,
        UnitCastingInfo = function(unit)
            if unit == "party1" then return nil, secret, 135812, nil, nil end
            if unit == "party4" then return secret, nil, 135812 end
            if unit == "target" then return "Fireball", "Fireball", 135812, 1000, 4000 end
        end,
        UnitChannelInfo = function(unit)
            if unit == "party2" then return "Drain", "Drain", 136169, 1000, 4000, false, true end
            if unit == "party3" then return "Empower", "Empower", 1, 1000, 4000, false, false, 0, true end
        end,
        UnitCastingDuration = function(unit) seen = unit end,
        UnitChannelDuration = function(unit) seen = unit end,
        UnitEmpoweredChannelDuration = function(unit) seen = unit end,
        GetUnitEmpowerHoldAtMaxTime = function(unit) seen = unit; return 1000 end,
        issecretvalue = function(value) return value == secret end,
    }, function()
        local ns = {}
        loadAddon("Core/Read.lua", ns)
        loadAddon("Modules/Target/Model.lua", ns)
        assert(ns.TargetModel.Cast() == nil, "an unattackable target has no cast")
        assert(ns.TargetModel.Cast("target") == nil)
        local party = ns.TargetModel.Cast("party1")
        assert(party and party.name == secret and party.icon == 135812, "a party cast is returned")
        assert(seen == "party1", "the duration helper receives the party unit")
        local raw = ns.TargetModel.Cast("party4")
        assert(raw and raw.name == secret, "a secret spell name stays")
        attack = true
        local target = ns.TargetModel.Cast()
        assert(target and target.name == "Fireball" and target.channel ~= true)
        local channel = ns.TargetModel.Cast("party2")
        assert(channel and channel.channel == true and channel.interruptible == false)
        assert(seen == "party2")
        local empowered = ns.TargetModel.Cast("party3")
        assert(empowered and empowered.channel ~= true and seen == "party3")
        assert(empowered.endTime == 5, "the empower hold is added to the party unit")
    end)
end)

test("a target portrait keeps the question mark and a missing aura or cast stays empty", function()
    withTargetAuraView(true, function(view, widgets)
        local function count(value)
            local found = 0
            for _, widget in ipairs(widgets) do
                if widget.texture == value then found = found + 1 end
            end
            return found
        end
        view.Identity("Bear")
        assert(count(134400) == 1, "the target portrait keeps the question mark")
        view.Buffs({{name = "Mark"}}, false)
        assert(count(134400) == 1, "a target aura without an icon stays empty")
        view.Cast({name = "Fireball"})
        assert(count(134400) == 1, "a target cast without an icon stays empty")
    end)
end)

test("the target portrait keeps the unit menu while click healing owns the frame", function()
    withGlobals({TargetFrame_OpenMenu = function() end}, function()
        withTargetAuraView(true, function(_, widgets)
            local overlays = {}
            for _, widget in ipairs(widgets) do
                if widget.unitMenu then overlays[#overlays + 1] = widget end
            end
            assert(#overlays == 1 and overlays[1].unitMenu.unit == "target")
            assert(overlays[1].unitMenu.menu == TargetFrame_OpenMenu)
            assert(overlays[1].parent.width == 46, "the overlay sits on the portrait")
        end)
    end)
    withTargetAuraView(false, function(_, widgets)
        for _, widget in ipairs(widgets) do assert(not widget.unitMenu, "preview has no secure overlay") end
    end)
end)
