# Party Pets Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show a party member's pet as an 18-pixel row under that member's card, and target the pet with a left click.

**Architecture:** Each party card holder gains a second button for `partypetN`. Out of combat the holder grows by 18 pixels while the pet exists, and the cards below move down by that amount. The member button keeps its height. During combat the row only updates its name and health bar. `party.showPets` hides every row, including the preview.

**Tech Stack:** Lua 5.1 / LuaJIT, WoW Forever addon, tests via `luajit tests/run.lua`.

## Global Constraints

- The row sits directly under that member's card. The member card does not change its own height. Cards below move only by the 18-pixel row.
- The units are `partypet1` through `partypet4` for `party1` through `party4`.
- The row is its own secure button. Left click targets that pet. No menu function is passed. Right-click opens no unit menu.
- The row is 18 pixels. The name is on the left. The health bar on the right uses the member health green `{0.48, 0.82, 0.48, 1}`. No portrait, power, number, auras, or threat.
- The row is shown only when that pet exists and `party.showPets` is on. A dead pet still exists: the row stays, the name stays, and the bar is empty. No pet means the row is hidden and the next card does not move.
- A secret health value is not compared. The bar uses the member health bar's protected write. A failed write leaves the bar empty.
- Do not call `RegisterUnitWatch` on the pet button.
- Show, hide, size, and position run only out of combat. Name and health still update during combat. A left click on an already visible row still targets the pet during combat.
- A pet that appears during combat stays hidden until combat ends, then the row appears and the cards below move. A pet that disappears during combat keeps its space until combat ends, with the name cleared and the bar emptied. After combat the row hides and the cards close up.
- `party.showPets` defaults on, travels in the party profile, and the switch is "Gruppenbegleiter einblenden" / "Show party pets", directly after the party-threat switch. Off hides every row, including preview, and the cards below do not keep the gap. The saved value changes immediately. While in combat, showing and hiding wait until combat ends.
- Preview card 2 shows `Wolf` with the bar at 60 percent while the switch is on. Off hides that sample. Preview buttons are not secure.
- `UNIT_PET` for `party1` through `party4` updates that row and, out of combat, relayouts. `UNIT_HEALTH`, `UNIT_MAXHEALTH`, and `UNIT_NAME_UPDATE` for `partypet1` through `partypet4` update that row. `PLAYER_REGEN_ENABLED` relayouts, as the cast row already does.
- Out of scope: the player's own pet, pet power, pet auras, pet threat, happiness, a right-click menu, raid pets, and raid frames. The target bar, the member threat number, cast rows, and missing buffs stay as they are.

---

### Task 1: Show the pet row under the party card

**Files:**
- Modify: `ForeverUI/Modules/Party/View.lua` (pet button, layout height, `ApplySettings`, `Render`, `ShowPreview`)
- Modify: `ForeverUI/Modules/Party/Controller.lua` (register `UNIT_PET` and forward `partypet` health and name events)
- Modify: `ForeverUI/Locales.lua` (after `PARTY_SHOW_THREAT`, line 184)
- Modify: `ForeverUI/Core/Settings.lua` (`result.party.showPets`, after `showThreat`)
- Modify: `ForeverUI/Core/Profiles.lua` (`showPets = true` in `fields.party`, after `showThreat`)
- Modify: `ForeverUI/UI/Settings.lua` (checkbox immediately after `PARTY_SHOW_THREAT`)
- Test: `tests/party_test.lua` (keep member buttons at the existing `frames` indexes, extend the controller and settings asserts, add one card test)

**Interfaces:**
- Consumes: `setBar`, `setDisplay`, `readDisplay`, `inCombat`, `layoutCard`, and `layoutCards`. `T.good` is `{0.48, 0.82, 0.48, 1}`.
- Produces: each card has `card.pet`, `card.petName`, `card.petHealth`, `card.petUnit`, and `card.petShown`. `card.pet.partyPet` is `true`. `party.showPets` defaults to `true`.

- [ ] **Step 1: Write the failing tests**

In `withPartyView`, record only the first button parented to each holder. A pet button is the second button on that holder, so the existing `frames[1]` stays `party1` and `frames[6]` stays preview card 2. Replace the line `if kind == "Button" then frames[#frames + 1] = widget end` with:

```lua
        local recordedParent = false
        if kind == "Button" then
            for _, frame in ipairs(frames) do
                if frame.parent == parent then recordedParent = true end
            end
            if not recordedParent then frames[#frames + 1] = widget end
        end
```

Record the menu passed to the secure loader, and whether a button was unit-watched. Replace the two stubs with:

```lua
        SecureUnitButton_OnLoad = function(button, unit, menu)
            button.secureUnit = unit
            button.menu = menu
        end,
        RegisterUnitWatch = function(button) button.watched = true end, UnregisterUnitWatch = function() end,
```

Let health and name stubs read a per-unit table without treating `0` as missing. Replace `UnitHealth`, `UnitHealthMax`, and `UnitName` with:

```lua
        UnitHealth = function(unit)
            if state.health and state.health[unit] ~= nil then return state.health[unit] end
            return 45
        end,
        UnitHealthMax = function(unit)
            if state.healthMax and state.healthMax[unit] ~= nil then return state.healthMax[unit] end
            return 60
        end,
        UnitName = function(unit)
            if state.names and state.names[unit] ~= nil then return state.names[unit] end
            return "Tavin"
        end,
```

In the first party test, after the threat-event asserts and while `live` exists, add:

```lua
        assert(eventFrame.registered.UNIT_PET)
        eventFrame.OnEvent(eventFrame, "UNIT_HEALTH", "partypet1")
        assert(live.event == "UNIT_HEALTH" and live.unit == "party1",
            "a party pet health event refreshes that member's row")
        eventFrame.OnEvent(eventFrame, "UNIT_NAME_UPDATE", "partypet2")
        assert(live.event == "UNIT_NAME_UPDATE" and live.unit == "party2")
        eventFrame.OnEvent(eventFrame, "UNIT_PET", "party1")
        assert(live.event == "UNIT_PET" and live.unit == "party1")
```

In the cast-setting assertions, after the `showThreat` asserts, add:

```lua
        assert(ns.Settings.Load(nil).party.showPets == true)
        assert(ns.Settings.Load({party = {showPets = false}}).party.showPets == false)
        assert(ns.Profiles.Fields.party.showPets == true)
```

Append this test after `familyIcon` is defined:

```lua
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
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL `a party card shows that member's pet under the card` because no `partyPet` widget exists, and FAIL the controller asserts because `UNIT_PET` is not registered. The settings asserts fail because `showPets` is missing. The process exits non-zero. The existing party frame indexes still pass.

- [ ] **Step 3: Write the minimal implementation**

In `ForeverUI/Locales.lua`, immediately after the party-threat line:

```lua
en.PARTY_SHOW_PETS="Show party pets";de.PARTY_SHOW_PETS="Gruppenbegleiter einblenden"
```

In `ForeverUI/Core/Settings.lua`, after `showThreat`:

```lua
result.party.showPets = boolean(party.showPets, true)
```

In `ForeverUI/Core/Profiles.lua`, add `showPets = true` to `fields.party`, after `showThreat`.

In `ForeverUI/UI/Settings.lua`, immediately after the `PARTY_SHOW_THREAT` checkbox:

```lua
addCheck(col, L.PARTY_SHOW_PETS, function() return ns.db.party.showPets end,
    function(value) ns.db.party.showPets = value end)
```

In `ForeverUI/Modules/Party/Controller.lua`, add `"UNIT_PET"` to `unitEvents`. In `onEvent`, resolve a party-pet index before the event branches:

```lua
local petIndex = type(value) == "string" and value:match("^partypet([1-4])$")
```

Add this branch before the `partyUnits[value]` branch:

```lua
    elseif petIndex and (event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" or event == "UNIT_NAME_UPDATE") then
        if live then live.Render(event, "party" .. petIndex) end
```

`UNIT_PET` for `party1` through `party4` already reaches `live.Render` through the `partyUnits[value]` branch once it is registered.

In `ForeverUI/Modules/Party/View.lua`, create the pet button at the end of `createCard`, after the card table is built and before the secure member setup. Parent it to `holder`, not to the member button. Anchor it once here, and do not move it from `layoutCard`:

```lua
    local pet = CreateFrame("Button", nil, holder, not preview and "SecureUnitButtonTemplate" or nil)
    pet:SetHeight(18)
    pet:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, 0)
    pet:SetPoint("TOPRIGHT", button, "BOTTOMRIGHT", 0, 0)
    pet:Hide()
    pet.partyPet = true
    local petHealth, petTrack = createBar(pet)
    petHealth:SetStatusBarColor(unpack(T.good))
    petTrack:ClearAllPoints()
    petTrack:SetPoint("RIGHT", -4, 0)
    petTrack:SetSize(80, 8)
    local petName = UI.Text(pet, 11, T.text)
    petName:SetPoint("LEFT", 4, 0)
    petName:SetPoint("RIGHT", petTrack, "LEFT", -4, 0)
    petName:SetWordWrap(false)
    card.pet, card.petName, card.petHealth = pet, petName, petHealth
    card.petUnit = "partypet" .. index
    card.petShown = false
    if not preview then
        SecureUnitButton_OnLoad(pet, card.petUnit)
        pet:EnableMouse(true)
    end
```

Do not pass a menu function. Do not call `RegisterUnitWatch` on `pet`.

In `layoutCard`, change the out-of-combat holder size so only the holder grows. The member button keeps `height`:

```lua
        holder:SetSize(width, height + (card.petShown and 18 or 0))
        holder:ClearAllPoints()
        holder:SetPoint("TOPLEFT", 0, -y)
        button:SetSize(width, height)
```

In `layoutCards`, keep the member height as it is, and add the pet row only to the distance before the next card:

```lua
        local height = base + (card.castShown and 22 or 0)
        layoutCard(card, y, compact, showPortrait, showMissingBuff, height, gap)
        bottom = y + height + (card.petShown and 18 or 0)
```

Declare `local petsEnabled = true` next to `threatEnabled`. Add this painter next to `updateThreat`:

```lua
    local petEvents = {
        UNIT_PET = true, UNIT_HEALTH = true, UNIT_MAXHEALTH = true,
        UNIT_NAME_UPDATE = true, PLAYER_REGEN_ENABLED = true,
    }
    local function paintPet(card)
        local exists = R.Boolean(R.Call(UnitExists, card.petUnit)) == true
        if not exists then
            card.petName:SetText("")
            setBar(card.petHealth, 0, 1)
            return false
        end
        setDisplay(card.petName, card.petName.SetText, readDisplay(UnitName, card.petUnit), "")
        setBar(card.petHealth, readDisplay(UnitHealth, card.petUnit), readDisplay(UnitHealthMax, card.petUnit))
        return true
    end
    local function syncPet(card)
        if inCombat() then
            if card.pet:IsShown() then paintPet(card) end
            return false
        end
        local show = petsEnabled and paintPet(card)
        local changed = show ~= (card.petShown == true)
        card.petShown = show == true
        card.pet:SetShown(show == true)
        return changed
    end
```

`paintPet` calls `UnitExists`. For a visible row whose pet has gone, it clears the name and empties the bar, then returns false. `syncPet` during combat never shows, hides, or reports a layout change.

In `ApplySettings`, read `local nextPets = config.showPets ~= false`. Include `petsEnabled == nextPets` in the early return. Assign `petsEnabled = nextPets` with the other flags. Before `layoutCards`, when not in combat, sync every card so the switch hides the rows:

```lua
        if not inCombat() then
            for _, card in ipairs(cards) do syncPet(card) end
        end
```

In `Render`, track `local petChanged = false` beside `castChanged`. For each card, when `not changedUnit or changedUnit == unit`, call `syncPet` when `not event or petEvents[event]`, and set `petChanged` when it returns true. Change the relayout condition to:

```lua
        if petChanged or castChanged or event == "PLAYER_REGEN_ENABLED" then
            layoutCards(root, cards, compact, portraitEnabled, buffHintEnabled)
        end
```

In `ShowPreview`, inside the card loop and before `layoutCards`, paint card 2 only when the switch is on:

```lua
            local samplePet = petsEnabled and index == 2
            card.petShown = samplePet == true
            card.pet:SetShown(samplePet == true)
            if samplePet then
                card.petName:SetText("Wolf")
                setBar(card.petHealth, 60, 100)
            end
```

Do not change the member button height, the cast row, the threat text, or `RegisterUnitWatch(card.button)`.

- [ ] **Step 4: Run the tests to verify they pass**

Run: `luajit tests/run.lua`

Expected: `259 tests, 0 failures`.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/Party/View.lua ForeverUI/Modules/Party/Controller.lua ForeverUI/Locales.lua ForeverUI/Core/Settings.lua ForeverUI/Core/Profiles.lua ForeverUI/UI/Settings.lua tests/party_test.lua
git commit -m "$(cat <<'EOF'
feat: show each party member's pet under the card

EOF
)"
```
