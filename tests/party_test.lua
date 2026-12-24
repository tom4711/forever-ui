test("party layout previews without touching stock and restores stock on entering a raid", function()
    local locked, inRaid = false, false
    local original = {}
    local stock = {parent = original}
    function stock:GetParent() return self.parent end
    function stock:SetParent(parent) assert(not locked); self.parent = parent end
    local wick = {parent = original}
    local eventFrame, live, demo, queued
    withGlobals({
        UIParent = {},
        PartyFrame = stock,
        CompactPartyFrame = false,
        WicksUI = wick,
        IsInGroup = function() return true end,
        IsInRaid = function() return inRaid end,
        InCombatLockdown = function() return locked end,
        C_Timer = {After = function(_, callback) queued = callback end},
        CreateFrame = function()
            local frame = {Hide = function(self) self.visible = false end, registered = {},
                RegisterEvent = function(self, name) self.registered[name] = true end,
                UnregisterEvent = function(self, name) self.registered[name] = nil end,
                SetScript = function(self, key, handler) self[key] = handler end}
            if not eventFrame then eventFrame = frame end
            return frame
        end,
    }, function()
        local ns = {
            UI = {Place = function(_, key) assert(key == "party" and not locked) end},
            PartyView = {Create = function(preview)
                assert(not locked)
                local view = {frame = {Hide = function(self) self.visible = false end}}
                function view.SetLive(enabled) assert(not locked); view.live = enabled end
                function view.ApplySettings(config) assert(not locked); view.compact = config.compact end
                function view.Render(event, unit) view.event, view.unit = event, unit end
                function view.ShowPreview() view.frame.visible = true end
                if preview then demo = view else live = view end
                return view
            end},
        }
        loadAddon("Core/Read.lua", ns)
        loadAddon("Core/Settings.lua", ns)
        loadAddon("Core/CombatQueue.lua", ns)
        loadAddon("Core/StockFrames.lua", ns)
        loadAddon("Modules/Party/Controller.lua", ns)
        ns.db = ns.Settings.Load(nil)
        assert(ns.db.party.enabled == false and ns.db.party.replaceBlizzard == false)
        ns.Party.Init()
        assert(not live and stock.parent == original)
        assert(not eventFrame.registered.UNIT_IN_RANGE_UPDATE)

        ns.Party.SetPreview(true)
        ns.Party.Refresh()
        assert(demo.frame.visible and not live and stock.parent == original)
        ns.Party.SetPreview(false)
        ns.db.party.enabled = true
        ns.db.party.replaceBlizzard = true
        ns.Party.Refresh()
        assert(live.live and not demo.frame.visible and stock.parent ~= original)
        assert(wick.parent == original and eventFrame.registered.UNIT_IN_RANGE_UPDATE)

        locked = true
        eventFrame.OnEvent(eventFrame, "UNIT_HEALTH", "party2")
        assert(live.event == "UNIT_HEALTH" and live.unit == "party2")
        eventFrame.OnEvent(eventFrame, "UNIT_HEALTH", "raid10")
        assert(live.unit == "party2")
        assert(eventFrame.registered.UNIT_SPELLCAST_START)
        assert(eventFrame.registered.UNIT_SPELLCAST_CHANNEL_STOP)
        assert(eventFrame.registered.UNIT_SPELLCAST_EMPOWER_START)
        assert(eventFrame.registered.UNIT_SPELLCAST_NOT_INTERRUPTIBLE)
        assert(eventFrame.registered.UNIT_SPELLCAST_INTERRUPTED)
        assert(eventFrame.registered.UNIT_THREAT_LIST_UPDATE)
        assert(eventFrame.registered.UNIT_THREAT_SITUATION_UPDATE)
        eventFrame.OnEvent(eventFrame, "UNIT_THREAT_LIST_UPDATE", "target")
        assert(live.event == "UNIT_THREAT_LIST_UPDATE" and live.unit == nil,
            "a target threat event refreshes every party card")
        assert(eventFrame.registered.UNIT_PET)
        eventFrame.OnEvent(eventFrame, "UNIT_HEALTH", "partypet1")
        assert(live.event == "UNIT_HEALTH" and live.unit == "party1",
            "a party pet health event refreshes that member's row")
        eventFrame.OnEvent(eventFrame, "UNIT_NAME_UPDATE", "partypet2")
        assert(live.event == "UNIT_NAME_UPDATE" and live.unit == "party2")
        eventFrame.OnEvent(eventFrame, "UNIT_PET", "party1")
        assert(live.event == "UNIT_PET" and live.unit == "party1")
        eventFrame.OnEvent(eventFrame, "UNIT_SPELLCAST_START", "party2")
        assert(live.event == "UNIT_SPELLCAST_START" and live.unit == "party2")
        eventFrame.OnEvent(eventFrame, "UNIT_SPELLCAST_STOP", "raid10")
        assert(live.unit == "party2", "a raid unit does not refresh party casts")
        eventFrame.OnEvent(eventFrame, "UNIT_SPELLCAST_STOP", "party1")
        assert(live.unit == "party2", "a stop waits one frame")
        queued()
        assert(live.event == "UNIT_SPELLCAST_STOP" and live.unit == "party1")
        eventFrame.OnEvent(eventFrame, "UNIT_IN_RANGE_UPDATE", "party1")
        assert(live.event == "UNIT_IN_RANGE_UPDATE" and live.unit == "party1")
        ns.db.party.compact = true
        ns.Party.Refresh()
        assert(live.compact ~= true)
        inRaid = true
        eventFrame.OnEvent(eventFrame, "GROUP_ROSTER_UPDATE")
        assert(stock.parent ~= original and ns.CombatQueue.Flush() == false)
        locked = false
        assert(ns.CombatQueue.Flush() and stock.parent == original and wick.parent == original)
        assert(live.compact == true and not eventFrame.registered.UNIT_IN_RANGE_UPDATE)

        inRaid = false
        ns.Party.Refresh()
        assert(stock.parent ~= original)
        ns.db.party.enabled = false
        ns.Party.Refresh()
        assert(not live.live and stock.parent == original)
    end)
end)

test("Priest Mouseover actions use the learned rank and leave the current target alone", function()
    local ns = {}
    loadAddon("Core/FriendlyBuffs.lua", ns)
    loadAddon("Modules/Priest/Model.lua", ns)
    local macros = {}
    for _, entry in ipairs(ns.PriestModel.Actions({[17] = true, [592] = true, [139] = true}).macros) do
        macros[entry.key] = entry
    end
    assert(macros.shieldMouseover.mode == "mouseover" and macros.shieldMouseover.spellID == 592)
    assert(macros.renewMouseover.mode == "mouseover" and macros.renewMouseover.spellID == 139)
    assert(macros.shieldSelf.mode == "self" and macros.renewSelf.mode == "self")
    local mouseover = ns.FriendlyBuffs.MouseoverMacro
    assert(mouseover("Machtwort: Schild") == "/cast [@mouseover,help,nodead] Machtwort: Schild")
    assert(mouseover("bad\n/target player") == nil)
end)

local function withPartyView(body)
    local frames, widgets = {}, {}
    local function makeWidget(kind, _, parent, template)
        if kind == "AuraContainer" then error("Lua aura fallback") end
        local widget = {kind = kind, parent = parent, template = template or false, shown = true,
            alpha = 1, points = {}, pointCounts = {}, scripts = {}, children = {}}
        local noop = function() end
        local methods = {
            SetPoint = function(self, point, ...)
                self.points[point] = {...}
                self.pointCounts[point] = (self.pointCounts[point] or 0) + 1
            end,
            ClearAllPoints = function(self) self.points, self.pointCounts = {}, {} end,
            SetSize = function(self, width, height) self.width, self.height = width, height end,
            SetHeight = function(self, height) self.height = height end,
            SetAlpha = function(self, alpha) self.alpha = alpha end,
            SetText = function(self, value) self.text = value end,
            SetTextColor = function(self, r, g, b) self.color = {r, g, b} end,
            SetFormattedText = function(self, format, ...) self.text = format:format(...) end,
            SetShown = function(self, shown) self.shown = shown end,
            Show = function(self) self.shown = true end,
            Hide = function(self) self.shown = false end,
            IsShown = function(self) return self.shown end,
            SetScript = function(self, key, callback) self.scripts[key] = callback end,
            SetStatusBarColor = function(self, r, g, b) self.color = {r, g, b} end,
            SetTexture = function(self, value) self.texture = value end,
            SetValue = function(self, value) self.value = value end,
            CreateTexture = function(self)
                local texture = makeWidget("Texture", nil, self)
                self.children[#self.children + 1] = texture
                return texture
            end,
            CreateFontString = function(self)
                local font = makeWidget("FontString", nil, self)
                self.children[#self.children + 1] = font
                return font
            end,
        }
        setmetatable(widget, {__index = function(_, key)
            if methods[key] then return methods[key] end
            if type(key) == "string" and key:match("^%u") then return noop end
        end})
        local recordedParent = false
        if kind == "Button" then
            for _, frame in ipairs(frames) do
                if frame.parent == parent or (parent and frame == parent.parent) then recordedParent = true end
            end
            if not recordedParent then frames[#frames + 1] = widget end
        end
        widgets[#widgets + 1] = widget
        if parent and parent.children then parent.children[#parent.children + 1] = widget end
        return widget
    end
    local state = {exists = true, connected = true, visible = true, dead = false, target = "target", auraReads = 0}
    local tooltip = {
        SetOwner = function(self, owner) self.owner, self.line, self.lines = owner, nil, nil end,
        SetUnit = function(self, unit) self.unit = unit; return true end,
        IsOwned = function(self, owner) return owner == self.owner end,
        AddLine = function(self, line)
            self.lines = self.lines or {}
            self.lines[#self.lines + 1] = line
            self.line = line
        end,
        Hide = function(self) self.owner, self.line, self.lines = nil, nil, nil end,
        Show = function() end,
    }
    withGlobals({
        CreateFrame = makeWidget, UIParent = {}, GetLocale = function() return "enUS" end,
        SecureUnitButton_OnLoad = function(button, unit, menu)
            button.secureUnit = unit
            button.menu = menu
        end,
        RegisterUnitWatch = function(button) button.watched = true end, UnregisterUnitWatch = function() end,
        RegisterStateDriver = function() end, UnregisterStateDriver = function() end,
        GetTime = function() return state.now or 0 end,
        InCombatLockdown = function() return state.locked == true end,
        UnitCastingInfo = function(unit)
            local cast = state.casts and state.casts[unit]
            if not cast or cast.channel then return end
            return cast.name, cast.label, cast.icon, cast.startMs, cast.endMs, false, false, cast.locked
        end,
        UnitCastingDuration = function(unit)
            local cast = state.casts and state.casts[unit]
            if cast and not cast.channel then return cast.duration end
        end,
        UnitChannelInfo = function(unit)
            local cast = state.casts and state.casts[unit]
            if not cast or not cast.channel then return end
            return cast.name, cast.label, cast.icon, cast.startMs, cast.endMs, false, cast.locked
        end,
        UnitExists = function(unit)
            if state.present then return state.present[unit] == true end
            return state.exists and unit == "party1"
        end,
        UnitHealth = function(unit)
            if state.health and state.health[unit] ~= nil then return state.health[unit] end
            return 45
        end,
        UnitHealthMax = function(unit)
            if state.healthMax and state.healthMax[unit] ~= nil then return state.healthMax[unit] end
            return 60
        end,
        UnitPower = function() return 30 end, UnitPowerMax = function() return 95 end,
        UnitIsConnected = function() return state.connected end,
        UnitIsVisible = function() return state.visible end,
        UnitIsDeadOrGhost = function() return state.dead end,
        UnitAffectingCombat = function() return state.combat == true end,
        UnitCanAttack = function() return state.attackable ~= false end,
        UnitIsPlayer = function() return state.targetPlayer == true end,
        UnitIsDead = function() return state.targetDead == true end,
        UnitDetailedThreatSituation = function(unit)
            local row = state.threat and state.threat[unit]
            if not row then return end
            return row.tanking, row.status, row.scaled, 0, row.raw
        end,
        UnitInRange = function() return state.inRange, state.rangeChecked end,
        UnitName = function(unit)
            if state.names and state.names[unit] ~= nil then return state.names[unit] end
            return "Tavin"
        end,
        UnitClass = function(unit)
            if unit and unit ~= "player" then
                if state.memberClassUnknown then return nil end
                return "Member", state.memberClass or state.class or "PRIEST"
            end
            return "Priest", state.class or "PRIEST"
        end,
        UnitGroupRolesAssigned = function() return "HEALER" end,
        IsPlayerSpell = function(id)
            if type(state.learned) == "table" then return state.learned[id] == true end
            return id == state.learned
        end,
        GetSpellTexture = function(id)
            if state.hideSpellTexture then return nil end
            return id
        end,
        GetSpellInfo = function(id) return state.spellNames and state.spellNames[id] or nil end,
        issecretvalue = function(value) return value ~= nil and value == state.secret end,
        C_Secrets = {ShouldAurasBeSecret = function() return state.aurasSecret == true end},
        C_UnitAuras = {GetAuraDataByIndex = function(_, index, filter)
            if filter == "HARMFUL|RAID" then return (state.debuffs or {})[index] end
            if filter ~= "HELPFUL" then return nil end
            state.auraReads = state.auraReads + 1
            if state.auraError then error("unknown auras") end
            return (state.auras or {})[index]
        end},
        GameTooltip = tooltip,
        TargetUnit = function(unit) state.target = unit end,
    }, function()
        local ns = {db = {party = {}}}
        for _, path in ipairs({"Locales.lua", "Core/Read.lua", "Core/Format.lua", "UI/Theme.lua", "UI/Widgets.lua",
            "Modules/Priest/Model.lua", "Modules/Paladin/Model.lua", "Modules/ClassSupport.lua", "Modules/Target/Model.lua", "Modules/Party/View.lua"}) do
            loadAddon(path, ns)
        end
        body(ns, state, frames, widgets, tooltip)
    end)
end

test("party settings resize the secure cards, reclaim portrait space, and preview the same layout", function()
    withPartyView(function(ns, _, frames, widgets)
        local live = ns.PartyView.Create(false)
        live.SetLive(true)
        local card = frames[1]
        local name, health, track, portrait
        live.Render()
        for _, widget in ipairs(widgets) do
            if widget.parent == card then
                if widget.text == "Tavin" then name = widget end
                if widget.kind == "StatusBar" and not health then health = widget end
                if widget.kind == "Texture" and widget.height == 11 then track = widget end
                if widget.kind == "Frame" and widget.width == 38 then portrait = widget end
            end
        end
        local normalHeight, normalLeft = card.height, name.points.TOPLEFT[1]
        assert(card.secureUnit == "party1" and portrait.shown and health and track)
        local normalTrackHeight = track.height
        ns.db.party.compact, ns.db.party.showPortrait = true, false
        live.ApplySettings(ns.db.party)
        assert(card.height < normalHeight and track.height < normalTrackHeight, "compact cards should have slimmer health bars")
        assert(not portrait.shown and name.points.TOPLEFT[1] < normalLeft, "text should use the vacated portrait space")
        local compactHeight = card.height
        local demo = ns.PartyView.Create(true)
        demo.ApplySettings(ns.db.party)
        demo.ShowPreview()
        assert(frames[5].height == compactHeight and not frames[5].template and not frames[5].scripts.OnEnter)
        live.ApplySettings({})
        assert(card.height == normalHeight and track.height == normalTrackHeight and portrait.shown and card.secureUnit == "party1")
    end)
end)

test("party cards clear range dimming whenever the range is unchecked, secret, or stale", function()
    withPartyView(function(ns, state, frames)
        local live = ns.PartyView.Create(false)
        live.SetLive(true)
        local card = frames[1]
        state.inRange, state.rangeChecked = false, true
        live.Render()
        assert(card.alpha < 1, "confirmed out-of-range party members should dim")
        state.rangeChecked = false
        live.Render("UNIT_IN_RANGE_UPDATE", "party1")
        assert(card.alpha == 1)
        state.secret = {}
        state.inRange, state.rangeChecked = state.secret, true
        live.Render("UNIT_IN_RANGE_UPDATE", "party1")
        assert(card.alpha == 1)
        state.inRange = false
        live.Render("UNIT_IN_RANGE_UPDATE", "party1")
        assert(card.alpha < 1)
        state.connected = false
        live.Render("UNIT_CONNECTION", "party1")
        assert(card.alpha == 1)
        state.connected = true
        live.Render("UNIT_CONNECTION", "party1")
        assert(card.alpha < 1)
        state.exists = false
        live.Render()
        assert(card.alpha == 1)
    end)
end)

test("party hover exposes the native unit without targeting it and reports a confirmed missing learned buff", function()
    withPartyView(function(ns, state, frames, widgets, tooltip)
        ns.L.PARTY_MISSING_BUFF = "Group buff missing"
        ns.db.party.showMissingBuff = true
        local live = ns.PartyView.Create(false)
        live.SetLive(true)
        live.ApplySettings(ns.db.party)
        local card = frames[1]
        live.Render()
        assert(state.auraReads == 0, "unlearned spells should not trigger a helpful aura scan")
        state.learned = 1243
        live.Render("SPELLS_CHANGED")
        card.scripts.OnEnter(card)
        assert(card.unit == "party1" and tooltip.unit == "party1" and state.target == "target")
        assert(tooltip.line == ns.L.PARTY_MISSING_BUFF)
        local mark
        for _, widget in ipairs(widgets) do
            if widget.parent == card and widget.family == "fortitude" then mark = widget end
        end
        assert(mark and mark.shown)
        state.auras = {{spellId = 21564}}
        live.Render("UNIT_AURA", "party1")
        assert(not mark.shown, "a group-cast rank of Fortitude should cover the party member")
        assert(tooltip.line == nil, "the native unit tooltip should clear the stale buff hint")
        card.scripts.OnLeave(card)
        assert(tooltip.owner == nil)
        state.auras = {}
        live.Render("UNIT_AURA", "party1")
        assert(mark.shown)
        state.aurasSecret = true
        live.Render("UNIT_AURA", "party1")
        assert(not mark.shown)
        state.aurasSecret, state.secret = false, {}
        state.auras = {{spellId = state.secret}}
        live.Render("UNIT_AURA", "party1")
        assert(not mark.shown)
        state.auras, state.auraError = {}, true
        live.Render("UNIT_AURA", "party1")
        assert(not mark.shown)
        state.auraError, state.visible = false, false
        live.Render("UNIT_IN_RANGE_UPDATE", "party1")
        assert(not mark.shown)
        state.visible = true
        live.Render("UNIT_IN_RANGE_UPDATE", "party1")
        assert(mark.shown)
        state.exists = false
        live.Render()
        assert(not mark.shown)
    end)
end)

test("party buff hints accept equivalent party-cast ranks of learned class buffs", function()
    withPartyView(function(ns, state, frames, widgets)
        local live = ns.PartyView.Create(false)
        live.SetLive(true)
        live.ApplySettings({showMissingBuff = true})
        for _, spec in ipairs({{"MAGE", 1459, 23028, "intellect"}, {"DRUID", 1126, 21849, "mark"},
            {"PALADIN", 19742, 25894, "blessing"}}) do
            local mark
            for _, widget in ipairs(widgets) do
                if widget.parent == frames[1] and widget.family == spec[4] then mark = widget end
            end
            assert(mark, "the missing buff display should be present on each card")
            state.class, state.learned, state.auras = spec[1], spec[2], {}
            live.Render("SPELLS_CHANGED")
            assert(mark.shown, "a missing learned buff should be indicated for " .. spec[1])
            state.auras = {{spellId = spec[3]}}
            live.Render("UNIT_AURA", "party1")
            assert(not mark.shown, "the party-cast rank should cover the member for " .. spec[1])
        end
    end)
end)

local function familyIcon(widgets, card, key)
    for _, widget in ipairs(widgets) do
        if widget.parent == card and widget.family == key then return widget end
    end
end

test("a party card shows that member's pet under the card", function()
    withPartyView(function(ns, state, frames, widgets)
        local live = ns.PartyView.Create(false)
        live.SetLive(true)
        live.Render()
        local card = frames[1]
        local nextCard = frames[2].parent
        local idle = nextCard.points.TOPLEFT[2]
        local pet
        for _, widget in ipairs(widgets) do
            if widget.partyPet and widget.parent == card.parent then pet = widget end
        end
        assert(pet and pet.shown == false, "no pet leaves the row hidden")
        assert(card.height == 72 and nextCard.points.TOPLEFT[2] == idle, "the next card stays put")
        state.present = {party1 = true, partypet1 = true}
        state.names = {partypet1 = "Fang"}
        live.Render("UNIT_PET", "party1")
        local petName, petBar
        for _, child in ipairs(pet.children) do
            if child.text == "Fang" then petName = child end
            if child.kind == "StatusBar" then petBar = child end
        end
        assert(pet.shown ~= false and petName and petBar, "the pet name and health bar are shown")
        assert(petBar.value == 45 and petBar.color[1] == 0.48 and petBar.color[2] == 0.82
            and petBar.color[3] == 0.48, "the bar uses the member health green")
        assert(card.height == 72 and card.parent.height == 90, "the member stays put and the holder grows by 18")
        assert(nextCard.points.TOPLEFT[2] == idle - 18, "the next card moves down by the row")
        assert(pet.secureUnit == "partypet1" and pet.menu == nil and pet.watched ~= true,
            "left click targets the pet and the row is not unit-watched")
        state.health = {partypet1 = 0}
        live.Render("UNIT_HEALTH", "partypet1")
        assert(pet.shown ~= false and petName.text == "Fang" and petBar.value == 0,
            "a dead pet stays visible with an empty bar")
        state.health = {partypet1 = 20}
        state.locked = true
        live.Render("UNIT_HEALTH", "partypet1")
        assert(pet.shown ~= false and petBar.value == 20 and card.parent.height == 90,
            "combat updates the bar on a row that is already shown")
        state.present = {party1 = true}
        live.Render("UNIT_PET", "party1")
        assert(pet.shown ~= false and petName.text == "" and petBar.value == 0
            and card.parent.height == 90 and nextCard.points.TOPLEFT[2] == idle - 18,
            "combat keeps the gap and clears a dismissed pet")
        state.locked = false
        live.Render("PLAYER_REGEN_ENABLED")
        assert(pet.shown == false and card.parent.height == 72
            and nextCard.points.TOPLEFT[2] == idle, "leaving combat closes the gap")
        state.present = {party1 = true, partypet1 = true}
        state.names = {partypet1 = "Fang"}
        state.locked = true
        live.Render("UNIT_PET", "party1")
        assert(pet.shown == false and card.parent.height == 72, "a pet summoned in combat stays hidden")
        state.health = {partypet1 = 12}
        live.Render("UNIT_HEALTH", "partypet1")
        assert(pet.shown == false and card.parent.height == 72, "health for a hidden combat pet does not open the row")
        state.locked = false
        live.Render("PLAYER_REGEN_ENABLED")
        assert(pet.shown ~= false and petBar.value == 12 and nextCard.points.TOPLEFT[2] == idle - 18,
            "the summoned pet appears once combat ends")
        live.ApplySettings({showPets = false})
        assert(pet.shown == false and nextCard.points.TOPLEFT[2] == idle, "the switch hides the row")
        local preview = ns.PartyView.Create(true)
        preview.ApplySettings({showPets = true})
        preview.ShowPreview()
        local sample, sampleName, sampleBar
        for _, widget in ipairs(widgets) do
            if widget.partyPet and widget.parent == frames[6].parent then sample = widget end
        end
        for _, child in ipairs(sample.children) do
            if child.text == "Wolf" then sampleName = child end
            if child.kind == "StatusBar" then sampleBar = child end
        end
        assert(sample.shown ~= false and sampleName and sampleBar.value == 60 and sample.template == false,
            "preview card 2 shows Wolf at 60 percent")
        preview.ApplySettings({showPets = false})
        preview.ShowPreview()
        assert(sample.shown == false, "preview hides the sample when the switch is off")
    end)
end)

test("a party card shows that member's threat percent without growing", function()
    withPartyView(function(ns, state, frames, widgets)
        local live = ns.PartyView.Create(false)
        live.SetLive(true)
        live.Render()
        local card = frames[1]
        local height = card.height
        local role, threat
        for _, widget in ipairs(widgets) do
            if widget.parent == card and widget.text == "Healer" then role = widget end
            if widget.partyThreat and widget.parent == card then threat = widget end
        end
        assert(role and threat, "the role and the threat text are both on the card")
        assert(threat.points.RIGHT[1] == role and threat.points.RIGHT[3] == -4,
            "the percent sits four pixels left of the role")
        state.combat = true
        state.threat = {party1 = {tanking = false, status = 1, scaled = 93.4}}
        live.Render("UNIT_THREAT_LIST_UPDATE")
        assert(threat.shown ~= false and threat.text == "93%", "93.4 percent rounds to 93%")
        assert(threat.color[1] == 0.80 and threat.color[2] == 0.30 and threat.color[3] == 0.25,
            "warning uses the target bar red")
        assert(card.height == height and role.text == "Healer", "the card and the role stay put")
        state.combat = false
        live.Render("PLAYER_REGEN_ENABLED")
        assert(threat.shown == false, "leaving combat hides the percent")
        state.combat = true
        live.ApplySettings({showThreat = false})
        live.Render("PLAYER_REGEN_DISABLED")
        assert(threat.shown == false, "the switch hides the percent")
        local preview = ns.PartyView.Create(true)
        preview.ApplySettings({showThreat = true})
        preview.ShowPreview()
        local sample
        for _, widget in ipairs(widgets) do
            if widget.partyThreat and widget.parent == frames[6] then sample = widget end
        end
        assert(sample and sample.shown ~= false and sample.text == "92%"
            and sample.color[1] == 0.80, "preview card 2 shows 92 percent in the warning color")
        preview.ApplySettings({showThreat = false})
        preview.ShowPreview()
        assert(sample.shown == false, "preview hides the sample when the switch is off")
    end)
end)

test("missing party buffs are marked per family and skip mana buffs on warriors", function()
    withPartyView(function(ns, state, frames, widgets, tooltip)
        ns.db.party.showMissingBuff = true
        state.spellNames = {[14752] = "Divine Spirit", [1243] = "Power Word: Fortitude", [976] = "Shadow Protection"}
        state.learned = {[1243] = true, [14752] = true, [976] = true}
        state.auras = {{spellId = 1243}}
        local live = ns.PartyView.Create(false)
        live.SetLive(true)
        live.ApplySettings(ns.db.party)
        local card = frames[1]
        live.Render("SPELLS_CHANGED")
        card.scripts.OnEnter(card)
        assert(not familyIcon(widgets, card, "fortitude").shown)
        assert(familyIcon(widgets, card, "spirit").shown)
        assert(familyIcon(widgets, card, "shadow").shown)
        assert(familyIcon(widgets, card, "spirit").texture == 14752)
        assert(tooltip.lines and tooltip.lines[#tooltip.lines] == "Shadow Protection")
        local spiritLine, shadowLine
        for index, line in ipairs(tooltip.lines) do
            if line == "Divine Spirit" then spiritLine = index end
            if line == "Shadow Protection" then shadowLine = index end
        end
        assert(spiritLine and shadowLine, "the tooltip should list both missing buffs")
        assert(spiritLine < shadowLine, "Spirit should be listed before Shadow Protection")
        for _, line in ipairs(tooltip.lines) do
            assert(line ~= "Power Word: Fortitude", "a present buff must not be listed as missing")
        end
        state.memberClass = "WARRIOR"
        state.class = "MAGE"
        state.learned = {[1459] = true}
        state.auras = {}
        live.Render("SPELLS_CHANGED")
        assert(not familyIcon(widgets, card, "intellect").shown)
        state.class, state.memberClass = "DRUID", "WARRIOR"
        state.learned = {[1126] = true, [467] = true}
        state.auras = {{spellId = 467}}
        live.Render("SPELLS_CHANGED")
        assert(familyIcon(widgets, card, "mark").shown, "thorns does not satisfy mark")
    end)
end)

test("an open party tooltip follows a missing buff name while its icon stays shown", function()
    withPartyView(function(ns, state, frames, widgets, tooltip)
        ns.db.party.showMissingBuff = true
        state.spellNames = {[1243] = "Power Word: Fortitude"}
        state.learned = {[1243] = true}
        state.auras = {}
        local live = ns.PartyView.Create(false)
        live.SetLive(true)
        live.ApplySettings(ns.db.party)
        local card = frames[1]
        live.Render("SPELLS_CHANGED")
        card.scripts.OnEnter(card)
        local mark = familyIcon(widgets, card, "fortitude")
        assert(mark.shown and tooltip.line == "Power Word: Fortitude")
        local owners = 0
        local setOwner = tooltip.SetOwner
        tooltip.SetOwner = function(self, owner, ...)
            owners = owners + 1
            return setOwner(self, owner, ...)
        end
        state.spellNames[1243] = "Power Word: Fortitude Rank 2"
        live.Render("SPELLS_CHANGED")
        assert(mark.shown, "the same family icon stays shown")
        assert(owners == 1, "a changed buff name rebuilds the open tooltip once")
        assert(tooltip.line == "Power Word: Fortitude Rank 2", "the open tooltip shows the new buff name")
        local sawOld = false
        for _, line in ipairs(tooltip.lines) do
            if line == "Power Word: Fortitude" then sawOld = true end
        end
        assert(not sawOld, "the open tooltip drops the old buff name")
        live.Render("SPELLS_CHANGED")
        assert(owners == 1, "the same buff name does not rebuild the tooltip")
    end)
end)

test("any blessing on the member covers a different learned blessing", function()
    withPartyView(function(ns, state, frames, widgets)
        local live = ns.PartyView.Create(false)
        live.SetLive(true)
        live.ApplySettings({showMissingBuff = true})
        local card = frames[1]
        state.class, state.learned, state.auras = "PALADIN", {[19740] = true}, {}
        live.Render("SPELLS_CHANGED")
        assert(familyIcon(widgets, card, "blessing").shown, "no blessing at all should be marked")
        state.auras = {{spellId = 20217}}
        live.Render("UNIT_AURA", "party1")
        assert(not familyIcon(widgets, card, "blessing").shown, "Kings covers a paladin who knows Might")
    end)
end)

test("Divine Spirit is not marked on members who do not use mana", function()
    withPartyView(function(ns, state, frames, widgets)
        local live = ns.PartyView.Create(false)
        live.SetLive(true)
        live.ApplySettings({showMissingBuff = true})
        local card = frames[1]
        state.class, state.learned, state.auras = "PRIEST", {[14752] = true}, {}
        state.memberClass = "MAGE"
        live.Render("SPELLS_CHANGED")
        assert(familyIcon(widgets, card, "spirit").shown, "a mana user without Spirit is marked")
        for _, class in ipairs({"WARRIOR", "ROGUE"}) do
            state.memberClass = class
            live.Render("UNIT_AURA", "party1")
            assert(not familyIcon(widgets, card, "spirit").shown, class .. " does not need Spirit")
        end
    end)
end)

test("an unknown member class marks neither Spirit nor Intellect", function()
    withPartyView(function(ns, state, frames, widgets)
        local live = ns.PartyView.Create(false)
        live.SetLive(true)
        live.ApplySettings({showMissingBuff = true})
        local card = frames[1]
        for _, spec in ipairs({{"PRIEST", 14752, "spirit"}, {"MAGE", 1459, "intellect"}}) do
            state.class, state.learned, state.auras = spec[1], {[spec[2]] = true}, {}
            state.memberClassUnknown, state.memberClass = false, "PRIEST"
            live.Render("SPELLS_CHANGED")
            assert(familyIcon(widgets, card, spec[3]).shown, spec[3] .. " is marked for a known mana class")
            state.memberClassUnknown = true
            live.Render("UNIT_AURA", "party1")
            assert(not familyIcon(widgets, card, spec[3]).shown, spec[3] .. " must not be marked without a class")
        end
    end)
end)

local function textX(widgets, card, text)
    for _, widget in ipairs(widgets) do
        if widget.parent == card and widget.text == text and widget.points.TOPRIGHT then
            return widget.points.TOPRIGHT[1]
        end
    end
end

test("party names keep their width until a missing buff icon is shown", function()
    withPartyView(function(ns, state, frames, widgets)
        local live = ns.PartyView.Create(false)
        live.SetLive(true)
        live.ApplySettings({showMissingBuff = true})
        local card = frames[1]
        live.Render()
        state.learned, state.auras = {}, {}
        live.Render("SPELLS_CHANGED")
        assert(textX(widgets, card, "Tavin") == -66, "no icon should leave the name at the normal inset")
        assert(textX(widgets, card, "Healer") == -11, "no icon should leave the role at the normal inset")
        local name = nil
        for _, widget in ipairs(widgets) do
            if widget.parent == card and widget.text == "Tavin" then name = widget end
        end
        assert(name.points.TOPRIGHT[2] == -8, "the name keeps its vertical position")

        state.class, state.learned = "PRIEST", {[1243] = true}
        live.Render("SPELLS_CHANGED")
        assert(familyIcon(widgets, card, "fortitude").shown)
        assert(textX(widgets, card, "Tavin") == -83, "one icon shifts the name by one step")
        assert(textX(widgets, card, "Healer") == -27, "one icon shifts the role by one step")

        state.learned = {[1243] = true, [976] = true}
        live.Render("SPELLS_CHANGED")
        assert(familyIcon(widgets, card, "fortitude").shown and familyIcon(widgets, card, "shadow").shown)
        assert(not familyIcon(widgets, card, "spirit").shown)
        assert(textX(widgets, card, "Tavin") == -97, "two icons shift the name by two steps")
        assert(textX(widgets, card, "Healer") == -41, "two icons shift the role by two steps")

        state.learned = {[1243] = true, [14752] = true, [976] = true}
        live.Render("SPELLS_CHANGED")
        assert(familyIcon(widgets, card, "fortitude").shown)
        assert(familyIcon(widgets, card, "spirit").shown)
        assert(familyIcon(widgets, card, "shadow").shown)
        assert(textX(widgets, card, "Tavin") == -111, "three icons use the existing wide inset")
        assert(textX(widgets, card, "Healer") == -55, "three icons use the existing role inset")

        live.Render("UNIT_AURA", "party1")
        live.Render("UNIT_AURA", "party1")
        local role
        for _, widget in ipairs(widgets) do
            if widget.parent == card and widget.text == "Healer" then role = widget end
        end
        assert(name.pointCounts.TOPRIGHT == 1, "the name must keep exactly one TOPRIGHT anchor after repeated renders")
        assert(name.pointCounts.TOPLEFT == 1, "the name must keep exactly one TOPLEFT anchor after repeated renders")
        assert(role.pointCounts.TOPRIGHT == 1, "the role must keep exactly one TOPRIGHT anchor after repeated renders")
    end)
end)

test("the missing blessing icon prefers a greater blessing over a higher normal rank", function()
    withPartyView(function(ns, state, frames, widgets)
        local live = ns.PartyView.Create(false)
        live.SetLive(true)
        live.ApplySettings({showMissingBuff = true})
        local card = frames[1]
        state.class, state.auras = "PALADIN", {}

        state.learned = {[48932] = true, [25782] = true}
        live.Render("SPELLS_CHANGED")
        assert(familyIcon(widgets, card, "blessing").texture == 25782,
            "Greater Might wins over the higher normal Might rank")

        state.learned = {[19740] = true, [48932] = true}
        live.Render("SPELLS_CHANGED")
        assert(familyIcon(widgets, card, "blessing").texture == 48932,
            "the last learned Might rank is the icon when no greater blessing is known")

        state.learned = {[20217] = true, [1038] = true}
        live.Render("SPELLS_CHANGED")
        assert(familyIcon(widgets, card, "blessing").texture == 20217,
            "Kings wins over Salvation when no earlier blessing line is known")
    end)
end)

test("a party cast grows that card and leaves the idle layout alone", function()
    withPartyView(function(ns, state, frames)
        local live = ns.PartyView.Create(false)
        live.SetLive(true)
        live.Render()
        state.present = {party1 = true, party2 = true, party3 = true, party4 = true}
        state.now = 2
        local idle = frames[3].parent.points.TOPLEFT[2]
        local idleHeight = frames[2].parent.parent.height
        state.casts = {party2 = {name = "Greater Heal", label = "Greater Heal", icon = 135913, startMs = 1000, endMs = 4000}}
        live.Render("UNIT_SPELLCAST_START", "party2")
        assert(frames[2].height == 94, "the casting card grows by 22 pixels")
        assert(frames[3].parent.points.TOPLEFT[2] == idle - 22, "the next card moves down by the row")
        assert(frames[2].parent.parent.height == idleHeight + 22, "the party frame grows with the row")
        local name, icon, bar
        local function walk(widget)
            if widget.partyCastName then name = widget end
            if widget.partyCastIcon then icon = widget end
            if widget.partyCast then bar = widget end
            for _, child in ipairs(widget.children or {}) do walk(child) end
        end
        walk(frames[2])
        assert(name and name.text == "Greater Heal" and name.shown ~= false)
        assert(icon and icon.texture == 135913)
        assert(bar and bar.color[1] == ns.Theme.gold[1] and bar.value > 0)
        local before = bar.value
        state.now = 3
        name.parent.scripts.OnUpdate()
        assert(bar.value > before, "the bar advances while the cast continues")
        state.now = 2
        state.casts.party2 = {name = "Drain", label = "Drain", icon = 136169, startMs = 1000, endMs = 4000, channel = true}
        live.Render("UNIT_SPELLCAST_CHANNEL_START", "party2")
        assert(bar.color[1] == ns.Theme.teal[1], "a channel is teal")
        state.casts.party2.locked = true
        live.Render("UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "party2")
        assert(bar.color[1] == ns.Theme.muted[1], "an uninterruptible cast is muted")
        local secretName = {}
        state.secret = secretName
        state.casts.party2 = {label = secretName, startMs = nil, endMs = nil}
        live.Render("UNIT_SPELLCAST_START", "party2")
        assert(name.text == secretName, "a secret name stays visible")
        assert(icon.texture == nil, "a missing cast icon stays empty")
        assert(bar.value == 0, "unreadable times leave the bar at 0")
        state.casts.party2 = {icon = 135913, startMs = 1000, endMs = 4000, duration = {}}
        live.Render("UNIT_SPELLCAST_START", "party2")
        assert(name.text == "Target cast", "a missing name uses the existing cast label")
        state.dead = true
        live.Render("UNIT_FLAGS", "party2")
        assert(frames[2].height == 72 and frames[3].parent.points.TOPLEFT[2] == idle, "death removes the row")
        state.dead = state.secret
        live.Render("UNIT_FLAGS", "party2")
        assert(frames[2].height == 94, "an unreadable death flag keeps the row")
        state.connected = secretName
        live.Render("UNIT_CONNECTION", "party2")
        assert(frames[2].height == 94, "an unreadable connection keeps the row")
        state.dead = false
        state.connected = false
        live.Render("UNIT_CONNECTION", "party2")
        assert(frames[2].height == 72, "offline removes the row")
        state.connected = true
        state.casts = nil
        live.Render("UNIT_SPELLCAST_STOP", "party2")
        assert(frames[2].height == 72 and frames[3].parent.points.TOPLEFT[2] == idle)
        local rested = frames[2].parent.parent.height
        state.locked = true
        state.casts = {party2 = {name = "Greater Heal", label = "Greater Heal", icon = 135913, startMs = 1000, endMs = 4000}}
        live.Render("UNIT_SPELLCAST_START", "party2")
        assert(frames[2].parent.height == 72, "combat leaves the card where it is")
        assert(frames[2].height == 72, "combat does not resize the secure button")
        assert(frames[2].parent.parent.height == rested, "the secure frame waits until combat ends")
        assert(frames[3].parent.points.TOPLEFT[2] == idle, "the next card stays put in combat")
        assert(name.text == "Greater Heal" and bar.value > 0, "the cast still shows during combat")
        assert(name.parent.points.TOPLEFT[2] == -49, "a combat cast sits in the debuff band")
        local backdrop
        for _, child in ipairs(name.parent.children) do
            if child.partyCastBackdrop then backdrop = child end
        end
        assert(backdrop and backdrop.shown ~= false, "the combat row covers the debuffs")
        state.locked = false
        live.Render("PLAYER_REGEN_ENABLED")
        assert(backdrop.shown == false, "the grown row sits in the empty band")
        assert(frames[2].height == 94 and frames[2].parent.parent.height == rested + 22)
        assert(frames[3].parent.points.TOPLEFT[2] == idle - 22, "the next card moves once combat ends")
        state.casts = nil
        live.Render("UNIT_SPELLCAST_STOP", "party2")
        live.ApplySettings({compact = true})
        state.casts = {party2 = {name = "Greater Heal", label = "Greater Heal", icon = 135913, startMs = 1000, endMs = 4000}}
        local compactIdle = frames[3].parent.points.TOPLEFT[2]
        live.Render("UNIT_SPELLCAST_START", "party2")
        assert(frames[2].height == 66 and frames[3].parent.points.TOPLEFT[2] == compactIdle - 22)
        state.casts = nil
        live.Render("UNIT_SPELLCAST_STOP", "party2")
        state.locked = true
        state.casts = {party2 = {name = "Greater Heal", label = "Greater Heal", icon = 135913, startMs = 1000, endMs = 4000}}
        live.Render("UNIT_SPELLCAST_START", "party2")
        assert(frames[2].height == 44, "compact combat does not grow the card")
        assert(name.parent.points.TOPLEFT[2] == -4, "a compact combat cast stays above the health bar")
        local cover
        for _, child in ipairs(name.parent.children) do
            if child.partyCastBackdrop then cover = child end
        end
        assert(cover and cover.shown ~= false, "the compact combat row covers the name")
        state.locked = false
        state.casts = nil
        live.Render("UNIT_SPELLCAST_STOP", "party2")
        live.ApplySettings({compact = true, showCasts = false})
        live.Render("UNIT_SPELLCAST_START", "party2")
        assert(frames[2].height == 44, "the switch hides the row")
        local preview = ns.PartyView.Create(true)
        preview.ApplySettings({showCasts = true})
        preview.ShowPreview()
        assert(frames[6].height == 94 and frames[5].height == 72 and frames[7].height == 72)
        local sample
        local function findSample(widget)
            if widget.partyCastName and widget.shown ~= false then sample = widget end
            for _, child in ipairs(widget.children or {}) do findSample(child) end
        end
        findSample(frames[6])
        assert(sample and sample.text == "Fireball" and sample.shown ~= false)
        local sampleIcon
        local function findIcon(widget)
            if widget.partyCastIcon and widget.shown ~= false then sampleIcon = widget end
            for _, child in ipairs(widget.children or {}) do findIcon(child) end
        end
        findIcon(frames[6])
        assert(sampleIcon and sampleIcon.texture == 135812)
        preview.ApplySettings({showCasts = false})
        preview.ShowPreview()
        assert(frames[6].height == 72, "preview hides the sample when the switch is off")
    end)
    withGlobals({GetLocale = function() return "enUS" end}, function()
        local ns = {}
        loadAddon("Core/Settings.lua", ns)
        loadAddon("Core/Profiles.lua", ns)
        assert(ns.Settings.Load(nil).party.showCasts == true)
        assert(ns.Settings.Load({party = {showCasts = false}}).party.showCasts == false)
        assert(ns.Profiles.Fields.party.showCasts == true)
        assert(ns.Settings.Load(nil).party.showThreat == true)
        assert(ns.Settings.Load({party = {showThreat = false}}).party.showThreat == false)
        assert(ns.Profiles.Fields.party.showThreat == true)
        assert(ns.Settings.Load(nil).party.showPets == true)
        assert(ns.Settings.Load({party = {showPets = false}}).party.showPets == false)
        assert(ns.Profiles.Fields.party.showPets == true)
    end)
end)

test("a missing party buff without a texture stays visible and keeps its name", function()
    withPartyView(function(ns, state, frames, widgets, tooltip)
        ns.db.party.showMissingBuff = true
        state.spellNames = {[1243] = "Power Word: Fortitude"}
        state.learned = {[1243] = true}
        state.hideSpellTexture = true
        state.auras = {}
        local live = ns.PartyView.Create(false)
        live.SetLive(true)
        live.ApplySettings(ns.db.party)
        local card = frames[1]
        live.Render("SPELLS_CHANGED")
        card.scripts.OnEnter(card)
        local mark = familyIcon(widgets, card, "fortitude")
        assert(mark.shown, "the missing buff stays visible")
        assert(mark.texture == nil, "a missing buff texture stays empty")
        assert(tooltip.line == "Power Word: Fortitude", "the tooltip still names the buff")
    end)
end)

test("a party aura without an icon stays empty", function()
    withPartyView(function(ns, state, _, widgets)
        local live = ns.PartyView.Create(false)
        live.SetLive(true)
        state.debuffs = {{spellId = 1}}
        live.Render("UNIT_AURA", "party1")
        for _, widget in ipairs(widgets) do
            assert(widget.texture ~= 134400, "a party aura without an icon stays empty")
        end
    end)
end)

test("Party cards register with healing", function()
    withPartyView(function(ns)
        local registered = {}
        ns.Healing = {Register = function(button) registered[#registered + 1] = button end}
        ns.PartyView.Create(true)
        assert(#registered == 0, "preview frames are not secure")
        ns.PartyView.Create(false)
        assert(#registered == 8, "four cards and four pets, got " .. #registered)
        local units = {}
        for _, button in ipairs(registered) do units[button.secureUnit] = true end
        assert(units.party1 and units.party4 and units.partypet1 and units.partypet4)
    end)
end)

test("Party portraits keep the unit menu while click healing owns the card", function()
    withPartyView(function(ns, _, _, widgets)
        local registered = {}
        ns.Healing = {Register = function(button) registered[button] = true end}
        ns.UI.UnitMenuButton = nil
        loadAddon("UI/Widgets.lua", ns)
        ns.PartyView.Create(false)
        local overlays = {}
        for _, widget in ipairs(widgets) do
            if widget.kind == "Button" and widget.unitMenu then overlays[#overlays + 1] = widget end
        end
        assert(#overlays == 4, "one portrait menu per card, got " .. #overlays)
        local first = overlays[1]
        assert(first.template == "SecureUnitButtonTemplate" and first.secureUnit == "party1")
        assert(type(first.menu) == "function", "right click opens the party menu")
        assert(first.parent.parent.secureUnit == "party1", "the overlay sits on the card portrait")
        for _, overlay in ipairs(overlays) do assert(not registered[overlay], "healing must not take the portrait") end
        local before = #widgets
        ns.PartyView.Create(true)
        for index = before + 1, #widgets do assert(not widgets[index].unitMenu, "preview has no secure overlay") end
    end)
end)
