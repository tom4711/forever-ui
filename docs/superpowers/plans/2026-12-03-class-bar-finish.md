# Class Bar Finish Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add Demoralizing, Challenging, and Intimidating Shout to the warrior shout group, and let a poison button coat the off-hand on right-click while each poison family keeps a main-hand keybind.

**Architecture:** No new module. The three shouts are further `shoutGroup` spells, self casts, highest known rank, same switch and position. Poison entries gain `bindingID` and `macro2`. `UI.CreateClassAction` writes `macro2` as `type2` / `macrotext2` and registers `RightButtonUp` only when `macro2` is set. Existing keybinds already click `LeftButton`, which stays `macrotext1` and slot 16.

**Tech Stack:** Lua 5.1 / LuaJIT, WoW Forever addon, tests via `luajit tests/run.lua`.

## Global Constraints

- The three shouts stay on the existing `shoutGroup`. Position, switch, and title stay. Order after Battle Shout and Commanding Shout is Demoralizing Shout, Challenging Shout, Intimidating Shout.
- Each shout casts on the player, has no macro, and has no outline. The button is the highest known rank. `SPELLS_CHANGED` stays the only shout event.
- Demoralizing Shout ranks, ascending: `1160`, `6190`, `11554`, `11555`, `11556`, `25202`, `25203`, `47437`. Binding `WarriorDemoralizingShout`. Texts "Demoralisierender Ruf" and "Demoralizing Shout".
- Challenging Shout is `1161`. Binding `WarriorChallengingShout`. Texts "Herausfordernder Ruf" and "Challenging Shout".
- Intimidating Shout is `5246`. Binding `WarriorIntimidatingShout`. Texts "Drohruf" and "Intimidating Shout".
- Knowing `11556` and `47437` selects `47437`. Knowing only `1160` selects `1160`. An unknown rank produces no button.
- One poison button per family. Left click and the key stay `/use item:<id>` then `/use 16`. Right click is a second macro, `/use item:<id>` then `/use 17`.
- Only poison buttons register `RightButtonUp` in addition to `LeftButtonDown` and `LeftButtonUp`. Other class buttons stay on the left click.
- The key uses the existing button name and fires `LeftButton`. Each family has a binding even while its item is absent. With no bag item there is no button, so the key hits nothing until `BAG_UPDATE` builds the button.
- Bindings: `RogueInstantPoison` "Sofort wirkendes Gift" / "Instant Poison"; `RogueDeadlyPoison` "Tödliches Gift" / "Deadly Poison"; `RogueWoundPoison` "Wundgift" / "Wound Poison"; `RogueAnestheticPoison` "Betäubungsgift" / "Anesthetic Poison"; `RogueCripplingPoison` "Verkrüppelndes Gift" / "Crippling Poison"; `RogueMindNumbingPoison` "Gedankenbenebelndes Gift" / "Mind-numbing Poison".
- Poison hover text is "Linksklick Haupthand, Rechtsklick Schildhand." and "Left-click main hand, right-click off-hand." The outline still lights from return 4 or return 8 of `GetWeaponEnchantInfo`. An unreadable return lights nothing. Preview sets no secure attributes.
- Out of scope: party threat, party pets, real raid frames, a tooltip refresh when only the spell name changes, and replacing icon `134400`.

---

### Task 1: Add the three warrior shouts

**Files:**
- Modify: `ForeverUI/Modules/ClassSupport.lua` (`shoutGroup` spells, around lines 98-103)
- Modify: `ForeverUI/Core/Bindings.lua` (WARRIOR catalog, around lines 65-73)
- Modify: `ForeverUI/Locales.lua` (after `BIND_COMMANDING_SHOUT`, around line 319)
- Test: `tests/class_views_test.lua` (widget clicks, and the warrior shout test around lines 494-515)

**Interfaces:**
- Consumes: `actions()` walks `spell.ranks` from the end and emits `{key, spellID, bindingID, unit = "player"}` when `spell.self` is set. `ns.Bindings.Actions()` lists catalog pairs `{id, localeKey}`.
- Produces: shout buttons for keys `demoralizing`, `challenging`, and `intimidating`. `widget.clicks` is the list passed to `RegisterForClicks`.

- [ ] **Step 1: Write the failing test**

In `tests/class_views_test.lua`, remove `"RegisterForClicks"` from the noop name list and add this method next to `SetAttribute`:

```lua
function methods:RegisterForClicks(...) self.clicks = {...} end
```

Replace the warrior shout test with:

```lua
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
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL `the highest demoralizing shout is the button`

- [ ] **Step 3: Write the minimal implementation**

In `ForeverUI/Locales.lua`, immediately after `BIND_COMMANDING_SHOUT`:

```lua
en.BIND_DEMORALIZING_SHOUT = "Demoralizing Shout"; de.BIND_DEMORALIZING_SHOUT = "Demoralisierender Ruf"
en.BIND_CHALLENGING_SHOUT = "Challenging Shout"; de.BIND_CHALLENGING_SHOUT = "Herausfordernder Ruf"
en.BIND_INTIMIDATING_SHOUT = "Intimidating Shout"; de.BIND_INTIMIDATING_SHOUT = "Drohruf"
```

In `ForeverUI/Core/Bindings.lua`, extend the WARRIOR catalog after `WarriorCommandingShout`:

```lua
        {"WarriorBattleShout", "BIND_BATTLE_SHOUT"},
        {"WarriorCommandingShout", "BIND_COMMANDING_SHOUT"},
        {"WarriorDemoralizingShout", "BIND_DEMORALIZING_SHOUT"},
        {"WarriorChallengingShout", "BIND_CHALLENGING_SHOUT"},
        {"WarriorIntimidatingShout", "BIND_INTIMIDATING_SHOUT"},
```

In `ForeverUI/Modules/ClassSupport.lua`, extend `shoutGroup.spells` after commanding:

```lua
        {key = "shoutGroup", label = "WARRIOR_SHOUTS", spells = {
            {key = "battle", binding = "WarriorBattleShout", self = true,
                ranks = {6673, 5242, 6192, 11549, 11550, 11551, 25289, 2048, 47436}},
            {key = "commanding", binding = "WarriorCommandingShout", self = true,
                ranks = {469, 47439, 47440}},
            {key = "demoralizing", binding = "WarriorDemoralizingShout", self = true,
                ranks = {1160, 6190, 11554, 11555, 11556, 25202, 25203, 47437}},
            {key = "challenging", binding = "WarriorChallengingShout", self = true, ranks = {1161}},
            {key = "intimidating", binding = "WarriorIntimidatingShout", self = true, ranks = {5246}},
        }},
```

- [ ] **Step 4: Run the test to verify it passes**

Run: `luajit tests/run.lua`

Expected: the suite finishes with 0 failures.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/ClassSupport.lua ForeverUI/Core/Bindings.lua ForeverUI/Locales.lua tests/class_views_test.lua
git commit -m "$(cat <<'EOF'
feat: add the remaining warrior shouts

EOF
)"
```

---

### Task 2: Coat the off-hand and bind each poison

**Files:**
- Modify: `ForeverUI/Modules/ClassSupport.lua` (`poisonFamilies`, `poisonActions`, `makeButton` hint)
- Modify: `ForeverUI/UI/Widgets.lua` (`UI.CreateClassAction`, around lines 365-375)
- Modify: `ForeverUI/Core/Bindings.lua` (ROGUE catalog, around lines 61-64)
- Modify: `ForeverUI/Locales.lua` (after `SHOW_ROGUE_POISONS`)
- Test: `tests/class_views_test.lua` (poison test around lines 430-492, plus one binding test)

**Interfaces:**
- Consumes: `widget.clicks` from Task 1. `UI.CreateClassAction(parent, entry, preview, fallbackIcon, title, hint)` already writes `entry.macro` to `macrotext1`. `B.Set(id, key)` applies a visible watched button through `SetOverrideBindingClick`.
- Produces: poison entries `{key, itemID, enchants, bindingID, macro, macro2}`. `macro` is `/use item:<id>\n/use 16`. `macro2` is `/use item:<id>\n/use 17`.

- [ ] **Step 1: Write the failing test**

In the poison test, replace the `macrotext1` and hover assertions:

```lua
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
```

Keep the rest of that test, including the off-hand enchant `3771`, the main-hand enchant, the secret enchant, and the removed-item assertion. After the icon assertion, add:

```lua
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
```

Append this test after the poison test:

```lua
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
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL because `macrotext2` is nil, or because `RogueDeadlyPoison` is not a binding yet.

- [ ] **Step 3: Write the minimal implementation**

In `ForeverUI/Locales.lua`, immediately after `SHOW_ROGUE_POISONS`:

```lua
en.POISON_HAND_HINT = "Left-click main hand, right-click off-hand."; de.POISON_HAND_HINT = "Linksklick Haupthand, Rechtsklick Schildhand."
en.BIND_INSTANT_POISON = "Instant Poison"; de.BIND_INSTANT_POISON = "Sofort wirkendes Gift"
en.BIND_DEADLY_POISON = "Deadly Poison"; de.BIND_DEADLY_POISON = "Tödliches Gift"
en.BIND_WOUND_POISON = "Wound Poison"; de.BIND_WOUND_POISON = "Wundgift"
en.BIND_ANESTHETIC_POISON = "Anesthetic Poison"; de.BIND_ANESTHETIC_POISON = "Betäubungsgift"
en.BIND_CRIPPLING_POISON = "Crippling Poison"; de.BIND_CRIPPLING_POISON = "Verkrüppelndes Gift"
en.BIND_MIND_NUMBING_POISON = "Mind-numbing Poison"; de.BIND_MIND_NUMBING_POISON = "Gedankenbenebelndes Gift"
```

In `ForeverUI/Core/Bindings.lua`, extend the ROGUE catalog after `RogueKick`:

```lua
    ROGUE = {
        {"RogueStealth", "BIND_ROGUE_STEALTH"},
        {"RogueKick", "ROGUE_KICK"},
        {"RogueInstantPoison", "BIND_INSTANT_POISON"},
        {"RogueDeadlyPoison", "BIND_DEADLY_POISON"},
        {"RogueWoundPoison", "BIND_WOUND_POISON"},
        {"RogueAnestheticPoison", "BIND_ANESTHETIC_POISON"},
        {"RogueCripplingPoison", "BIND_CRIPPLING_POISON"},
        {"RogueMindNumbingPoison", "BIND_MIND_NUMBING_POISON"},
    },
```

In `ForeverUI/Modules/ClassSupport.lua`, add `binding` to each poison family and `macro2` to each entry. The item lists and enchant lists stay as they are.

```lua
local poisonFamilies = {
    {key = "instant", binding = "RogueInstantPoison", items = {6947, 6949, 6950, 8926, 8927, 8928, 21927, 43230, 43231},
        enchants = {323, 324, 325, 623, 624, 625, 2641, 3768, 3769}},
    {key = "deadly", binding = "RogueDeadlyPoison", items = {2892, 2893, 8984, 8985, 20844, 22053, 22054, 43232, 43233},
        enchants = {7, 8, 626, 627, 2630, 2642, 2643, 3770, 3771}},
    {key = "wound", binding = "RogueWoundPoison", items = {10918, 10920, 10921, 10922, 22055, 43234, 43235},
        enchants = {703, 704, 705, 706, 2644, 3772, 3773}},
    {key = "anesthetic", binding = "RogueAnestheticPoison", items = {21835, 43237}, enchants = {2640, 3774}},
    {key = "crippling", binding = "RogueCripplingPoison", items = {3775, 3776}, enchants = {22, 603}},
    {key = "mindNumbing", binding = "RogueMindNumbingPoison", items = {5237, 6951, 9186}, enchants = {35, 23, 643}},
}
```

Inside `poisonActions`, replace the entry constructor:

```lua
            entries[#entries + 1] = {key = family.key, itemID = itemID, enchants = family.enchants,
                bindingID = family.binding,
                macro = "/use item:" .. itemID .. "\n/use 16",
                macro2 = "/use item:" .. itemID .. "\n/use 17"}
```

In `makeButton`, choose the hint before `CreateClassAction`:

```lua
        local hint = L.CLASS_ACTION_HINT
        if entry.macro2 then hint = L.POISON_HAND_HINT
        elseif entry.macro and not entry.itemID then hint = L.PRIEST_MACRO_NEAR_HINT end
```

In `ForeverUI/UI/Widgets.lua`, inside `UI.CreateClassAction`, register the right button only for a second macro and write `type2`:

```lua
    if not preview then
        if entry.macro2 then
            button:RegisterForClicks("LeftButtonDown", "LeftButtonUp", "RightButtonUp")
        else
            button:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
        end
        button:SetAttribute("useOnKeyDown", false)
        if entry.macro then
            button:SetAttribute("type1", "macro")
            button:SetAttribute("macrotext1", entry.macro)
            if entry.macro2 then
                button:SetAttribute("type2", "macro")
                button:SetAttribute("macrotext2", entry.macro2)
            end
        elseif spellID then
            button:SetAttribute("type1", "spell")
            button:SetAttribute("spell", spellID)
            if entry.unit then button:SetAttribute("unit", entry.unit) end
        end
    end
```

Do not change `SetOverrideBindingClick`. It already passes `"LeftButton"`.

- [ ] **Step 4: Run the test to verify it passes**

Run: `luajit tests/run.lua`

Expected: the suite finishes with 0 failures.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/ClassSupport.lua ForeverUI/UI/Widgets.lua ForeverUI/Core/Bindings.lua ForeverUI/Locales.lua tests/class_views_test.lua
git commit -m "$(cat <<'EOF'
feat: apply poisons to the off-hand and bind each family

EOF
)"
```
