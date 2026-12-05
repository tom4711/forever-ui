# Settings Tabs Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** Split ForeverUI options into General and Classes tabs, with clear class-specific sections and a persistent footer.

**Architecture:** Keep the existing options frame and settings callbacks. Add two page frames and tab buttons, parent existing settings widgets to the page they belong to, and leave Preview/Reset/help in the options frame footer.

**Tech Stack:** WoW Lua 5.1 UI API and existing ForeverUI widgets.

**Spec:** `docs/superpowers/specs/2026-11-20-settings-tabs-design.md`

## Global Constraints

- Keep existing saved-variable keys, defaults, and control behavior.
- Keep the minimap Settings launcher and `/fui` behavior unchanged.
- Keep preview, reset, movement hint, and alpha note visible on both tabs.

## Review Focus

- Ensure the two pages fit above the shared footer.
- Ensure class feature rows appear only on Classes, while XP/global settings appear only on General.
- Avoid overlapping tabs, page content, and footer controls.
- Clear the ammo input focus if switching away from the Hunter settings page.
- Preserve refresh behavior after every setting change.

---

### Task 1: Build the tabbed Settings panel

**Files:**
- Modify `ForeverUI/UI/Settings.lua`
- Modify `ForeverUI/Locales.lua`

- [x] Add localized labels for the General and Classes tabs and the Hunter, Paladin, and Warlock section headers.
- [x] Create two tab buttons and two content frames inside the existing options panel.
- [x] Move XP visibility, at-cap visibility, XP size/width, display modes, and global position lock into General.
- [x] Move Hunter visibility/scale/ammo warning/action-group toggles and Paladin/Warlock settings into Classes under separate headings.
- [x] Keep Preview, Reset Positions, movement hint, and alpha note attached to the main panel footer.
- [x] Keep existing callbacks, SavedVariables, and refresh behavior; switching tabs changes visibility only and clears focus from the ammo input when leaving Classes.
- [x] Review final anchors and panel/page heights for overlap and clipping.
