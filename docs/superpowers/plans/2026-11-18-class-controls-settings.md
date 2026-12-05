# Class Control Scaling and Minimap Settings Access Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** Add independent Paladin and Warlock size controls and move the settings launcher from the Hunter control to a persistent minimap button.

**Architecture:** Reuse each class module's existing saved scale and the existing Settings scale widget. Add a small dependency-free minimap button module, storing its angle in per-character settings. Initialize it at player login and remove the Hunter-local launcher.

**Tech Stack:** WoW Lua 5.1 addon API, existing ForeverUI UI widgets and SavedVariables.

**Spec:** `docs/superpowers/specs/2026-11-18-class-controls-settings-design.md`

## Global Constraints

- Keep Paladin and Warlock scale settings independent, 50%–200% in 5% steps.
- Keep a Settings launcher visible regardless of XP and class control visibility.
- Do not add a library dependency.
- Persist the minimap icon's angular position per character.

## Review Focus

- Missing or invalid saved minimap angle should use a safe default.
- Dragging the minimap button should calculate position correctly under UI scaling.
- Minimap button click must open Settings without depending on the Hunter module.
- Settings must remain available when all controls are hidden.
- Existing class scale persistence and position reset behavior must remain unchanged.

---

### Task 1: Add independent class scale settings

**Files:**
- Modify `ForeverUI/UI/Settings.lua`
- No test files (the user requested implementation; test additions/runs are not in scope for this change).

- [x] Add separate scale rows for `paladin` and `warlock`, using their localized class labels and the existing `scale` helper.
- [x] Place the two rows in the existing class-controls section without overlapping the Paladin equipment-set selectors.
- [x] Preserve existing independent `scale` values and existing position reset behavior.
- [x] Review the resulting y positions against the Settings frame's height and bottom actions.

### Task 2: Add persistent minimap Settings launcher

**Files:**
- Create `ForeverUI/UI/MinimapButton.lua`
- Modify `ForeverUI/ForeverUI.toc`
- Modify `ForeverUI/Core/Settings.lua`
- Modify `ForeverUI/Core/Bootstrap.lua`
- Modify `ForeverUI/Modules/Hunter/View.lua`
- No test files (the user requested implementation; test additions/runs are not in scope for this change).

- [x] Add `minimapButton.angle` to loaded settings, defaulting to 225 degrees when absent or invalid.
- [x] Create an ornate 36-pixel Settings icon parented to `Minimap`, position it on the minimap ring, allow dragging around the ring, and store its angle on drag stop.
- [x] Use effective scale when translating cursor coordinates to the minimap center; position the launcher from the saved angle after drag and on login.
- [x] Wire click to `ns.Options.Toggle()` and add the localized settings tooltip.
- [x] Load the module before `Core/Bootstrap.lua` and initialize it on `PLAYER_LOGIN` after settings have loaded.
- [x] Remove the Settings button and placement logic from the Hunter control; keep `/fui` as the fallback.
- [x] Review visibility and initialization paths so the icon remains available while XP/Hunter/Paladin/Warlock controls are disabled.
