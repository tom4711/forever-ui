# Herstellung über alle Charaktere – Umsetzungsplan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ein Modul „Herstellung“ zeigt beim gewählten Charakter, welche Verbesserungen und Verbrauchsgüter die anderen Charaktere herstellen können und wie es um die Materialien steht.

**Architecture:** Reine Logik (Gewichte, Regeln, Materialien, Erfassungsstand, Listenaufbau) liegt in Models unter `ForeverUI/Modules/Crafting/` und wird offline getestet. Ein Controller erfasst pro Charakter Berufe, Rezepte, Bestände und Ausrüstung in die neue accountweite Datei `ForeverUIAltsDB`. Ein Item-Adapter übersetzt Client-Daten in eine neutrale Item-Beschreibung; View, Tooltip und Einstellungen bauen darauf auf.

**Tech Stack:** Lua 5.1, WoW-Addon-API des Forever-Clients (`## Interface: 16001`), Testlauf `lua tests/run.lua`.

**Spec:** `docs/superpowers/specs/2026-12-06-alt-crafting-design.md`

## Global Constraints

- Code, Bezeichner, Commits Englisch; README und `docs/` Deutsch. Jeder sichtbare Text in `Locales.lua` in `en` und `de`.
- Jede Datei beginnt mit `local _, ns = ...`; keine neuen Globals außer der SavedVariable `ForeverUIAltsDB`.
- Neue Lua-Datei in `ForeverUI/ForeverUI.toc` vor `Core/Bootstrap.lua`; neuer Test in die Liste in `tests/run.lua`.
- WoW-API nur über `ns.Read`; unbekannte Funktionen mit `type(fn) == "function"` absichern; Unbekanntes wird `nil`, nie geraten.
- Modulschritte über `ns.Modules.Call` bzw. die Init-/Refresh-Listen in `Core/Bootstrap.lua`.
- Commits: Conventional Commits, klein geschrieben, ein Gedanke pro Commit. Fertig heißt: Suite grün, geänderte Dateien mit `luac -p` geprüft.
- Veraltet: Rezepte, wenn die Berufsstufe seit der Erfassung gestiegen ist; Bank und Post nach mehr als 7 Tagen (`7 * 86400` Sekunden).
- „Bald“: Stufenanforderung höchstens 5 über dem Empfänger.
- Gewichte: Rang 1 = 1,0, je Rang −0,2, Minimum 0,2; nicht genannte Werte 0; Rüstung 0,02 pro Punkt; Waffen-DPS zählt 10 × höchstes Gewicht, wo Waffenschaden an erster Stelle steht, und für Zauberstäbe bei PRIEST, MAGE, WARLOCK; sonst 0. Jäger: nur Fernkampf-DPS. Klassen ohne Mana (WARRIOR, ROGUE): Intelligenz, Willenskraft, Mana pro 5 immer 0.
- Taschenänderungen höchstens einmal pro 0,5 s verarbeiten.

## Review Focus

- **Item noch nicht im Cache:** `Info` liefert `nil`; der Eintrag erscheint als „wird geladen“ und wird nach `GET_ITEM_INFO_RECEIVED` neu gebaut, statt still zu fehlen. Test in Task 6.
- **Charakter ohne jede Erfassung außer Login** (z. B. Otto ohne Bank): Liste und Tooltip werfen nicht, Coverage zeigt „–“. Test in Task 5 und 6.
- **Leerer Ausrüstungsplatz / zweiter Ring fehlt:** gilt als Wertung 0, Gewinn wird als „neu“ gezeigt, nicht als Division durch null. Test in Task 3.
- **Rezept, dessen Produkt nicht lesbar ist (Verzauberung):** wird beim Erfassen übersprungen, ohne die übrigen Rezepte zu verlieren. Test in Task 8.
- **Charakter umbenannt/gelöscht:** Daten lassen sich löschen, der aktuelle Charakter nicht (er würde sofort neu angelegt). Test in Task 1.

---

## Datenformen (von allen Tasks geteilt)

```lua
ForeverUIAltsDB = {version = 1, characters = {
  ["Ylva Sturmwolf"] = {               -- Schlüssel: Name, mit "-Realm" nur wenn GetRealmName etwas liefert
    name = "Ylva Sturmwolf", class = "HUNTER", level = 33, faction = "Alliance", spec = "BEAST_MASTERY",
    professions = {["Leatherworking"] = {skill = 105, max = 150}},     -- Schlüssel: Name wie vom Client
    recipes = {["Leatherworking"] = {skill = 105, scannedAt = 1700000000,
        list = {{item = 2300, made = 1, reagents = {{item = 2318, count = 6}, {item = 2320, count = 1}}}}}},
    items = {bags = {[2318] = 4}, bank = {}, mail = {}},
    equipped = {[5] = 12345},          -- Inventarplatz -> Item-ID
    bags = {{item = 4496, slots = 6, family = "NORMAL"}},   -- angelegte Taschen; fehlender Eintrag = leerer Taschenplatz
    scanned = {character = ts, bags = ts, bank = ts, mail = ts},
  }}}
```

Neutrale Item-Beschreibung (`ItemInfo`), geliefert von `ns.CraftItems.Info(itemID)`, `nil` wenn nicht geladen:

```lua
{id = 2300, name = "…", kind = "armor"|"weapon"|"bag"|"consumable"|"other",
 slot = "INVTYPE_CHEST", subclass = "LEATHER"|"CLOTH"|"MAIL"|"PLATE"|"SHIELD"|"BOW"|"GUN"|"CROSSBOW"|"WAND"|… ,
 minLevel = 10, bind = "pickup"|"equip"|nil, faction = nil|"Alliance"|"Horde",
 stats = {ITEM_MOD_AGILITY_SHORT = 3, ITEM_MOD_STAMINA_SHORT = 2, RESISTANCE0_NAME = 60},
 dps = 12.5, bagSlots = 6, bagFamily = "NORMAL"|"QUIVER"|"AMMO"|"SOUL",
 consumable = "HEAL"|"MANA"|"FOOD"|"STAT_FOOD"|"ARROW"|"BULLET"|nil, level = 15}
```

Spezialisierungsschlüssel: Großbuchstaben, z. B. `BEAST_MASTERY`, `RETRIBUTION`, `AFFLICTION`, `DISCIPLINE`, `FROST`, `ENHANCEMENT`.

---

### Task 1: Speicher `ForeverUIAltsDB`

**Files:**
- Create: `ForeverUI/Modules/Crafting/Store.lua`
- Modify: `ForeverUI/ForeverUI.toc` (`## SavedVariables: ForeverUIProfilesDB, ForeverUIAltsDB`, Dateieintrag)
- Modify: `ForeverUI/Core/Bootstrap.lua` (bei `ADDON_LOADED`: `ForeverUIAltsDB = ns.CraftStore.Load(ForeverUIAltsDB)`)
- Test: `tests/crafting_store_test.lua`, Eintrag in `tests/run.lua`

**Interfaces:**
- Produces: `ns.CraftStore.Load(saved) -> db`, `ns.CraftStore.Key(name, realm) -> string`, `ns.CraftStore.Character(db, key) -> table` (legt fehlende Felder an), `ns.CraftStore.Delete(db, key, currentKey) -> boolean`, `ns.CraftStore.List(db) -> {keys sortiert nach Name}`.

- [ ] **Step 1: Failing tests**

```lua
test("alts store normalizes saved data and keys characters", function()
    local ns = {}; loadAddon("Modules/Crafting/Store.lua", ns)
    local S = ns.CraftStore
    local db = S.Load(nil)
    assert(db.version == 1 and next(db.characters) == nil)
    assert(S.Key("Ylva Sturmwolf", nil) == "Ylva Sturmwolf")
    assert(S.Key("Ylva Sturmwolf", "") == "Ylva Sturmwolf")
    assert(S.Key("Otto", "Forever") == "Otto-Forever")
    local c = S.Character(db, "Otto")
    assert(c.items.bags and c.items.bank and c.items.mail and c.recipes and c.scanned and c.equipped)
    db = S.Load({version = 1, characters = {Otto = {items = "broken"}}})
    assert(type(db.characters.Otto.items.bags) == "table", "broken fields are replaced")
end)

test("a stored character can be deleted but not the current one", function()
    local ns = {}; loadAddon("Modules/Crafting/Store.lua", ns)
    local S = ns.CraftStore
    local db = S.Load({characters = {A = {name = "A"}, B = {name = "B"}}})
    assert(S.Delete(db, "B", "A") == true and db.characters.B == nil)
    assert(S.Delete(db, "A", "A") == false and db.characters.A ~= nil)
    assert(#S.List(db) == 1)
end)
```

- [ ] **Step 2:** `lua tests/run.lua` → beide FAIL (Datei fehlt).
- [ ] **Step 3:** `Store.lua` implementieren; `Load` gibt bei Nicht-Tabelle oder fremder Version ein frisches `{version = 1, characters = {}}` zurück und ersetzt Nicht-Tabellen-Felder pro Charakter.
- [ ] **Step 4:** Suite → PASS; `luac -p ForeverUI/Modules/Crafting/Store.lua ForeverUI/Core/Bootstrap.lua`.
- [ ] **Step 5:** `git commit -m "feat: keep crafting data for every character"`

### Task 2: Wertegewichte

**Files:**
- Create: `ForeverUI/Modules/Crafting/Weights.lua`
- Test: `tests/crafting_weights_test.lua`

**Interfaces:**
- Produces: `ns.CraftWeights.Specs[CLASS] = {tabs = {"SPEC1","SPEC2","SPEC3"}, default = "SPEC"}`, `ns.CraftWeights.For(class, spec) -> {stat = weight}, dpsWeight`, `ns.CraftWeights.Score(item, class, spec) -> number`.

Prioritätenlisten aus der Spec-Tabelle als Listen von Rängen, jeder Rang eine Liste von Stat-Schlüsseln (Gleichstand teilt den Rang), Kommentar mit Quell-URL. Stat-Schlüssel sind die Client-Namen `ITEM_MOD_*_SHORT` (Stärke, Beweglichkeit, Ausdauer, Intelligenz, Willenskraft, Treffer, kritische Treffer, Zaubermacht, Heilmacht, Mana pro 5, Angriffskraft, Distanz-Angriffskraft, Waffenkunde) und `"WEAPON_DPS"` als Pseudo-Wert für „Waffenschaden/Waffen-DPS“. Rüstung ist `RESISTANCE0_NAME`. Für Spezialisierungen ohne Zeile in der Spec und für WARRIOR, ROGUE, DRUID trägt der Umsetzer die Listen aus `icy-veins.com/wow-forever/<spezialisierung>-<klasse>-leveling` nach. `default` pro Klasse: die Spezialisierung der eingebauten Talentempfehlung (`HUNTER` BEAST_MASTERY, `PALADIN` RETRIBUTION, `WARLOCK` AFFLICTION, `PRIEST` DISCIPLINE, `MAGE` FROST, `SHAMAN` ENHANCEMENT).

- [ ] **Step 1: Failing tests**

```lua
test("weights follow the guide order and ignore unused stats", function()
    local ns = {}; loadAddon("Modules/Crafting/Weights.lua", ns)
    local W = ns.CraftWeights
    local hunter = W.For("HUNTER", "BEAST_MASTERY")
    assert(hunter.ITEM_MOD_AGILITY_SHORT == 0.6, "agility is third after weapon damage and hit")
    assert(hunter.ITEM_MOD_STAMINA_SHORT == 0.2)
    assert((hunter.ITEM_MOD_STRENGTH_SHORT or 0) == 0)
    local warrior = W.For("WARRIOR", W.Specs.WARRIOR.default)
    assert((warrior.ITEM_MOD_INTELLECT_SHORT or 0) == 0 and (warrior.ITEM_MOD_SPIRIT_SHORT or 0) == 0)
    assert(W.For("MAGE", nil) == W.For("MAGE", "FROST"), "no spec falls back to the class default")
end)

test("item score adds weighted stats, armor and weapon dps", function()
    local ns = {}; loadAddon("Modules/Crafting/Weights.lua", ns)
    local W = ns.CraftWeights
    local vest = {kind = "armor", stats = {ITEM_MOD_AGILITY_SHORT = 5, ITEM_MOD_SPIRIT_SHORT = 5, RESISTANCE0_NAME = 100}}
    assert(math.abs(W.Score(vest, "HUNTER", "BEAST_MASTERY") - (5 * 0.6 + 5 * 0.2 + 100 * 0.02)) < 1e-6)
    local spiritRobe = {kind = "armor", stats = {ITEM_MOD_SPIRIT_SHORT = 8}}
    assert(W.Score(spiritRobe, "WARRIOR", W.Specs.WARRIOR.default) == 0)
    local bow = {kind = "weapon", slot = "INVTYPE_RANGED", subclass = "BOW", dps = 10, stats = {}}
    assert(W.Score(bow, "HUNTER", "BEAST_MASTERY") == 100, "weapon damage first: 10 x top weight 1.0 per dps")
    local sword = {kind = "weapon", slot = "INVTYPE_WEAPON", subclass = "SWORD1H", dps = 10, stats = {ITEM_MOD_AGILITY_SHORT = 2}}
    assert(math.abs(W.Score(sword, "HUNTER", "BEAST_MASTERY") - 1.2) < 1e-6, "hunter melee counts stats only")
    local wand = {kind = "weapon", slot = "INVTYPE_RANGEDRIGHT", subclass = "WAND", dps = 8, stats = {}}
    assert(W.Score(wand, "PRIEST", "DISCIPLINE") == 80)
    local staff = {kind = "weapon", slot = "INVTYPE_2HWEAPON", subclass = "STAFF", dps = 8, stats = {}}
    assert(W.Score(staff, "PRIEST", "DISCIPLINE") == 0, "caster melee dps counts 0")
end)
```

- [ ] **Step 2:** Suite → FAIL.
- [ ] **Step 3:** `Weights.lua` implementieren.
- [ ] **Step 4:** Suite → PASS; `luac -p`.
- [ ] **Step 5:** `git commit -m "feat: weigh item stats per class and spec"`

### Task 3: Tragbarkeit, Verbesserungen, Taschen, Verbrauchsgüter

**Files:**
- Create: `ForeverUI/Modules/Crafting/Rules.lua`
- Test: `tests/crafting_rules_test.lua`

**Interfaces:**
- Consumes: `ns.CraftWeights.Score`.
- Produces:
  - `ns.CraftRules.CanWear(item, recipient) -> boolean` (`recipient` ist ein Charakter-Eintrag aus Task 1)
  - `ns.CraftRules.SlotsFor(itemSlot) -> {inventorySlot, …}` (z. B. `INVTYPE_FINGER` → `{11, 12}`)
  - `ns.CraftRules.Upgrade(item, recipient, equippedInfo) -> gain|nil` mit `equippedInfo(slot) -> ItemInfo|nil`; `gain = {score, old, percent|nil}`; `percent == nil` heißt „neu“ (leerer Platz oder alte Wertung 0)
  - `ns.CraftRules.BagUpgrade(item, recipient) -> extraSlots|nil`
  - `ns.CraftRules.Consumable(item, recipient) -> group|nil` (`"HEAL"`, `"MANA"`, `"FOOD"`, `"STAT_FOOD"`, `"AMMO"`)
  - `ns.CraftRules.BestPerGroup(entries) -> entries` (behält pro Gruppe den Eintrag mit höchstem `item.level`)
  - `ns.CraftRules.Bound(item, crafterKey, recipientKey) -> boolean` (true = gesperrt)

Rüstungstabelle (Spec): CLOTH alle; LEATHER alle außer MAGE, PRIEST, WARLOCK; MAIL HUNTER und SHAMAN ab 40, WARRIOR und PALADIN immer; PLATE WARRIOR und PALADIN ab 40; SHIELD WARRIOR, PALADIN, SHAMAN. Waffentabelle pro Klasse legt der Umsetzer an (Spec überlässt sie ihm). Munition: ARROW für BOW/CROSSBOW, BULLET für GUN, nur HUNTER. MANA nur für Klassen mit Mana.

- [ ] **Step 1: Failing tests**

```lua
local function load()
    local ns = {}; loadAddon("Modules/Crafting/Weights.lua", ns); loadAddon("Modules/Crafting/Rules.lua", ns)
    return ns.CraftRules
end
local thyra = {name = "Thyra", class = "SHAMAN", level = 10, spec = "ENHANCEMENT", faction = "Alliance", bags = {{slots = 6, family = "NORMAL"}, {slots = 4, family = "NORMAL"}}}
local ylva = {name = "Ylva", class = "HUNTER", level = 33, spec = "BEAST_MASTERY", faction = "Alliance", bags = {}}

test("wearability follows armor type, level and faction", function()
    local R = load()
    assert(R.CanWear({kind = "armor", subclass = "LEATHER", slot = "INVTYPE_CHEST", minLevel = 10}, thyra))
    assert(not R.CanWear({kind = "armor", subclass = "LEATHER", slot = "INVTYPE_CHEST", minLevel = 11}, thyra))
    assert(not R.CanWear({kind = "armor", subclass = "MAIL", slot = "INVTYPE_CHEST", minLevel = 10}, thyra), "mail from 40")
    assert(not R.CanWear({kind = "armor", subclass = "PLATE", slot = "INVTYPE_CHEST", minLevel = 1},
        {class = "PALADIN", level = 39}))
    assert(R.CanWear({kind = "armor", subclass = "PLATE", slot = "INVTYPE_CHEST", minLevel = 1}, {class = "PALADIN", level = 40}))
    assert(not R.CanWear({kind = "armor", subclass = "CLOTH", slot = "INVTYPE_CHEST", minLevel = 1, faction = "Horde"}, thyra))
end)

test("an upgrade beats the weaker of two rings and an empty slot is new", function()
    local R = load()
    local ring = {kind = "armor", slot = "INVTYPE_FINGER", minLevel = 1, stats = {ITEM_MOD_AGILITY_SHORT = 5}}
    local strong = {stats = {ITEM_MOD_AGILITY_SHORT = 10}}
    local weak = {stats = {ITEM_MOD_AGILITY_SHORT = 2}}
    local gain = R.Upgrade(ring, ylva, function(slot) return slot == 11 and strong or weak end)
    assert(gain and math.abs(gain.percent - 150) < 1e-6, "compares with the weaker ring")
    gain = R.Upgrade(ring, ylva, function(slot) return slot == 11 and strong or nil end)
    assert(gain and gain.percent == nil, "an empty ring slot is new")
    assert(R.Upgrade(ring, ylva, function() return strong end) == nil)
end)

test("bound items count only for their crafter", function()
    local R = load()
    assert(R.Bound({bind = "pickup"}, "Ylva", "Thyra") == true)
    assert(R.Bound({bind = "pickup"}, "Ylva", "Ylva") == false)
    assert(R.Bound({bind = "equip"}, "Ylva", "Thyra") == false)
end)

test("bags must beat the smallest bag and special bags need their class", function()
    local R = load()
    assert(R.BagUpgrade({kind = "bag", bagSlots = 6, bagFamily = "NORMAL"}, thyra) == 2)
    assert(R.BagUpgrade({kind = "bag", bagSlots = 4, bagFamily = "NORMAL"}, thyra) == nil)
    assert(R.BagUpgrade({kind = "bag", bagSlots = 4, bagFamily = "NORMAL"}, ylva) == 4, "an empty bag slot takes any bag")
    assert(R.BagUpgrade({kind = "bag", bagSlots = 8, bagFamily = "QUIVER"}, thyra) == nil)
    assert(R.BagUpgrade({kind = "bag", bagSlots = 8, bagFamily = "QUIVER"}, ylva) == 8)
end)

test("consumables match class, ranged weapon and keep the best rank", function()
    local R = load()
    local warrior = {class = "WARRIOR", level = 20}
    assert(R.Consumable({kind = "consumable", consumable = "MANA", minLevel = 1}, warrior) == nil)
    assert(R.Consumable({kind = "consumable", consumable = "HEAL", minLevel = 1}, warrior) == "HEAL")
    local hunterGun = {class = "HUNTER", level = 33, rangedSubclass = "GUN"}
    assert(R.Consumable({kind = "consumable", consumable = "ARROW", minLevel = 1}, hunterGun) == nil)
    assert(R.Consumable({kind = "consumable", consumable = "BULLET", minLevel = 1}, hunterGun) == "AMMO")
    assert(R.Consumable({kind = "consumable", consumable = "BULLET", minLevel = 1}, thyra) == nil)
    local best = R.BestPerGroup({
        {group = "HEAL", item = {level = 5}}, {group = "HEAL", item = {level = 15}},
        {group = "FOOD", item = {level = 10}}, {group = "STAT_FOOD", item = {level = 5}},
    })
    assert(#best == 3)
end)
```

`recipient.rangedSubclass` setzt Task 6 aus `equipped[18]` über `ItemInfo.subclass`.

- [ ] **Step 2:** Suite → FAIL.
- [ ] **Step 3:** `Rules.lua` implementieren. `percent = (score - old) / old * 100` nur bei `old > 0`.
- [ ] **Step 4:** Suite → PASS; `luac -p`.
- [ ] **Step 5:** `git commit -m "feat: decide which crafted items suit a character"`

### Task 4: Materialstatus mit einer Stufe Zwischenprodukte

**Files:**
- Create: `ForeverUI/Modules/Crafting/Materials.lua` (enthält auch die Händlerwaren-Tabelle `ns.CraftMaterials.Vendor = {[itemID] = true}`)
- Test: `tests/crafting_materials_test.lua`

**Interfaces:**
- Produces: `ns.CraftMaterials.Status(recipe, crafterKey, characters, recipesByItem, now) -> result`
  - `recipesByItem[itemID] = {{crafter = key, recipe = recipe}, …}` in stabiler Reihenfolge (Charakter-Schlüssel sortiert)
  - `result = {state = 1|2|3, parts = {{item, need, vendor = bool, sources = {{char, place, count, stale}}, via = {crafter, recipe}|nil, missing = n}}}`
  - `place` ist `"bags"`, `"bank"` oder `"mail"`; `stale = true` bei Bank/Post älter als 7 Tage. `sources` listet nur Orte mit Menge > 0, pro Charakter in der Reihenfolge Taschen, Bank, Post, Charaktere nach Schlüssel sortiert, der Hersteller zuerst.
- Produces: `ns.CraftMaterials.ByItem(characters) -> recipesByItem`.

Regeln: Zustand 1, wenn der Hersteller jedes Nicht-Händler-Material selbst (Taschen + Bank + Post) in voller Menge hat. Zustand 2, wenn alle Mengen über alle Charaktere reichen oder ein fehlender Rest über das erste Rezept in `recipesByItem` gedeckt ist, dessen Nicht-Händler-Materialien für `ceil(rest / made)` Herstellungen über alle Charaktere reichen (nur eine Stufe). Sonst 3 mit `missing`. Händlerwaren haben `vendor = true`, nie `missing`. Die Mengen verschiedener Teile werden unabhängig gezählt.

- [ ] **Step 1: Failing tests**

```lua
local function load() local ns = {}; loadAddon("Modules/Crafting/Materials.lua", ns); return ns.CraftMaterials end
local NOW = 1000000
local function char(bags, bank, mail, recipes)
    return {items = {bags = bags or {}, bank = bank or {}, mail = mail or {}}, recipes = recipes or {},
        scanned = {bags = NOW, bank = NOW, mail = NOW}}
end
local vest = {item = 100, made = 1, reagents = {{item = 2318, count = 6}}}

test("the crafter's own stock makes a recipe craftable now and names the bank", function()
    local M = load()
    local chars = {Ylva = char({[2318] = 2}, {[2318] = 4})}
    local r = M.Status(vest, "Ylva", chars, {}, NOW)
    assert(r.state == 1)
    local bank = r.parts[1].sources[2]
    assert(bank.place == "bank" and bank.count == 4)
end)

test("materials spread over characters are state two with sources", function()
    local M = load()
    local chars = {Ylva = char({[2318] = 2}), Otto = char(nil, {[2318] = 4}), Thyra = char()}
    local r = M.Status(vest, "Ylva", chars, {}, NOW)
    assert(r.state == 2 and #r.parts[1].sources == 2)
end)

test("a missing amount is state three", function()
    local M = load()
    local r = M.Status(vest, "Ylva", {Ylva = char({[2318] = 2})}, {}, NOW)
    assert(r.state == 3 and r.parts[1].missing == 4)
end)

test("an intermediate one level deep makes missing bars obtainable", function()
    local M = load()
    local bars = {item = 2840, made = 1, reagents = {{item = 2770, count = 1}}}     -- copper bar from copper ore
    local plate = {item = 200, made = 1, reagents = {{item = 2840, count = 4}}}
    local chars = {Seraphine = char(nil, nil, nil, {Mining = {list = {bars}}}), Otto = char(nil, {[2770] = 8})}
    local byItem = M.ByItem(chars)
    local r = M.Status(plate, "Seraphine", chars, byItem, NOW)
    assert(r.state == 2 and r.parts[1].via.crafter == "Seraphine")
    local deep = {item = 300, made = 1, reagents = {{item = 200, count = 1}}}
    assert(M.Status(deep, "Seraphine", chars, byItem, NOW).state == 3, "two levels deep are not followed")
end)

test("vendor reagents never block craftable now and old bank stock is stale", function()
    local M = load()
    M.Vendor[2320] = true
    local recipe = {item = 100, made = 1, reagents = {{item = 2318, count = 1}, {item = 2320, count = 1}}}
    local ylva = char(nil, {[2318] = 1})
    ylva.scanned.bank = NOW - 8 * 86400
    local r = M.Status(recipe, "Ylva", {Ylva = ylva}, {}, NOW)
    assert(r.state == 1 and r.parts[2].vendor == true and r.parts[2].missing == nil)
    assert(r.parts[1].sources[1].stale == true)
end)
```

- [ ] **Step 2:** Suite → FAIL.
- [ ] **Step 3:** `Materials.lua` implementieren; Händlertabelle mit Faden, Flussmittel, Salz, Farbstoffen und Phiolen (Item-IDs aus Wowhead Classic, Kommentar mit Namen).
- [ ] **Step 4:** Suite → PASS; `luac -p`.
- [ ] **Step 5:** `git commit -m "feat: check crafting materials across characters"`

### Task 5: Erfassungsstand

**Files:**
- Create: `ForeverUI/Modules/Crafting/Coverage.lua`
- Test: `tests/crafting_coverage_test.lua`

**Interfaces:**
- Produces: `ns.CraftCoverage.Rows(characters, now) -> {{key, cells = {{area, state = "ok"|"stale"|"missing", at = ts|nil, hint = locale key}}}}`. Bereiche: `"bags"`, `"bank"`, `"mail"`, dann je Beruf aus `professions` ohne Sammelberufe (`Skinning`, `Herbalism`, `Fishing`, `First Aid` und deutsche Namen `Kürschnerei`, `Kräuterkunde`, `Angeln`, `Erste Hilfe`). Bergbau bleibt (Verhüttung).
- Hints: `CRAFT_HINT_BAGS`, `CRAFT_HINT_BANK`, `CRAFT_HINT_MAIL`, `CRAFT_HINT_RECIPES` (mit `%s` für den Beruf).

- [ ] **Step 1: Failing test**

```lua
test("coverage marks missing, stale and current areas", function()
    local ns = {}; loadAddon("Modules/Crafting/Coverage.lua", ns)
    local NOW = 1000000
    local chars = {
        Ylva = {professions = {Leatherworking = {skill = 110}, Skinning = {skill = 218}},
            recipes = {Leatherworking = {skill = 105, scannedAt = NOW}},
            scanned = {bags = NOW, bank = NOW - 8 * 86400}},
        Otto = {professions = {}, recipes = {}, scanned = {bags = NOW}},
    }
    local rows = ns.CraftCoverage.Rows(chars, NOW)
    local function cell(key, area)
        for _, row in ipairs(rows) do if row.key == key then
            for _, c in ipairs(row.cells) do if c.area == area then return c end end end end
    end
    assert(cell("Ylva", "bags").state == "ok")
    assert(cell("Ylva", "bank").state == "stale")
    assert(cell("Ylva", "mail").state == "missing" and cell("Ylva", "mail").hint == "CRAFT_HINT_MAIL")
    assert(cell("Ylva", "Leatherworking").state == "stale", "skill rose since the scan")
    assert(cell("Ylva", "Skinning") == nil)
    assert(cell("Otto", "bank").state == "missing")
end)
```

- [ ] **Step 2:** Suite → FAIL. **Step 3:** implementieren. **Step 4:** PASS, `luac -p`.
- [ ] **Step 5:** `git commit -m "feat: show which character data is missing or old"`

### Task 6: Liste für einen Empfänger

**Files:**
- Create: `ForeverUI/Modules/Crafting/List.lua`
- Test: `tests/crafting_list_test.lua`

**Interfaces:**
- Consumes: Tasks 2–4.
- Produces: `ns.CraftList.Build(characters, recipientKey, info, now) -> {upgrades = entries, soon = entries, consumables = entries, loading = n}`
  - `info(itemID) -> ItemInfo|nil`
  - `entry = {item = ItemInfo, crafter = key, profession = name, own = bool, gain = gain|nil, extraSlots = n|nil, group = string|nil, status = result}`
  - Sortierung: `upgrades` nach `status.state` aufsteigend, dann `gain.score - gain.old` absteigend (Taschen nach `extraSlots`); `consumables` nach Zustand, dann Gruppe; `soon` nach `minLevel`.
  - Items mit `info == nil` zählen in `loading` und erscheinen nicht.

- [ ] **Step 1: Failing tests**

```lua
local function load()
    local ns = {}
    for _, f in ipairs({"Weights", "Rules", "Materials", "List"}) do loadAddon("Modules/Crafting/" .. f .. ".lua", ns) end
    return ns.CraftList
end
local NOW = 1000000
local items = {
    [100] = {id = 100, kind = "armor", subclass = "LEATHER", slot = "INVTYPE_CHEST", minLevel = 8, stats = {ITEM_MOD_STRENGTH_SHORT = 4}, level = 12},
    [101] = {id = 101, kind = "armor", subclass = "LEATHER", slot = "INVTYPE_LEGS", minLevel = 14, stats = {ITEM_MOD_STRENGTH_SHORT = 4}, level = 16},
    [102] = {id = 102, kind = "consumable", consumable = "HEAL", minLevel = 1, level = 5},
    [103] = {id = 103, kind = "consumable", consumable = "MANA", minLevel = 1, level = 5},
    [2318] = {id = 2318, kind = "other"},
}
local function chars()
    return {
        Ylva = {class = "HUNTER", level = 33, professions = {}, equipped = {}, bags = {},
            items = {bags = {[2318] = 12}, bank = {}, mail = {}}, scanned = {bags = NOW},
            recipes = {Leatherworking = {list = {
                {item = 100, made = 1, reagents = {{item = 2318, count = 6}}},
                {item = 101, made = 1, reagents = {{item = 2318, count = 6}}},
                {item = 999, made = 1, reagents = {}}}}}},
        Lunessa = {class = "PRIEST", level = 10, professions = {}, equipped = {}, bags = {},
            items = {bags = {}, bank = {}, mail = {}}, scanned = {},
            recipes = {Alchemy = {list = {{item = 102, made = 1, reagents = {}}, {item = 103, made = 1, reagents = {}}}}}},
        Thyra = {class = "SHAMAN", level = 10, spec = "ENHANCEMENT", professions = {}, equipped = {}, bags = {},
            items = {bags = {}, bank = {}, mail = {}}, scanned = {}, recipes = {}},
    }
end

test("the list sorts upgrades, soon items and consumables for the recipient", function()
    local L = load()
    local list = L.Build(chars(), "Thyra", function(id) return items[id] end, NOW)
    assert(#list.upgrades == 1 and list.upgrades[1].item.id == 100 and list.upgrades[1].crafter == "Ylva")
    assert(list.upgrades[1].status.state == 1 and list.upgrades[1].gain.percent == nil)
    assert(#list.soon == 1 and list.soon[1].item.id == 101, "four levels ahead is soon")
    assert(#list.consumables == 2, "shaman uses heal and mana potions")
    assert(list.loading == 1, "item 999 is not loaded yet")
end)

test("a recipient with nothing captured still gets a list", function()
    local L = load()
    local c = chars(); c.Otto = {class = "WARRIOR", level = 5}
    local ok, list = pcall(L.Build, c, "Otto", function(id) return items[id] end, NOW)
    assert(ok and #list.consumables == 1, "warrior skips the mana potion")
end)
```

- [ ] **Step 2:** Suite → FAIL. **Step 3:** implementieren (Upgrade-Kandidaten mit `minLevel` bis `level + 5` prüfen; über der Stufe → `soon`). **Step 4:** PASS, `luac -p`.
- [ ] **Step 5:** `git commit -m "feat: list what other characters can craft for one character"`

### Task 7: Item-Adapter

**Files:**
- Create: `ForeverUI/Modules/Crafting/Items.lua`
- Modify: `ForeverUI/Locales.lua` (Muster `CRAFT_PATTERN_BAG_SLOTS` en `"(%d+) Slot"`, de `"(%d+) Platz"`; `CRAFT_PATTERN_HEAL` en `"health"`, de `"Gesundheit"`; `CRAFT_PATTERN_MANA` en `"mana"`, de `"Mana"`; `CRAFT_PATTERN_WELL_FED` en `"Well Fed"`, de `"Satt"`)
- Test: `tests/crafting_items_test.lua`

**Interfaces:**
- Produces: `ns.CraftItems.Info(itemID) -> ItemInfo|nil`, `ns.CraftItems.Request(itemID)`.

Quellen über `ns.Read`: `C_Item.GetItemInfo` (classID, subclassID, equipLoc, minLevel, itemLevel, bindType), `C_Item.GetItemStats` falls Funktion, sonst Zeilen aus `C_TooltipInfo.GetItemByID`; DPS aus Stat `ITEM_MOD_DAMAGE_PER_SECOND_SHORT`; Taschenplätze und Verbrauchsart aus Tooltip-Zeilen mit den Locale-Mustern. classID-Zuordnung: 2 Waffe, 4 Rüstung (Subklassen 1 CLOTH, 2 LEATHER, 3 MAIL, 4 PLATE, 6 SHIELD), 1 Tasche (Subklasse 1 SOUL), 11 Köcher (2 QUIVER, 3 AMMO), 6 Projektil (2 ARROW, 3 BULLET), 0 Verbrauch (Trank und Essen nach Muster; Trank ohne Heil-/Mana-Muster → `consumable = nil`).

- [ ] **Step 1: Failing tests** – mit `withGlobals` gefälschtes `C_Item`:
  - nicht geladenes Item (`GetItemInfo` liefert nil) → `Info` gibt `nil` und ruft `RequestLoadItemDataByID` einmal.
  - Lederweste classID 4/2 mit `GetItemStats` `{ITEM_MOD_AGILITY_SHORT = 3, RESISTANCE0_NAME = 60}` → `kind == "armor"`, `subclass == "LEATHER"`, `stats.ITEM_MOD_AGILITY_SHORT == 3`, `bind == "pickup"` bei bindType 1.
  - Trank classID 0 mit Tooltip-Zeile „Stellt 70 bis 90 Gesundheit wieder her“ (deDE) → `consumable == "HEAL"`; Elixier ohne Muster → `consumable == nil`.
  - Tasche classID 1/0 mit Zeile „6 Platz Tasche“ → `bagSlots == 6`, `bagFamily == "NORMAL"`.
  - Fehlt `GetItemStats` und `C_TooltipInfo`, wirft `Info` nicht und liefert `stats = {}`.
- [ ] **Step 2:** Suite → FAIL. **Step 3:** implementieren. **Step 4:** PASS, `luac -p`.
- [ ] **Step 5:** `git commit -m "feat: describe items for crafting suggestions"`

### Task 8: Erfassung im Spiel

**Files:**
- Create: `ForeverUI/Modules/Crafting/Controller.lua`
- Modify: `ForeverUI/Core/Bootstrap.lua` (`step("Crafting", "Init")` in `initSteps`)
- Modify: `docs/testing.md` (neuer Abschnitt „Herstellung“ mit den Spielprüfungen aus der Spec)
- Test: `tests/crafting_controller_test.lua`

**Interfaces:**
- Consumes: `ns.CraftStore`, `ns.CraftWeights.Specs`.
- Produces: `ns.Crafting.Init()`, `ns.Crafting.CurrentKey() -> string`, `ns.Crafting.ScanCharacter()`, `ns.Crafting.ScanBags()`, `ns.Crafting.ScanBank()`, `ns.Crafting.ScanMail()`, `ns.Crafting.ScanRecipes()`, `ns.Crafting.OnChange(fn)` (Rückruf nach jeder Erfassung, für View und Tooltip).

Ereignisse: `PLAYER_LOGIN`/`PLAYER_LEVEL_UP`/`SKILL_LINES_CHANGED`/`CHARACTER_POINTS_CHANGED`/`PLAYER_EQUIPMENT_CHANGED` → `ScanCharacter`; `BAG_UPDATE` (gebündelt 0,5 s über `C_Timer.After`) → `ScanBags`, bei offener Bank zusätzlich `ScanBank`; `BANKFRAME_OPENED`, `PLAYERBANKSLOTS_CHANGED` → `ScanBank`; `MAIL_INBOX_UPDATE` → `ScanMail`; `TRADE_SKILL_SHOW`/`TRADE_SKILL_UPDATE`/`CRAFT_SHOW`/`CRAFT_UPDATE` → `ScanRecipes`. Jede Registrierung über `pcall`, weil der Client Ereignisse fehlen lassen kann.

APIs (alle per `type(fn) == "function"` geprüft): Berufe `GetNumSkillLines`/`GetSkillLineInfo`; Spezialisierung `GetSpecialization` → `Specs[class].tabs[index]`, sonst Baum mit den meisten Punkten über `GetNumTalentTabs`/`GetTalentTabInfo`, sonst `nil` (Weights fällt auf `default`); Rezepte klassisch `GetTradeSkillLine`, `GetNumTradeSkills`, `GetTradeSkillInfo` (Typ `"header"` überspringen), `GetTradeSkillItemLink`, `GetTradeSkillNumMade`, `GetTradeSkillNumReagents`, `GetTradeSkillReagentInfo`, `GetTradeSkillReagentItemLink`; Verzauberkunst über die `Craft*`-Gegenstücke; Taschen `C_Container.GetContainerNumSlots`/`GetContainerItemInfo` (Taschen 0–4; Bank −1 und 5 bis `4 + NUM_BANKBAGSLOTS`); angelegt `GetInventoryItemID("player", 1..19)`; Taschenplätze 20–23 über `GetInventoryItemID` und `C_Container.GetContainerNumSlots`; Post `GetInboxNumItems`, `GetInboxItem(i, a)` für `a = 1..ATTACHMENTS_MAX_RECEIVE`. Fraktion über `UnitFactionGroup("player")`. Die Erfassung prüft `comfort.crafting` nicht: Sie läuft auch bei ausgeschaltetem Modul (Spec). Ein Rezept ohne Item-Link (Verzauberung) wird übersprungen. Ein Lesefehler mitten in der Liste ersetzt die gespeicherte Liste nicht.

- [ ] **Step 1: Failing tests** (globale Fakes mit `withGlobals`):
  - Tradeskill mit Header, zwei Rezepten und einer Verzauberung ohne Link → gespeichert sind genau zwei Rezepte mit Item-ID, `made` und Materialien; `recipes.Leatherworking.skill == 105` und `scannedAt` gesetzt.
  - `GetTradeSkillReagentInfo` wirft beim zweiten Rezept → vorherige Liste bleibt unverändert.
  - Taschen- und Bankerfassung zählen Stapel derselben ID zusammen und setzen `scanned.bags`/`scanned.bank`.
  - `GetSpecialization` fehlt, Talentbaum 3 hat die meisten Punkte → `spec == Specs.SHAMAN.tabs[3]`; null Punkte → `spec == nil`.
  - Fünf `BAG_UPDATE` in Folge lösen genau einen `ScanBags` aus (gefälschtes `C_Timer.After`).
- [ ] **Step 2:** Suite → FAIL. **Step 3:** implementieren. **Step 4:** PASS, `luac -p`.
- [ ] **Step 5:** `git commit -m "feat: capture professions, recipes and stock per character"`

### Task 9: Tooltip-Zeilen und Komfort-Einstellungen

**Files:**
- Create: `ForeverUI/Modules/Crafting/Tooltip.lua`
- Modify: `ForeverUI/Core/Settings.lua` (`comfort.crafting = true`, `comfort.tooltipCraftedBy = true`, `comfort.tooltipOwned = true`, Standard jeweils `true`)
- Modify: `ForeverUI/Core/Profiles.lua` (die drei Felder in `comfort`)
- Modify: `ForeverUI/UI/Settings.lua` (drei Häkchen unter **Komfort**)
- Modify: `ForeverUI/Locales.lua` (`CRAFT_ENABLE` „Herstellung anzeigen“ / „Show crafting“, `CRAFT_TOOLTIP_BY` „Herstellbar von“ / „Craftable by“, `CRAFT_TOOLTIP_OWNED` „Im Besitz“ / „Owned by“, `SHOW_CRAFT_TOOLTIP_BY`, `SHOW_CRAFT_TOOLTIP_OWNED`)
- Modify: `ForeverUI/Core/Bootstrap.lua` (`step("CraftTooltip", "Init")`)
- Test: `tests/crafting_tooltip_test.lua`, `tests/settings_test.lua` (Standards)

**Interfaces:**
- Consumes: `ForeverUIAltsDB`, `ns.Crafting.CurrentKey`.
- Produces: `ns.CraftTooltip.Lines(characters, itemID, currentKey) -> {{label, value}}` (rein, getestet) und `ns.CraftTooltip.Init()` (hängt sich wie `ItemTooltips` an `TooltipDataProcessor`).

Zeilen: `CRAFT_TOOLTIP_BY` → „Ylva (Leatherworking), Nixie (Tailoring)“ in Schlüsselreihenfolge; `CRAFT_TOOLTIP_OWNED` → „Otto 12, Ylva 3“ (Summe aus Taschen, Bank, Post; ohne den aktuellen Charakter; absteigend nach Menge). Ist `comfort.crafting` aus, keine Zeilen; jede Zeile zusätzlich über ihren eigenen Schalter.

- [ ] **Step 1: Failing tests:** `Lines` liefert beide Zeilen mit genau diesen Texten; ohne andere Besitzer fehlt die Besitz-Zeile; Settings-Standards sind `true`, gespeicherte `false` bleibt `false`.
- [ ] **Step 2:** FAIL. **Step 3:** implementieren. **Step 4:** PASS, `luac -p`.
- [ ] **Step 5:** `git commit -m "feat: name crafters and owners in item tooltips"`

### Task 10: Fenster „Herstellung“, Aufruf und Charakterverwaltung

**Files:**
- Create: `ForeverUI/Modules/Crafting/View.lua`
- Modify: `ForeverUI/Core/Bootstrap.lua` (Slash `craft` → `ns.CraftingView.Toggle()`)
- Modify: `ForeverUI/UI/MinimapMenu.lua` (Knopf `CRAFT_TITLE` oben im Menüfeld, ruft `ns.CraftingView.Toggle()`; Feldhöhe um eine Zeile größer)
- Modify: `ForeverUI/UI/Settings.lua` (Knopf `CRAFT_MANAGE` unter Komfort öffnet eine Liste der Charaktere mit Löschknopf je Zeile über `CraftStore.Delete`)
- Modify: `ForeverUI/Locales.lua` (`CRAFT_TITLE` „Herstellung“, `CRAFT_FOR` „Für:“, `CRAFT_UPGRADES` „Verbesserungen“, `CRAFT_SOON` „Bald“, `CRAFT_CONSUMABLES` „Verbrauchsgüter“, `CRAFT_COVERAGE` „Erfassung“, `CRAFT_STATE_NOW` „Jetzt herstellbar“, `CRAFT_STATE_SPREAD`, `CRAFT_STATE_MISSING` „Fehlt: %s“, `CRAFT_VIA` „über %s aus %s“, `CRAFT_VENDOR` „beim Händler“, `CRAFT_FROM_BANK` „aus der Bank holen“, `CRAFT_FROM_MAIL` „aus der Post holen“, `CRAFT_NEW` „neu“, `CRAFT_SLOTS` „+%d Plätze“, `CRAFT_LOADING` „%d Gegenstände werden geladen“, `CRAFT_OWN` „eigener Beruf“, `CRAFT_MANAGE` „Charakterdaten verwalten“, `CRAFT_DELETE` „Löschen“, die Hints aus Task 5; jeweils en und de)
- Modify: `README.md` (Funktionsliste: Absatz „Herstellung“, `/fui craft`)
- Test: `tests/crafting_view_test.lua`

**Interfaces:**
- Consumes: `ns.CraftList.Build`, `ns.CraftCoverage.Rows`, `ns.CraftItems.Info`, `ns.Crafting.OnChange`, `ns.Crafting.CurrentKey`.
- Produces: `ns.CraftingView.Toggle()`, `ns.CraftingView.Render(list, rows) ` (zeichnet in vorhandene Zeilen; getrennt testbar), `ns.CraftingView.Format(entry) -> mainText, statusText` (rein).

Aufbau nach Skizze der Spec mit `UI.CreatePanel`, `UI.Text`, `UI.CloseButton`, Eintrag in `UISpecialFrames`, scrollbar. Erfassungsleiste einklappbar, Zellen mit ✓ / ! / – und Tooltip (Datum bzw. Hint). Auswahl „Für:“ als Knopf, der die Charakterliste aus `CraftStore.List` durchschaltet (Standard aktueller Charakter). Neu bauen bei `OnChange`, bei `GET_ITEM_INFO_RECEIVED` (höchstens einmal pro 0,5 s) und beim Öffnen. Ist `comfort.crafting` aus, öffnet `Toggle` nicht und der Menüknopf ist ausgeblendet.

- [ ] **Step 1: Failing tests:** `Format` liefert für Zustand 1 aus der Bank „Jetzt herstellbar · aus der Bank holen“, für Zustand 2 „Leichtes Leder 6: Otto (Bank) 4, Thyra 2“ (Namen über gefälschtes `Info`), für Zwischenprodukt „Kupferbarren 4: über Seraphine aus Kupfererz“, für Zustand 3 „Fehlt: Leinenstoff 3“, für leeren Platz „neu“, für +38 % „+38 %“; `Toggle` öffnet nicht bei `comfort.crafting == false`.
- [ ] **Step 2:** FAIL. **Step 3:** implementieren. **Step 4:** PASS, `luac -p` für alle geänderten Dateien.
- [ ] **Step 5:** `git commit -m "feat: add the crafting window"`, danach `git commit -m "docs: describe crafting in the readme"`
