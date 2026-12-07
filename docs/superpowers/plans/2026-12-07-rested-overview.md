# Rested Overview Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show, for every character on the account, the estimated rested bonus and "full since / full in", so Thomas knows which alt to play next.

**Architecture:** A pure `RestedModel` (estimate, learn legacy rank, sort) plus a `Rested` controller that saves each character's state to the new account-wide `ForeverUIRestedDB`. The XP bar tooltip renders the list; the controller prints a chat line at login. The XP bar's own forecast reuses the rank factor.

**Tech Stack:** Lua 5.1, WoW addon API via `ns.Read`, offline test runner `lua tests/run.lua`.

**Spec:** `docs/superpowers/specs/2026-12-07-rested-overview-design.md`

## Global Constraints

- Rates: `0.05` of a level per `8*3600` s while resting (inn, city, sleeping bag: `IsResting()` true at save time); logged out elsewhere `0.25` of that; cap `1.5` of a level.
- Legacy "Well Rested": factor `1 + 0.04 * rank`, rank 0–5, applies to rate **and** cap.
- Rank precedence: manual > learned > unknown (unknown estimates with rank 0 and shows "Rang ?").
- Estimated values always carry `~`. Unknown stays unknown, never invented.
- Characters at max level are not listed. Current character is not listed under "other characters".
- All visible text in `Locales.lua`, `en` and `de`. German UI term is „Erholt“/„Erholungsbonus“ (matches existing strings).
- New Lua files in `.toc` before `Core/Bootstrap.lua`; new tests in `tests/run.lua`. Conventional commits in English.

## Review Focus

- Saved data from an older/hand-edited file (non-numbers, negative rested, missing fields): load must drop the entry or field, never crash. Test in Task 1.
- Login after only a few minutes, or saved value already at cap: rank must not be learned (all candidate ranks predict the same). Test in Task 1.
- Character leveled since the saved snapshot (`maximum` differs): no learning. Test in Task 1.
- `UPDATE_EXHAUSTION` firing before `PLAYER_ENTERING_WORLD`: must not overwrite the saved logout state before rank learning. Test in Task 3.
- Clock going backwards (`now < at`): elapsed treated as 0, no negative "full in". Test in Task 1.

---

### Task 1: RestedModel

**Files:**
- Create: `ForeverUI/Modules/Rested/Model.lua` (`ns.RestedModel`)
- Test: `tests/rested_test.lua`, add to `tests/run.lua`
- Modify: `ForeverUI/ForeverUI.toc` (add `Modules/Rested/Model.lua` after `Modules/XP/Controller.lua`)

**Interfaces — Produces:**
- `M.Load(saved) -> {version=1, characters={[key]=entry}}`. `entry = {name:string, level:number, maximum:number, rested:number, resting:boolean, at:number, atCap:boolean, manualRank:0..5|nil, learnedRank:0..5|nil}`. Entries missing `name`, `maximum>0`, `rested>=0` or `at` are dropped; out-of-range ranks become nil.
- `M.Factor(rank) -> number` (`nil` → 1).
- `M.Rank(entry) -> rank|nil, source` with source `"manual"|"learned"|"unknown"`.
- `M.Estimate(entry, now) -> {rested, percent, cap, full:boolean, fullSince:seconds|nil, fullIn:seconds|nil}` or nil when `maximum` unusable. `percent = rested/maximum*100`. Accrual from `entry.at` to `now` at rate × (`resting` and 1 or 0.25) × factor, clamped to cap.
- `M.LearnRank(saved, live, now) -> rank|nil`. `saved` is an entry, `live = {rested, maximum}`.
- `M.Sort(rows)` sorts in place; each row has `name` and `estimate`: full first by largest `fullSince`, then non-full by smallest `fullIn`, ties by name.

- [ ] **Step 1: Write the failing tests** in `tests/rested_test.lua`:

```lua
test("rested estimate grows 5 percent per 8 hours while resting and caps at 150 percent", function()
    local M = ns.RestedModel
    local e = {name="Thyra", maximum=1000, rested=0, resting=true, at=0}
    local r = M.Estimate(e, 8*3600)
    assert(math.abs(r.rested-50)<0.01 and math.abs(r.percent-5)<0.01 and not r.full)
    assert(math.abs(r.fullIn-232*3600)<1)
    r = M.Estimate(e, 250*3600)
    assert(r.full and r.rested==1500 and math.abs(r.fullSince-10*3600)<1)
end)
test("outside a rested area the bonus grows at a quarter of the rate", function()
    local r = ns.RestedModel.Estimate({name="A", maximum=1000, rested=0, resting=false, at=0}, 8*3600)
    assert(math.abs(r.rested-12.5)<0.01)
end)
test("legacy rank raises rate and cap by 4 percent per rank", function()
    local M = ns.RestedModel
    assert(M.Factor(nil)==1 and math.abs(M.Factor(5)-1.2)<1e-9)
    local r = M.Estimate({name="A", maximum=1000, rested=0, resting=true, at=0, manualRank=5}, 1000*3600)
    assert(r.full and math.abs(r.rested-1800)<0.01 and math.abs(r.cap-1800)<0.01)
end)
test("manual rank wins over learned rank", function()
    local M = ns.RestedModel
    assert(select(2, M.Rank({manualRank=2, learnedRank=4}))=="manual" and M.Rank({manualRank=2, learnedRank=4})==2)
    assert(M.Rank({learnedRank=4})==4 and select(2, M.Rank({}))=="unknown")
end)
test("rank is learned from the real value at login", function()
    local M = ns.RestedModel
    local saved = {name="A", maximum=1000, rested=0, resting=true, at=0}
    -- rank 3: 50*1.12 per 8 h, 24 h => 168
    assert(M.LearnRank(saved, {rested=168, maximum=1000}, 24*3600)==3)
    -- capped at rank 5: 1800
    assert(M.LearnRank(saved, {rested=1800, maximum=1000}, 2000*3600)==5)
end)
test("rank is not learned when the data cannot tell ranks apart", function()
    local M = ns.RestedModel
    local saved = {name="A", maximum=1000, rested=0, resting=true, at=0}
    assert(M.LearnRank(saved, {rested=10, maximum=1000}, 2*3600)==nil, "less than 8 hours")
    assert(M.LearnRank(saved, {rested=168, maximum=1100}, 24*3600)==nil, "leveled since")
    assert(M.LearnRank(saved, {rested=400, maximum=1000}, 24*3600)==nil, "matches no rank")
end)
test("clock going backwards does not produce negative times", function()
    local r = ns.RestedModel.Estimate({name="A", maximum=1000, rested=100, resting=true, at=500}, 100)
    assert(r.rested==100 and r.fullIn>0)
end)
test("broken saved data is dropped instead of crashing", function()
    local db = ns.RestedModel.Load({version=1, characters={
        ok={name="A", level=10, maximum=1000, rested=5, resting=true, at=1, manualRank=9},
        bad={name="B", maximum="x", rested=-1, at=1}, worse=42}})
    assert(db.characters.ok and db.characters.ok.manualRank==nil and not db.characters.bad and not db.characters.worse)
    assert(next(ns.RestedModel.Load(nil).characters)==nil)
end)
test("full characters come first, longest full on top, then soonest full", function()
    local rows = {{name="C", estimate={full=false, fullIn=50}}, {name="A", estimate={full=true, fullSince=10}},
        {name="B", estimate={full=true, fullSince=99}}, {name="D", estimate={full=false, fullIn=5}}}
    ns.RestedModel.Sort(rows)
    assert(rows[1].name=="B" and rows[2].name=="A" and rows[3].name=="D" and rows[4].name=="C")
end)
```

- [ ] **Step 2:** Run `lua tests/run.lua | grep -E "FAIL|tests,"` — expected: the new tests FAIL (`RestedModel` nil).
- [ ] **Step 3: Implement** `ForeverUI/Modules/Rested/Model.lua`. `LearnRank` algorithm (not determined by the signature):

```
if live.maximum ~= saved.maximum or now - saved.at < 8*3600 then return nil end
for k = 0..5: pred[k] = min(cap_k, saved.rested + rate_k(saved.resting) * (now - saved.at))
best = argmin |pred[k] - live.rested|
gap = min over j ~= best of |pred[j] - pred[best]|
if gap <= 0 or |pred[best] - live.rested| > gap / 2 then return nil end
return best
```
- [ ] **Step 4:** Run the suite — expected: `0 failures`.
- [ ] **Step 5:** Commit `feat: rested estimate model with legacy rank`.

### Task 2: Shared forecast in the XP bar

**Files:**
- Modify: `ForeverUI/Modules/XP/Model.lua:225-235` (`RestedForecast` gets a 4th param `factor`, default 1; update comment to mention legacy)
- Modify: `ForeverUI/Modules/XP/Controller.lua:209` (pass `ns.Rested and ns.Rested.CurrentFactor and ns.Rested.CurrentFactor()`)
- Test: `tests/xp_test.lua`

**Interfaces — Consumes:** `ns.Rested.CurrentFactor() -> number` (Task 3; may be absent, then 1).

- [ ] **Step 1: Failing test** in `tests/xp_test.lua`:

```lua
test("rested forecast honors the legacy factor for rate and cap", function()
    local f = ns.XPModel.RestedForecast(0, 1000, true, 1.2)
    -- cap 1800 at 60 XP per 8 h = 30 periods = 240 h
    assert(f and math.abs(f.seconds-240*3600)<1)
    assert(not ns.XPModel.RestedForecast(1500, 1000, false, 1.2), "1500 is not full with rank 5 and not resting")
end)
```
- [ ] **Step 2:** Run, expect FAIL. **Step 3:** Implement. **Step 4:** Run, expect `0 failures`.
- [ ] **Step 5:** Commit `feat: xp rested forecast uses legacy factor`.

### Task 3: Rested controller and saved data

**Files:**
- Create: `ForeverUI/Modules/Rested/Controller.lua` (`ns.Rested`)
- Modify: `ForeverUI/ForeverUI.toc` (`## SavedVariables: ForeverUIProfilesDB, ForeverUIRestedDB`; add file after `Modules/Rested/Model.lua`)
- Modify: `ForeverUI/Core/Bootstrap.lua` (ADDON_LOADED: `ForeverUIRestedDB = ns.RestedModel.Load(ForeverUIRestedDB)`; `step("Rested","Init")` in `initSteps` before `XP`; slash `rested …` subcommands)
- Modify: `ForeverUI/Locales.lua`
- Test: `tests/rested_controller_test.lua`, add to `tests/run.lua`

**Interfaces — Produces:**
- `ns.Rested.Init()`: registers `PLAYER_ENTERING_WORLD`, `PLAYER_LOGOUT`, `PLAYER_UPDATE_RESTING`, `UPDATE_EXHAUSTION`, `PLAYER_XP_UPDATE`, `PLAYER_LEVEL_UP`. Key = `UnitName("player") .. "-" .. GetRealmName()` (name only if realm unreadable). Nothing is written until the first `PLAYER_ENTERING_WORLD`; on that event with `initial==true` it first runs `LearnRank(saved, live, now)` and stores `learnedRank`, then saves, then announces.
- `ns.Rested.Others(now) -> rows` sorted with `M.Sort`; row = `{key, name, level, estimate, rankSource}`; excludes current key and `atCap`.
- `ns.Rested.CurrentFactor() -> number`.
- `ns.Rested.SetRank(name, rank|nil) -> boolean` (manual rank, matches by name case-insensitively; returns false if no such character).
- `ns.Rested.Forget(name) -> boolean` (refuses current character).
- Slash: `/fui rested rank <Name> <0-5|?>`, `/fui rested forget <Name>`.
- Locales: `RESTED_OTHERS_FULL` (en "Fully rested: %s", de "Voll erholt: %s"), `RESTED_SINCE` ("since %s"/"seit %s"), `RESTED_RANK_MISMATCH` (en "%s: Well Rested looks like rank %d, you entered %d.", de "%s: Gut ausgeruht wirkt wie Rang %d, eingetragen ist %d."), `RESTED_RANK_SET`, `RESTED_FORGOTTEN`, `RESTED_UNKNOWN_CHARACTER`.

- [ ] **Step 1: Failing tests** (fake globals like `tests/xp_controller_test.lua`; `GetServerTime`, `UnitName`, `GetRealmName`, `UnitLevel`, `UnitXPMax`, `GetXPExhaustion`, `IsResting`, `GetMaxPlayerLevel`, `CreateFrame` capturing `OnEvent`):
  - `"logout saves the current character's rested state"`: fire `PLAYER_ENTERING_WORLD(true,false)` then `PLAYER_LOGOUT`; assert `ForeverUIRestedDB.characters["Ylva-Realm"]` has `rested`, `maximum`, `resting`, `at`.
  - `"exhaustion events before entering the world keep the saved logout state"`: preload entry with `rested=0, at=0`; fire `UPDATE_EXHAUSTION` at clock 24 h with live rested 168; assert stored `rested==0`; then `PLAYER_ENTERING_WORLD(true)` → `learnedRank==3`.
  - `"others are listed without the current character and max level characters"`.
  - `"login names other characters that are fully rested"`: capture `ns.Print`, expect one line containing `Thyra`.
  - `"a learned rank that differs from the entered rank is reported"`.
  - `"rank and forget commands match names and protect the current character"`.
- [ ] **Step 2:** Run, expect FAIL. **Step 3:** Implement (API via `R.Call`/`R.Number`/`R.Boolean`; `GetXPExhaustion` nil → 0 as in `XP/Controller.lua:119`). **Step 4:** Run, expect `0 failures`; `luac -p` on changed files.
- [ ] **Step 5:** Commit `feat: save rested state of all characters`.

### Task 4: Tooltip list and settings

**Files:**
- Modify: `ForeverUI/Modules/XP/View.lua` (`showXPTooltip`: after the forecast line, if `ns.db.xp.showOthers` and `ns.Rested`, add heading `L.RESTED_OTHERS` and one `GameTooltip:AddDoubleLine` per row)
- Modify: `ForeverUI/Core/Format.lua` (`ns.Format.Span(seconds) -> string`: `< 3600` → `L.SPAN_LESS_HOUR`, `< 86400` → `L.SPAN_HOURS:format(floor(h))`, else `L.SPAN_DAYS:format(floor(d))`)
- Modify: `ForeverUI/Core/Settings.lua` (`result.xp.showOthers = boolean(xp.showOthers, true)`), `ForeverUI/Core/Profiles.lua` (`xp.showOthers = true`)
- Modify: `ForeverUI/UI/Settings.lua` (Experience section: check `L.RESTED_SHOW_OTHERS`; number row `L.RESTED_RANK_CURRENT` 0–5 writing `manualRank` via `ns.Rested.SetRank(currentName, value)`)
- Modify: `ForeverUI/Locales.lua`
- Test: `tests/format_test.lua`, `tests/xp_test.lua` (view tooltip), `tests/settings_test.lua`

Row text: left `Name (Stufe)`; right `~180 %  voll seit 2 T` / `~140 %  voll in 9 Std`; full rows gold (`1,0.82,0.42`), others `0.79,0.85,0.84`; append grey ` · Rang ?` when `rankSource=="unknown"`.
Locales: `RESTED_OTHERS` ("Other characters"/"Andere Charaktere"), `RESTED_FULL_SINCE` ("full since %s"/"voll seit %s"), `RESTED_FULL_IN_SHORT` ("full in %s"/"voll in %s"), `RESTED_RANK_UNKNOWN` ("rank ?"/"Rang ?"), `SPAN_LESS_HOUR` ("<1 h"/"<1 Std"), `SPAN_HOURS` ("%d h"/"%d Std"), `SPAN_DAYS` ("%d d"/"%d T"), `RESTED_SHOW_OTHERS` ("Other characters in XP tooltip"/"Andere Charaktere im EP-Tooltip"), `RESTED_RANK_CURRENT` ("Well Rested rank (this character)"/"Rang „Gut ausgeruht“ (dieser Charakter)").

- [ ] **Step 1: Failing tests:** `"spans use hours below a day and days above"` (`Span(1800)=="<1 h"`, `Span(9*3600)=="9 h"`, `Span(50*3600)=="2 d"` with en locale); `"xp tooltip lists other characters with estimates"` (stub `ns.Rested.Others` returning two rows, assert lines contain `~180 %` and `Rang ?`/`rank ?`); `"xp tooltip hides other characters when switched off"`; settings test that `showOthers` defaults to true and survives load; profile completeness test already covers new field.
- [ ] **Step 2:** Run, expect FAIL. **Step 3:** Implement. **Step 4:** Run full suite, `0 failures`; `luac -p` changed files.
- [ ] **Step 5:** Commit `feat: list rested state of other characters in xp tooltip`.

### Task 5: Docs

**Files:** `README.md` (XP bullet: other characters, rank commands), `docs/testing.md` (new section: in-game checks — values after logout in inn vs outside, learned rank after ≥8 h, chat line, `/fui rested rank`, client restart needed because of new files and SavedVariables; note: no legacy API, checked 2026-12-07).

- [ ] **Step 1:** Write docs. **Step 2:** Commit `docs: rested overview usage and in-game checks`.
