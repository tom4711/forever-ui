# Gleiche Taste, gleiche Aufgabe Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One account-wide key per task ("Unterbrechen") that casts the matching spell on every class.

**Architecture:** `Core/SharedKeys.lua` knows the tasks, picks the learned spell per class and owns one hidden secure button per task. `Core/Bindings.lua` keeps being the only place that sets override bindings and adds the shared keys after the character's own.

**Spec:** `docs/superpowers/specs/2026-12-24-alt-switching-roadmap-design.md`, "Phase 2"

## Global Constraints

- A character's own key wins over a shared one. Existing bindings do not change.
- A key WoW already uses is never overridden; the row says so.
- First learned spell wins; warriors get both interrupts depending on stance.
- Saved account-wide in `ForeverUISharedKeysDB`, not in profiles.
- Works while the class button is hidden. Protected changes only through `CombatQueue`.
- Hunters and druids have no interrupt in Forever (Blizzard class deep dive, worldofwarcraft.blizzard.com/en-us/news/24301515): "hat diese Klasse nicht".

## Review Focus

1. The same key is set as a shared key and as an own key: only the own one is applied.
2. Task the class does not have: the key stays free for WoW.
3. Spell learned later: the key starts working without a reload, but not in combat.
4. Broken or foreign saved data: ignored.
5. One key for two tasks: refused.

### Task 1: Spell book helper
**Files:** `Core/Read.lua`, `Modules/CheatSheet/Controller.lua`, `tests/read_test.lua`. Move the spell book scan to `ns.Read.SpellBook() -> {[name]=spellID}|nil` and `ns.Read.SpellName(id) -> name|nil`.
- [ ] Test, move, run, commit.

### Task 2: Tasks and keys
**Files:** Create `Core/SharedKeys.lua`, `tests/shared_keys_test.lua`; modify `Core/Bindings.lua`, `Core/Bootstrap.lua`, `.toc`.
**Produces:** `SharedKeys.Load(saved)`, `.Tasks(class)`, `.Resolve(task, class, known) -> {label, macro}|nil`, `.Set(task, key) -> ok, message`, `.Key(task)`, `.Status(task)`, `.Effect(task) -> text`, `.Targets() -> {[key]=button}`; `Bindings.IsFree(key)`, `Bindings.ValidKey(key)`, `Bindings.IsOwn(key)`, `Bindings.Applied(key)`, `Bindings.Button(id)`.
- [ ] Tests for all Review Focus lines first, implement, run, commit.

### Task 3: Settings and cheat sheet
**Files:** `UI/Bindings.lua`, `Modules/CheatSheet/Controller.lua` (shared keys count as keys), `Locales.lua`, `README.md`, `docs/testing.md`.
- [ ] Section "Für alle Charaktere" above the class keys, one row per task with what it does here; heal slots only on healers.
