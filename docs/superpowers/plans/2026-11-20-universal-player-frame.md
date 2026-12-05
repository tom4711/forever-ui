# Universal Forever Player Frame Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace Blizzard's player frame with one class-independent Forever UI control for portrait, name, numeric level, health, mana, buffs, and debuffs.

**Architecture:** Add a shared Player module with a controller that reads player state and aura events and a view that renders the data with existing Forever UI widgets. The module owns a reversible setting that hides or restores Blizzard's `PlayerFrame`; class-specific modules remain separate. Player-frame visibility changes defer until combat ends when the client restricts them.

**Tech Stack:** Lua 5.1-compatible WoW Forever addon, Interface 16001, existing `CreateFrame`, `C_UnitAuras`, `C_Spell`, and native `StatusBar` widgets.

**Spec:** [2026-11-20-universal-player-frame-design.md](../specs/2026-11-20-universal-player-frame-design.md)

## Global Constraints

- The replacement is class-independent and enabled on all classes, with a General setting to turn it off and restore the Blizzard `PlayerFrame`.
- Display the player portrait, name, numeric level, current health and mana bars, plus separate buff and debuff icon rows.
- Aura icons show duration and stack overlays when the Forever client exposes those fields to addons. They do not cast, cancel, or modify auras.
- Pass health and mana values directly to native `StatusBar` widgets so the display can use client-protected values without Lua arithmetic or comparisons.
- Preserve the class-specific Hunter, Paladin, Warlock, and Priest controls as separate modules. The universal frame does not absorb or change their actions or their per-class settings.
- Add a global visibility/replacement toggle, scale control, and independently configurable position in the General settings tab. Position reset includes the new frame.
- Hiding/restoring Blizzard's player frame must respect combat restrictions; defer the visibility change until out of combat when required.
- Forever UI must not access, clear, reassign, hide, or page Blizzard action bar slots.
- Do not add or run automated tests unless the user asks for testing or verification.

## Review Focus

- **Protected player resources:** verify implementation passes health and mana directly to `StatusBar` and never compares or formats protected values through Lua.
- **Partial or unavailable aura metadata:** verify missing names, icons, duration objects, or stack counts do not stop the player frame from rendering other data.
- **Large aura counts:** ensure helpful and harmful icons wrap into additional rows without covering the class controls or settings.
- **Combat-time replacement toggle:** ensure `PlayerFrame` is restored or hidden after combat when a setting change was deferred.
- **Existing Blizzard action bars:** inspect the complete changeset for any direct action-slot or action-page API use.

## Planned Files

- Create `ForeverUI/Modules/Player/Controller.lua`: read player resources, level, and aura lists; coordinate module visibility and deferred replacement of Blizzard's frame.
- Create `ForeverUI/Modules/Player/View.lua`: render the shared class-independent panel, resource bars, and passive aura icons.
- Modify `ForeverUI/Core/Settings.lua`: add per-character player-frame visibility, scale, and saved position with safe defaults.
- Modify `ForeverUI/Core/Bootstrap.lua` and `ForeverUI/ForeverUI.toc`: initialize the module and load it before bootstrap.
- Modify `ForeverUI/UI/Settings.lua`: add general controls for replacement and scale; include the new position in reset.
- Modify `ForeverUI/UI/Preview.lua`: show read-only player-frame sample data for every class.
- Modify `ForeverUI/Locales.lua` and `README.md`: add English/German labels and document behavior.

### Task 1: Render the shared player panel

**Files:**
- Create: `ForeverUI/Modules/Player/View.lua`
- Modify: `ForeverUI/ForeverUI.toc`

**Interfaces:**
- Produce `ns.PlayerView.Create(name, preview)` returning `{frame=..., Render(data)}`.
- `Render(data)` consumes `name`, `level`, raw `health`, `maxHealth`, raw `mana`, `maxMana`, `buffs`, `debuffs`, and `visible`.
- Aura entries carry their source spell ID plus any client-provided icon, duration object, and stack count. Fields that are absent or unreadable are omitted from that visual element only.

- [x] Build the common panel in the existing Forever style with portrait, name, numeric level, and native health/mana `StatusBar` widgets.
- [x] Add separate, display-only helpful and harmful aura rows with tooltip on hover and native cooldown visuals when duration data is available. Wrap icons into additional rows as needed.
- [x] Make preview mode display-only and use sample player data; live aura icons do not register click actions.
- [x] Add the View file to the TOC after shared UI widgets and before the Player controller.

### Task 2: Read player and aura data and replace Blizzard's frame

**Files:**
- Create: `ForeverUI/Modules/Player/Controller.lua`
- Modify: `ForeverUI/Core/Bootstrap.lua`
- Modify: `ForeverUI/ForeverUI.toc`

**Interfaces:**
- Consume `ns.PlayerView.Create(name)` and `ns.db.player`.
- Produce `ns.Player.Refresh()` and `ns.Player.Init()`.
- Pass raw resource values through unchanged for display; pass readable numeric level and `C_UnitAuras` records to the view.

- [x] Read player name, portrait, level, health, max health, mana, and max mana using the Forever client APIs, preserving protected health/power values for native widgets.
- [x] Enumerate player helpful and harmful auras with the current `C_UnitAuras` API. Keep aura icons informational and handle incomplete or inaccessible metadata without Lua operations on protected values.
- [x] Refresh for player entry, level changes, health/power changes, display-power changes, and player aura changes.
- [x] When replacement is enabled, hide Blizzard's `PlayerFrame`; when disabled, restore it. Defer visibility changes during combat until `PLAYER_REGEN_ENABLED`.
- [x] Initialize and refresh the shared Player module from bootstrap on every class. Do not gate it on Hunter, Paladin, Warlock, or Priest class detection.

### Task 3: Add settings, preview, and project documentation

**Files:**
- Modify: `ForeverUI/Core/Settings.lua`
- Modify: `ForeverUI/UI/Settings.lua`
- Modify: `ForeverUI/UI/Preview.lua`
- Modify: `ForeverUI/Locales.lua`
- Modify: `README.md`
- Modify: `ForeverUI/ForeverUI.toc`

**Interfaces:**
- Settings are available as `ns.db.player.enabled` (default `true`), `ns.db.player.scale`, and `ns.db.player.position` (default anchored near the stock top-left PlayerFrame).
- The shared Player control is shown for all classes in preview; the class-specific preview remains class-filtered.
- `ns.Player.SetReplacementEnabled(enabled)` applies or defers stock-frame visibility changes and is safe to call from the General setting.

- [x] Add a General setting to enable replacement and controls to scale the shared frame. Keep its position movable with existing global lock and Option/Alt drag behavior.
- [x] Reset the Player control position without resetting its visibility or scale.
- [x] Ensure disabling replacement restores Blizzard's frame; the aura rows remain part of the shared frame whenever it is enabled.
- [x] Add English and German strings for the player frame, level, aura sections, and settings.
- [x] Document replacement/restore behavior, display-only aura icons, and the all-classes scope in the README.
- [x] Bump the addon version from `0.1.15-alpha` to `0.1.16-alpha` and package the runtime files with `python3 tools/package.py --output /private/tmp/forever-ui-player-frame-package`.

## Handoff / Acceptance

- Review package contents and run `git diff --check`; do not add or run automated tests without user request.
- After installation, ask the user to `/reload` and review the replacement, Aura rows, General settings, and existing class controls in-game across the available classes.
- Check that disabling the replacement restores the Blizzard player frame and that the existing action bars retain their spell assignments.
