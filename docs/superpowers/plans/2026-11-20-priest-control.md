# Priest Control Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a compact Priest status panel with learned buff and support actions that follow ForeverUI's existing class-control style.

**Architecture:** Add a data-only spell model, a view with a status panel and independently movable buff/support groups, and a Priest controller that detects the active class and learned spells. Extend saved settings, localized labels, the Classes tab, preview, bootstrap, and the TOC using existing module patterns.

**Tech Stack:** WoW Lua 5.1 addon APIs, secure spell buttons, SavedVariables, existing ForeverUI widgets.

**Spec:** `docs/superpowers/specs/2026-11-20-priest-control-design.md`

## Global Constraints

- Show only spells learned by the current character.
- Spell buttons act only on manual click and the current target.
- No party/raid healing frames, automation, or auto-targeting.
- Keep the two Priest action groups independently visible and movable.
- Keep all existing class controls and XP behavior intact.

## Review Focus

- Characters without learned high-rank spells must use the highest rank they do know.
- Missing aura APIs should produce an unknown outline state rather than a false active state.
- Preview buttons must remain read-only and not cast spells.
- Group movement must save under Priest settings without changing Hunter group positions.
- Combat lockdown must not change secure spell-button attributes.

---

### Task 1: Add Priest spell model and status view

**Files:**
- Create `ForeverUI/Modules/Priest/Model.lua`
- Create `ForeverUI/Modules/Priest/View.lua`

- [x] Define the planned Priest spell rank groups and return the highest learned rank for each action.
- [x] Compute active/inactive/unknown states for learned self-buff and form actions from a supplied aura query.
- [x] Create the status panel for health, mana, and Shadowform status.
- [x] Create buff and support action groups with secure spell buttons in live mode, active outlines for buffs/forms, and explanatory preview tooltips.

### Task 2: Wire Priest controller and independent group movement

**Files:**
- Create `ForeverUI/Modules/Priest/Controller.lua`
- Modify `ForeverUI/UI/Widgets.lua`
- Modify `ForeverUI/Core/Bootstrap.lua`
- Modify `ForeverUI/ForeverUI.toc`

- [x] Read current self health/mana, class, learned spell ranks, and aura status; refresh on health, power, aura, and spellbook events.
- [x] Add Priest module startup/refresh to bootstrap and load Priest model, view, and controller in the TOC.
- [x] Extend `UI.MakeGroupMovable(frame,groupName,moduleName)` so its optional third argument selects saved settings and refresh controller, defaulting to Hunter for existing callers.

### Task 3: Add settings, preview, and localized copy

**Files:**
- Modify `ForeverUI/Core/Settings.lua`
- Modify `ForeverUI/UI/Settings.lua`
- Modify `ForeverUI/UI/Preview.lua`
- Modify `ForeverUI/Locales.lua`
- Modify `README.md`

- [x] Add Priest module settings with scale, position, and independently enabled/positioned buff and support groups.
- [x] Add Priest visibility, scale, and group visibility controls in the Classes tab without overlapping the shared footer.
- [x] Add a class-appropriate read-only preview with example health/mana and active buffs.
- [x] Add English/German labels, spell names, and click guidance; document the Priest module in the README.
- [x] Review positions reset behavior so it also resets Priest panel and Priest group positions without changing scales, visibility, or minimap angle.
