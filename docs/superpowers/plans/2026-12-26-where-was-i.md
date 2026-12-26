# „Wo war ich?“ Phase 1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** After switching characters, the cheat sheet card says where the character was, which quests it worked on and what the player wanted to do next.

**Architecture:** `Journey/Model` is pure: it compares quest logs, orders quests by progress, cleans notes and decides when the short card is due. `Journey/Controller` reads quest log, zone, rest and taxi state into `ForeverUIJourneyDB`. `Journey/View` draws the section on the cheat sheet card; `CheatSheet/Controller` decides between the full and the short card.

**Tech Stack:** Lua 5.1, WoW client API through `ns.Read`, offline tests with `lua5.1 tests/run.lua`.

**Spec:** `docs/superpowers/specs/2026-12-26-where-was-i-design.md`, phase 1

## Global Constraints

- Note: at most 200 characters, per character, never in profiles. Enter saves, "Erledigt" deletes, `/fui note <Text>` works without the card.
- At most three quests under "Zuletzt an" and three under "Fertig", then "+N weitere".
- Full card as before (2 days or new spells). Short card after 8 hours (adjustable, 1 to 99) or with an open note, only on a real login, never on `/reload` or in combat.
- "Fertig" comes from `C_QuestLog.IsComplete`. The first complete log of a session is the baseline, not progress.
- An incomplete quest log never overwrites the stored one. Unknown values are never guessed.
- Inns, cities and flights do not count as "Unterwegs".
- Every text in `en` and `de`.

## Review Focus

1. Quest log still empty right after login: the stored quests survive and the card fills in when the log arrives.
2. Hearthstone into an inn: the zone event comes before the rest state; the inn must not replace the last place.
3. Item links or `|` codes in a note: they must not break the card.
4. Card redraws while a note is being typed: the text stays.
5. Spell book unreadable: the short card still appears.

---

### Task 1: Model and storage

**Files:** Create `ForeverUI/Modules/Journey/Model.lua`, `tests/journey_test.lua`; modify `tests/run.lua`, `ForeverUI/ForeverUI.toc`.

**Produces** (`ns.JourneyModel`):
- `Load(saved) -> {version = 1, characters = {}}`, drops fields of the wrong type
- `Observe(entry, previous, quests, now) -> marks`; `quests` = list of `{id, title, complete, failed, objectives = {{text, finished, count}}}` in log order; `previous` is the return value of the last call or nil for the baseline
- `Summary(entry, quests or nil) -> {note, zone, subzone, readable, recent, ready, moreReady, open, finished}`
- `CleanNote(text) -> string or nil`
- `Due(settings, lastPlayed, now, note) -> boolean`, `settings = {enabled, hours}`

- [x] Failing tests: baseline sets no progress; higher count, finished objective and accepted quest do; a lower count does not; removed quests vanish; recent is newest first, three at most, without finished ones; ready lists three plus the rest; notes lose links and codes and are cut at 200 UTF-8 characters; due after 8 hours or with a note.
- [x] Implement, run, commit.

### Task 2: Controller

**Files:** Create `ForeverUI/Modules/Journey/Controller.lua`, `tests/journey_controller_test.lua`; modify `Core/Settings.lua`, `Core/Profiles.lua`, `Core/Bootstrap.lua`, `Modules/Crafting/Manage.lua`, `ForeverUI.toc`.

**Produces** (`ns.Journey`): `Init()`, `Summary()`, `SetNote(text)`, `Command(text)`, `Due(now)`, `Forget(key)`. Settings `ns.db.journey = {enabled = true, hours = 8}`.

- [x] Failing tests: an incomplete log stores nothing; progress is stored; inn, flight and unknown rest state keep the last place, also when the zone event comes first; a reload is never due; notes are stored per character; `Forget` spares the current character.
- [x] Implement, run, commit.

### Task 3: Card, short card and settings

**Files:** Create `ForeverUI/Modules/Journey/View.lua`, `tests/journey_view_test.lua`; modify `Modules/CheatSheet/Controller.lua`, `Modules/CheatSheet/View.lua`, `UI/Settings.lua`, `Locales.lua`, their tests, `README.md`, `docs/testing.md`.

**Consumes:** `ns.Journey.Summary()`, `ns.Journey.Due(now)`.
**Produces:** `ns.JourneyView.Render(card, summary or nil, top, left, width) -> height`; `ns.CheatSheet.ShowJourney()`, `ns.CheatSheet.Toggle()` always ends in the full card; `snapshot.journey`, `snapshot.short`.

- [x] Failing tests: section above the spells without overlap; empty lines are missing; unreadable log is named; Enter, Escape and "Erledigt"; typed text survives a redraw; short card hides spells and offers "Zauber zeigen"; short card appears by hours, by note and without a spell book, not on reload or in combat; the short card does not mark new spells as seen.
- [x] Implement, run the whole suite, `luac -p`, commit.
