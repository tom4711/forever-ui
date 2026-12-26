local _, ns = ...
-- The cheat sheet card and the optional narrow bar. Both only display.
local UI, T, R = ns.UI, ns.Theme, ns.Read
local View = {}
ns.CheatSheetView = View

local MARGIN, COLUMN_WIDTH, COLUMN_GAP = 22, 470, 24
local HEADER_HEIGHT, ROW_HEIGHT, SECTION_HEIGHT, SECTION_GAP = 78, 25, 24, 10
local FOOTER_HEIGHT = 52
local RIGHT = {BEFORE = true, EMERGENCY = true, SOON = true}
-- Attack and Auto Shot run by themselves, so a missing key is no problem.
local AUTOMATIC = {[6603] = true, [75] = true}
local ICON, STEP = 34, 40

local card, title, last, notice, barButton, spellsButton
local headings, lines = {}, {}
local bar, barIcons = nil, {}

-- Places the sections in two columns: what to press left, everything around it right.
-- Returns the items {column, y, height, section, row, index} and the height they need.
function View.Layout(sheet)
    local items, cursor = {}, {0, 0}
    for _, section in ipairs(sheet.sections) do
        local column = RIGHT[section.key] and 2 or 1
        if cursor[column] < 0 then cursor[column] = cursor[column] - SECTION_GAP end
        items[#items + 1] = {column = column, y = cursor[column], height = SECTION_HEIGHT, section = section}
        cursor[column] = cursor[column] - SECTION_HEIGHT
        for index, row in ipairs(section.rows) do
            items[#items + 1] = {column = column, y = cursor[column], height = ROW_HEIGHT, section = section, row = row, index = index}
            cursor[column] = cursor[column] - ROW_HEIGHT
        end
    end
    return items, math.max(-cursor[1], -cursor[2])
end

local function texture(spellID)
    return spellID and (R.Call(C_Spell and C_Spell.GetSpellTexture, spellID) or R.Call(GetSpellTexture, spellID)) or 134400
end

local function keyLabel(row)
    local L = ns.L
    if row.level then return L.CS_LEVEL:format(row.level), T.muted end
    if row.key == nil then return "?", T.muted end
    if not row.key and AUTOMATIC[row.spellID] then return "", T.muted end
    if row.key == false then return L.CS_NOT_ON_BAR, T.muted end
    if row.key == "" then return L.CS_NO_KEY, T.muted end
    return row.key, T.goldLight
end

local function noteLabel(row)
    if row.noteText then return row.noteText end
    if row.level then return row.talent and ns.L.CS_TALENT or "" end
    return row.note and ns.L["CS_" .. row.note] or ""
end

local function tooltip(self)
    if not self.spellID then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if not R.Try(GameTooltip.SetSpellByID, GameTooltip, self.spellID) then GameTooltip:SetText(self.spellName or "") end
    GameTooltip:Show()
end

local function cell(line, x, width, size)
    local label = UI.Text(line, size, T.text)
    label:SetPoint("LEFT", x, 0)
    label:SetWidth(width)
    label:SetWordWrap(false)
    return label
end

local function createLine()
    local line = CreateFrame("Frame", nil, card)
    line:SetSize(COLUMN_WIDTH, ROW_HEIGHT)
    line:EnableMouse(true)
    line:SetScript("OnEnter", tooltip)
    line:SetScript("OnLeave", function() GameTooltip:Hide() end)
    line.number = cell(line, 0, 18, 12)
    line.icon = line:CreateTexture(nil, "ARTWORK")
    line.icon:SetSize(20, 20)
    line.icon:SetPoint("LEFT", 20, 0)
    line.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    line.name = cell(line, 46, 160, 12)
    line.key = cell(line, 210, 88, 12)
    line.note = cell(line, 302, 168, 11)
    return line
end

local function build()
    local L = ns.L
    card = UI.CreatePanel(UIParent, "ForeverUI_CheatSheet")
    card:SetPoint("CENTER", 0, 40)
    card:SetFrameStrata("DIALOG")
    card:SetToplevel(true)
    card:EnableMouse(true)
    card:Hide()
    if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "ForeverUI_CheatSheet") end
    title = UI.Text(card, 18, T.goldLight)
    title:SetPoint("TOPLEFT", MARGIN, -18)
    last = UI.Text(card, 12, T.muted)
    last:SetPoint("TOPRIGHT", -48, -22)
    notice = UI.Text(card, 12, T.muted)
    notice:SetPoint("TOPLEFT", MARGIN, -46)
    UI.CloseButton(card, View.Hide)
    barButton = UI.Button(card, L.CS_BAR_SHOW, 170)
    barButton:SetPoint("BOTTOMRIGHT", -MARGIN, 14)
    barButton:SetScript("OnClick", function()
        ns.db.cheatBar.enabled = not ns.db.cheatBar.enabled
        ns.CheatSheet.Refresh()
        if ns.Options then ns.Options.Refresh() end
    end)
    spellsButton = UI.Button(card, L.JN_SPELLS, 170)
    spellsButton:SetPoint("BOTTOMRIGHT", -MARGIN, 14)
    spellsButton:SetScript("OnClick", function() ns.CheatSheet.Toggle() end)
end

local function header(snapshot)
    local L = ns.L
    local spec = snapshot.spec and L.CS_SPEC[snapshot.spec]
    local parts = {}
    if snapshot.name then parts[1] = snapshot.name end
    if snapshot.className then
        parts[#parts + 1] = snapshot.className .. (snapshot.level and " " .. snapshot.level or "")
    end
    if spec and not snapshot.defaultSpec then parts[#parts + 1] = spec end
    title:SetText(table.concat(parts, " · "))

    local days = snapshot.days
    if not days then last:SetText("")
    elseif days < 1 then last:SetText(L.CS_LAST_TODAY)
    else last:SetText(L.CS_LAST_PLAYED:format(days == 1 and L.CS_LAST_DAY or L.CS_LAST_DAYS:format(days))) end

    if snapshot.short then notice:SetText("")
    elseif not snapshot.readable then notice:SetText(L.CS_BOOK_UNREADABLE)
    elseif not snapshot.hasList then notice:SetText(L.CS_NO_LIST)
    elseif #snapshot.sheet.unreadable > 0 then notice:SetText(L.CS_SPELLS_UNREADABLE:format(table.concat(snapshot.sheet.unreadable, ", ")))
    elseif snapshot.defaultSpec and spec then notice:SetText(L.CS_DEFAULT_SPEC:format(spec))
    else notice:SetText("") end
end

local function fill(line, item)
    local row = item.row
    line.spellID, line.spellName = row.spellID, row.name
    line.number:SetText(item.section.numbered and tostring(item.index) or "")
    line.number:SetTextColor(unpack(T.muted))
    line.icon:SetTexture(texture(row.spellID))
    line.name:SetText(row.name)
    line.name:SetTextColor(unpack(row.isNew and T.goldLight or T.text))
    local key, color = keyLabel(row)
    line.key:SetText(key)
    line.key:SetTextColor(unpack(color))
    line.note:SetText(noteLabel(row))
    line.note:SetTextColor(unpack(T.muted))
end

function View.Show(snapshot)
    if not card then build() end
    header(snapshot)
    barButton.label:SetText(ns.db.cheatBar.enabled and ns.L.CS_BAR_HIDE or ns.L.CS_BAR_SHOW)
    barButton:SetShown(not snapshot.short)
    spellsButton:SetShown(snapshot.short == true)
    local width = COLUMN_WIDTH * 2 + COLUMN_GAP
    local top = HEADER_HEIGHT
    if ns.JourneyView then top = top + ns.JourneyView.Render(card, snapshot.journey, top, MARGIN, width) end
    local items, height = View.Layout(snapshot.short and {sections = {}} or snapshot.sheet)
    local usedHeadings, usedLines = 0, 0
    for _, item in ipairs(items) do
        local target
        if item.row then
            usedLines = usedLines + 1
            lines[usedLines] = lines[usedLines] or createLine()
            target = lines[usedLines]
            fill(target, item)
        else
            usedHeadings = usedHeadings + 1
            headings[usedHeadings] = headings[usedHeadings] or UI.Text(card, 14, T.goldLight)
            target = headings[usedHeadings]
            target:SetText(ns.L["CS_" .. item.section.key])
        end
        target:ClearAllPoints()
        target:SetPoint("TOPLEFT", card, "TOPLEFT", MARGIN + (item.column - 1) * (COLUMN_WIDTH + COLUMN_GAP), item.y - top)
        target:Show()
    end
    for index = usedHeadings + 1, #headings do headings[index]:Hide() end
    for index = usedLines + 1, #lines do lines[index]:Hide() end
    height = top + height + FOOTER_HEIGHT
    card:SetSize(MARGIN * 2 + width, height)
    local screen = R.Number(R.Call(UIParent.GetHeight, UIParent))
    card:SetScale(screen and screen > 0 and math.min(1, screen * 0.95 / height) or 1)
    card:Show()
end

function View.Hide()
    if card then card:Hide() end
end

function View.IsShown()
    return card ~= nil and card:IsShown() == true
end

local function createIcon(spellID)
    local button = CreateFrame("Frame", nil, bar)
    button:SetSize(ICON, ICON)
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    icon:SetTexture(texture(spellID))
    button.key = UI.Text(button, 11, T.goldLight)
    button.key:SetPoint("TOP", button, "BOTTOM", 0, -2)
    UI.TrackSpellCooldown(button, icon, spellID)
    return button
end

-- snapshot is nil while the bar is switched off.
function View.RefreshBar(snapshot)
    local rows
    for _, section in ipairs(snapshot and snapshot.sheet.sections or {}) do
        if section.key == "SINGLE" then rows = section.rows end
    end
    if not rows then
        if bar then bar:Hide() end
        return
    end
    if not bar then
        bar = CreateFrame("Frame", "ForeverUI_CheatBar", UIParent)
        bar:SetClampedToScreen(true)
        UI.MakeMovable(bar, "cheatBar")
    end
    for _, button in pairs(barIcons) do button:Hide() end
    for index, row in ipairs(rows) do
        local button = barIcons[row.spellID] or createIcon(row.spellID)
        barIcons[row.spellID] = button
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", bar, "TOPLEFT", (index - 1) * STEP, 0)
        button.key:SetText(row.key or (row.key == nil and "?" or "–"))
        if row.key == "" then button.key:SetText("–") end
        button:Show()
    end
    bar:SetSize(#rows * STEP - (STEP - ICON), ICON + 16)
    UI.Place(bar, "cheatBar")
    bar:Show()
end
