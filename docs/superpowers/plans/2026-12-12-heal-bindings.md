# Heal Bindings Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Healers cast heals on party members by mouse click (button + modifier) on the addon's unit frames and by mouseover key, both driven by one per-character list of eight slots.

**Architecture:** A pure `HealingModel` validates the saved list, holds the class spell catalog and builds secure attribute tables and macros. A `Healing` controller reads spell names, applies the attributes to every registered `SecureUnitButtonTemplate` frame through `CombatQueue`, and owns eight hidden macro buttons that `Core/Bindings.lua` binds like the existing key actions. A settings section edits the slots.

**Tech Stack:** Lua 5.1, WoW secure templates (`SecureUnitButtonTemplate`, `SecureActionButtonTemplate`), offline tests via `lua tests/run.lua`.

**Spec:** `docs/superpowers/specs/2026-12-12-heal-bindings-design.md`

## Global Constraints

- Healer classes only: `PRIEST`, `PALADIN`, `SHAMAN`, `DRUID`. Other classes get no list, no buttons, no changed frames.
- Eight slots per character. Saved in `ns.db.healing`, excluded from profiles.
- Secure attributes are never changed in combat; always through `ns.CombatQueue.Request("healing", ...)`. Editing in combat returns `false, ns.L.BIND_COMBAT`.
- Left click stays "target" by default; a menu combination always exists (Alt+Right when no slot holds "menu").
- WoW API only via `ns.Read`; unknown spell names make the slot inactive, never guessed.
- Every visible text in `Locales.lua`, `en` and `de`. New files in the `.toc`, new tests in `tests/run.lua`.
- Commits: conventional, English, lower case, one idea each.

## Review Focus

- Saved data from an older or hand-edited file with duplicate combos, unknown actions or more than eight slots: load must drop the bad parts, not error. (Task 1 test `HealingModel.Load drops invalid and duplicate slots`.)
- A spell name containing `;`, `[`, `]` or a newline (unreadable or odd client data): no macro is built and the slot stays inactive. (Task 1 test `HealingModel macros reject unsafe names`.)
- A hostile or dead unit under a click: the click macro must carry `help,nodead` for that frame's unit so it never heals the wrong target. (Task 1 test `HealingModel.Attributes builds click macros per unit`.)
- Learning a spell mid-session (SPELLS_CHANGED) while in combat: attributes are queued and applied after combat. (Task 2 test `Healing queues attribute changes in combat`.)
- Preview frames are plain frames without secure templates: they must not be registered. (Task 3: registration only in the non-preview branch.)

---

### Task 1: HealingModel

**Files:**
- Create: `ForeverUI/Modules/Healing/Model.lua`
- Create: `tests/healing_test.lua`
- Modify: `tests/run.lua`, `ForeverUI/ForeverUI.toc` (after `Core/FriendlyBuffs.lua`)

**Interfaces:**
- Produces `ns.HealingModel` (`M`):
  - `M.Healers` set of class tokens; `M.SlotCount = 8`.
  - `M.Catalog[class]` ordered `{ {key=string, spellID=number}, ... }` with rank-1 IDs:
    PRIEST lesserHeal 2050, heal 2054, flashHeal 2061, greaterHeal 2060, renew 139, shield 17, dispel 527, cureDisease 528, resurrection 2006;
    PALADIN holyLight 635, flashOfLight 19750, layOnHands 633, protection 1022, purify 1152, cleanse 4987, redemption 7328;
    SHAMAN healingWave 331, lesserHealingWave 8004, chainHeal 1064, curePoison 526, cureDisease 2870, ancestralSpirit 2008;
    DRUID healingTouch 5185, rejuvenation 774, regrowth 8936, removeCurse 2782, curePoison 8946, rebirth 20484.
  - Actions are `"target"`, `"menu"` or a catalog key. Combos are strings `<mod><button>` with mod in `"", "shift-", "ctrl-", "alt-"` and button `1`..`5`; `M.Combos` lists all 20 in that order (mod outer loop).
  - `M.Defaults(class) -> slots|nil`: slot 1 `{action="target", combo="1"}`, slot 2 `combo="2"` with PRIEST lesserHeal, PALADIN holyLight, SHAMAN healingWave, DRUID healingTouch; slot 3 `shift-2` PRIEST renew / DRUID rejuvenation; slot 4 `ctrl-2` PRIEST shield; slot 5 `{action="menu", combo="alt-2"}`; remaining slots `{}`.
  - `M.Load(saved) -> {enabled=boolean (default true), slots=table|nil}`; slots kept only if a table; each entry keeps a string `action` valid for any healer class or target/menu, and a `combo` from `M.Combos` not used by an earlier slot; exactly 8 entries.
  - `M.Assign(slots, index, combo) -> true | false, "conflict"`; `combo=nil` clears.
  - `M.ClickMacro(unit, name) -> "/cast [@<unit>,help,nodead] <name>" | nil`.
  - `M.KeyMacro(name) -> "/cast [@mouseover,help,nodead][@target,help,nodead][@player] <name>" | nil`.
  - `M.Attributes(slots, names, unit, menuType) -> table`: keys `<mod>type<button>` and `<mod>macrotext<button>` for all 20 combos; value `false` means "clear". target → type `"target"`; menu → type `menuType`; spell with `names[key]` → type `"macro"` plus macrotext from `ClickMacro`; spell without a name → both false. If no slot holds menu, `alt-type2 = menuType` and `alt-macrotext2 = false`.

- [ ] **Step 1: Write failing tests** in `tests/healing_test.lua`:
  - `HealingModel defaults per healer class`: PRIEST slot 2 action `lesserHeal` combo `"2"`, slot 5 `menu`/`alt-2`, `#slots == 8`; `M.Defaults("WARRIOR") == nil`.
  - `HealingModel.Load drops invalid and duplicate slots`: saved `{slots={{action="flashHeal",combo="2"},{action="bogus",combo="2"},{action="renew",combo="2"}}, enabled=false}` → slot 1 kept, slot 2 action nil, slot 3 combo nil, 8 entries, enabled false; `M.Load(nil).enabled == true` and `.slots == nil`; 12 saved slots load to 8.
  - `HealingModel.Assign rejects a used combo`: assigning `"2"` to slot 3 when slot 2 holds it returns `false, "conflict"`; assigning `nil` returns true.
  - `HealingModel macros reject unsafe names`: `ClickMacro("party1","Heal")` is `"/cast [@party1,help,nodead] Heal"`; `KeyMacro("Renew")` exact; names `"a;b"`, `"a]"`, `""`, `nil` return nil.
  - `HealingModel.Attributes builds click macros per unit`: priest defaults, names `{lesserHeal="Lesser Heal", renew="Renew"}`, unit `party2`, menuType `"togglemenu"` → `type1="target"`, `type2="macro"`, `macrotext2="/cast [@party2,help,nodead] Lesser Heal"`, `["shift-type2"]="macro"`, `["ctrl-type2"]=false` (shield unnamed), `["alt-type2"]="togglemenu"`, `type3=false`.
  - `HealingModel.Attributes restores menu without a menu slot`: slots with alt-2 holding renew and no menu → `["alt-type2"]=="togglemenu"`, `["alt-macrotext2"]==false`.
- [ ] **Step 2: Run `lua5.1 tests/run.lua`**, expect the new tests FAIL (model missing).
- [ ] **Step 3: Implement `ForeverUI/Modules/Healing/Model.lua`** with the interface above; reuse the unsafe-name rule of `Core/FriendlyBuffs.lua` (`[%c;%[%]]`).
- [ ] **Step 4: Run tests**, expect no FAIL.
- [ ] **Step 5: Commit** `feat: add healing list model with click and key macros`.

### Task 2: Healing controller, settings and key slots

**Files:**
- Create: `ForeverUI/Modules/Healing/Controller.lua`
- Modify: `ForeverUI/Core/Settings.lua` (`result.healing`), `ForeverUI/Core/Profiles.lua` (`excluded.healing = true`), `ForeverUI/Core/Bindings.lua`, `ForeverUI/Core/Bootstrap.lua` (init step after `Bindings`, refresh step), `ForeverUI/ForeverUI.toc`, `ForeverUI/Locales.lua`, `tests/healing_test.lua`

**Interfaces:**
- Consumes Task 1.
- Produces `ns.Healing`:
  - `Healing.Register(button)`: remembers a secure unit button; when initialised, queues applying its attributes. No-op for non-healers.
  - `Healing.Init()`: returns for non-healers; fills `ns.db.healing.slots` with `M.Defaults(class)` when nil; creates eight `SecureActionButtonTemplate` buttons named via `ns.Bindings.ButtonName("Heal"..i)` (1×1, mouse disabled, `RegisterForClicks("LeftButtonDown","LeftButtonUp")`, `useOnKeyDown=false`, `type="macro"`), watches them with `ns.Bindings.Watch`; listens to `SPELLS_CHANGED` and `LEARNED_SPELL_IN_SKILL_LINE`.
  - `Healing.Refresh()`: reads names for every catalog key (`C_Spell.GetSpellName`, then `GetSpellInfo`, through `ns.Read.Call`) and known state (`C_SpellBook.IsSpellKnown`, `IsPlayerSpell`, `IsSpellKnown`, as in `Modules/Priest/Controller.lua`); a spell counts only when known and named. Queues `"healing"`: for every registered button sets `M.Attributes(...)` (unit from `button:GetAttribute("unit")`, menuType from `button:GetAttribute("*type2")` or `"togglemenu"`, `false` → `nil`), or clears all managed attributes when `enabled` is false; for each key button sets `macrotext` from `M.KeyMacro` and shows it, or hides it when the slot has no usable spell; then `ns.Bindings.Refresh()`.
  - `Healing.SetAction(index, action)`, `Healing.SetCombo(index, combo)`, `Healing.SetEnabled(value)` → `true` or `false, message` (`L.BIND_COMBAT` in combat, `L.HEAL_COMBO_CONFLICT` on conflict); each calls `Refresh`.
  - `Healing.ActionLabel(action) -> string` (spell name, `L.HEAL_ACTION_TARGET`, `L.HEAL_ACTION_MENU`, `L.HEAL_ACTION_NONE`), `Healing.IsUsable(action) -> boolean`.
- `Core/Bindings.lua`: healer catalogs gain `{"Heal1".."Heal8", "BIND_HEAL_SLOT"}`; new `B.Label(entry) -> string` returns `L.BIND_HEAL_SLOT:format(i, Healing.ActionLabel(...))` for heal entries, else `L[entry[2]]`.
- Locales (en / de): `HEALING` Healing / Heilen; `HEALING_ENABLE` Click healing on frames / Klick-Heilen auf Rahmen; `HEAL_ACTION_NONE` Empty / Leer; `HEAL_ACTION_TARGET` Select target / Ziel wählen; `HEAL_ACTION_MENU` Open menu / Menü öffnen; `HEAL_NOT_LEARNED` not learned / nicht gelernt; `HEAL_COMBO_NONE` No click / Kein Klick; `HEAL_COMBO_CONFLICT` This click is already used. / Dieser Klick ist schon belegt.; `MOUSE_1`..`MOUSE_5` Left, Right, Middle, Button 4, Button 5 / Links, Rechts, Mitte, Taste 4, Taste 5; `MOD_SHIFT` Shift+, `MOD_CTRL` Ctrl+ / Strg+, `MOD_ALT` Alt+; `BIND_HEAL_SLOT` Heal %d: %s / Heilen %d: %s; `HEAL_HINT` Keys cast on the unit under the mouse, otherwise on a friendly target, otherwise on you. / Tasten wirken auf die Einheit unter der Maus, sonst auf ein freundliches Ziel, sonst auf dich.

- [ ] **Step 1: Write failing tests** in `tests/healing_test.lua` with stub frames recording `SetAttribute`:
  - `Healing applies list attributes to registered frames`: priest, Lesser Heal known and named, register a button with `unit=party1` and `*type2="togglemenu"` → `type2="macro"`, `macrotext2` for party1, `alt-type2="togglemenu"`.
  - `Healing clears its attributes when disabled`: after `SetEnabled(false)` all managed attributes are nil.
  - `Healing queues attribute changes in combat`: locked → `Refresh` sets nothing; `ns.CombatQueue.Flush()` after unlocking applies.
  - `Healing rejects edits in combat and used combos`: `SetCombo` in combat returns `false, L.BIND_COMBAT`; a used combo returns `false, L.HEAL_COMBO_CONFLICT`.
  - `Healing key buttons carry mouseover macros`: slot 2 key button `macrotext` equals `M.KeyMacro("Lesser Heal")` and is shown; an unlearned slot's button is hidden.
  - `Healing leaves other classes untouched`: WARRIOR → `Init` creates no frames, `Register` sets nothing, `ns.db.healing.slots` stays nil.
  - `Settings load healing and profiles exclude it`: `ns.Settings.Load(nil).healing.enabled == true`; `ns.Profiles.IsExcluded({"healing","slots"}) == true`.
  - `Healing locales exist in both languages`: every new key above is non-empty in `en` and `de`.
- [ ] **Step 2: Run tests**, expect FAIL.
- [ ] **Step 3: Implement** controller, settings, profiles, bindings catalog and `B.Label`, bootstrap steps, `.toc`, locales.
- [ ] **Step 4: Run tests**, expect no FAIL (existing bindings and settings tests included).
- [ ] **Step 5: Commit** `feat: apply healing list to frames and mouseover keys`.

### Task 3: Register frames and settings section

**Files:**
- Modify: `ForeverUI/Modules/Party/View.lua` (cards and pets, non-preview branch), `ForeverUI/Modules/Target/View.lua` (root, non-preview), `ForeverUI/Modules/Companion.lua` (non-preview frame), `ForeverUI/UI/Bindings.lua` (labels through `B.Label`, refreshed in the row refresher), `ForeverUI/UI/Settings.lua` (call `UI.BuildHealingOptions` in `buildClassOptions` for healer classes)
- Create: `ForeverUI/UI/Healing.lua` (`UI.BuildHealingOptions(parent, y) -> height`), `.toc` before `UI/Settings.lua`
- Test: `tests/healing_test.lua`, existing `tests/party_test.lua`, `tests/settings_window_test.lua`

**Interfaces:**
- Consumes `ns.Healing.Register`, `SetAction`, `SetCombo`, `SetEnabled`, `ActionLabel`, `IsUsable`, `M.Catalog`, `M.Combos`.
- Settings section: heading `L.HEALING`, check `L.HEALING_ENABLE`, hint `L.HEAL_HINT`, then 8 rows (30 px): index, action button opening `MenuUtil.CreateContextMenu` radios (none, target, menu, catalog spells), combo button with radios (`L.HEAL_COMBO_NONE` + 20 combos labelled modifier + mouse name), muted `L.HEAL_NOT_LEARNED` when the action is a spell that is not usable. Errors print through `ns.Print`.

- [ ] **Step 1: Write failing test** `Party cards register with healing`: load Party view with stubbed secure frames and a recording `ns.Healing.Register`; non-preview creation registers 8 buttons (4 cards, 4 pets); preview registers none.
- [ ] **Step 2: Run tests**, expect FAIL.
- [ ] **Step 3: Implement** registrations (`if ns.Healing then ns.Healing.Register(frame) end`), `UI/Healing.lua`, label change, settings call.
- [ ] **Step 4: Run tests and `luac -p` on every changed file**, expect no FAIL.
- [ ] **Step 5: Commit** `feat: heal by click on party, target and pet frames`.

### Task 4: Docs

**Files:** `README.md`, `docs/testing.md`

- [ ] **Step 1:** README: short "Heilen" section (list, defaults, keys). testing.md: in-game checks from the spec (right click heals in combat, Alt+Right menu, key over card / world player / no mouseover, `/run print(type(C_ClickBindings))`).
- [ ] **Step 2: Commit** `docs: describe click healing and its in-game checks`.
