# „Wo war ich?“ Phase 2 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task.

**Goal:** `/fui chars` shows note, last place and finished quests of every character and lets the player write notes for any of them.

**Architecture:** `JourneyModel.Stored(entry)` turns a saved entry into the same shape as `Summary`. `Journey.All()` hands these to `OverviewModel.Rows` as `journeys`; `Overview/View` draws a second line per row and one shared note input.

**Tech Stack:** Lua 5.1, offline tests with `lua5.1 tests/run.lua`.

**Spec:** `docs/superpowers/specs/2026-12-26-where-was-i-design.md`, phase 2

## Global Constraints

- Other characters show the state of their last login; quest titles only, no objectives.
- Right click edits, left click still opens crafting. Enter saves, Escape discards.
- Switched off with "Wo war ich?": no second line, no editing.

## Review Focus

1. The window redraws while a note is typed: the text stays.
2. A note for a character without an entry creates one.
3. A character known only by its journey entry gets a row.

### Task 1: Data

- [x] `JourneyModel.Stored(entry)`, `Journey.All()`, `Journey.SetNote(note, key)`, `row.journey` in `OverviewModel.Rows`, tests first.

### Task 2: View

- [x] `OverviewView.JourneyLine(journey)`, tooltip lines, note input on right click, texts in `en` and `de`, README and `docs/testing.md`, tests first.
