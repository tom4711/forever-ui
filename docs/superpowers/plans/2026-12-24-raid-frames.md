# Rahmen Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Click-healing on the own player frame, and small raid tiles for 10 to 40 players.

**Architecture:** `Modules/Player/Click.lua` lays a secure button over the status part of the player frame. It is parented and anchored to `UIParent`, because a frame that carries or anchors a secure one becomes protected itself. `Modules/Raid/` holds the layout (Model), tiles (View) and events (Controller). Buff checks and bars are shared with the party cards.

**Spec:** `docs/superpowers/specs/2026-12-24-alt-switching-roadmap-design.md`, "Phase 5"

## Global Constraints

- Left click on the own frame targets the player, the portrait keeps its right-click menu, heal slots apply. Alt-drag still moves the frame.
- Raid tiles only in a raid, party cards only in a party. Secure frames change only out of combat.
- Tile: name in class color, health, threat border, one missing own buff, dispellable debuff, faded out of range, dead or offline as text.
- Values the client hides go straight to the widgets and are never read.
- New settings: `player.clickTarget` (on), `raid` (enabled and replaceBlizzard follow the party setting on first load; showMissingBuff on, showThreat on).

## Review Focus

1. Someone joins in combat: no secure change, layout after combat.
2. Player frame moved, scaled or hidden: the click area follows, but not in combat.
3. Group number unreadable: tiles still get a place.
4. Raid of two groups that are not 1 and 2: no empty columns.
5. Secret health: bar gets the value, no error.

### Task 1: Click area on the player frame
**Files:** create `Modules/Player/Click.lua`, `tests/player_click_test.lua`; modify `Modules/Player/Controller.lua`, `Modules/Player/View.lua` (`view.statusHeight`, money hover above the click area).
**Produces:** `PlayerClick.Sync(root, height, enabled)`.

### Task 2: Raid tiles
**Files:** create `Core/StockFrames.lua`, `Modules/Raid/{Model,View,Controller}.lua`, `tests/raid_test.lua`; modify `Modules/Party/{View,Controller}.lua`, settings, profiles, preview, locales, `.toc`, README, `docs/testing.md`.
**Produces:** `RaidModel.Layout(groups) -> positions, width, height`, `StockFrames.New(names) -> function(hide)`, `Raid.Init/Refresh/SetPreview`.
