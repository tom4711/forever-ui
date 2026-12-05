# Hunter Action Groups Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Add separately movable and toggleable aspect and pet-action boxes under the Hunter control, with feeding grouped with pet actions, a standalone settings button, calmer action-button corners, and a visible active-aspect state.

**Architecture:** Store two visibility flags and two UI-point offsets in the per-character Hunter settings. Render aspect and pet boxes anchored to the Hunter control; secure spell/feed buttons remain click-only and are laid out within their matching box. Query active player auras by every known rank and update a non-secure visual highlight without changing secure button attributes.

**Tech Stack:** WoW Forever AddOn Lua (Interface 16001), Lua 5.1 tests, existing CombatQueue, Settings, and Petrol/Gold UI helpers.

**Spec:** docs/superpowers/specs/2026-11-13-hunter-action-groups-design.md

## Global Constraints

- Keep the UI compatible with Interface 16001 and Lua 5.1.
- Preserve per-character settings and valid existing Hunter-control positions.
- Spell actions remain manual secure-button clicks; pet macros remain conditional on pet state.
- Move and change secure controls only outside combat; use the existing global position lock and Option/Alt drag convention.
- No new addon dependency or third-party game assets.

## Review Focus

- Existing characters without group settings receive visible default groups at the current toolbar location.
- Malformed group offsets or visibility values normalize safely and independently.
- Hidden groups do not leave their secure action buttons visible or clickable.
- Independent group drags stay attached to the Hunter control after it moves, scales, and reloads.
- Unknown aura API/results do not cause errors or falsely mark an aspect inactive; aura updates do not rewrite protected spell attributes.

---

### Task 1: Persist group preferences and test aspect state model

**Files:**
- Modify: ForeverUI/Core/Settings.lua
- Modify: ForeverUI/Modules/Hunter/ActionModel.lua
- Test: tests/settings_test.lua
- Test: tests/hunter_actions_test.lua

**Interfaces:**
- Add normalized hunter.aspectGroup and hunter.petGroup tables, each {enabled=<boolean>, position={x=<UI points>, y=<UI points>}}. Default both enabled; use aspect position {x=16, y=-108} and pet position {x=270, y=-108}, relative to the Hunter root's top-left.
- Add HunterActionModel.ActiveAspect(aspects, auraState), where auraState[spellID] is true/false/nil. Return the active aspect key when found, nil when all queried ranks are known inactive, and "unknown" when none is active but at least one rank is unreadable.

- [x] Step 1: Add failing persistence tests for defaults, independent visibility, valid offsets, malformed offsets, and per-character isolation.
- [x] Step 2: Run the focused settings tests with the repository Lua 5.1 interpreter; confirm failures mention missing group settings.
- [x] Step 3: Normalize group preferences with finite bounded offsets and fresh defaults in Settings.Load.
- [x] Step 4: Add failing active-aspect tests for active lower rank, all inactive, and unreadable aura results.
- [x] Step 5: Run focused Hunter-action tests and confirm the new model method is missing.
- [x] Step 6: Implement ActiveAspect(aspects, auraState) in ActionModel.lua and keep it independent of WoW globals.
- [x] Step 7: Run the focused settings and Hunter-action tests; both test files pass.

### Task 2: Render distinct aspect and pet boxes with calmer button frames

**Files:**
- Modify: ForeverUI/UI/Widgets.lua
- Modify: ForeverUI/Modules/Hunter/View.lua
- Modify: ForeverUI/Modules/Hunter/Actions.lua
- Modify: ForeverUI/Modules/Hunter/Feed.lua
- Modify: ForeverUI/Modules/Hunter/Controller.lua

**Interfaces:**
- HunterView.Create returns view.groups = {aspects=<frame>, pet=<frame>} plus the existing view.frame. Parent both group frames to the Hunter root so they follow its scale and movement.
- The aspect box contains aspect spell buttons only. The pet box contains Mend/Revive, feed, and food selection. The settings icon stays outside both boxes.
- HunterActions.Refresh(config, aspects, groups, layout, isPreview, activeAspect) places learned aspect buttons in groups.aspects and learned pet buttons in groups.pet using GroupLayout positions.
- HunterFeed.Refresh(config, petGroup) parents and places its secure feed button in the pet box and retains combat-safe queued refresh behavior.
- Add UI.DecorateActionButton(frame) for compact gold corners; preserve the existing Hunter panel decoration.

- [x] Step 1: Add failing pure-layout tests for aspect and pet membership, offsets, and compact non-overlapping toolbar positions at 100% scale.
- [x] Step 2: Run focused layout tests and confirm the group-layout contract is not implemented.
- [x] Step 3: Create the two labeled visual boxes in Hunter/View.lua, with understated group borders and the settings control on its own.
- [x] Step 4: Implement compact action-button decoration in Widgets.lua and apply it to aspect, pet, feed, and food-selection buttons only.
- [x] Step 5: Place secure aspect and pet spell buttons into their respective group frames without changing click-only secure attributes.
- [x] Step 6: Place feed and food-selection controls inside the pet box; keep settings outside it.
- [x] Step 7: Run focused layout, Hunter-action, and food tests; all group membership and placement assertions pass.

### Task 3: Add independent visibility, dragging, and active-aspect updates

**Files:**
- Modify: ForeverUI/UI/Settings.lua
- Modify: ForeverUI/UI/Widgets.lua
- Modify: ForeverUI/Modules/Hunter/Controller.lua
- Modify: ForeverUI/Modules/Hunter/Actions.lua
- Modify: ForeverUI/Locales.lua
- Test: tests/hunter_actions_test.lua
- Test: tests/settings_test.lua

**Interfaces:**
- Add localized Settings checkboxes for showing the aspect box and pet box; each updates only its own enabled setting and refreshes the UI.
- Group drag handles use the existing global lock and Option (macOS)/Alt (other clients) key behavior, are disabled in combat, and save each box's offset relative to the Hunter control.
- The existing reset-positions button restores both group positions to their defaults along with Hunter and XP positions.
- HunterActions.Refresh receives tri-state activeAspect; highlight an active key with a subtle teal outline and render unknown without asserting inactive.
- Register UNIT_AURA for player updates when available; also refresh active-state visuals through the existing Hunter refresh path. Secure attributes remain unchanged during aura refreshes.

- [x] Step 1: Implement localized visibility settings and refresh the displayed checks after click; defaults and persistence are already pinned by Task 1 tests.
- [x] Step 2: Add failing position-model tests for two independent offsets relative to a moved/scaled Hunter frame and reset defaults.
- [x] Step 3: Implement group-specific Option/Alt drag handles with lock/combat guards and persist offsets on drag stop; extend reset to restore both positions.
- [x] Step 4: Add failing aura-routing tests proving every known rank is queried and active state reaches the matching aspect visual.
- [x] Step 5: Query C_UnitAuras.GetPlayerAuraBySpellID safely for every rank, return unknown if the API/result is unavailable, and refresh visuals on aura changes without editing secure attributes.
- [x] Step 6: Run focused settings, Hunter-action, food, and combat-queue tests; movement, visibility, and aura cases pass.

### Task 4: Package and install the alpha for client review

**Files:**
- Modify: ForeverUI/ForeverUI.toc
- Modify: README.md
- Modify: docs/testing.md
- Modify: docs/superpowers/specs/2026-11-13-hunter-action-groups-design.md
- Modify: docs/superpowers/plans/2026-11-13-hunter-action-groups.md
- Create: dist/ForeverUI-<new-alpha-version>.zip

- [x] Step 1: Run all Lua tests with the repository Lua 5.1 interpreter; 87 tests pass.
- [x] Step 2: Syntax-check every packaged Lua file with Lua 5.1 `luac -p`.
- [x] Step 3: Inspect the complete diff and version/file list; the ZIP contains only the 24 declared addon files and notices.
- [x] Step 4: Bump the alpha version, update README and client-testing notes, and build the package with `python3 tools/package.py --output dist`.
- [x] Step 5: Verify the installed manifest before replacing only files previously installed by this project; refresh the manifest after installation.
- [ ] Step 6: Ask the user to verify /reload, 100% scale appearance, independent group positions/toggles, active-aspect highlight, and Hunter actions in the Forever client.
