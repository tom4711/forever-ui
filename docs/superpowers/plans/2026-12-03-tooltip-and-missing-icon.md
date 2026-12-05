# Party Tooltip And Empty Spell Icons Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refresh an open party-card tooltip when a missing buff's readable name changes, and leave a missing spell, item, aura, or cast texture empty instead of showing icon `134400`.

**Architecture:** No new module. `showMissingBuffs` treats a readable name change like a visibility change and rebuilds the tooltip only when that card already owns it. Spell, item, aura, and cast call sites pass `nil` where they passed `T.icons.xp` or `134400`. `SetTexture(nil)` clears the texture. Portrait paths keep `134400`. `Widgets.lua` and `Theme.lua` stay as they are.

**Tech Stack:** Lua 5.1 / LuaJIT, WoW Forever addon, tests via `luajit tests/run.lua`.

## Global Constraints

- An open party-card tooltip takes the new name of a missing buff even when its icon stays shown. The same name does not rebuild the tooltip.
- The stored name is `entry.spellName` or `false`. `spellName` still returns only a non-empty string or `nil`. Compare those stored values. Do not compare secret API values. Do not change `spellName`.
- The first paint may mark the card changed because the stored name starts empty. Nothing happens unless the tooltip is already owned by that card.
- A missing texture on a class button, a party or target aura, a missing party buff, or a party or target cast is `nil`. The control stays. A present texture is still applied. An unreadable texture still falls through the existing `pcall` and then clears with `nil`.
- `Theme.icons.xp` stays `134400`. `Widgets.lua` stays `icon:SetTexture(texture or fallbackIcon)`.
- The live player portrait without `SetPortraitTexture` and without its own texture stays `T.icons.xp`. The player preview stays on the hunter icon. The target portrait without `SetPortraitTexture` stays `unknownIcon`.
- Leave the player cast bar's `136243`, the hunter icons, and every other tooltip alone.
- Out of scope: party threat, party pets, and real raid frames.

---

### Task 1: Refresh the party tooltip when the buff name changes

**Files:**
- Modify: `ForeverUI/Modules/Party/View.lua` (`showMissingBuffs`, around lines 512-527)
- Test: `tests/party_test.lua` (append after the missing-buff family test that ends near line 419)

**Interfaces:**
- Consumes: `showUnitTooltip(card)` rebuilds `GameTooltip` for `card.button`. `spellName(id)` returns a non-empty string or `nil`. `icon.spellName` is that string or `false`.
- Produces: `showMissingBuffs` sets `changed` when the readable name differs from `icon.spellName` or the icon's visibility changes. An owned tooltip is rebuilt only then.

- [ ] **Step 1: Write the failing test**

Append this test to `tests/party_test.lua` after `familyIcon` is defined:

```lua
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
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL `an open party tooltip follows a missing buff name while its icon stays shown` with `a changed buff name rebuilds the open tooltip once`. The process exits non-zero.

- [ ] **Step 3: Write the minimal implementation**

In `showMissingBuffs`, replace the visibility check and the `spellName` assignment with:

```lua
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
```

Leave `spellName`, `showUnitTooltip`, and the texture fallback alone in this task.

- [ ] **Step 4: Run the tests to verify they pass**

Run: `luajit tests/run.lua`

Expected: `251 tests, 0 failures`.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/Party/View.lua tests/party_test.lua
git commit -m "$(cat <<'EOF'
fix: refresh an open party tooltip when only the buff name changes

EOF
)"
```

---

### Task 2: Leave a missing spell icon empty

**Files:**
- Modify: `ForeverUI/Modules/Party/View.lua` (`setDisplay` aura call near line 139, `spellTexture` near line 422, `paintCast` near line 539)
- Modify: `ForeverUI/Modules/ClassSupport.lua` (the `CreateClassAction` call near line 234)
- Modify: `ForeverUI/Modules/Paladin/View.lua` (the four `CreateClassAction` fallback arguments near lines 20, 26, 29, and 35)
- Modify: `ForeverUI/Modules/Warlock/View.lua` (the three `CreateClassAction` fallback arguments near lines 27, 32, and 39)
- Modify: `ForeverUI/Modules/Priest/View.lua` (the icon `SetTexture` near line 91)
- Modify: `ForeverUI/Modules/Player/View.lua` (the buff `SetTexture` near line 380; leave the portrait line near 446)
- Modify: `ForeverUI/Modules/Totems.lua` (the fallback expression near lines 98-99)
- Modify: `ForeverUI/Modules/Target/View.lua` (`setAura` near line 176 and `view.Cast` near line 501; leave `unknownIcon` and the portrait line near 419)
- Test: `tests/party_test.lua` (the cast assertion near line 597, plus two appended tests)
- Test: `tests/class_views_test.lua` (append after `withClass`)
- Test: `tests/target_test.lua` (append a test that uses `withTargetAuraView`)
- Test: `tests/player_castbar_test.lua` (append a portrait and buff test)

**Interfaces:**
- Consumes: `UI.CreateClassAction(parent, entry, preview, fallbackIcon, title, hint)` already calls `icon:SetTexture(texture or fallbackIcon)`. `setDisplay` and `setValue` call the setter with the fallback when the value is missing or the setter throws. `spellTexture(id)` in `Party/View.lua` is the missing-buff texture.
- Produces: those fallbacks are `nil` for spell, item, aura, and cast icons. `Party/View.lua` `spellTexture` returns the API result without `T.icons.xp`. Portraits are unchanged.

- [ ] **Step 1: Write the failing tests**

In `tests/party_test.lua`, change the `GetSpellTexture` stub inside `withPartyView` from `function(id) return id end` to:

```lua
GetSpellTexture = function(id)
    if state.hideSpellTexture then return nil end
    return id
end,
```

In the party cast test, replace:

```lua
assert(icon.texture == 134400, "a missing icon keeps the existing fallback")
```

with:

```lua
assert(icon.texture == nil, "a missing cast icon stays empty")
```

Append these two tests after `familyIcon` is defined:

```lua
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
        state.auras = {{spellId = 1}}
        live.Render("UNIT_AURA", "party1")
        for _, widget in ipairs(widgets) do
            assert(widget.texture ~= 134400, "a party aura without an icon stays empty")
        end
    end)
end)
```

Append this test to `tests/class_views_test.lua` after the shared `withClass` helper:

```lua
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
```

Append this test to `tests/target_test.lua` after `withTargetAuraView` is defined:

```lua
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
```

Append this test to `tests/player_castbar_test.lua`:

```lua
test("the player portrait keeps its fallback and a buff without an icon stays empty", function()
    local widgets = {}
    local function widget(parent)
        local frame = {parent = parent, children = {}, shown = true}
        widgets[#widgets + 1] = frame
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
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `luajit tests/run.lua`

Expected: FAIL with `a missing cast icon stays empty`, `a missing buff texture stays empty`, `a party aura without an icon stays empty`, `a class action without a texture stays empty`, `a target aura without an icon stays empty`, and `only the live portrait keeps the question mark`. The process exits non-zero.

- [ ] **Step 3: Write the minimal implementation**

In `ForeverUI/Modules/Party/View.lua`, pass `nil` into the aura display:

```lua
setDisplay(button.icon, button.icon.SetTexture, aura.icon, nil)
```

Return the spell texture without the question mark:

```lua
local function spellTexture(id)
    return R.Call(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture, id)
end
```

Pass `nil` into the cast display:

```lua
setDisplay(card.castIcon, card.castIcon.SetTexture, cast.icon, nil)
```

In `ForeverUI/Modules/ClassSupport.lua`, pass `nil` as the fallback:

```lua
local button = UI.CreateClassAction(parent, entry, preview, nil, L[class.label], hint)
```

In `ForeverUI/Modules/Paladin/View.lua`, pass `nil` from every `CreateClassAction` call. That includes the weapon-set call that currently passes `T.icons.settings` and the judgement, blessing, aura, and friendly calls that currently pass `T.icons.xp`. Leave every other argument in place.

In `ForeverUI/Modules/Warlock/View.lua`, pass `nil` from `makeFriendly`, `summonButton`, and `quickButton`. Those calls currently pass `T.icons.xp` or `T.icons.pet`. Leave every other argument in place.

In `ForeverUI/Modules/Priest/View.lua`:

```lua
button.icon:SetTexture(spellTexture(entry.spellID))
```

In `ForeverUI/Modules/Player/View.lua`, change only the buff line:

```lua
button.icon:SetTexture(entry.icon or spellTexture(entry.spellID))
```

Leave this portrait line unchanged:

```lua
portrait.icon:SetTexture(data.portrait or (readOnly and T.icons.hunter) or T.icons.xp)
```

In `ForeverUI/Modules/Totems.lua`:

```lua
local fallback = R.Call(C_Spell and C_Spell.GetSpellTexture, element.spell)
    or R.Call(GetSpellTexture, element.spell)
```

In `ForeverUI/Modules/Target/View.lua`, keep `local unknownIcon = 134400` and the portrait `SetTexture`. Change the aura and cast fallbacks:

```lua
setValue(button.icon, button.icon.SetTexture, aura.icon, nil)
```

```lua
setValue(castIcon, castIcon.SetTexture, cast.icon, nil)
```

Do not edit `Widgets.lua`, `Theme.lua`, `CastBar.lua`, or the hunter views.

- [ ] **Step 4: Run the tests to verify they pass**

Run: `luajit tests/run.lua`

Expected: `256 tests, 0 failures`.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/Party/View.lua ForeverUI/Modules/ClassSupport.lua ForeverUI/Modules/Paladin/View.lua ForeverUI/Modules/Warlock/View.lua ForeverUI/Modules/Priest/View.lua ForeverUI/Modules/Player/View.lua ForeverUI/Modules/Totems.lua ForeverUI/Modules/Target/View.lua tests/party_test.lua tests/class_views_test.lua tests/target_test.lua tests/player_castbar_test.lua
git commit -m "$(cat <<'EOF'
fix: leave a missing spell icon empty

EOF
)"
```
