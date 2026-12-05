# Class and Frame Consistency Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the missing Brilliance, Gift, and Rebirth buttons, mark each missing buff family on its own, and show a resource bar on the target frame.

**Architecture:** Brilliance and Gift reuse the existing friendly-macro buttons in `ClassSupport`. Rebirth is a normal target spell in a new druid `supportGroup`. The party view checks each buff family separately and draws one icon per missing family. The target view gains an 8-pixel resource bar and the panel grows by 12 pixels.

**Tech Stack:** WoW Forever 1.60.1, Lua 5.1, existing `tests/run.lua` suite (`luajit tests/run.lua`).

**Spec:** `docs/superpowers/specs/2026-12-02-class-frame-consistency-design.md`

## Global Constraints

- Lua 5.1 only. No new addon dependencies.
- Reagent warnings stay unchanged.
- `showMissingBuff` stays the only party-buff switch. The target resource bar has no switch.
- Dead, disconnected, and invisible party members stay unmarked.
- Brilliance and Gift are friendly macros of the highest known rank. Rebirth is a spell on the current target, ranks `20484`, `20739`, `20742`, `20747`, `20748`, with no friendly macro.
- The target panel grows from 85 to 97 pixels. The resource bar is 8 pixels high with a 4-pixel gap, and the target-of-target row moves down 12 pixels.
- Mana-only families are Intellect and Divine Spirit. They apply to HUNTER, PALADIN, SHAMAN, MAGE, WARLOCK, PRIEST, and DRUID. An unreadable class skips them.
- Do not add forms, combo points, stealth, poisons, warrior shouts, party cast bars, party threat, party pets, or raid frames.

---

### Task 1: Brilliance, Gift, and Rebirth buttons

**Files:**
- Modify: `ForeverUI/Modules/ClassSupport.lua`
- Modify: `ForeverUI/Core/Bindings.lua`
- Modify: `ForeverUI/Core/Settings.lua`
- Modify: `ForeverUI/Core/Profiles.lua`
- Modify: `ForeverUI/UI/Settings.lua`
- Modify: `ForeverUI/Locales.lua`
- Test: `tests/class_views_test.lua`

**Interfaces:**
- Consumes: `ns.FriendlyBuffs.Entry(bindingID, spellID, preview)` and `UI.CreateClassAction`.
- Produces: mage buff spell `friendlyBinding = "MageBrilliance"`; druid buff spell `friendlyBinding = "DruidGift"`; druid group `supportGroup` with spell key `rebirth` and no `friendlyBinding` or `unit`. `ns.db.druid.supportGroup` is an action group at `{x = 166, y = -39}`.

- [ ] **Step 1: Write the failing test**

Append to `tests/class_views_test.lua`. The harness and `findSpell` already exist at the top of that file. `GetSpellInfo` in this harness returns `"Spell " .. id`.

```lua
test("brilliance and gift are friendly macros and rebirth targets the current unit", function()
    local classToken, known = "MAGE", {[23028] = true, [27126] = true}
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
        local root = frames[1]
        local brilliance = assert(findSpell(frames, root, 27126), "highest known brilliance rank")
        assert(brilliance.attributes.type1 == "macro")
        assert(brilliance.attributes.macrotext1:find("Spell 27126", 1, true))
        assert(brilliance.attributes.macrotext1:find("[@mouseover,help,nodead]", 1, true))
        assert(ns.db.druid.supportGroup and ns.db.druid.supportGroup.position.x == 166)

        classToken, known = "DRUID", {[21849] = true, [21850] = true, [20748] = true, [20484] = true}
        frames = {}
        -- Re-init requires a fresh addon load because ClassSupport.Init returns after the first class.
    end)
end)
```

Split the druid half into the same test by loading the addon again after changing `classToken`. Do not call `Init` twice in one namespace. Use a second `withGlobals` body that copies the loader above with `classToken = "DRUID"` and these assertions:

```lua
local gift = assert(findSpell(frames, root, 21850), "highest known gift rank")
assert(gift.attributes.type1 == "macro")
assert(gift.attributes.macrotext1:find("Spell 21850", 1, true))
local rebirth = assert(findSpell(frames, root, 20748), "highest known rebirth rank")
assert(rebirth.attributes.type1 == "spell" and rebirth.attributes.spell == 20748)
assert(rebirth.attributes.macrotext1 == nil and rebirth.attributes.unit == nil)
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL because no frame has spell `27126`.

- [ ] **Step 3: Add the buttons, bindings, settings, and copy**

In `ForeverUI/Modules/ClassSupport.lua`, add this spell to the mage `buffGroup` after the intellect entry. Ranks stay ascending so the existing reverse scan keeps the highest known rank:

```lua
{friendlyBinding = "MageBrilliance", ranks = {23028, 27126, 27127, 42995, 43002}},
```

Add Gift to the druid `buffGroup` after Mark, and add a second group:

```lua
DRUID = {module = "druid", label = "DRUID", groups = {
    {key = "buffGroup", label = "FRIENDLY_BUFFS", spells = {
        {friendlyBinding = "DruidMark", ranks = groupBuffRanks.DRUID},
        {friendlyBinding = "DruidGift", ranks = {21849, 21850, 26990, 26991, 48469, 48470}},
        {friendlyBinding = "DruidThorns", ranks = {467, 782, 1075, 8914, 9756, 9910}},
    }},
    {key = "supportGroup", label = "DRUID_REBIRTH", spells = {
        {key = "rebirth", ranks = {20484, 20739, 20742, 20747, 20748}},
    }},
}},
```

In `ForeverUI/Core/Bindings.lua`, add to the `MAGE` catalog `{"MageBrilliance", "BIND_ARCANE_BRILLIANCE"}` and to the `DRUID` catalog `{"DruidGift", "BIND_GIFT_OF_THE_WILD"}`.

In `ForeverUI/Core/Settings.lua`, after `result.druid.buffGroup = ...`, add:

```lua
result.druid.supportGroup = actionGroup(druid.supportGroup, 166, -39)
```

In `ForeverUI/Core/Profiles.lua`, change the druid layout to `classLayout("buffGroup", "supportGroup")`.

In `ForeverUI/UI/Settings.lua`, replace the empty druid option:

```lua
DRUID = {enable = "ENABLE_DRUID", groups = {
    {"buffGroup", "SHOW_FRIENDLY_BUFFS"},
    {"supportGroup", "SHOW_DRUID_REBIRTH"},
}},
```

In the reset loop around the class group keys, add `"supportGroup"` to the list that already contains `"buffGroup"`.

In `ForeverUI/Locales.lua`, replace the druid enable line and add the new strings next to the other `en.` / `de.` pairs:

```lua
en.ENABLE_DRUID = "Show Druid module"; de.ENABLE_DRUID = "Druiden-Anzeige einblenden"
en.SHOW_DRUID_REBIRTH = "Show Rebirth"; de.SHOW_DRUID_REBIRTH = "Wiedergeburt einblenden"
en.DRUID_REBIRTH = "Rebirth"; de.DRUID_REBIRTH = "Wiedergeburt"
en.BIND_ARCANE_BRILLIANCE = "Arcane Brilliance"; de.BIND_ARCANE_BRILLIANCE = "Arkane Brillanz"
en.BIND_GIFT_OF_THE_WILD = "Gift of the Wild"; de.BIND_GIFT_OF_THE_WILD = "Gabe der Wildnis"
```

- [ ] **Step 4: Run the suite**

Run: `luajit tests/run.lua`

Expected: the new test passes, and the profile-coverage test still passes. `0 failures`.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/ClassSupport.lua ForeverUI/Core/Bindings.lua ForeverUI/Core/Settings.lua \
  ForeverUI/Core/Profiles.lua ForeverUI/UI/Settings.lua ForeverUI/Locales.lua tests/class_views_test.lua
git commit -m "$(cat <<'EOF'
feat: add brilliance, gift, and rebirth buttons

The reagent warnings already watched these spells, and the class bars had no way to cast them.
EOF
)"
```

---

### Task 2: One party icon per missing buff family

**Files:**
- Modify: `ForeverUI/Modules/Party/View.lua`
- Test: `tests/party_test.lua`

**Interfaces:**
- Consumes: `ns.PriestModel.SpellActions`, `ns.PaladinModel.SpellGroups`, `ns.ClassSupport.GroupBuffRanks(classToken)`.
- Produces: up to three shown icon widgets on each party card. Each shown icon has `family` set to `fortitude`, `spirit`, `shadow`, `intellect`, `mark`, or `blessing`, and `texture` set to the highest known spell id of that family. Hidden when that family is present, not learned, or not applicable.

- [ ] **Step 1: Write the failing tests**

In `tests/party_test.lua`, change the `UnitClass` stub inside `withPartyView` so a party member can differ from the player:

```lua
UnitClass = function(unit)
    if unit and unit ~= "player" then return "Member", state.memberClass or state.class or "PRIEST" end
    return "Priest", state.class or "PRIEST"
end,
IsPlayerSpell = function(id)
    if type(state.learned) == "table" then return state.learned[id] == true end
    return id == state.learned
end,
GetSpellTexture = function(id) return id end,
GetSpellInfo = function(id) return state.spellNames and state.spellNames[id] or nil end,
```

Update the two existing tests that search for `widget.text == "•"`. Search instead for `widget.family == "fortitude"` on the priest card. Keep the generic tooltip assertion in the hover test: it still expects `PARTY_MISSING_BUFF` when `GetSpellInfo` returns nil. Keep the secret, error, invisible, and missing-unit cases on that same icon.

Add this test after `party buff hints accept equivalent party-cast ranks`:

```lua
local function familyIcon(widgets, card, key)
    for _, widget in ipairs(widgets) do
        if widget.parent == card and widget.family == key then return widget end
    end
end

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
        assert(tooltip.lines and tooltip.lines[#tooltip.lines] == "Shadow Protection")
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
```

Change the tooltip stub in `withPartyView` so `AddLine` appends to `self.lines` and still sets `self.line` to the latest line. `Hide` clears both.

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL because no widget has `family == "spirit"`.

- [ ] **Step 3: Replace the single dot with family icons**

In `ForeverUI/Modules/Party/View.lua`, delete the single `missingBuff` text dot and the one-set `learnedGroupBuffs` / `confirmedMissingBuff` pair. Build an ordered family list:

```lua
local manaClasses = {HUNTER = true, PALADIN = true, SHAMAN = true, MAGE = true,
    WARLOCK = true, PRIEST = true, DRUID = true}
local familyOrder = {"fortitude", "spirit", "shadow", "intellect", "mark", "blessing"}
```

Resolve spell lists from the models already loaded by the party view:

- `fortitude`: priest action `fortitude`, plus prayers `21562, 21564, 25392, 48161, 48162`. Everyone.
- `spirit`: priest action `divineSpirit`, plus prayers `27681, 32999, 48073, 48074`. Mana only.
- `shadow`: priest action `shadowProtection`, plus prayers `27683, 39374, 48169, 48170`. Everyone.
- `intellect`: `ClassSupport.GroupBuffRanks("MAGE")`, plus `23028, 27126, 27127, 42995, 43002`. Mana only.
- `mark`: `ClassSupport.GroupBuffRanks("DRUID")`, plus `21849, 21850, 26990, 26991, 48469, 48470`. Everyone. Do not include Thorns.
- `blessing`: every `PaladinModel.SpellGroups` entry whose key is `might`, `greaterMight`, `wisdom`, `greaterWisdom`, `kings`, `greaterKings`, or `salvation`, plus `25895`. One family, any id satisfies it.

A family is learned when `IsPlayerSpell` accepts any of its ids. Its icon and tooltip name come from the highest known id, using `GetSpellTexture` and `GetSpellInfo`.

On each card, create six hidden icon frames in `familyOrder`, each 12 by 12, anchored from `TOPRIGHT` with an 14-pixel step. Set `icon.family`. Show an icon only when `showMissingBuff` is on, the player knows the family, the member is connected, visible, and alive, the aura scan is readable, and no aura id belongs to that family. Skip a mana-only family when `UnitClass(member)` is readable and not in `manaClasses`, and when the class token is unreadable.

The card tooltip adds one line per shown icon's spell name. If a shown icon has no name, add `L.PARTY_MISSING_BUFF` once.

Keep the old early exits: a secret aura scan, an aura error, or an unreadable aura id hides every icon.

- [ ] **Step 4: Run the suite**

Run: `luajit tests/run.lua`

Expected: the new family test and the updated fortitude tests pass. `0 failures`.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/Party/View.lua tests/party_test.lua
git commit -m "$(cat <<'EOF'
feat: mark each missing buff family on party frames

A single dot treated any one buff as enough, so Fortitude hid a missing Divine Spirit.
EOF
)"
```

---

### Task 3: Target resource bar

**Files:**
- Modify: `ForeverUI/Modules/Target/View.lua`
- Modify: `ForeverUI/Modules/Target/Controller.lua`
- Test: `tests/target_test.lua`

**Interfaces:**
- Consumes: `view.Health(current, maximum, hostile)`.
- Produces: `view.Power(current, maximum, powerType)`. `powerType` is `"MANA"`, `"RAGE"`, `"ENERGY"`, `"FOCUS"`, or nil. The bar hides when the type is nil or the maximum is not a positive number. The panel height is 97.

- [ ] **Step 1: Write the failing test**

Append to `tests/target_test.lua`. `withTargetAuraView` already creates the view and collects widgets.

```lua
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
```

`view.Power` must mark the status bar with `powerBar = true` so the test can tell it from the health bar. Rage without `PowerBarColor` uses `{0.82, 0.23, 0.2}` from the player frame. Mana without `PowerBarColor` uses `T.teal`.

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL because `view.Power` is nil.

- [ ] **Step 3: Draw the bar and refresh it from the target**

In `ForeverUI/Modules/Target/View.lua`, change `panelHeight` from `85` to `97`. Move the destination row from `y = -61` to `y = -73`.

Between the health track and the destination row, add a track and status bar at `TOPLEFT 67, -59` and `TOPRIGHT -12, -59`, height 8. Set `powerBar.powerBar = true`. Add:

```lua
local powerFallback = {RAGE = {0.82, 0.23, 0.2}, ENERGY = {0.93, 0.76, 0.22}, FOCUS = {0.93, 0.76, 0.22}}
function view.Power(current, maximum, powerType)
    local numericMax = R.Number(maximum)
    local show = powerType ~= nil and numericMax ~= nil and numericMax > 0
    powerBar:SetShown(show)
    powerTrack:SetShown(show)
    if not show then return end
    local color = PowerBarColor and PowerBarColor[powerType]
    if color then powerBar:SetStatusBarColor(color.r, color.g, color.b)
    else powerBar:SetStatusBarColor(unpack(powerFallback[powerType] or T.teal)) end
    powerBar:SetMinMaxValues(0, maximum)
    powerBar:SetValue(R.Number(current) or 0)
end
```

`setHealth` always writes a label, so do not call it. In `withTargetAuraView`, record the range the bar sets:

```lua
SetMinMaxValues = function(self, minValue, maxValue) self.min, self.max = minValue, maxValue end,
```

Call `view.Power(80, 100, "MANA")` from `view.ShowPreview`.

In `ForeverUI/Modules/Target/Controller.lua`, read the token the same way the player frame does:

```lua
local powerTokens = {[0] = "MANA", [1] = "RAGE", [2] = "FOCUS", [3] = "ENERGY"}
local function targetPowerType()
    if type(UnitPowerType) ~= "function" then return nil end
    local ok, id, token = pcall(UnitPowerType, "target")
    if not ok then return nil end
    if type(token) == "string" and token ~= "" and not (issecretvalue and issecretvalue(token)) then
        return token
    end
    return powerTokens[R.Number(id)]
end
local function refreshPower()
    view.Power(M.Value(UnitPower, "target"), M.Value(UnitPowerMax, "target"), targetPowerType())
end
```

Call `refreshPower()` from `refreshTarget` next to `refreshHealth()`. When there is no target, call `view.Power(nil, nil, nil)`.

Register unit events `UNIT_POWER_UPDATE` and `UNIT_MAXPOWER` for `"target"`. In `onEvent`, route both to `refreshPower()`.

- [ ] **Step 4: Run the suite**

Run: `luajit tests/run.lua`

Expected: `0 failures`.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/Target/View.lua ForeverUI/Modules/Target/Controller.lua tests/target_test.lua
git commit -m "$(cat <<'EOF'
feat: show the target's mana, rage, energy, or focus

The player and party frames already showed resources, and the target frame only showed health.
EOF
)"
```
