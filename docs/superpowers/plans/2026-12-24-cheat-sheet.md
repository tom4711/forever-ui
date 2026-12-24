# Spickzettel Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** After switching characters, one card shows what to press, which key it is on and what is new.

**Architecture:** `Data` holds one list per class and spec with spell IDs. `Model` is pure: it filters a list by the spells the player knows, attaches keys and decides when the card is due. `Controller` reads the spell book and the action slots; `View` draws the card and the optional narrow bar.

**Tech Stack:** Lua 5.1, WoW client API through `ns.Read`, offline tests with `lua5.1 tests/run.lua`.

**Spec:** `docs/superpowers/specs/2026-12-24-alt-switching-roadmap-design.md`, "Phase 1: Spickzettel"

## Global Constraints

- Only learned spells appear in the order; later ones only under "Bald".
- Opens after login when not played for at least 2 days (1 to 60, adjustable) or when spells are new; closes with Esc or when combat starts.
- `/fui help` and the minimap menu open it at any time.
- Key column: the key, "ohne Taste", "nicht auf Leiste", or "?" when the client does not let us read it. Never guess.
- Narrow bar: off by default, movable, display only.
- Lists carry their Icy Veins source as a comment. Every text in `en` and `de`; notes at most 30 characters.
- Spells are matched by the client's localized name, so any rank's ID works.
- "New" compares against the spells known when the card was last seen. The first scan is the baseline.

## Review Focus

1. Spell book not loaded yet at login: no baseline is stored and nothing is flagged as new; the scan retries.
2. Action slot type is secret: a spell that was not found shows "?", not "nicht auf Leiste".
3. Spell sits in a macro or on a stance page: the key is still found.
4. Character without a specialization (below level 10): the class default list is shown and named as such.
5. Login or `/reload` in combat: the card does not pop up.

---

### Task 1: Lists and model

**Files:** Create `ForeverUI/Modules/CheatSheet/Data.lua`, `ForeverUI/Modules/CheatSheet/Model.lua`, `tests/cheat_sheet_test.lua`; modify `ForeverUI/Locales.lua`, `ForeverUI/ForeverUI.toc`, `tests/run.lua`.

**Interfaces (produces):**
- `ns.CheatSheetData.Lists[class][spec] = {single, aoe, before, emergency, soon}`; an entry is `{id | {ids}, "NOTE", level=, talent=, without=id}`. With several ids the first learned one is shown; `without` hides the entry once that spell is learned.
- `Model.Due(state, now, newCount) -> boolean`, `state = {enabled, days, lastPlayed}`
- `Model.New(known, seen) -> {[name]=true}, count`
- `Model.Build(list, ctx) -> {sections = {{key, numbered, rows}}, unreadable}` with `ctx = {level, known = {[name]=spellID}, nameOf(id), keyOf(name), new = {[name]=true}, heal = rows|nil}`; a row is `{name, spellID, note, key, isNew, level, talent}`
- `Model.SlotKeyCommand(slot) -> command|nil`

- [ ] Tests first: filter by learned spells, alternatives, `without`, level-sorted "soon" with at most three rows, new spells outside the list, unknown spec falls back to new and unassigned, due rules, slot to command mapping, every note exists in both languages and fits 30 characters, all 27 specs have a list.
- [ ] Implement, run, commit `feat: add cheat sheet lists and model`.

### Task 2: Controller

**Files:** Create `ForeverUI/Modules/CheatSheet/Controller.lua`, `tests/cheat_sheet_controller_test.lua`; modify `Core/Settings.lua`, `Core/Profiles.lua`, `Core/Bootstrap.lua`, `Modules/Crafting/Controller.lua` (expose `Crafting.DetectSpec(class)`).

**Interfaces (produces):** `ns.CheatSheet.Init/Refresh/Toggle/Snapshot()`; `Snapshot()` returns the header data plus the built sheet. Settings `db.cheatSheet = {enabled, days, seen, lastPlayed}` (`enabled`, `days` travel in profiles) and `db.cheatBar = {enabled=false, scale, position}`.

- [ ] Tests first: all five Review Focus lines, spells through macros, Forever UI's own keys, logout stores `lastPlayed` and `seen` only after the card was open.
- [ ] Implement, run, commit `feat: read spells and keys for the cheat sheet`.

### Task 3: Card, bar and entry points

**Files:** Create `ForeverUI/Modules/CheatSheet/View.lua`, `tests/cheat_sheet_view_test.lua`; modify `UI/MinimapMenu.lua`, `UI/Settings.lua`, `Core/Bootstrap.lua` (`/fui help`), `README.md`, `docs/testing.md`.

**Interfaces (produces):** `ns.CheatSheetView.Show(snapshot)/Hide()/IsShown()/RefreshBar(snapshot)`.

- [ ] Tests first: two columns without overlap, card hides on Esc list and combat, bar shows the single-target order, minimap menu holds both text entries.
- [ ] Implement, run the whole suite, `luac -p`, commit `feat: show the cheat sheet card and bar`, then `docs: describe the cheat sheet`.
