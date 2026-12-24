local _, ns = ...
local UI, T, L, R = ns.UI, ns.Theme, ns.L, ns.Read

-- The page "Übersicht" of the character window: one row per character, a click opens
-- the crafting page for that character. Format and Fact are pure.
local View = {}
ns.OverviewView = View

local ROW_GAP, NAME_WIDTH, LEVEL_WIDTH, RESTED_WIDTH = 8, 110, 30, 150
local AREAS = {bags = "CRAFT_PLACE_BAGS", bank = "CRAFT_PLACE_BANK", mail = "CRAFT_PLACE_MAIL"}
local page, empty, loadingText, onClick
local rowsPool = {}

local function plainName(key)
    return tostring(key):match("^([^%-]+)") or tostring(key)
end

local function itemName(info, id)
    local item = info and info(id)
    return item and item.name or ("#" .. tostring(id))
end

local function areaName(area)
    return AREAS[area] and L[AREAS[area]] or area
end

local function restedText(row)
    local rested = row.rested
    if not rested then return "–" end
    if rested.full then return L.OV_RESTED_FULL:format(ns.Format.Span(rested.fullSince)) end
    return L.OV_RESTED:format(math.floor(rested.percent + 0.5))
end

function View.Fact(kind, row)
    if kind == "mail" then return L.OV_MAIL:format(ns.Format.Span(row.mail)) end
    if kind == "rested" then return restedText(row) end
    return (row.upgrades == 1 and L.OV_UPGRADE or L.OV_UPGRADES):format(row.upgrades)
end

local function staleText(note)
    local age = note.age and ns.Format.Span(note.age)
    return age and L.OV_STALE:format(areaName(note.area), age) or L.OV_STALE_UNKNOWN:format(areaName(note.area))
end

local function giveText(give, info)
    return L.OV_GIVES:format(give.count, itemName(info, give.item), plainName(give.to))
end

-- Returns name, level, rested text and the facts of one row.
function View.Format(row, info)
    local facts = {}
    if row.mail then facts[#facts + 1] = View.Fact("mail", row) end
    if row.upgrades > 0 then facts[#facts + 1] = View.Fact("upgrades", row) end
    if row.gives[1] then
        local text = giveText(row.gives[1], info)
        if #row.gives > 1 then text = text .. " (" .. L.CRAFT_MORE:format(#row.gives - 1) .. ")" end
        facts[#facts + 1] = text
    end
    if row.stale[1] then facts[#facts + 1] = staleText(row.stale[1]) end
    return row.name, row.level and tostring(row.level) or "?", row.current and L.OV_CURRENT or restedText(row),
        table.concat(facts, " · ")
end

local function classColor(class)
    local color = class and (R.Call(C_ClassColor and C_ClassColor.GetClassColor, class)
        or RAID_CLASS_COLORS and RAID_CLASS_COLORS[class])
    if type(color) ~= "table" then return T.text end
    local r, g, b = R.Number(color.r), R.Number(color.g), R.Number(color.b)
    return r and g and b and {r, g, b} or T.text
end

local function showTooltip(button)
    local row = button.row
    if not row then return end
    local info = ns.CraftItems and ns.CraftItems.Info
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetText(row.name, T.goldLight[1], T.goldLight[2], T.goldLight[3])
    local function line(text, color) GameTooltip:AddLine(text, color[1], color[2], color[3], true) end
    if row.mail then line(View.Fact("mail", row), T.quest) end
    for _, upgrade in ipairs(row.upgradeNames) do
        line(L.OV_UPGRADE_FROM:format(upgrade.name or ("#" .. tostring(upgrade.id)), plainName(upgrade.crafter)), T.good)
    end
    for _, give in ipairs(row.gives) do line(giveText(give, info), T.text) end
    for _, cell in ipairs(row.gaps) do
        local hint = cell.hint and L[cell.hint]
        if hint then
            if hint:find("%%s") then hint = hint:format(cell.area) end
            line(areaName(cell.area) .. ": " .. (cell.state == "stale" and L.OV_OLD or L.OV_MISSING) .. " – " .. hint, T.muted)
        end
    end
    if ns.db.comfort.crafting then line(L.OV_CLICK, T.muted) end
    GameTooltip:Show()
end

-- Creates the page inside the scroll frame; click receives the character key.
function View.Create(parent, click)
    page, onClick = CreateFrame("Frame", nil, parent), click
    page:SetSize(1, 1)
    loadingText = UI.Text(page, 11, T.muted)
    empty = UI.Text(page, 11, T.muted)
    empty:SetPoint("TOPLEFT", 0, 0)
    empty:SetText(L.OV_EMPTY)
    return page
end

local function takeRow(index)
    local button = rowsPool[index]
    if button then return button end
    button = CreateFrame("Button", nil, page)
    button:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    button.name = UI.Text(button, 13, T.text)
    button.name:SetPoint("TOPLEFT", 6, -5)
    button.name:SetWidth(NAME_WIDTH)
    button.level = UI.Text(button, 12, T.muted)
    button.level:SetPoint("TOPLEFT", 6 + NAME_WIDTH, -5)
    button.level:SetWidth(LEVEL_WIDTH)
    button.rested = UI.Text(button, 12, T.text)
    button.rested:SetPoint("TOPLEFT", 6 + NAME_WIDTH + LEVEL_WIDTH, -5)
    button.rested:SetWidth(RESTED_WIDTH)
    button.facts = UI.Text(button, 12, T.text)
    button.facts:SetPoint("TOPLEFT", 6 + NAME_WIDTH + LEVEL_WIDTH + RESTED_WIDTH, -5)
    for _, text in ipairs({button.name, button.level, button.rested, button.facts}) do text:SetJustifyH("LEFT") end
    button.name:SetWordWrap(false)
    button.facts:SetWordWrap(true)
    button:SetScript("OnClick", function(self) if self.row and onClick then onClick(self.row.key) end end)
    button:SetScript("OnEnter", showTooltip)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    rowsPool[index] = button
    return button
end

function View.Render(rows, loading, width)
    if not page then return end
    page:SetWidth(width)
    empty:SetShown(#rows == 0)
    local y = #rows == 0 and 20 or 0
    for index, row in ipairs(rows) do
        local button = takeRow(index)
        local name, level, rested, facts = View.Format(row, ns.CraftItems and ns.CraftItems.Info)
        button.row = row
        button.name:SetText(name)
        button.name:SetTextColor(unpack(classColor(row.class)))
        button.level:SetText(level)
        button.rested:SetText(rested)
        button.rested:SetTextColor(unpack(row.rested and row.rested.full and T.goldLight or T.muted))
        button.facts:SetWidth(math.max(width - 12 - NAME_WIDTH - LEVEL_WIDTH - RESTED_WIDTH, 60))
        button.facts:SetText(facts)
        button.facts:SetTextColor(unpack(row.mail and T.quest or T.text))
        local height = R.Number(button.facts:GetStringHeight()) or 0
        height = math.max(height, 14) + 10
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -y)
        button:SetSize(width, height)
        button:Show()
        y = y + height + ROW_GAP
    end
    for index = #rows + 1, #rowsPool do rowsPool[index].row = nil; rowsPool[index]:Hide() end
    loadingText:SetShown(loading > 0)
    if loading > 0 then
        loadingText:ClearAllPoints()
        loadingText:SetPoint("TOPLEFT", page, "TOPLEFT", 6, -y)
        loadingText:SetText(L.CRAFT_LOADING:format(loading))
        y = y + 20
    end
    page:SetHeight(math.max(y, 1))
end
