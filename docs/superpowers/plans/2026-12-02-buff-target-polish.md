# Buff Hint and Target Power Polish Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the Brilliance and Gift keybind names match the other ally buffs, size the party name to the icons actually shown, pick a greater blessing for the missing-blessing icon, and refresh the target resource bar when the target's power type changes.

**Architecture:** The four corrections stay inside the files that already own them. Locale strings change in `Locales.lua`. Party name anchors and the blessing icon spell are both chosen in `Party/View.lua`, but they are separate tasks because a reviewer can reject one without rejecting the other. The target controller registers one more unit event and routes it through the existing `refreshPower` path.

**Tech Stack:** WoW Forever 1.60.1, Lua 5.1, existing `tests/run.lua` suite (`luajit tests/run.lua`).

**Spec:** `docs/superpowers/specs/2026-12-02-buff-target-polish-design.md`

## Global Constraints

- Lua 5.1 only. No new addon dependencies.
- These four corrections only. Do not add druid forms, combo points, stealth, poisons, warrior shouts, party cast bars, party threat, party pets, or raid frames.
- `showMissingBuff` stays the only party-buff switch. The target resource bar has no switch.
- Binding IDs stay `MageBrilliance` and `DruidGift`.
- Party name and role Y positions stay as `layoutCard` sets them. Only the X position changes with the number of visible missing-buff icons.
- Zero visible icons use name X `-66` and role X `-11`. One icon uses `-83` and `-27`. Two icons use `-97` and `-41`. Three icons use `-111` and `-55`.
- Which blessing IDs cover a party member stays unchanged. Only the spell drawn on the blessing icon changes.
- Every family except blessing still uses the highest numeric spell ID the player knows.
- A missing spell texture still falls back to `T.icons.xp`. An open tooltip does not refresh when only a spell name changes.
- Protected target power values still pass through to the status bar. A nil power type or a non-positive numeric maximum still hides the bar.
- Do not commit `docs/superpowers/plans/2026-12-02-class-frame-consistency.md`. Commit only the files named in each task.

## File structure

- `ForeverUI/Locales.lua` owns the two binding labels. No other file reads those strings except the keybind list.
- `ForeverUI/Modules/Party/View.lua` owns icon placement, name and role anchors, and which spell a family icon shows.
- `ForeverUI/Modules/Target/Controller.lua` owns target unit events. `refreshPower` already draws the bar.
- `tests/format_test.lua` already loads both locales. `tests/party_test.lua` already builds a live party view. `tests/target_test.lua` already loads the target controller.

---

### Task 1: Ally wording on Brilliance and Gift

**Files:**
- Modify: `ForeverUI/Locales.lua:256-257`
- Test: `tests/format_test.lua`

**Interfaces:**
- Consumes: `ns.L` with German strings on the table and English strings on its `__index` metatable when `GetLocale` returns `deDE`.
- Produces: `BIND_ARCANE_BRILLIANCE` and `BIND_GIFT_OF_THE_WILD` in both languages. No later task reads them.

- [ ] **Step 1: Write the failing test**

Add this test at the end of `tests/format_test.lua`:

```lua
test("brilliance and gift bindings name the ally", function()
    local ns = {}
    withGlobals({GetLocale = function() return "deDE" end}, function()
        loadAddon("Locales.lua", ns)
    end)
    local english = getmetatable(ns.L).__index
    assert(english.BIND_ARCANE_BRILLIANCE == "Arcane Brilliance on an ally")
    assert(ns.L.BIND_ARCANE_BRILLIANCE == "Arkane Brillanz auf Verbündete")
    assert(english.BIND_GIFT_OF_THE_WILD == "Gift of the Wild on an ally")
    assert(ns.L.BIND_GIFT_OF_THE_WILD == "Gabe der Wildnis auf Verbündete")
end)
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL `brilliance and gift bindings name the ally` because the English string is still `Arcane Brilliance`. The suite ends with 1 failure.

- [ ] **Step 3: Write the minimal implementation**

In `ForeverUI/Locales.lua`, replace the two binding lines with:

```lua
en.BIND_ARCANE_BRILLIANCE = "Arcane Brilliance on an ally"; de.BIND_ARCANE_BRILLIANCE = "Arkane Brillanz auf Verbündete"
en.BIND_GIFT_OF_THE_WILD = "Gift of the Wild on an ally"; de.BIND_GIFT_OF_THE_WILD = "Gabe der Wildnis auf Verbündete"
```

- [ ] **Step 4: Run the test to verify it passes**

Run: `luajit tests/run.lua`

Expected: `0 failures`.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Locales.lua tests/format_test.lua
git commit -m "fix: name brilliance and gift as ally bindings"
```

---

### Task 2: Party name width follows visible icons

**Files:**
- Modify: `ForeverUI/Modules/Party/View.lua:244-263` and `showMissingBuffs` around line 405
- Test: `tests/party_test.lua`

**Interfaces:**
- Consumes: `card.name`, `card.role`, `card.buffIcons`, `card.iconY`, and `iconStep` (14). `layoutCard` sets `card.iconY = nameY - 1` before icons are placed. `showMissingBuffs` already shows or hides each icon and then calls `placeBuffIcons`.
- Produces: after `showMissingBuffs`, the name `TOPRIGHT` X is `-66`, `-83`, `-97`, or `-111` for 0, 1, 2, or 3 shown icons. The role X is `-11`, `-27`, `-41`, or `-55`. Y stays `card.iconY + 1` for the name and `card.iconY - 1` for the role.

- [ ] **Step 1: Write the failing test**

Add this test at the end of `tests/party_test.lua`:

```lua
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
    end)
end)
```

`familyIcon` is already defined above this test. `withPartyView` uses `GetLocale` `enUS`, so the role text is `Healer`.

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL `party names keep their width until a missing buff icon is shown` with `no icon should leave the name at the normal inset`. The hint-on layout still anchors the name at `-111` before any icon is shown.

- [ ] **Step 3: Write the minimal implementation**

In `layoutCard`, replace the two right-edge anchors so an unrendered card does not reserve icon space. Leave the `showMissingBuff` parameter in the signature; `ApplySettings` still passes it.

```lua
    card.name:SetPoint("TOPRIGHT", -66, nameY)
    card.role:SetPoint("TOPRIGHT", -11, nameY - 2)
```

Add this function next to `placeBuffIcons`:

```lua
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
    local nameY = card.iconY + 1
    card.name:SetPoint("TOPRIGHT", nameX, nameY)
    card.role:SetPoint("TOPRIGHT", roleX, nameY - 2)
end
```

Call it at the end of `showMissingBuffs`, after `placeBuffIcons(card)`:

```lua
    placeBuffIcons(card)
    placeIdentity(card)
    if changed and GameTooltip and GameTooltip:IsOwned(card.button) then showUnitTooltip(card) end
```

- [ ] **Step 4: Run the test to verify it passes**

Run: `luajit tests/run.lua`

Expected: `0 failures`.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/Party/View.lua tests/party_test.lua
git commit -m "fix: size the party name to the missing buff icons"
```

---

### Task 3: Greater blessing icon

**Files:**
- Modify: `ForeverUI/Modules/Party/View.lua` (`learnedFamilies`)
- Test: `tests/party_test.lua`

**Interfaces:**
- Consumes: `familySpells("blessing")`, which already unions `groupRanks.blessing` (`25895`) with the paladin lines for might, wisdom, kings, salvation, and their greater ranks. `R.SpellKnown` is `IsPlayerSpell`. `GetSpellTexture` in the party harness returns the spell ID, and `showMissingBuffs` stores that on `icon.texture`.
- Produces: the blessing entry's `texture` and `spellName` come from the spell chosen below. The `ids` set used to decide whether a member is already buffed stays the full union.

- [ ] **Step 1: Write the failing test**

Add this test at the end of `tests/party_test.lua`:

```lua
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
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL `the missing blessing icon prefers a greater blessing over a higher normal rank` with `Greater Might wins over the higher normal Might rank`. The current choice is spell `48932` because it is the larger ID.

- [ ] **Step 3: Write the minimal implementation**

Add this table next to `blessingKeys` in `ForeverUI/Modules/Party/View.lua`. The lists are rank order. The last known ID in a line is that line's icon. The first line that contains a known spell wins.

```lua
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
```

Add this function next to `familySpells`:

```lua
local function knownBlessing(ids)
    for _, line in ipairs(blessingLines) do
        local known
        for _, id in ipairs(line) do
            if ids[id] and R.SpellKnown(id) then known = id end
        end
        if known then return known end
    end
end
```

In `learnedFamilies`, keep building `ids` and the numeric `best` for every family. After that inner loop, replace the blessing choice:

```lua
        if family == "blessing" then best = knownBlessing(ids) end
        if best then
```

Do not remove IDs from `ids`. Fortitude, Spirit, Shadow, Intellect, and Mark still use the numeric `best`.

- [ ] **Step 4: Run the test to verify it passes**

Run: `luajit tests/run.lua`

Expected: `0 failures`.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/Party/View.lua tests/party_test.lua
git commit -m "fix: prefer a greater blessing on the party icon"
```

---

### Task 4: Target power type changes

**Files:**
- Modify: `ForeverUI/Modules/Target/Controller.lua:165` and the unit-event list around line 220
- Test: `tests/target_test.lua`

**Interfaces:**
- Consumes: `refreshPower`, which calls `view.Power(M.Value(UnitPower, "target"), M.Value(UnitPowerMax, "target"), targetPowerType())`. `targetPowerType` returns the string token from `UnitPowerType` when that token is readable.
- Produces: `UNIT_DISPLAYPOWER` registered for `"target"`, handled by the same branch as `UNIT_POWER_UPDATE` and `UNIT_MAXPOWER`.

- [ ] **Step 1: Write the failing test**

Add this test at the end of `tests/target_test.lua`:

```lua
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
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL `a target power type change refreshes the resource bar` with `the target power type event should be registered`.

- [ ] **Step 3: Write the minimal implementation**

In `onEvent`, add the new event to the existing power branch:

```lua
        elseif event == "UNIT_POWER_UPDATE" or event == "UNIT_MAXPOWER" or event == "UNIT_DISPLAYPOWER" then
            refreshPower()
```

In `Target.Init`, add the event to the unit-event list:

```lua
    for _, event in ipairs({"UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_LEVEL", "UNIT_PORTRAIT_UPDATE", "UNIT_TARGET",
        "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER"}) do
        events:RegisterUnitEvent(event, "target")
    end
```

Do not change `view.Power`, the power colors, or the hide rules.

- [ ] **Step 4: Run the test to verify it passes**

Run: `luajit tests/run.lua`

Expected: `0 failures`.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/Target/Controller.lua tests/target_test.lua
git commit -m "fix: refresh target power when the power type changes"
```
