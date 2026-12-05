# Paladin- und Hexer-Controls Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Add automatically class-filtered, manually actionable Paladin and Warlock controls in ForeverUI’s existing style.

**Architecture:** Each class gets its own model, controller, and view following the Hunter module. Settings persist class visibility, scale, position, and Paladin weapon-set selections per character. A secure Paladin button uses a native conditional `/equipset` macro; only user clicks trigger spells or gear changes.

**Tech Stack:** WoW Forever Interface 16001, Lua 5.1, SecureActionButtonTemplate, native `C_EquipmentSet` APIs, current offline Lua harness.

**Spec:** `docs/superpowers/specs/2026-11-18-paladin-warlock-controls-design.md`

## Global Constraints

- Detect class with `UnitClass("player")`; render Paladin only for `PALADIN` and Warlock only for `WARLOCK`.
- New matching-class modules default visible; saved per-character settings can hide them.
- Never trigger spells or equipment changes without a user click.
- Show only learned spells and readable status; unknown API data stays unknown.
- Do not change the Hunter or XP behavior except shared bootstrap/settings integration required to register the new modules.
- Configure protected button attributes out of combat; defer secure changes through the existing `CombatQueue`.
- Keep all code Lua 5.1 compatible and use no new addon dependency.

## Review Focus

- **Wrong character or unavailable class API:** the unrelated class panel stays hidden and initialization does not error (controller tests).
- **Unknown or unlearned class spells:** no unavailable action is rendered and unknown aura state is not presented as inactive (model tests).
- **Missing/deleted equipment sets or unsafe set names:** Paladin gear toggle stays disabled and emits no malformed macro (settings/model tests).
- **Combat transition during a settings change:** protected attributes are not modified until combat ends (controller/CombatQueue tests).
- **Missing, dead, or unreadable demon and empty shard inventory:** Warlock status remains explicit and displays zero only when count is readable (model/controller tests).

---

### Task 1: Class module settings and equipment-set selection

**Files:**
- Modify: `ForeverUI/Core/Settings.lua`
- Modify: `ForeverUI/UI/Settings.lua`
- Modify: `ForeverUI/Locales.lua`
- Test: `tests/settings_test.lua`

**Interfaces:**
- Add normalized `paladin` and `warlock` module records with `enabled=true`, `scale=1`, and independent default positions.
- Add `paladin.weaponSets={shield=nil,twoHand=nil}`; retain finite nonnegative integer equipment-set IDs, preserving `0` if the native API returns it; a selected ID must still be present in the current set list.
- Add two Settings selectors fed by `C_EquipmentSet.GetEquipmentSetIDs()` and `GetEquipmentSetInfo(id)`, using the existing `MenuUtil.CreateContextMenu` pattern. If the selected ID was deleted, show it as unconfigured; if the menu API is unavailable, retain a safe unavailable label. The selectors must not create or equip sets.
- Add class visibility controls and Paladin shield/two-hand set selectors.

- [x] **Step 1: Write failing settings tests** for class defaults, independent enabled/scale/positions, valid set IDs, and malformed set IDs.
- [x] **Step 2: Run `tests/run.lua`** and verify the class settings are absent or invalid values are retained.
- [x] **Step 3: Implement normalized class settings** and Settings selectors using the existing Settings UI conventions and native set list.
- [x] **Step 4: Run focused settings tests** and verify missing Equipment Manager APIs leave selectors usable but unconfigured.

### Task 2: Paladin status, spells, and weapon toggle

**Files:**
- Create: `ForeverUI/Modules/Paladin/Model.lua`
- Create: `ForeverUI/Modules/Paladin/Controller.lua`
- Create: `ForeverUI/Modules/Paladin/View.lua`
- Modify: `ForeverUI/Core/Bootstrap.lua`
- Modify: `ForeverUI/ForeverUI.toc`
- Test: `tests/paladin_test.lua`
- Test: `tests/paladin_controller_test.lua`

**Interfaces:**
- `PaladinModel.Actions(knownSpells)` returns only learned aura and blessing actions, selecting the highest known rank for each spell group.
- `PaladinModel.ActiveAura(actions, query)` returns the active aura key, `nil` when all readable auras are inactive, or `"unknown"` when the API cannot answer.
- `PaladinModel.EquipmentMacro(shieldSetName,twoHandSetName)` returns a bounded conditional `/equipset` macro or `nil`; the condition selects the two-hand set when a shield is equipped and the shield set otherwise.
- `ns.Paladin.Init()` gates on `PALADIN`; `Refresh()` reads status, configures learned secure spell actions, updates the aura highlight, and wires the selected native sets. Gear attributes are prepared out of combat and refreshed after `EQUIPMENT_SETS_CHANGED`/`PLAYER_EQUIPMENT_CHANGED` through `CombatQueue`.
- The Paladin view shows aura and blessing buttons with the active aura highlight plus a shield/two-hand switch button only when both selected sets still exist.

- [x] **Step 1: Write failing model tests** for known-rank actions, aura active/inactive/unknown states, and safe/rejected equipment macro inputs.
- [x] **Step 2: Run focused Paladin model tests** and confirm the actions/aura/macro contracts are missing.
- [x] **Step 3: Implement PaladinModel** with spell groups, highest-known-rank selection, aura query results, and set-name validation.
- [x] **Step 4: Write failing controller tests** for class gating, no-set behavior, gear selection, and combat-deferred macro updates.
- [x] **Step 5: Implement Paladin controller and view** with manual secure buttons and separate aura/blessing groups.
- [x] **Step 6: Load the module from Bootstrap/TOC and run focused tests**; non-Paladins remain unaffected and settings/gear updates do not alter secure attributes in combat.

### Task 3: Warlock demon and shard control

**Files:**
- Create: `ForeverUI/Modules/Warlock/Model.lua`
- Create: `ForeverUI/Modules/Warlock/Controller.lua`
- Create: `ForeverUI/Modules/Warlock/View.lua`
- Modify: `ForeverUI/Core/Bootstrap.lua`
- Modify: `ForeverUI/ForeverUI.toc`
- Test: `tests/warlock_test.lua`
- Test: `tests/warlock_controller_test.lua`

**Interfaces:**
- `WarlockModel.DemonState(exists,dead,name,health,maxHealth)` distinguishes missing, dead, living, and unknown state without inventing health percentages.
- `WarlockModel.SoulShards(count)` returns a displayable count only for a valid readable nonnegative count.
- `WarlockModel.SummonActions(knownSpells)` returns only learned demon summoning spells in stable order.
- `ns.Warlock.Init()` gates on `WARLOCK`; `Refresh()` reads carried Soul Shards (item ID `6265`) and updates demon status and learned secure summon buttons on `UNIT_PET`, `BAG_UPDATE_DELAYED`, spell, and world events.
- The Warlock view presents demon status, shard count, and manually clickable summon spells in the ForeverUI style.

- [x] **Step 1: Write failing Warlock model tests** for missing/dead/living/unknown demon states, zero/unknown shard counts, and learned summon actions.
- [x] **Step 2: Run focused Warlock model tests** and confirm those APIs are absent.
- [x] **Step 3: Implement WarlockModel** and verify spell groups against the Forever client’s spell IDs.
- [x] **Step 4: Write failing controller tests** for class gating, bag/pet refreshes, and learned-action changes.
- [x] **Step 5: Implement Warlock controller and view** with secure user-click summon buttons.
- [x] **Step 6: Register the module in Bootstrap/TOC and run focused tests**; non-Warlocks remain unaffected.

### Task 4: Shared integration, client-test alpha, and verification

**Files:**
- Modify: `ForeverUI/Core/Bootstrap.lua`
- Modify: `ForeverUI/UI/Preview.lua`
- Modify: `ForeverUI/Locales.lua`
- Modify: `ForeverUI/ForeverUI.toc`
- Modify: `README.md`
- Modify: `docs/testing.md`
- Modify: `tests/run.lua`
- Create: `dist/ForeverUI-0.1.12-alpha.zip`

- [x] **Step 1: Add class controls to shared refresh and preview flow** so only the active class control is shown, preview uses that class’s sample data, and preview actions cannot cast or equip.
- [x] **Step 2: Add German/English labels** for Paladin actions, aura state, equipment-set selection, Warlock demon states, summon spells, and shard count.
- [x] **Step 3: Add all new model/controller tests to `tests/run.lua`** and run the full suite with the repository Lua 5.1 interpreter; expect zero failures.
- [x] **Step 4: Syntax-check every TOC-declared Lua file** with Lua 5.1 `luac -p` and confirm `git diff --check` is clean.
- [x] **Step 5: Bump the add-on to 0.1.12-alpha**, document class-based visibility and the one-click Paladin set switch, and list manual Forever-client checks.
- [x] **Step 6: Build and inspect the ZIP**; it must contain only TOC-declared runtime files and existing license notices.
- [x] **Step 7: Verify the install manifest before updating the client AddOn folder**, overlay only manifest-matching project files, refresh hashes, and verify the final install.
- [x] **Step 8: Ask for in-client checks** of class filtering, Paladin aura highlight and set switching, combat behavior, Warlock demon/shard readings, and unchanged Hunter/XP controls.
