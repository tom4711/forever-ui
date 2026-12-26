local _, ns = ...

-- The section "Where was I?" at the top of the cheat sheet card.
local UI, T = ns.UI, ns.Theme
local View = {}
ns.JourneyView = View

local TITLE_HEIGHT, NOTE_HEIGHT, LINE_HEIGHT, BOTTOM_GAP = 26, 32, 22, 18
local LABEL_WIDTH, TITLE_WIDTH, DONE_WIDTH, NOTE_LETTERS = 130, 300, 100, 200
local section, title, noteLabel, input, hint, done, divider
local lines = {}
local saved

-- One entry per line: {label, text, detail}. Empty facts leave no line.
function View.Lines(summary)
    local L, found = ns.L, {}
    local function add(label, text, detail) found[#found + 1] = {label = label, text = text, detail = detail or ""} end
    if summary.zone then add(L.JN_PLACE, summary.zone .. (summary.subzone and ", " .. summary.subzone or "")) end
    for index, quest in ipairs(summary.recent) do
        add(index == 1 and L.JN_RECENT or "", quest.title, table.concat(quest.objectives, " · "))
    end
    if summary.ready[1] then
        local titles = {}
        for index, quest in ipairs(summary.ready) do titles[index] = quest.title end
        if summary.moreReady > 0 then titles[#titles + 1] = L.JN_MORE:format(summary.moreReady) end
        add(L.JN_READY, table.concat(titles, " · "))
    end
    if summary.readable then add(L.JN_LOG, L.JN_COUNTS:format(summary.open, summary.finished))
    else add(L.JN_LOG, L.JN_UNREADABLE) end
    return found
end

local function updateHint()
    hint:SetShown(not input:HasFocus() and (input:GetText() or "") == "")
end

local function label(size, color)
    local text = UI.Text(section, size, color)
    text:SetWordWrap(false)
    return text
end

local function build(card)
    local L = ns.L
    section = CreateFrame("Frame", nil, card)
    title = label(14, T.goldLight)
    title:SetPoint("TOPLEFT", 0, 0)
    title:SetText(L.JN_TITLE)
    noteLabel = label(12, T.muted)
    noteLabel:SetPoint("TOPLEFT", 0, -TITLE_HEIGHT - 6)
    noteLabel:SetText(L.JN_NOTE)
    input = CreateFrame("EditBox", nil, section, "InputBoxTemplate")
    input:SetAutoFocus(false)
    input:SetMaxLetters(NOTE_LETTERS)
    hint = UI.Text(input, 12, T.muted)
    hint:SetPoint("LEFT", 4, 0)
    hint:SetText(L.JN_NOTE_HINT)
    input:SetScript("OnEditFocusGained", updateHint)
    -- Enter, a click elsewhere and the closing card all end up here.
    input:SetScript("OnEditFocusLost", function(self)
        local text = self:GetText() or ""
        if text ~= (saved or "") then ns.Journey.SetNote(text) end
        updateHint()
    end)
    input:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    input:SetScript("OnEscapePressed", function(self)
        self:SetText(saved or "")
        self:ClearFocus()
    end)
    done = UI.Button(section, L.JN_DONE, DONE_WIDTH)
    done:SetPoint("TOPRIGHT", 0, -TITLE_HEIGHT + 2)
    done:SetScript("OnClick", function()
        input:SetText("")
        input:ClearFocus()
        ns.Journey.SetNote(nil)
    end)
    divider = UI.Rect(section, T.muted, "ARTWORK", 0.4)
    divider:SetHeight(1)
end

local function takeLine(index, width)
    local line = lines[index]
    if not line then
        line = {label = label(12, T.muted), text = label(12, T.text), detail = label(12, T.muted)}
        lines[index] = line
    end
    local y = -(TITLE_HEIGHT + NOTE_HEIGHT + (index - 1) * LINE_HEIGHT)
    for part, x in pairs({label = 0, text = LABEL_WIDTH, detail = LABEL_WIDTH + TITLE_WIDTH + 10}) do
        line[part]:ClearAllPoints()
        line[part]:SetPoint("TOPLEFT", x, y)
        line[part]:Show()
    end
    line.label:SetWidth(LABEL_WIDTH - 6)
    line.detail:SetWidth(width - LABEL_WIDTH - TITLE_WIDTH - 10)
    return line
end

-- Draws the section and returns the height it needs, 0 without a summary.
function View.Render(card, summary, top, left, width)
    if not summary then
        if section then section:Hide() end
        return 0
    end
    if not section then build(card) end
    saved = summary.note
    -- The card redraws on quest events; what is being typed must survive that.
    if not input:HasFocus() then input:SetText(saved or "") end
    updateHint()
    input:ClearAllPoints()
    input:SetPoint("TOPLEFT", LABEL_WIDTH + 6, -TITLE_HEIGHT)
    input:SetSize(width - LABEL_WIDTH - DONE_WIDTH - 24, 24)
    done:SetShown(saved ~= nil)
    local found = View.Lines(summary)
    for index, item in ipairs(found) do
        local line = takeLine(index, width)
        line.label:SetText(item.label)
        line.text:SetText(item.text)
        line.text:SetWidth(item.detail ~= "" and TITLE_WIDTH or width - LABEL_WIDTH)
        line.detail:SetText(item.detail)
    end
    for index = #found + 1, #lines do
        for _, part in pairs(lines[index]) do part:Hide() end
    end
    local height = TITLE_HEIGHT + NOTE_HEIGHT + #found * LINE_HEIGHT + BOTTOM_GAP
    section:ClearAllPoints()
    section:SetPoint("TOPLEFT", card, "TOPLEFT", left, -top)
    section:SetSize(width, height)
    divider:ClearAllPoints()
    divider:SetPoint("BOTTOMLEFT", 0, BOTTOM_GAP / 2)
    divider:SetWidth(width)
    section:Show()
    return height
end
