# Party Cast Rows Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show an icon, spell name, and thin bar on a Forever party card while that member is casting or channeling.

**Architecture:** `TargetModel.Cast` gains a unit argument and keeps the attackable-target rule for `target`. Party cards call it for `party1` through `party4`, grow by 22 pixels while a cast is visible, and the party controller forwards the same spell events the target already uses.

**Tech Stack:** Lua 5.1 / LuaJIT, WoW Forever addon, tests via `luajit tests/run.lua`.

## Global Constraints

- Cards stay `party1` through `party4`. The player is not one of them.
- The row is 22 pixels inside the card border: a 16-pixel icon, the spell name beside it, and a 3-pixel bar under the name.
- A casting normal card is 94 pixels tall. A casting compact card is 66. The gap stays 6 pixels, or 4 when compact.
- Bar colors only: interruptible cast uses `T.gold`; a channel uses `T.teal`; `interruptible == false` uses `T.muted` and wins over the channel color.
- No "Interruptible" caption and no interrupt outline. The row is not a button.
- A missing name uses `L.TARGET_CAST`. A missing icon uses `134400`.
- A secret name stays visible when `TargetModel.Present` accepts it. Unreadable start or end leaves the bar at 0 and keeps the name and icon.
- Dead or offline hides the row only when `UnitIsDeadOrGhost` is clearly true or `UnitIsConnected` is clearly false.
- `showCasts` defaults to true, sits after the missing-buff check, and travels in `Profiles` with the other party switches. The texts are "Gruppenzauber einblenden" and "Show party casts".
- Preview shows one interruptible sample on `party2` only: name `L.TARGET_CAST_DEMO`, icon `135812`.
- `Cast()` and `Cast("target")` still return nil unless the target is attackable. Party units skip that check.
- Duration helpers receive the same unit: `UnitCastingInfo`, `UnitChannelInfo`, `UnitCastingDuration`, `UnitChannelDuration`, `UnitEmpoweredChannelDuration`, and `GetUnitEmpoweredHoldAtMaxTime`.
- Out of scope: party threat, party pets, raid frames, tooltip refresh when only the spell name changes, replacing icon `134400`, and the extra warrior shouts or poison clicks.

## File structure

- `ForeverUI/Modules/Target/Model.lua` reads a cast for one unit. The target controller keeps calling `Cast()` with no argument.
- `ForeverUI/Modules/Party/View.lua` owns the row, the per-card height, and the preview sample.
- `ForeverUI/Modules/Party/Controller.lua` registers the spell events and forwards party units. The existing `partyUnits` branch already does the forwarding once the events are registered.
- `ForeverUI/Core/Settings.lua`, `ForeverUI/Core/Profiles.lua`, `ForeverUI/UI/Settings.lua`, and `ForeverUI/Locales.lua` add `showCasts`.
- `tests/target_test.lua` covers the reader. `tests/party_test.lua` covers the row and the controller events.
- `ForeverUI.toc` already loads `Modules/Target/Model.lua` before `Modules/Party/View.lua`. Do not reorder it.

---

### Task 1: Read a cast for one unit

**Files:**
- Modify: `ForeverUI/Modules/Target/Model.lua` (`castData`, `M.Cast`)
- Test: `tests/target_test.lua`

**Interfaces:**
- Consumes: `M.Present`, `M.Value`, `R.Call`, `R.Number`, `R.Boolean`.
- Produces: `ns.TargetModel.Cast(unit)`. `unit` defaults to `"target"`. The return is the existing cast table (`name`, `icon`, `startTime`, `endTime`, `duration`, `channel`, `interruptible`, `notInterruptible`) or nil. `Cast()` and `Cast("target")` return nil when `UnitCanAttack("player", "target")` is not true. Any other unit skips that check. Every duration helper is called with `unit`.

- [ ] **Step 1: Write the failing test**

Add this test to `tests/target_test.lua`:

```lua
test("party cast reader keeps the hostile target rule and follows the unit", function()
    local attack, seen = false, nil
    local secret = {}
    withGlobals({
        UnitCanAttack = function(_, unit) return attack and unit == "target" end,
        UnitCastingInfo = function(unit)
            if unit == "party1" then return nil, secret, 135812, nil, nil end
            if unit == "target" then return "Fireball", "Fireball", 135812, 1000, 4000 end
        end,
        UnitChannelInfo = function(unit)
            if unit == "party2" then return "Drain", "Drain", 136169, 1000, 4000, false, true end
            if unit == "party3" then return "Empower", "Empower", 1, 1000, 4000, false, false, 0, true end
        end,
        UnitCastingDuration = function(unit) seen = unit end,
        UnitChannelDuration = function(unit) seen = unit end,
        UnitEmpoweredChannelDuration = function(unit) seen = unit end,
        GetUnitEmpoweredHoldAtMaxTime = function(unit) seen = unit; return 1000 end,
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
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL `party cast reader keeps the hostile target rule and follows the unit` because `Cast("party1")` is nil. The current reader ignores its argument and refuses every unit while `UnitCanAttack` is false.

- [ ] **Step 3: Write the minimal implementation**

In `ForeverUI/Modules/Target/Model.lua`, pass `unit` into `castData` and use it for every helper that currently says `"target"`:

```lua
local function castData(unit, channel, name, label, icon, startMs, endMs, notInterruptible, empowered)
    local empoweredCast = R.Boolean(empowered) == true
    local duration
    if channel then
        if empoweredCast then duration = M.Value(UnitEmpoweredChannelDuration, unit) end
        if not M.Present(duration) then duration = M.Value(UnitChannelDuration, unit) end
    else
        duration = M.Value(UnitCastingDuration, unit)
    end
    if not M.Present(name) and not M.Present(label) and not M.Present(duration) then return nil end
    local startTime, endTime = R.Number(startMs), R.Number(endMs)
    if startTime and endTime and endTime > startTime then
        startTime, endTime = startTime / 1000, endTime / 1000
        if empoweredCast then
            endTime = endTime + (R.Number(R.Call(GetUnitEmpoweredHoldAtMaxTime, unit)) or 0) / 1000
        end
    else
        startTime, endTime = nil, nil
    end
    local interruptible
    local locked = R.Boolean(notInterruptible)
    if locked ~= nil then interruptible = not locked end
    return {
        name = M.Present(label) and label or name, icon = icon,
        startTime = startTime, endTime = endTime, duration = duration,
        channel = channel and not empoweredCast, interruptible = interruptible,
        notInterruptible = notInterruptible,
    }
end

function M.Cast(unit)
    unit = unit or "target"
    if unit == "target" and R.Call(UnitCanAttack, "player", unit) ~= true then return nil end
    local ok, name, label, icon, startMs, endMs, _, _, locked = pcall(UnitCastingInfo, unit)
    if not ok then name = nil end
    local casting = castData(unit, false, name, label, icon, startMs, endMs, locked)
    if casting then return casting end
    local _, empowered
    ok, name, label, icon, startMs, endMs, _, locked, _, empowered = pcall(UnitChannelInfo, unit)
    if not ok then name = nil end
    return castData(unit, true, name, label, icon, startMs, endMs, locked, empowered)
end
```

`Target/Controller.lua` keeps `M.Cast()` with no argument.

- [ ] **Step 4: Run the test to verify it passes**

Run: `luajit tests/run.lua`

Expected: the full suite passes, including the new test.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/Target/Model.lua tests/target_test.lua
git commit -m "$(cat <<'EOF'
feat: read a unit cast without dropping friendly party members

EOF
)"
```

---

### Task 2: Draw the party cast row

**Files:**
- Modify: `ForeverUI/Modules/Party/View.lua` (`createCard`, `layoutCard`, `ApplySettings`, `Render`, `ShowPreview`)
- Modify: `ForeverUI/Core/Settings.lua` (party defaults)
- Modify: `ForeverUI/Core/Profiles.lua` (party fields)
- Modify: `ForeverUI/UI/Settings.lua` (party checkbox)
- Modify: `ForeverUI/Locales.lua` (party strings)
- Test: `tests/party_test.lua` (`withPartyView` and one new test)

**Interfaces:**
- Consumes: `ns.TargetModel.Cast(unit)` and `ns.TargetModel.CastProgress(cast, now)` from Task 1. `L.TARGET_CAST`, `L.TARGET_CAST_DEMO`, `T.gold`, `T.teal`, `T.muted`.
- Produces: party cards with `castShown`. `config.showCasts == false` hides every row. Any other value, including nil, shows rows. A visible row makes that card 22 pixels taller than its base (72 or 44) and shifts every card below it by those 22 pixels.

- [ ] **Step 1: Write the failing test**

In `withPartyView`, record three widget methods inside `methods`:

```lua
SetStatusBarColor = function(self, r, g, b) self.color = {r, g, b} end,
SetTexture = function(self, value) self.texture = value end,
SetValue = function(self, value) self.value = value end,
```

Add these globals next to the existing unit stubs:

```lua
GetTime = function() return state.now or 0 end,
UnitCastingInfo = function(unit)
    local cast = state.casts and state.casts[unit]
    if not cast or cast.channel then return end
    return cast.name, cast.label, cast.icon, cast.startMs, cast.endMs, false, false, cast.locked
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
```

Replace the old `UnitExists` line with that function. Load `Modules/Target/Model.lua` immediately before `Modules/Party/View.lua`.

Add this test:

```lua
test("a party cast grows that card and leaves the idle layout alone", function()
    withPartyView(function(ns, state, frames)
        local live = ns.PartyView.Create(false)
        live.SetLive(true)
        live.Render()
        state.present = {party1 = true, party2 = true, party3 = true, party4 = true}
        state.now = 2
        local idle = frames[3].points.TOPLEFT[2]
        local idleHeight = frames[2].parent.height
        state.casts = {party2 = {name = "Greater Heal", label = "Greater Heal", icon = 135913, startMs = 1000, endMs = 4000}}
        live.Render("UNIT_SPELLCAST_START", "party2")
        assert(frames[2].height == 94, "the casting card grows by 22 pixels")
        assert(frames[3].points.TOPLEFT[2] == idle - 22, "the next card moves down by the row")
        assert(frames[2].parent.height == idleHeight + 22, "the party frame grows with the row")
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
        assert(icon.texture == 134400, "a missing icon keeps the existing fallback")
        assert(bar.value == 0, "unreadable times leave the bar at 0")
        state.casts.party2 = {icon = 135913, startMs = 1000, endMs = 4000}
        live.Render("UNIT_SPELLCAST_START", "party2")
        assert(name.text == "Target cast", "a missing name uses the existing cast label")
        state.dead = true
        live.Render("UNIT_FLAGS", "party2")
        assert(frames[2].height == 72 and frames[3].points.TOPLEFT[2] == idle, "death removes the row")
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
        assert(frames[2].height == 72 and frames[3].points.TOPLEFT[2] == idle)
        live.ApplySettings({compact = true})
        state.casts = {party2 = {name = "Greater Heal", label = "Greater Heal", icon = 135913, startMs = 1000, endMs = 4000}}
        local compactIdle = frames[3].points.TOPLEFT[2]
        live.Render("UNIT_SPELLCAST_START", "party2")
        assert(frames[2].height == 66 and frames[3].points.TOPLEFT[2] == compactIdle - 22)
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
    end)
end)
```

`makeWidget` must append each created widget to `self.children` of its parent. Add `children = {}` to the widget table and, in `CreateTexture`, `CreateFontString`, and `CreateFrame`, insert the child:

```lua
local widget = {kind = kind, parent = parent, template = template or false, shown = true,
    alpha = 1, points = {}, pointCounts = {}, scripts = {}, children = {}}
```

```lua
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
```

`CreateFrame` is the outer `makeWidget`. After `widgets[#widgets + 1] = widget`, add:

```lua
if parent and parent.children then parent.children[#parent.children + 1] = widget end
```

The cast widgets created by the view must set `castName.partyCastName = true`, `castIcon.partyCastIcon = true`, and `castBar.partyCast = true`. The test walks those flags. Do not look the row up by height: the compact power track is also 3 pixels.

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL `a party cast grows that card and leaves the idle layout alone` because `frames[2].height` stays 72.

- [ ] **Step 3: Write the minimal implementation**

In `createCard`, after the power bar, add a row that starts hidden:

```lua
local castRow = CreateFrame("Frame", nil, button)
castRow:SetHeight(16)
castRow:Hide()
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
```

Store `castRow`, `castIcon`, `castName`, and `castBar` on `card`. `card.castShown` starts nil.

Replace the uniform stack in `layoutCard` with a running offset. `layoutCard` still places the portrait, name, health, power, and dock. The button position and size come from the caller:

```lua
local function layoutCard(card, y, compact, showPortrait, showMissingBuff, height, gap)
    local left = showPortrait and (compact and 43 or 56) or 11
    local nameY = compact and -4 or -8
    local barRight = compact and -99 or -11
    local button = card.button
    button:SetSize(width, height)
    button:ClearAllPoints()
    button:SetPoint("TOPLEFT", 0, -y)
    card.castRow:ClearAllPoints()
    card.castRow:SetPoint("BOTTOMLEFT", 8, 4)
    card.castRow:SetPoint("BOTTOMRIGHT", -8, 4)
    -- portrait, identity, health, power, and dock stay as they are today
end

local function layoutCards(root, cards, compact, showPortrait, showMissingBuff)
    local base, gap = compact and 44 or 72, compact and 4 or 6
    local y, bottom = headerHeight + gap, headerHeight
    for _, card in ipairs(cards) do
        local height = base + (card.castShown and 22 or 0)
        layoutCard(card, y, compact, showPortrait, showMissingBuff, height, gap)
        y = y + height + gap
        bottom = y
    end
    root:SetSize(width, bottom)
    root:SetHitRectInsets(0, 0, 0, bottom - headerHeight)
end
```

`ApplySettings` remembers `castsEnabled`. Nil and true both enable the row. False disables it. Include `castsEnabled` in the early return. When the switch is off, set every `card.castShown = false`, hide `card.castRow`, then call `layoutCards`.

```lua
local function paintCast(card, cast, progress)
    card.castShown = true
    card.castRow:Show()
    setDisplay(card.castName, card.castName.SetText, cast.name, L.TARGET_CAST)
    setDisplay(card.castIcon, card.castIcon.SetTexture, cast.icon, 134400)
    local color = T.gold
    if cast.interruptible == false then color = T.muted
    elseif cast.channel then color = T.teal end
    card.castBar:SetStatusBarColor(unpack(color))
    setBar(card.castBar, progress or 0, 1)
end

local function updateCast(card)
    local show = castsEnabled
    local cast
    if show then
        local dead = R.Boolean(R.Call(UnitIsDeadOrGhost, card.unit)) == true
        local offline = R.Boolean(R.Call(UnitIsConnected, card.unit)) == false
        cast = (not dead and not offline) and ns.TargetModel.Cast(card.unit) or nil
        show = cast ~= nil
        if show then
            local progress = ns.TargetModel.CastProgress(cast, GetTime())
            if cast.endTime and progress == nil then show = false end
            if show then paintCast(card, cast, progress) end
        end
    end
    if not show then
        card.castShown = false
        card.castRow:Hide()
    end
    return show
end
```

Call `updateCast` from `Render` for a matching existing unit when `event` is nil or one of `UNIT_SPELLCAST_START`, `UNIT_SPELLCAST_DELAYED`, `UNIT_SPELLCAST_CHANNEL_START`, `UNIT_SPELLCAST_CHANNEL_UPDATE`, `UNIT_SPELLCAST_EMPOWER_START`, `UNIT_SPELLCAST_EMPOWER_UPDATE`, `UNIT_SPELLCAST_INTERRUPTIBLE`, `UNIT_SPELLCAST_NOT_INTERRUPTIBLE`, `UNIT_SPELLCAST_STOP`, `UNIT_SPELLCAST_CHANNEL_STOP`, `UNIT_SPELLCAST_EMPOWER_STOP`, `UNIT_SPELLCAST_FAILED`, `UNIT_SPELLCAST_FAILED_QUIET`, `UNIT_SPELLCAST_INTERRUPTED`, `UNIT_CONNECTION`, or `UNIT_FLAGS`. When the matching unit does not exist, hide that card's row and clear `castShown`. If any card's `castShown` changed during the pass, call `layoutCards`.

`ShowPreview` paints this sample on card 2 only when `castsEnabled` is true, then calls `layoutCards`:

```lua
paintCast(cards[2], {name = L.TARGET_CAST_DEMO, icon = 135812, interruptible = true}, 0.5)
```

When `castsEnabled` is false, `ShowPreview` clears every `castShown`, hides every `castRow`, and still calls `layoutCards`.

In `Core/Settings.lua`, next to `showMissingBuff`:

```lua
result.party.showCasts = boolean(party.showCasts, true)
```

In `Core/Profiles.lua`, add `showCasts = true` to the `party` field list.

In `UI/Settings.lua`, immediately after the missing-buff check:

```lua
addCheck(col, L.PARTY_SHOW_CASTS, function() return ns.db.party.showCasts end,
    function(value) ns.db.party.showCasts = value end)
```

In `Locales.lua`, next to `PARTY_SHOW_MISSING_BUFF`:

```lua
en.PARTY_SHOW_CASTS = "Show party casts"
de.PARTY_SHOW_CASTS = "Gruppenzauber einblenden"
```

The existing locale file stores the pair on one line, the same way `PARTY_SHOW_MISSING_BUFF` is stored. Follow that line. Do not add a second key with a different name.

- [ ] **Step 4: Run the test to verify it passes**

Run: `luajit tests/run.lua`

Expected: the full suite passes. The profile coverage test and the German/English pair test pass with the new key.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/Party/View.lua ForeverUI/Core/Settings.lua ForeverUI/Core/Profiles.lua ForeverUI/UI/Settings.lua ForeverUI/Locales.lua tests/party_test.lua
git commit -m "$(cat <<'EOF'
feat: show a cast row on the party card that is casting

EOF
)"
```

---

### Task 3: Refresh party casts from spell events

**Files:**
- Modify: `ForeverUI/Modules/Party/Controller.lua` (event registration)
- Test: `tests/party_test.lua` (the existing controller test `party layout previews without touching stock and restores stock on entering a raid`)

**Interfaces:**
- Consumes: `view.Render(event, unit)` from Task 2. `partyUnits` already forwards a party unit argument.
- Produces: the party event frame registers every spell event listed in Task 2. A `party2` spell event reaches `Render`. A `raid10` spell event does not.

- [ ] **Step 1: Write the failing test**

Inside the existing controller test, after the `raid10` health assertion, add:

```lua
assert(eventFrame.registered.UNIT_SPELLCAST_START)
assert(eventFrame.registered.UNIT_SPELLCAST_CHANNEL_STOP)
assert(eventFrame.registered.UNIT_SPELLCAST_EMPOWER_START)
assert(eventFrame.registered.UNIT_SPELLCAST_NOT_INTERRUPTIBLE)
assert(eventFrame.registered.UNIT_SPELLCAST_INTERRUPTED)
eventFrame.OnEvent(eventFrame, "UNIT_SPELLCAST_START", "party2")
assert(live.event == "UNIT_SPELLCAST_START" and live.unit == "party2")
eventFrame.OnEvent(eventFrame, "UNIT_SPELLCAST_STOP", "raid10")
assert(live.unit == "party2", "a raid unit does not refresh party casts")
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL `party layout previews without touching stock and restores stock on entering a raid` because `UNIT_SPELLCAST_START` is not registered.

- [ ] **Step 3: Write the minimal implementation**

In `Party.Init`, register these events on the same frame as `UNIT_HEALTH`:

```lua
local castEvents = {
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_DELAYED",
    "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_UPDATE",
    "UNIT_SPELLCAST_EMPOWER_START", "UNIT_SPELLCAST_EMPOWER_UPDATE",
    "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
    "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_EMPOWER_STOP",
    "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_FAILED_QUIET", "UNIT_SPELLCAST_INTERRUPTED",
}
for _, event in ipairs(castEvents) do events:RegisterEvent(event) end
```

Do not add a second `OnEvent`. The existing `partyUnits[value]` branch forwards `party1` through `party4` and ignores every other unit.

- [ ] **Step 4: Run the test to verify it passes**

Run: `luajit tests/run.lua`

Expected: the full suite passes.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/Party/Controller.lua tests/party_test.lua
git commit -m "$(cat <<'EOF'
feat: refresh party cast rows from spell events

EOF
)"
```
