# Class Bars Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add druid form buttons with cat combo points, a rogue stealth button, one button per poison in the bags, and warrior Battle Shout and Commanding Shout.

**Architecture:** The new buttons stay in `ClassSupport`. Forms and stealth reuse the warrior stance outline. Poison buttons are item macros on the main hand and light up from `GetWeaponEnchantInfo`. Each new group gets a settings switch, a profile field, and a position-reset key.

**Tech Stack:** WoW Forever 1.60.1, Lua 5.1, existing `tests/run.lua` suite (`luajit tests/run.lua`).

**Spec:** `docs/superpowers/specs/2026-12-02-class-bars-design.md`

## Global Constraints

- Lua 5.1 only. No new addon dependencies. No new class module.
- Druid `formGroup` is `{x = 14, y = -107}`. One button per family, highest known rank, in this order: cat `768`; bear `5487`, `9634`; travel `783`; aquatic `1066`; flight `33943`, `40120`; moonkin `24858`; tree `33891`.
- Cat form, and only cat form, shows the existing combo-point text. Another form shows the client spell name. No form leaves the status empty. An unreadable form spell shows no combo points. Secret point values use the rogue path.
- Rogue `stealthGroup` is `{x = 90, y = -39}` with ranks `1784`, `1785`, `1786`, `1787`. Its outline is active when the shapeshift spell is any of those ranks.
- Rogue `poisonGroup` is `{x = 14, y = -107}`. A family appears only when `GetItemCount` for one of its items in the bags is greater than zero. The bank does not count. The button uses the last listed item that is in the bags. The click macro is `/use item:<id>` then `/use 16`. Preview sets no secure action. The outline is active when return 4 or return 8 of `GetWeaponEnchantInfo` is one of that family's enchant IDs. An unreadable return highlights nothing.
- Poison families, items, and enchants are exactly the six lists in the spec (Instant, Deadly, Wound, Anesthetic, Crippling, Mind-numbing).
- Warrior `shoutGroup` is `{x = 14, y = -107}`. Battle Shout ranks `6673`, `5242`, `6192`, `11549`, `11550`, `11551`, `25289`, `2048`, `47436`. Commanding Shout ranks `469`, `47439`, `47440`. Both are self casts with no friendly macro and no outline.
- Keybinds: `DruidCat`, `DruidBear`, `DruidTravel`, `DruidAquatic`, `DruidFlight`, `DruidMoonkin`, `DruidTree`, `RogueStealth`, `WarriorBattleShout`, `WarriorCommandingShout`. Poisons have none.
- New groups travel in profiles and are in the settings position-reset loop. The module switch hides them with the rest of the class.
- Do not add Demoralizing, Challenging, or Intimidating Shout, an off-hand click, party cast bars, threat, party pets, or raid frames.
- Do not commit the untracked plan files under `docs/superpowers/plans/`. Commit only the files named in the task.

## File structure

- `ForeverUI/Modules/ClassSupport.lua` owns the groups, the status line, the poison scan, and the events.
- `ForeverUI/UI/Widgets.lua` owns button identity and the item icon. Poison buttons must be rebuilt when the item changes, because a nil spell ID does not.
- `ForeverUI/Core/Settings.lua`, `ForeverUI/Core/Profiles.lua`, `ForeverUI/UI/Settings.lua`, `ForeverUI/Core/Bindings.lua`, and `ForeverUI/Locales.lua` own positions, profile fields, switches, keybinds, and copy.
- `tests/class_views_test.lua` drives a live class bar. `tests/profiles_test.lua` already fails if a new saved field is neither a profile field nor excluded.

---

### Task 1: Druid forms and cat combo points

**Files:**
- Modify: `ForeverUI/Modules/ClassSupport.lua`
- Modify: `ForeverUI/Core/Settings.lua` (druid `formGroup`)
- Modify: `ForeverUI/Core/Profiles.lua` (druid layout)
- Modify: `ForeverUI/UI/Settings.lua` (druid switch and reset key)
- Modify: `ForeverUI/Core/Bindings.lua` (druid catalog)
- Modify: `ForeverUI/Locales.lua`
- Test: `tests/class_views_test.lua`

**Interfaces:**
- Consumes: `actions()` walks ranks from the end. `activeStance()` reads `GetShapeshiftForm` and then `GetShapeshiftFormInfo`. `UI.ActionOutline` and `UI.SetActionState`. `R.SpellKnown` is `IsPlayerSpell` in the harness.
- Produces: `withClass(classToken, known, extra, check)` in `tests/class_views_test.lua`. Druid group key `formGroup`. Buttons keyed `cat`, `bear`, `travel`, `aquatic`, `flight`, `moonkin`, `tree`.

- [ ] **Step 1: Write the failing test**

Add this helper and test at the end of `tests/class_views_test.lua`:

```lua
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
```

Add this separate test, so a secret point value is actually marked secret:

```lua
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
```

`outlineActive` reads `button.activeOutline`, the table `ActionOutline` returns. `SetActionState` shows those textures only while the state is `"active"`. Decoration textures are not part of that table.

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL `druid forms keep the highest rank and combo points only in cat form` because spell `9634` is absent. The secret-combo test fails as well, because the druid status does not exist yet.

- [ ] **Step 3: Write the minimal implementation**

In the druid group list, after `supportGroup`, add:

```lua
        {key = "formGroup", label = "DRUID_FORMS", spells = {
            {key = "cat", binding = "DruidCat", ranks = {768}},
            {key = "bear", binding = "DruidBear", ranks = {5487, 9634}},
            {key = "travel", binding = "DruidTravel", ranks = {783}},
            {key = "aquatic", binding = "DruidAquatic", ranks = {1066}},
            {key = "flight", binding = "DruidFlight", ranks = {33943, 40120}},
            {key = "moonkin", binding = "DruidMoonkin", ranks = {24858}},
            {key = "tree", binding = "DruidTree", ranks = {33891}},
        }},
```

Add a set of those spell IDs, `formSpellIDs`, next to `stanceNames`.

Change the status decision to:

```lua
    local hasStatus = class.module == "rogue" or class.module == "warrior" or class.module == "druid"
```

Extract the current rogue combo writing into `writeCombo(status, preview)` and call it from the rogue branch. In `makeButton`, also create `button.activeOutline` when `formSpellIDs[entry.spellID]` is set.

Add a druid branch in `updateStatus`:

```lua
        elseif class.module == "druid" then
            local id = preview and 768 or activeStance()
            if id == 768 then
                writeCombo(status, preview)
            elseif id then
                local name = R.Call(GetSpellInfo, id)
                status:SetText(type(name) == "string" and name or "")
            else
                status:SetText("")
            end
            for _, button in pairs(groups.formGroup.buttons) do
                UI.SetActionState(button.activeOutline, button.spellID == id and "active" or "inactive")
            end
```

In `S.Init`, register the druid events beside the warrior events:

```lua
    elseif classToken == "DRUID" then
        events:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
        events:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
        events:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
        events:RegisterUnitEvent("UNIT_MAXPOWER", "player")
        events:RegisterEvent("PLAYER_TARGET_CHANGED")
```

`UPDATE_SHAPESHIFT_FORM`, power, and target events already fall through to `updateStatus`. `UPDATE_SHAPESHIFT_FORMS` already calls `S.Refresh`.

In `Core/Settings.lua`:

```lua
    result.druid.formGroup = actionGroup(druid.formGroup, 14, -107)
```

In `Core/Profiles.lua`:

```lua
    druid = classLayout("buffGroup", "supportGroup", "formGroup"),
```

In `UI/Settings.lua`, add `{"formGroup", "SHOW_DRUID_FORMS"}` to the druid groups, and add `"formGroup"` to the position-reset key list.

In `Core/Bindings.lua`, add these druid catalog rows after `DruidThorns`:

```lua
        {"DruidCat", "BIND_CAT_FORM"},
        {"DruidBear", "BIND_BEAR_FORM"},
        {"DruidTravel", "BIND_TRAVEL_FORM"},
        {"DruidAquatic", "BIND_AQUATIC_FORM"},
        {"DruidFlight", "BIND_FLIGHT_FORM"},
        {"DruidMoonkin", "BIND_MOONKIN_FORM"},
        {"DruidTree", "BIND_TREE_FORM"},
```

In `Locales.lua`:

```lua
en.DRUID_FORMS = "Forms"; de.DRUID_FORMS = "Gestalten"
en.SHOW_DRUID_FORMS = "Show forms"; de.SHOW_DRUID_FORMS = "Gestalten einblenden"
en.BIND_CAT_FORM = "Cat Form"; de.BIND_CAT_FORM = "Katzengestalt"
en.BIND_BEAR_FORM = "Bear Form"; de.BIND_BEAR_FORM = "Bärengestalt"
en.BIND_TRAVEL_FORM = "Travel Form"; de.BIND_TRAVEL_FORM = "Reisegestalt"
en.BIND_AQUATIC_FORM = "Aquatic Form"; de.BIND_AQUATIC_FORM = "Wassergestalt"
en.BIND_FLIGHT_FORM = "Flight Form"; de.BIND_FLIGHT_FORM = "Fluggestalt"
en.BIND_MOONKIN_FORM = "Moonkin Form"; de.BIND_MOONKIN_FORM = "Mondkingestalt"
en.BIND_TREE_FORM = "Tree of Life"; de.BIND_TREE_FORM = "Baum des Lebens"
```

- [ ] **Step 4: Run the test to verify it passes**

Run: `luajit tests/run.lua`

Expected: `0 failures`. The profile coverage test must stay green.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/ClassSupport.lua ForeverUI/Core/Settings.lua ForeverUI/Core/Profiles.lua ForeverUI/UI/Settings.lua ForeverUI/Core/Bindings.lua ForeverUI/Locales.lua tests/class_views_test.lua
git commit -m "feat: add druid forms and cat combo points"
```

---

### Task 2: Rogue stealth

**Files:**
- Modify: `ForeverUI/Modules/ClassSupport.lua`
- Modify: `ForeverUI/Core/Settings.lua`
- Modify: `ForeverUI/Core/Profiles.lua`
- Modify: `ForeverUI/UI/Settings.lua`
- Modify: `ForeverUI/Core/Bindings.lua`
- Modify: `ForeverUI/Locales.lua`
- Test: `tests/class_views_test.lua`

**Interfaces:**
- Consumes: `withClass`, `classEvent`, and `outlineActive` from Task 1. `activeStance()` and `writeCombo`.
- Produces: rogue group key `stealthGroup` and button key `stealth`. Spell IDs `1784`, `1785`, `1786`, `1787` count as stealth for the outline.

- [ ] **Step 1: Write the failing test**

Add this test at the end of `tests/class_views_test.lua`:

```lua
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
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL `rogue stealth lights up for any stealth rank` because spell `1787` is absent.

- [ ] **Step 3: Write the minimal implementation**

Add the rogue group before `interruptGroup`:

```lua
        {key = "stealthGroup", label = "ROGUE_STEALTH", spells = {
            {key = "stealth", binding = "RogueStealth", ranks = {1784, 1785, 1786, 1787}},
        }},
```

Add `stealthSpellIDs` for those four IDs. `makeButton` creates `activeOutline` for them too.

In the rogue `updateStatus` branch, keep `writeCombo`, then mark the stealth button active when `stealthSpellIDs[activeStance()]` is set. A cat spell such as `768` stays inactive.

Register `UPDATE_SHAPESHIFT_FORM` and `UPDATE_SHAPESHIFT_FORMS` for `ROGUE` in addition to the power and target events the rogue already has.

```lua
    result.rogue.stealthGroup = actionGroup(rogue.stealthGroup, 90, -39)
```

```lua
    rogue = classLayout("interruptGroup", "stealthGroup"),
```

Add `{"stealthGroup", "SHOW_ROGUE_STEALTH"}` to the rogue settings groups, and `"stealthGroup"` to the reset key list.

```lua
        {"RogueStealth", "BIND_ROGUE_STEALTH"},
```

```lua
en.ROGUE_STEALTH = "Stealth"; de.ROGUE_STEALTH = "Verstohlenheit"
en.SHOW_ROGUE_STEALTH = "Show Stealth"; de.SHOW_ROGUE_STEALTH = "Verstohlenheit einblenden"
en.BIND_ROGUE_STEALTH = "Stealth"; de.BIND_ROGUE_STEALTH = "Verstohlenheit"
```

- [ ] **Step 4: Run the test to verify it passes**

Run: `luajit tests/run.lua`

Expected: `0 failures`.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/ClassSupport.lua ForeverUI/Core/Settings.lua ForeverUI/Core/Profiles.lua ForeverUI/UI/Settings.lua ForeverUI/Core/Bindings.lua ForeverUI/Locales.lua tests/class_views_test.lua
git commit -m "feat: add a rogue stealth button"
```

---

### Task 3: Rogue poisons

**Files:**
- Modify: `ForeverUI/Modules/ClassSupport.lua`
- Modify: `ForeverUI/UI/Widgets.lua` (`CreateClassAction` and `RenderClassGroup`)
- Modify: `ForeverUI/Core/Settings.lua`
- Modify: `ForeverUI/Core/Profiles.lua`
- Modify: `ForeverUI/UI/Settings.lua`
- Modify: `ForeverUI/Locales.lua`
- Test: `tests/class_views_test.lua`

**Interfaces:**
- Consumes: `withClass` and `classEvent`. `GetItemCount` through `R.Call`, the same call `Reagents` uses. `RenderClassGroup` currently rebuilds a button only when `spellID` changes.
- Produces: rogue group key `poisonGroup`. Button keys `instant`, `deadly`, `wound`, `anesthetic`, `crippling`, `mindNumbing`. Each entry has `itemID`, `macro`, and `enchants`. `button.itemID` is part of the rebuild check.

- [ ] **Step 1: Write the failing test**

Add this test at the end of `tests/class_views_test.lua`:

```lua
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
    withClass("ROGUE", {}, {
        GetItemCount = function(id) return bags[id] or 0 end,
        GetItemIcon = function(id) return id end,
        GetItemInfo = function(id) return "Item " .. id end,
        GetWeaponEnchantInfo = function() return true, 0, 0, enchantMain, true, 0, 0, enchantOff end,
        GetComboPoints = function() return 0 end,
    }, function(ns, frames, root)
        local deadly = assert(findMacro(frames, root, "item:43233"), "the highest deadly item in the bags wins")
        assert(findMacro(frames, root, "item:2892") == nil)
        assert(deadly.attributes.macrotext1 == "/use item:43233\n/use 16")
        local icon = false
        for _, texture in ipairs(deadly.textures or {}) do
            if texture.texture == 43233 then icon = true end
        end
        assert(icon, "the button icon is the item icon")
        assert(findMacro(frames, root, "item:6947") == nil, "an absent family has no button")
        assert(ns.db.rogue.poisonGroup.position.x == 14 and ns.db.rogue.poisonGroup.position.y == -107)
        classEvent(frames).OnEvent(classEvent(frames), "UNIT_INVENTORY_CHANGED", "player")
        assert(outlineActive(deadly), "an off-hand deadly enchant lights the button")
        enchantOff = nil
        classEvent(frames).OnEvent(classEvent(frames), "UNIT_INVENTORY_CHANGED", "player")
        assert(not outlineActive(deadly))
        bags[43233] = nil
        classEvent(frames).OnEvent(classEvent(frames), "BAG_UPDATE")
        assert(findMacro(frames, root, "item:43233") == nil, "removing the item removes the button")
    end)
end)
```

`outlineActive` is the helper from Task 1. `withClass` records `SetTexture` on the widget, so the item icon can be told apart from decoration. `findMacro` ignores hidden buttons, because a removed poison stays in the frame list until it is hidden.

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL `rogue poison buttons use the best bag item and light either weapon` because no macro contains `item:43233`.

- [ ] **Step 3: Write the minimal implementation**

In `UI/Widgets.lua`, extend the button identity check:

```lua
        if not button or button.spellID ~= entry.spellID or button.itemID ~= entry.itemID then
            if button then button:Hide() end
            button = makeButton(frame, entry)
            button.spellID = entry.spellID
            button.itemID = entry.itemID
            group.buttons[entry.key] = button
        end
```

In `CreateClassAction`, before the spell texture lookup:

```lua
    if entry.itemID then
        texture = ns.Read.Call(C_Item and C_Item.GetItemIconByID, entry.itemID) or ns.Read.Call(GetItemIcon, entry.itemID)
        spellName = ns.Read.Call(C_Item and C_Item.GetItemNameByID, entry.itemID) or ns.Read.Call(GetItemInfo, entry.itemID)
    elseif spellID then
```

Keep the existing spell branch as the `elseif`. The macro branch already sets the secure attributes, and it already skips them while `preview` is true.

In `ClassSupport.lua`, add these six families in this order. The item lists are rank order. The enchant lists are sets.

```lua
local poisonFamilies = {
    {key = "instant", items = {6947, 6949, 6950, 8926, 8927, 8928, 21927, 43230, 43231},
        enchants = {323, 324, 325, 623, 624, 625, 2641, 3768, 3769}},
    {key = "deadly", items = {2892, 2893, 8984, 8985, 20844, 22053, 22054, 43232, 43233},
        enchants = {7, 8, 626, 627, 2630, 2642, 2643, 3770, 3771}},
    {key = "wound", items = {10918, 10920, 10921, 10922, 22055, 43234, 43235},
        enchants = {703, 704, 705, 706, 2644, 3772, 3773}},
    {key = "anesthetic", items = {21835, 43237}, enchants = {2640, 3774}},
    {key = "crippling", items = {3775, 3776}, enchants = {22, 603}},
    {key = "mindNumbing", items = {5237, 6951, 9186}, enchants = {35, 23, 643}},
}
```

```lua
local function poisonActions()
    local entries = {}
    local countOf = C_Item and C_Item.GetItemCount or GetItemCount
    for _, family in ipairs(poisonFamilies) do
        local itemID
        for index = #family.items, 1, -1 do
            local id = family.items[index]
            local count = R.Number(R.Call(countOf, id, false, false))
            if count and count > 0 then itemID = id break end
        end
        if itemID then
            entries[#entries + 1] = {key = family.key, itemID = itemID, enchants = family.enchants,
                macro = "/use item:" .. itemID .. "\n/use 16"}
        end
    end
    return entries
end
```

In `renderView`, when `group.key == "poisonGroup"`, use `poisonActions()` instead of `actions(group, preview)`.

`makeButton` stores `button.enchants = entry.enchants` and creates `activeOutline` when `entry.enchants` is set.

```lua
local function plainEnchant(id)
    if id == nil or (issecretvalue and issecretvalue(id)) then return nil end
    return R.Number(id)
end

local function weaponEnchants()
    if type(GetWeaponEnchantInfo) ~= "function" then return end
    local ok, _, _, _, mainID, _, _, _, offID = pcall(GetWeaponEnchantInfo)
    if not ok then return end
    return plainEnchant(mainID), plainEnchant(offID)
end
```

In the rogue `updateStatus`, after the stealth outline, light a poison button when either enchant ID is in `button.enchants`.

Add the rogue group:

```lua
        {key = "poisonGroup", label = "ROGUE_POISONS", spells = {}},
```

Register `BAG_UPDATE` and route it to `S.Refresh`. Register `UNIT_INVENTORY_CHANGED` for `"player"` and route it to `updateStatus`.

```lua
    result.rogue.poisonGroup = actionGroup(rogue.poisonGroup, 14, -107)
```

```lua
    rogue = classLayout("interruptGroup", "stealthGroup", "poisonGroup"),
```

Add `{"poisonGroup", "SHOW_ROGUE_POISONS"}` and the reset key `"poisonGroup"`.

```lua
en.ROGUE_POISONS = "Poisons"; de.ROGUE_POISONS = "Gifte"
en.SHOW_ROGUE_POISONS = "Show poisons"; de.SHOW_ROGUE_POISONS = "Gifte einblenden"
```

- [ ] **Step 4: Run the test to verify it passes**

Run: `luajit tests/run.lua`

Expected: `0 failures`.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/ClassSupport.lua ForeverUI/UI/Widgets.lua ForeverUI/Core/Settings.lua ForeverUI/Core/Profiles.lua ForeverUI/UI/Settings.lua ForeverUI/Locales.lua tests/class_views_test.lua
git commit -m "feat: add rogue poison buttons for bag items"
```

---

### Task 4: Warrior shouts

**Files:**
- Modify: `ForeverUI/Modules/ClassSupport.lua`
- Modify: `ForeverUI/Core/Settings.lua`
- Modify: `ForeverUI/Core/Profiles.lua`
- Modify: `ForeverUI/UI/Settings.lua`
- Modify: `ForeverUI/Core/Bindings.lua`
- Modify: `ForeverUI/Locales.lua`
- Test: `tests/class_views_test.lua`

**Interfaces:**
- Consumes: `withClass` and `actions()`. `self = true` already sets `unit` to `"player"`.
- Produces: warrior group key `shoutGroup`. Button keys `battle` and `commanding`.

- [ ] **Step 1: Write the failing test**

Add this test at the end of `tests/class_views_test.lua`:

```lua
test("warrior shouts cast the highest rank on the player", function()
    withClass("WARRIOR", {[6673] = true, [47436] = true, [469] = true, [47440] = true}, nil,
        function(ns, frames, root)
        local battle = assert(findSpell(frames, root, 47436), "the highest battle shout is the button")
        assert(battle.attributes.type1 == "spell" and battle.attributes.spell == 47436)
        assert(battle.attributes.unit == "player" and battle.attributes.macrotext1 == nil)
        assert(findSpell(frames, root, 6673) == nil)
        local commanding = assert(findSpell(frames, root, 47440))
        assert(commanding.attributes.unit == "player" and commanding.attributes.macrotext1 == nil)
        assert(ns.db.warrior.shoutGroup.position.x == 14 and ns.db.warrior.shoutGroup.position.y == -107)
        assert(battle.activeOutline == nil, "shouts have no active outline")
        local bound = false
        for _, action in ipairs(ns.Bindings.Actions()) do
            if action[1] == "WarriorBattleShout" then bound = true end
        end
        assert(bound)
    end)
end)
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL `warrior shouts cast the highest rank on the player` because spell `47436` is absent.

- [ ] **Step 3: Write the minimal implementation**

Add the warrior group after `interruptGroup`:

```lua
        {key = "shoutGroup", label = "WARRIOR_SHOUTS", spells = {
            {key = "battle", binding = "WarriorBattleShout", self = true,
                ranks = {6673, 5242, 6192, 11549, 11550, 11551, 25289, 2048, 47436}},
            {key = "commanding", binding = "WarriorCommandingShout", self = true,
                ranks = {469, 47439, 47440}},
        }},
```

Do not add these spell IDs to `stanceNames`, `formSpellIDs`, or `stealthSpellIDs`.

```lua
    result.warrior.shoutGroup = actionGroup(warrior.shoutGroup, 14, -107)
```

```lua
    warrior = classLayout("stanceGroup", "interruptGroup", "shoutGroup"),
```

Add `{"shoutGroup", "SHOW_WARRIOR_SHOUTS"}` and the reset key `"shoutGroup"`.

```lua
        {"WarriorBattleShout", "BIND_BATTLE_SHOUT"},
        {"WarriorCommandingShout", "BIND_COMMANDING_SHOUT"},
```

```lua
en.WARRIOR_SHOUTS = "Shouts"; de.WARRIOR_SHOUTS = "Rufe"
en.SHOW_WARRIOR_SHOUTS = "Show shouts"; de.SHOW_WARRIOR_SHOUTS = "Rufe einblenden"
en.BIND_BATTLE_SHOUT = "Battle Shout"; de.BIND_BATTLE_SHOUT = "Schlachtruf"
en.BIND_COMMANDING_SHOUT = "Commanding Shout"; de.BIND_COMMANDING_SHOUT = "Befehlsruf"
```

- [ ] **Step 4: Run the test to verify it passes**

Run: `luajit tests/run.lua`

Expected: `0 failures`.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/ClassSupport.lua ForeverUI/Core/Settings.lua ForeverUI/Core/Profiles.lua ForeverUI/UI/Settings.lua ForeverUI/Core/Bindings.lua ForeverUI/Locales.lua tests/class_views_test.lua
git commit -m "feat: add warrior battle and commanding shouts"
```
