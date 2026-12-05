# Recommended Talents Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Outline the next recommended leveling talent in the open talent window, and list that class's order from the class settings.

**Architecture:** `TalentGuide.Order` stores the German names from the leveling page, with the rank that page asks for. `TalentGuide.Next` picks the first name whose current rank is below that. The talent window only draws a gold border on the matching button. The class page opens a scrollable list. The addon never spends a talent point and never loads the website.

**Tech Stack:** Lua 5.1 / LuaJIT, WoW Forever addon, tests via `luajit tests/run.lua`.

## Global Constraints

- The outline appears on the open talent window. Its color is `{1, 0.82, 0.42, 1}`. Exactly one button is outlined, and only when its spell name is the next talent.
- The next talent is the first listed name whose rank is still below the rank the page asks for. A skipped earlier talent stays next. When every listed talent is high enough, there is no next talent.
- A name the page writes as 5/5 needs rank 5. `Zauberstab-Spezialisierung` needs rank 2. Every other name needs rank 1.
- A name that is not a node in this character's talent tree is shown in the normal text color and is not the next talent.
- An unreadable rank produces no next talent and no outline. The list stays visible, with no gold row.
- The addon does not click, purchase, or move a talent. A missing button or a failed protected call leaves the outline off and does not error.
- The class page has the button "Empfohlene Skillung" / "Recommended talents" when that class has a list, including a class with no other settings. Learned rows use `{0.53, 0.65, 0.65, 1}`. The next row uses the same gold. Other rows use `{0.79, 0.85, 0.84, 1}`.
- The lists below are the leveling order on the character page, and nothing the page left unfixed. Rogue and warrior have no list.
- Out of scope: trainer spells, spending points, loading the website, and a second build per class.

---

### Task 1: Pick the next talent from the stored order

**Files:**
- Create: `ForeverUI/Modules/Talents/Model.lua`
- Create: `tests/talents_test.lua`
- Modify: `tests/run.lua` (add `tests/talents_test.lua` after `tests/party_test.lua`)
- Modify: `ForeverUI/ForeverUI.toc` (add `Modules/Talents/Model.lua` immediately before `UI/Settings.lua`)

**Interfaces:**
- Consumes: nothing from other Forever modules.
- Produces: `ns.TalentGuide.Order[class]` is an array of `{name = string, need = number}`. `ns.TalentGuide.Next(class, rankOf)` returns the next German name, or nil. `rankOf(name)` returns a number, nil when that name is not a node, or false when the rank cannot be read.

- [ ] **Step 1: Write the failing test**

Create `tests/talents_test.lua`:

```lua
test("the next recommended talent is the first name still short of its rank", function()
    local ns = {}
    loadAddon("Modules/Talents/Model.lua", ns)
    local guide = ns.TalentGuide
    assert(guide.Order.HUNTER[1].name == "Tödliche Aspekte" and guide.Order.HUNTER[1].need == 5)
    assert(guide.Order.PRIEST[1].name == "Zauberstab-Spezialisierung" and guide.Order.PRIEST[1].need == 2)
    assert(guide.Order.ROGUE == nil and guide.Order.WARRIOR == nil)
    local ranks = {["Tödliche Aspekte"] = 1, ["Konzentriertes Feuer"] = 0}
    local function rankOf(name) return ranks[name] end
    assert(guide.Next("HUNTER", rankOf) == "Tödliche Aspekte", "rank 1 of 5 stays next")
    ranks["Tödliche Aspekte"] = 5
    assert(guide.Next("HUNTER", rankOf) == "Konzentriertes Feuer")
    assert(guide.Next("HUNTER", function(name)
        if name == "Falke beschwören" then return nil end
        return 5
    end) == nil, "a name without a node is skipped and a finished order has no next talent")
    assert(guide.Next("HUNTER", function() return false end) == nil, "an unreadable rank has no next talent")
    assert(guide.Next("ROGUE", rankOf) == nil)
end)
```

Add `"tests/talents_test.lua",` to the list in `tests/run.lua` immediately after `"tests/party_test.lua",`.

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL `the next recommended talent is the first name still short of its rank` because `Modules/Talents/Model.lua` cannot be loaded. The process exits non-zero.

- [ ] **Step 3: Write the minimal implementation**

Create `ForeverUI/Modules/Talents/Model.lua` with the order transcribed from the leveling page. Do not add weapons, stats, tips, or a talent the page said was not fixed.

```lua
local _, ns = ...
local M = {}
ns.TalentGuide = M

local function row(name, need)
    return {name = name, need = need or 1}
end

M.Order = {
    HUNTER = {
        row("Tödliche Aspekte", 5), row("Konzentriertes Feuer"), row("Belastbarkeit-Ausbildung"),
        row("Erhöhte Tiergeschwindigkeit"), row("Entfesselter Zorn", 5), row("Falke beschwören"),
        row("Wildheit"), row("Einschüchterung"), row("Geistbande"), row("Wildtierdisziplin"),
        row("Raserei"), row("Zorn des Wildtiers"), row("Tödliche Angriffe"),
        row("Sorgfältiges Zielen"), row("Aura des Volltreffers"),
    },
    PALADIN = {
        row("Segnung", 5), row("Verbessertes Richturteil"), row("Überzeugung"),
        row("Siegel des Befehls"), row("Gesegnetes Richturteil"), row("Streben nach Gerechtigkeit"),
        row("Heiliger Richter"), row("Zweihandwaffen-Spezialisierung"), row("Rache"), row("Buße"),
        row("Entfesselter Zorn"), row("Champion des Lichts"), row("Göttliche Stärke"),
        row("Verbesserte Siegel"), row("Heiliges Medium"),
    },
    WARLOCK = {
        row("Verbesserte Verderbnis", 5), row("Unterdrückung"), row("Verbessertes Entziehen"),
        row("Blutsauger"), row("Lebensentzug"), row("Seelenentzug"), row("Schattenbeherrschung"),
        row("Zermürben"), row("Teufelskonzentration"), row("Einbruch der Nacht"),
        row("Verbesserter Schattenblitz"),
    },
    PRIEST = {
        row("Zauberstab-Spezialisierung", 2), row("Sühne"), row("Schattengestalt"),
        row("Willensentzug"), row("Vorzeitiges Ableben"),
    },
    MAGE = {
        row("Verbesserter Frostblitz", 5), row("Erfrierung"), row("Eissplitter"), row("Eislanze"),
        row("Zertrümmern"), row("Frost-Kanalisierung"), row("Eisige Finger"), row("Kälteeinbruch"),
        row("Eisbarriere"), row("Winterkälte"), row("Präzision"),
    },
    SHAMAN = {
        row("Donnernde Stöße", 5), row("Geistige Gewandtheit"), row("Wissen der Ahnen"),
        row("Elementarwaffen"), row("Schamanistischer Fokus"), row("Schlaghagel"), row("Sturmschlag"),
        row("Verbesserter Sturmschlag"), row("Waffe des Mahlstroms", 5), row("Zorn des Scharfsehers"),
        row("Gezeitenfokus"),
    },
    DRUID = {
        row("Wildheit"), row("Ingrimm"), row("Schnelligkeit der Wildnis"), row("Ungezähmte Wut"),
        row("Geschärfte Klauen"), row("Predatory Discipline"), row("Raubtierschläge"),
        row("Rudelführer"), row("Beißen und Reißen"), row("Machtverschiebung"), row("Genesis"),
        row("Herz der Wildnis"), row("Naturalist"),
    },
}

function M.Next(class, rankOf)
    local order = M.Order[class]
    if not order or type(rankOf) ~= "function" then return end
    for _, entry in ipairs(order) do
        local rank = rankOf(entry.name)
        if rank == false then return end
        if type(rank) == "number" and rank < entry.need then return entry.name end
    end
end
```

In `ForeverUI/ForeverUI.toc`, immediately before `UI/Settings.lua`, add:

```lua
Modules/Talents/Model.lua
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `luajit tests/run.lua`

Expected: `260 tests, 0 failures`.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/Talents/Model.lua ForeverUI/ForeverUI.toc tests/talents_test.lua tests/run.lua
git commit -m "$(cat <<'EOF'
feat: pick the next recommended leveling talent

EOF
)"
```

---

### Task 2: Outline that talent and list the order

**Files:**
- Create: `ForeverUI/Modules/Talents/View.lua`
- Modify: `ForeverUI/ForeverUI.toc` (add `Modules/Talents/View.lua` immediately after `Modules/Talents/Model.lua`)
- Modify: `ForeverUI/Core/Bootstrap.lua` (add `step("Talents", "Init")` to `initSteps`, after the Party step)
- Modify: `ForeverUI/Locales.lua` (one English and German pair)
- Modify: `ForeverUI/UI/Settings.lua` (`buildClassOptions`, around line 374)
- Test: `tests/talents_test.lua` (append one test)

**Interfaces:**
- Consumes: `ns.TalentGuide.Order` and `ns.TalentGuide.Next(class, rankOf)` from Task 1. `rankOf` returns a number, nil, or false.
- Produces: `ns.TalentGuide.Mark(buttons, name)` shows the gold border on the one button whose `spellName` equals `name`. `ns.TalentGuide.Rows(class, rankOf)` returns the list rows for the window. `ns.TalentGuide.Toggle()` opens that window. `ns.TalentGuide.Init()` registers the refresh.

- [ ] **Step 1: Write the failing test**

Append this test to `tests/talents_test.lua`:

```lua
test("the recommended talent is outlined and the list uses the three text colors", function()
    local ns = {}
    loadAddon("UI/Theme.lua", ns)
    loadAddon("Locales.lua", ns)
    loadAddon("Modules/Talents/Model.lua", ns)
    loadAddon("Modules/Talents/View.lua", ns)
    local guide = ns.TalentGuide
    local function button(name)
        return {spellName = name, shown = false, color = nil,
            Show = function(self) self.shown = true end,
            Hide = function(self) self.shown = false end,
            SetVertexColor = function(self, r, g, b) self.color = {r, g, b} end}
    end
    local frost = button("Verbesserter Frostblitz")
    local other = button("Erfrierung")
    guide.Mark({frost, other}, "Verbesserter Frostblitz")
    assert(frost.shown == true and frost.color[1] == 1 and frost.color[2] == 0.82 and frost.color[3] == 0.42)
    assert(other.shown == false, "only the next talent is outlined")
    guide.Mark({frost, other}, nil)
    assert(frost.shown == false and other.shown == false)
    local ranks = {["Verbesserter Frostblitz"] = 5}
    local function rankOf(name)
        if ranks[name] == nil then return 0 end
        return ranks[name]
    end
    local rows = guide.Rows("MAGE", rankOf)
    assert(rows[1].name == "Verbesserter Frostblitz" and rows[1].color[1] == 0.53, "a finished talent is muted")
    assert(rows[2].name == "Erfrierung" and rows[2].color[1] == 1, "the next talent is gold")
    assert(rows[3].color[1] == 0.79, "a later talent stays in the normal text color")
    rows = guide.Rows("MAGE", function() return false end)
    assert(rows[1].color[1] == 0.79 and rows[2].color[1] == 0.79, "an unreadable rank leaves every row in the normal color")
    assert(guide.Order.MAGE and guide.Next("ROGUE", function() return 0 end) == nil)
end)
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `luajit tests/run.lua`

Expected: FAIL `the recommended talent is outlined and the list uses the three text colors` because `Modules/Talents/View.lua` cannot be loaded. The process exits non-zero.

- [ ] **Step 3: Write the minimal implementation**

In `ForeverUI/Locales.lua`, add this pair with the other one-line locale pairs:

```lua
en.RECOMMENDED_TALENTS="Recommended talents";de.RECOMMENDED_TALENTS="Empfohlene Skillung"
```

Create `ForeverUI/Modules/Talents/View.lua`:

```lua
local _, ns = ...
local M = ns.TalentGuide
local T = ns.Theme

local muted = {0.53, 0.65, 0.65, 1}
local gold = {1, 0.82, 0.42, 1}
local text = {0.79, 0.85, 0.84, 1}
local marked = {}

local function same(color, target)
    return color and color[1] == target[1] and color[2] == target[2] and color[3] == target[3]
end

function M.Mark(buttons, name)
    for _, button in ipairs(marked) do
        if button.Hide then button:Hide() end
    end
    marked = {}
    if not name then return end
    for _, button in ipairs(buttons or {}) do
        local border = button.talentMark or button
        if button.spellName == name then
            if border.SetVertexColor then border:SetVertexColor(unpack(gold)) end
            if border.Show then border:Show() end
            marked[#marked + 1] = border
        elseif border.Hide then
            border:Hide()
        end
    end
end

function M.Rows(class, rankOf)
    local rows = {}
    local order = M.Order[class] or {}
    local nextName = M.Next(class, rankOf)
    for _, entry in ipairs(order) do
        local rank = rankOf and rankOf(entry.name)
        local color = text
        if rank == false or rank == nil then color = text
        elseif entry.name == nextName then color = gold
        elseif type(rank) == "number" and rank >= entry.need then color = muted end
        rows[#rows + 1] = {name = entry.name, color = color}
    end
    return rows
end

local function spellName(spellID)
    if type(spellID) ~= "number" then return end
    if issecretvalue and issecretvalue(spellID) then return false end
    local info
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, value = pcall(C_Spell.GetSpellInfo, spellID)
        if ok then info = value end
    elseif GetSpellInfo then
        local ok, value = pcall(GetSpellInfo, spellID)
        if ok then info = value end
    end
    if type(info) == "table" then info = info.name end
    if issecretvalue and issecretvalue(info) then return false end
    if type(info) == "string" and info ~= "" then return info end
end

local function nodeRank(node)
    local rank = node.currentRank
    if rank == nil then rank = node.ranksPurchased end
    if rank == nil then rank = 0 end
    if issecretvalue and issecretvalue(rank) then return false end
    if type(rank) ~= "number" then return false end
    return rank
end

function M.RankLookup()
    local traits, talents = C_Traits, C_ClassTalents
    if not (traits and talents and talents.GetActiveConfigID and traits.GetConfigInfo
        and traits.GetTreeNodes and traits.GetNodeInfo and traits.GetEntryInfo
        and traits.GetDefinitionInfo) then
        return function() return nil end
    end
    local ok, config = pcall(talents.GetActiveConfigID)
    if not ok or type(config) ~= "number" or (issecretvalue and issecretvalue(config)) then
        return function() return false end
    end
    local okInfo, info = pcall(traits.GetConfigInfo, config)
    local trees = okInfo and type(info) == "table" and info.treeIDs
    if type(trees) ~= "table" then return function() return nil end end
    local ranks, blocked = {}, false
    for _, treeID in ipairs(trees) do
        local okNodes, nodes = pcall(traits.GetTreeNodes, treeID)
        if okNodes and type(nodes) == "table" then
            for _, nodeID in ipairs(nodes) do
                local okNode, node = pcall(traits.GetNodeInfo, config, nodeID)
                if okNode and type(node) == "table" then
                    local rank = nodeRank(node)
                    if rank == false then blocked = true end
                    for _, entryID in ipairs(node.entryIDs or {}) do
                        local okEntry, entry = pcall(traits.GetEntryInfo, config, entryID)
                        local definitionID = okEntry and type(entry) == "table" and entry.definitionID
                        local okDef, definition = definitionID and pcall(traits.GetDefinitionInfo, definitionID)
                        local name = okDef and type(definition) == "table" and spellName(definition.spellID)
                        if name == false then blocked = true
                        elseif type(name) == "string" and type(rank) == "number" then
                            ranks[name] = math.max(ranks[name] or 0, rank)
                        end
                    end
                end
            end
        end
    end
    return function(name)
        if blocked then return false end
        return ranks[name]
    end
end

local function buttonName(button)
    local id = button.spellID
    if type(button.GetSpellID) == "function" then
        local ok, value = pcall(button.GetSpellID, button)
        if ok then id = value end
    end
    local name = spellName(id)
    if type(name) == "string" then return name end
    if type(button.spellName) == "string" then return button.spellName end
end

local function walk(frame, found)
    if not frame or found[frame] then return end
    found[frame] = true
    if type(frame.GetChildren) ~= "function" then return end
    local ok, children = pcall(function() return {frame:GetChildren()} end)
    if ok and type(children) == "table" then
        for _, child in ipairs(children) do walk(child, found) end
    end
end

local function talentButtons()
    local found, buttons = {}, {}
    walk(_G.PlayerSpellsFrame, found)
    walk(_G.ClassTalentFrame, found)
    for frame in pairs(found) do
        local name = buttonName(frame)
        if type(name) == "string" then
            if not frame.talentMark and type(frame.CreateTexture) == "function" then
                local ok, border = pcall(frame.CreateTexture, frame, nil, "OVERLAY")
                if ok and border then
                    border:SetAllPoints(frame)
                    frame.talentMark = border
                end
            end
            local border = frame.talentMark or frame
            border.spellName = name
            buttons[#buttons + 1] = border
        end
    end
    return buttons
end

local window, rowsParent
local function ensureWindow()
    if window then return end
    window = CreateFrame("Frame", nil, UIParent)
    window:SetSize(320, 420)
    window:SetPoint("CENTER")
    window:Hide()
    local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -12)
    title:SetText(ns.L.RECOMMENDED_TALENTS)
    rowsParent = CreateFrame("Frame", nil, window)
    rowsParent:SetPoint("TOPLEFT", 12, -36)
    rowsParent:SetSize(296, 360)
end

function M.Refresh()
    local _, class = UnitClass("player")
    local rankOf = M.RankLookup()
    local ok, buttons = pcall(talentButtons)
    if ok then M.Mark(buttons, M.Next(class, rankOf)) end
    if window and window:IsShown() then M.Paint(class, rankOf) end
end

function M.Paint(class, rankOf)
    ensureWindow()
    if rowsParent.rows then
        for _, row in ipairs(rowsParent.rows) do row:Hide() end
    end
    rowsParent.rows = rowsParent.rows or {}
    for index, row in ipairs(M.Rows(class, rankOf)) do
        local line = rowsParent.rows[index]
        if not line then
            line = rowsParent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            line:SetPoint("TOPLEFT", 0, -16 * (index - 1))
            rowsParent.rows[index] = line
        end
        line:SetText(row.name)
        line:SetTextColor(unpack(row.color))
        line:Show()
    end
end

function M.Toggle()
    ensureWindow()
    if window:IsShown() then window:Hide()
    else
        local _, class = UnitClass("player")
        M.Paint(class, M.RankLookup())
        window:Show()
    end
end

function M.Init()
    if M.ready then return end
    M.ready = true
    local events = CreateFrame("Frame")
    for _, event in ipairs({"TRAIT_CONFIG_UPDATED", "PLAYER_TALENT_UPDATE", "SPELLS_CHANGED"}) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", function() M.Refresh() end)
    for _, name in ipairs({"PlayerSpellsFrame", "ClassTalentFrame"}) do
        local frame = _G[name]
        if frame and frame.HookScript then frame:HookScript("OnShow", function() M.Refresh() end) end
    end
end
```

`M.Mark` in this file receives the borders, and each border carries `spellName`. The test passes the buttons themselves, which also works because `button.talentMark` is absent and the button is used as its own border.

In `ForeverUI/UI/Settings.lua`, change the empty-class return in `buildClassOptions` so a class with a talent list still gets the button. After `local options = classOptions[class]`, keep the empty message only when that class has no list:

```lua
    local options = classOptions[class]
    local talents = ns.TalentGuide and ns.TalentGuide.Order[class]
    if not options and not talents then
        local message = UI.Text(parent, 13, T.muted)
        message:SetPoint("TOPLEFT", 6, -34)
        message:SetText(L.CLASS_SETTINGS_EMPTY)
        return 76
    end
```

Remove the old `if not options then ... return 76 end` block. Guard the enable checkbox, scale, and group loop with `if options then`. After that loop, when `talents` is set, add:

```lua
        local button = UI.Button(parent, L.RECOMMENDED_TALENTS, 220)
        button:SetPoint("TOPLEFT", 6, y or -34)
        button:SetScript("OnClick", function() ns.TalentGuide.Toggle() end)
        y = (y or -34) - 44
```

In `ForeverUI/Core/Bootstrap.lua`, add `step("Talents", "Init"),` to `initSteps` immediately after `step("Party", "Init"),`.

In `ForeverUI/ForeverUI.toc`, add `Modules/Talents/View.lua` immediately after `Modules/Talents/Model.lua`.

- [ ] **Step 4: Run the tests to verify they pass**

Run: `luajit tests/run.lua`

Expected: `261 tests, 0 failures`.

- [ ] **Step 5: Commit**

```bash
git add ForeverUI/Modules/Talents/View.lua ForeverUI/ForeverUI.toc ForeverUI/Core/Bootstrap.lua ForeverUI/Locales.lua ForeverUI/UI/Settings.lua tests/talents_test.lua
git commit -m "$(cat <<'EOF'
feat: show the next recommended talent in the talent window

EOF
)"
```
