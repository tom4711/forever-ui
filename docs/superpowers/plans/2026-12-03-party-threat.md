# Party Threat Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show each party member's threat against the current target as a percent beside that card's role, without resizing the card.

**Architecture:** `TargetModel.UnitThreat(unit)` reads the existing combat gate and returns percent, tanking, and state for one unit. The party card paints that percent on a font string anchored to the role. `TargetModel.Threat` stays the player bar, including the specialization check. A party setting hides the number. Two threat events refresh all four cards.

**Tech Stack:** Lua 5.1 / LuaJIT, WoW Forever addon, tests via `luajit tests/run.lua`.

## Global Constraints

- The number sits beside the role. The card does not change size. The target threat bar stays as it is.
- `UnitThreat` uses the existing combat gate: the player is in combat, the target is attackable, not a player, and not dead. Otherwise the result is `nil`.
- The role is only `UnitGroupRolesAssigned` for that unit. The player's specialization does not apply to party members.
- Aggro with the tank role is `tanking`. Aggro without it, a tank role that lost aggro, or at least 90% is `warning`. At least 75% or threat status 1 is `attention`. Otherwise `normal`.
- A negative percent is removed from the field. The result remains when aggro or another present number is known. No aggro and no present number returns `nil`. A readable `0` stays a number.
- A secret value is not compared. When present it stays in `percent`, the state is `normal`, and `tanking` stays empty while aggro itself is unreadable.
- Colors: teal for `normal`, gold for `attention`, green for `tanking`, and the target bar red `{0.80, 0.30, 0.25, 1}` for `warning`. The text is the rounded percent, including while that member has aggro. "Aggro on you" stays on the target. A present non-numeric value uses the protected write, then `–` if that write fails.
- `party.showThreat` defaults on, travels in the party profile, and the switch is "Gruppenbedrohung einblenden" / "Show party threat", directly after the party-cast switch. Off hides the number on every card, including preview. Preview card 2 shows `92%` in the warning color.
- `UNIT_THREAT_LIST_UPDATE` and `UNIT_THREAT_SITUATION_UPDATE` are registered. Both redraw all four cards, including when the event unit is `target`. A target change and combat start do the same.
- Out of scope: party pets, real raid frames, and any change to the target bar, its roster, or the player frame.

---

### Task 1: Read one unit's threat

**Files:**
- Modify: `ForeverUI/Modules/Target/Model.lua` (add `M.UnitThreat` after `M.Threat`, around line 105)
- Test: `tests/target_test.lua` (append after the test "target threat reads the current enemy, scaled pull percentage, and tank state")

**Interfaces:**
- Consumes: `canReadThreat()`, `readThreat(unit)`, `R.Boolean`, `R.Number`, and `M.Present`. Do not change `M.Threat` or `isTank`.
- Produces: `M.UnitThreat(unit)` returns `nil` or `{percent = amount, tanking = tanking, state = state}`. `tanking` is `true`, `false`, or `nil`. `state` is `tanking`, `warning`, `attention`, or `normal`.

- [ ] **Step 1: Write the failing test**

Append this test to `tests/target_test.lua`:

```lua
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
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL `unit threat uses that member's role and the existing combat gate` because `UnitThreat` is nil. The process exits non-zero.

- [ ] **Step 3: Write the minimal implementation**

Add this function immediately after `M.Threat` in `ForeverUI/Modules/Target/Model.lua`. Leave `M.Threat` and `isTank` unchanged.

```lua
function M.UnitThreat(unit)
    if not canReadThreat() then return end
    local holdingTarget, status, amount = readThreat(unit)
    local tanking = R.Boolean(holdingTarget)
    local rank, percent = R.Number(status), R.Number(amount)
    if percent and percent < 0 then percent, amount = nil, nil end
    if tanking == nil and rank and rank >= 0 and rank <= 3 then tanking = rank >= 2 end
    if tanking == nil and not M.Present(amount) then return end

    local state = "normal"
    local tankRole = R.Call(UnitGroupRolesAssigned, unit) == "TANK"
    if tanking == true then
        state = tankRole and "tanking" or "warning"
    elseif (tanking == false and tankRole) or (percent and percent >= 90) then
        state = "warning"
    elseif (percent and percent >= 75) or rank == 1 then
        state = "attention"
    end
    return {percent = amount, tanking = tanking, state = state}
end
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `luajit tests/run.lua`

Expected: `257 tests, 0 failures`.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/Target/Model.lua tests/target_test.lua
git commit -m "$(cat <<'EOF'
feat: read one unit's threat against the current target

EOF
)"
```

---

### Task 2: Paint the percent on the party card

**Files:**
- Modify: `ForeverUI/Modules/Party/View.lua` (card text, `ApplySettings`, `Render`, `ShowPreview`)
- Modify: `ForeverUI/Modules/Party/Controller.lua` (register and forward the two threat events)
- Modify: `ForeverUI/Locales.lua` (after `PARTY_SHOW_CASTS`, around line 183)
- Modify: `ForeverUI/Core/Settings.lua` (`result.party.showThreat`, after `showCasts`)
- Modify: `ForeverUI/Core/Profiles.lua` (`party.showThreat` in `fields.party`)
- Modify: `ForeverUI/UI/Settings.lua` (checkbox immediately after `PARTY_SHOW_CASTS`)
- Test: `tests/party_test.lua` (record `SetTextColor`, extend the controller test, extend the cast-setting assertions, add one card test)

**Interfaces:**
- Consumes: `ns.TargetModel.UnitThreat(unit)` from Task 1. `paint` uses `data.percent`, `data.state`, and `ns.TargetModel.Present`.
- Produces: each card has `card.threat`, a font string with `partyThreat = true`, anchored `RIGHT` to `card.role` `LEFT` at `-4, 0`. `party.showThreat` defaults to `true`.

- [ ] **Step 1: Write the failing tests**

In `withPartyView`, add this method beside `SetText`:

```lua
SetTextColor = function(self, r, g, b) self.color = {r, g, b} end,
```

Add these stubs beside the other unit stubs. They read `state`, which already exists:

```lua
UnitAffectingCombat = function() return state.combat == true end,
UnitCanAttack = function() return state.attackable ~= false end,
UnitIsPlayer = function() return state.targetPlayer == true end,
UnitIsDead = function() return state.targetDead == true end,
UnitDetailedThreatSituation = function(unit)
    local row = state.threat and state.threat[unit]
    if not row then return end
    return row.tanking, row.status, row.scaled, 0, row.raw
end,
```

In the first party test, after the spell-cast registration asserts and while `live` exists, add:

```lua
assert(eventFrame.registered.UNIT_THREAT_LIST_UPDATE)
assert(eventFrame.registered.UNIT_THREAT_SITUATION_UPDATE)
eventFrame.OnEvent(eventFrame, "UNIT_THREAT_LIST_UPDATE", "target")
assert(live.event == "UNIT_THREAT_LIST_UPDATE" and live.unit == nil,
    "a target threat event refreshes every party card")
```

In the cast-setting assertions, add:

```lua
assert(ns.Settings.Load(nil).party.showThreat == true)
assert(ns.Settings.Load({party = {showThreat = false}}).party.showThreat == false)
assert(ns.Profiles.Fields.party.showThreat == true)
```

Append this test after `familyIcon` is defined:

```lua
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
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL the new card test because no `partyThreat` widget exists, and FAIL the controller asserts because the threat events are not registered. The process exits non-zero.

- [ ] **Step 3: Write the minimal implementation**

In `ForeverUI/Locales.lua`, immediately after the party-cast line:

```lua
en.PARTY_SHOW_THREAT="Show party threat";de.PARTY_SHOW_THREAT="Gruppenbedrohung einblenden"
```

In `ForeverUI/Core/Settings.lua`, after `showCasts`:

```lua
result.party.showThreat = boolean(party.showThreat, true)
```

In `ForeverUI/Core/Profiles.lua`, add `showThreat = true` to `fields.party`, after `showCasts`.

In `ForeverUI/UI/Settings.lua`, immediately after the `PARTY_SHOW_CASTS` checkbox:

```lua
addCheck(col, L.PARTY_SHOW_THREAT, function() return ns.db.party.showThreat end,
    function(value) ns.db.party.showThreat = value end)
```

In `ForeverUI/Modules/Party/Controller.lua`, add both events to the registered list next to `PLAYER_REGEN_ENABLED`. In `onEvent`, handle them in the same branch as `PLAYER_TARGET_CHANGED`, before a party-unit check can ignore `target`:

```lua
elseif event == "PLAYER_TARGET_CHANGED" or event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED"
    or event == "UNIT_THREAT_LIST_UPDATE" or event == "UNIT_THREAT_SITUATION_UPDATE"
    or event == "SPELLS_CHANGED" or event == "LEARNED_SPELL_IN_SKILL_LINE" then
    if live then live.Render(event) end
```

In `ForeverUI/Modules/Party/View.lua`, create the font string where `role` is created:

```lua
local threat = UI.Text(button, 11, T.teal)
threat:SetPoint("RIGHT", role, "LEFT", -4, 0)
threat:Hide()
threat.partyThreat = true
```

Store `threat = threat` on the card table.

Add the painter near `updateState`:

```lua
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

local function updateThreat(card)
    local data
    if threatEnabled and ns.TargetModel and ns.TargetModel.UnitThreat then
        data = ns.TargetModel.UnitThreat(card.unit)
    end
    paintThreat(card.threat, data)
end
```

Declare `local threatEnabled = true` next to `castsEnabled`. In `ApplySettings`, read `local nextThreat = config.showThreat ~= false`, include `threatEnabled == nextThreat` in the early return, and assign `threatEnabled = nextThreat` with the other flags.

In `Render`, for an existing unit, call `updateThreat(card)` when `not event or threatEvents[event]`. In the missing-unit branch, call `paintThreat(card.threat, nil)`.

In `ShowPreview`, after setting the role, paint card 2 only when the switch is on:

```lua
paintThreat(card.threat, threatEnabled and index == 2 and {percent = 92, state = "warning"} or nil)
```

Do not change card height, anchors of the role, or `TargetModel.Threat`.

- [ ] **Step 4: Run the tests to verify they pass**

Run: `luajit tests/run.lua`

Expected: `258 tests, 0 failures`.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/Party/View.lua ForeverUI/Modules/Party/Controller.lua ForeverUI/Locales.lua ForeverUI/Core/Settings.lua ForeverUI/Core/Profiles.lua ForeverUI/UI/Settings.lua tests/party_test.lua
git commit -m "$(cat <<'EOF'
feat: show each party member's threat beside the role

EOF
)"
```
