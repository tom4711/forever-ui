# Übersicht aller Charaktere Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One window "Charaktere" that says which character is worth logging in, plus one clickable chat line at login.

**Architecture:** `Modules/Overview/Model.lua` merges the crafting store and the rested rows into display rows (pure logic). `Controller.lua` collects the input and prints the login line. `View.lua` draws the rows into a page of the existing crafting window, which gets two tabs. The stores stay separate.

**Spec:** `docs/superpowers/specs/2026-12-24-alt-switching-roadmap-design.md`, "Phase 3"

## Global Constraints

- Sorted: fully rested first (longest first), then number of upgrades craftable now, then rested percent, then name. The current character is last, it is no candidate for a switch.
- Login line: at most two things, clickable, replaces "Voll erholt: …".
- `/fui craft` and shift-click keep opening "Herstellung"; `/fui chars` opens the overview.
- Expiring mail is shown from 7 days, in the login line from 3 days. No captured mail: nothing shown. An expiry in the past: nothing shown, nobody knows what happened to it.
- Unknown stays unknown: no rested data gives "–", never 0 %.
- New options `comfort.overviewLine` (login line) default on. Crafting switched off hides the tab "Herstellung" and the upgrade facts, not the overview.

## Review Focus

1. Character known to only one of the two stores: still one row.
2. Item data still loading at login: the line waits and counts only what is known.
3. Mail headers unreadable or no remaining time: no expiry stored, item counts still are.
4. The same upgrade needed by two recipients does not double what a character "holds for others".
5. Window open on "Übersicht" and `/fui craft` typed: switches the tab instead of closing.

### Task 1: Mail expiry
**Files:** `Modules/Crafting/Controller.lua`, `tests/crafting_controller_test.lua`. `ScanMail` stores `character.mailExpires` (epoch of the earliest letter with items or money, no COD) from `GetInboxHeaderInfo` days left, or nil.
- [ ] Test, implement, run, commit.

### Task 2: Shares and model
**Files:** `Modules/Crafting/Materials.lua`, create `Modules/Overview/Model.lua`, `tests/overview_test.lua`.
**Produces:** `CraftMaterials.Shares(status, crafter) -> {{char, place, item, count, to}}` (own stock first, only as much as needed, `to` is who needs it); `OverviewModel.Rows(input) -> rows`, `OverviewModel.Line(rows, format) -> facts` with input `{characters, rested, current, now, lists, coverage}`.
- [ ] Tests for order, expiry, stale data, shares; implement, run, commit.

### Task 3: Window, login line, settings
**Files:** create `Modules/Overview/Controller.lua`, `Modules/Overview/View.lua`; modify `Modules/Crafting/View.lua`, `Modules/Rested/Controller.lua`, `Core/Settings.lua`, `Core/Profiles.lua`, `Core/Bootstrap.lua`, `UI/Settings.lua`, `UI/MinimapMenu.lua`, `Locales.lua`, `.toc`, `README.md`, `docs/testing.md`.
**Produces:** `CraftingView.Open(tab, key)`, `CraftingView.Toggle()` (crafting tab), `CraftingView.ToggleOverview()`, `Overview.Rows()`, `Overview.Init()`.
- [ ] Tests for tabs, click on a row, login line, link click; implement, run, commit.
