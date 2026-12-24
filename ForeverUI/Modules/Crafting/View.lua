local _, ns = ...
local UI, T, L, R = ns.UI, ns.Theme, ns.L, ns.Read

-- The window "Charaktere" and its page "Herstellung": what other characters can craft
-- for one recipient. The page "Übersicht" is drawn by Modules/Overview/View.lua.
-- Format is pure; Render draws into pooled widgets.
local View = {}
ns.CraftingView = View

local WIDTH, HEIGHT, CONTENT_WIDTH = 640, 540, 580
local MIN_WIDTH, MIN_HEIGHT, MAX_WIDTH, MAX_HEIGHT = 520, 360, 1600, 1200
local CONTENT_MARGIN = WIDTH - CONTENT_WIDTH
local ANCHORS = {CENTER = true, TOP = true, BOTTOM = true, LEFT = true, RIGHT = true,
    TOPLEFT = true, TOPRIGHT = true, BOTTOMLEFT = true, BOTTOMRIGHT = true}
local PLACES = {bank = "CRAFT_PLACE_BANK", mail = "CRAFT_PLACE_MAIL"}
local FROM = {bank = "CRAFT_FROM_BANK", mail = "CRAFT_FROM_MAIL"}
local CHECK = "|TInterface\\Buttons\\UI-CheckBox-Check:14|t"

local panel, content, scroll, bar, forButton, coverageButton, overviewPage
local tab, tabButtons = "crafting", {}
local recipient
local coverageOpen = true
local pools = {text = {}, cell = {}, hover = {}}
local used = {text = {}, cell = 0, hover = 0}
local pendingInfo = false

local function plainName(key)
    return tostring(key):match("^([^%-]+)") or tostring(key)
end

local function itemName(info, id)
    local item = info and info(id)
    return item and item.name or ("#" .. tostring(id))
end

local function placeName(area)
    local key = area == "bags" and "CRAFT_PLACE_BAGS" or PLACES[area]
    return key and L[key] or area
end

local function sourceText(source)
    local text
    if source.place == "bags" then
        text = string.format("%s %d", plainName(source.char), source.count)
    else
        text = string.format("%s (%s) %d", plainName(source.char), placeName(source.place), source.count)
    end
    return source.stale and text .. "!" or text
end

local function viaText(via, info)
    local pieces = {}
    for _, part in ipairs(via.parts or {}) do
        local texts = {}
        for _, source in ipairs(part.sources or {}) do texts[#texts + 1] = sourceText(source) end
        pieces[#pieces + 1] = table.concat({itemName(info, part.item), unpack(texts)}, ", ")
    end
    if #pieces == 0 then
        local reagents = via.recipe and via.recipe.reagents or {}
        pieces[1] = reagents[1] and itemName(info, reagents[1].item) or "?"
    end
    return L.CRAFT_VIA:format(plainName(via.crafter), table.concat(pieces, " + "))
end

-- What has to be fetched from bank or mail before the crafter can start.
local function fetchText(entry)
    local needs, stale = {}, {}
    for _, part in ipairs(entry.status.parts) do
        local inBags, elsewhere = 0, {}
        for _, source in ipairs(part.sources or {}) do
            if source.char == entry.crafter then
                if source.place == "bags" then inBags = inBags + source.count
                else elsewhere[source.place] = source.stale and "stale" or "fresh" end
            end
        end
        if inBags < (part.need or 0) then
            for _, place in ipairs({"bank", "mail"}) do
                if elsewhere[place] then
                    needs[place] = true
                    if elsewhere[place] == "stale" then stale[place] = true end
                end
            end
        end
    end
    local texts = {}
    for _, place in ipairs({"bank", "mail"}) do
        if needs[place] then texts[#texts + 1] = L[FROM[place]] .. (stale[place] and "!" or "") end
    end
    return table.concat(texts, " · ")
end

local function partText(part, info)
    local head = string.format("%s %d", itemName(info, part.item), part.need)
    if part.vendor then return head .. ": " .. L.CRAFT_VENDOR end
    local pieces = {}
    for _, source in ipairs(part.sources or {}) do pieces[#pieces + 1] = sourceText(source) end
    if part.via then pieces[#pieces + 1] = viaText(part.via, info) end
    if part.unknown then pieces[#pieces + 1] = L.CRAFT_STOCK_UNKNOWN end
    return head .. ": " .. table.concat(pieces, ", ")
end

local function statusText(entry, info)
    local status = entry.status
    if status.state == 1 then
        local fetch = fetchText(entry)
        return fetch ~= "" and (L.CRAFT_STATE_NOW .. " · " .. fetch) or L.CRAFT_STATE_NOW
    end
    local texts = {}
    if status.state == 3 then
        for _, part in ipairs(status.parts) do
            if part.missing then
                texts[#texts + 1] = string.format("%s %d", itemName(info, part.item), part.missing)
            end
        end
        return L.CRAFT_STATE_MISSING:format(table.concat(texts, ", "))
    end
    for _, part in ipairs(status.parts) do
        local own = 0
        for _, source in ipairs(part.sources or {}) do
            if source.char == entry.crafter then own = own + source.count end
        end
        if part.vendor or part.via or own < part.need then texts[#texts + 1] = partText(part, info) end
    end
    return table.concat(texts, "; ")
end

local GOOD, BAD, NEUTRAL = "|cff40ff40", "|cffff5050", "|cff999999"

local function statNames(key)
    local names = L.CRAFT_STATS and L.CRAFT_STATS[key]
    if names then return names[1], names[2] end
    local client = _G[key]
    local name = type(client) == "string" and client or tostring(key)
    return name, name
end

-- Whole numbers stay whole; others get up to `places` decimals (default 1), trailing zeros dropped.
local function number(value, places)
    local text = value == math.floor(value) and string.format("%d", value)
        or string.format("%." .. (places or 1) .. "f", value):gsub("0+$", ""):gsub("%.$", "")
    return (text:gsub("%.", L.CRAFT_DECIMAL))
end

local function signed(value)
    return (value > 0 and "+" or "") .. number(value)
end

local function diffColor(row)
    if row.weight <= 0 then return NEUTRAL end
    return row.delta > 0 and GOOD or BAD
end

-- One line of stat changes; stats that count for the spec are green or red, the rest grey.
local function changesText(diff)
    local pieces = {}
    for _, row in ipairs(diff or {}) do
        local short = statNames(row.key)
        pieces[#pieces + 1] = diffColor(row) .. signed(row.delta) .. " " .. short .. "|r"
    end
    return table.concat(pieces, "  ")
end

-- Returns the headline (name and gain), the status line, "crafter · profession" and the stat changes.
View.Number = number

local function enchantHint(entry)
    if entry.enchant then
        return L.CRAFT_ENCHANT_BEST:format(plainName(entry.enchant.crafter), entry.enchant.name or "?")
    end
    if not entry.enchanters or #entry.enchanters == 0 then return nil end
    local names = {}
    for _, key in ipairs(entry.enchanters) do names[#names + 1] = plainName(key) end
    return L.CRAFT_ENCHANT_HINT:format(table.concat(names, ", "))
end

function View.Format(entry, info, section)
    local main = entry.item.name or ("#" .. tostring(entry.item.id))
    if entry.extraSlots then
        main = main .. "  " .. L.CRAFT_SLOTS:format(entry.extraSlots)
    elseif entry.gain then
        local gain = entry.gain
        local text
        if gain.percent then
            text = string.format("+%d %%", math.floor(gain.percent + 0.5))
        elseif gain.filled then
            -- The equipped item scores 0, so only the absolute gain says anything.
            text = "+" .. string.format("%.1f", gain.score - (gain.old or 0)):gsub("%.", L.CRAFT_DECIMAL)
        else
            text = L.CRAFT_NEW
        end
        main = main .. "  " .. text
    elseif section == "soon" and entry.item.minLevel then
        main = main .. "  " .. L.LEVEL_PREFIX .. " " .. entry.item.minLevel
    end
    local who = plainName(entry.crafter)
    if entry.profession then who = who .. " · " .. entry.profession end
    if entry.own then who = who .. " (" .. L.CRAFT_OWN .. ")" end
    if entry.others and #entry.others > 0 then who = who .. " · " .. L.CRAFT_MORE:format(#entry.others) end
    local status, hint = statusText(entry, info), enchantHint(entry)
    if hint then status = status ~= "" and (status .. " · " .. hint) or hint end
    return main, status, who, changesText(entry.diff)
end

local function showEntryTooltip(frame)
    local entry = frame.entry
    if not entry then return end
    GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
    GameTooltip:SetText(entry.item.name or ("#" .. tostring(entry.item.id)), T.goldLight[1], T.goldLight[2], T.goldLight[3])
    if entry.diff then
        local names = {}
        for _, old in ipairs(entry.replaced or {}) do names[#names + 1] = old.name or ("#" .. tostring(old.id)) end
        GameTooltip:AddLine(#names > 0 and L.CRAFT_REPLACES:format(table.concat(names, ", ")) or L.CRAFT_REPLACES_EMPTY,
            T.text[1], T.text[2], T.text[3])
    end
    for _, row in ipairs(entry.diff or {}) do
        local _, long = statNames(row.key)
        local note = row.weight > 0 and L.CRAFT_COUNTS:format(number(row.weight, 2)) or L.CRAFT_NOT_COUNTED
        GameTooltip:AddDoubleLine(diffColor(row) .. signed(row.delta) .. " " .. long .. "|r", note,
            T.text[1], T.text[2], T.text[3], T.muted[1], T.muted[2], T.muted[3])
    end
    if entry.others and #entry.others > 0 then
        local names = {}
        for _, other in ipairs(entry.others) do
            local text = plainName(other.crafter)
            if other.state == 1 then text = text .. " (" .. L.CRAFT_STATE_NOW .. ")" end
            names[#names + 1] = text
        end
        GameTooltip:AddLine(L.CRAFT_ALSO:format(table.concat(names, ", ")), T.text[1], T.text[2], T.text[3], true)
    end
    if entry.gain then
        GameTooltip:AddLine(L.CRAFT_SCORE:format(number(entry.gain.old, 2), number(entry.gain.score, 2)),
            T.muted[1], T.muted[2], T.muted[3])
    end
    GameTooltip:Show()
end

local function stateColor(state)
    return state == 1 and T.good or state == 2 and T.goldLight or T.muted
end

local function takeText(size)
    local pool = pools.text[size]
    if not pool then pool = {}; pools.text[size] = pool end
    local index = (used.text[size] or 0) + 1
    used.text[size] = index
    local text = pool[index]
    if not text then
        text = UI.Text(content, size, T.text)
        text:SetWordWrap(true)
        pool[index] = text
    end
    text:ClearAllPoints()
    text:SetJustifyH("LEFT")
    text:Show()
    return text
end

local function showCellTooltip(frame)
    local cell = frame.cell
    if not cell then return end
    GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
    GameTooltip:SetText(placeName(cell.area), T.goldLight[1], T.goldLight[2], T.goldLight[3])
    if cell.at and type(date) == "function" then
        GameTooltip:AddLine(L.CRAFT_SCANNED:format(date("%Y-%m-%d %H:%M", cell.at)), T.text[1], T.text[2], T.text[3])
    end
    if cell.hint and L[cell.hint] then
        local hint = L[cell.hint]
        if hint:find("%%s") then hint = hint:format(cell.area) end
        GameTooltip:AddLine(hint, T.quest[1], T.quest[2], T.quest[3])
    end
    GameTooltip:Show()
end

local function takeHover()
    used.hover = used.hover + 1
    local frame = pools.hover[used.hover]
    if not frame then
        frame = CreateFrame("Frame", nil, content)
        frame:EnableMouse(true)
        frame:SetScript("OnEnter", showEntryTooltip)
        frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
        pools.hover[used.hover] = frame
    end
    frame:ClearAllPoints()
    frame:Show()
    return frame
end

local function takeCell()
    used.cell = used.cell + 1
    local frame = pools.cell[used.cell]
    if not frame then
        frame = CreateFrame("Frame", nil, content)
        frame:SetSize(22, 16)
        frame:EnableMouse(true)
        frame.text = UI.Text(frame, 12, T.text)
        frame.text:SetPoint("CENTER")
        frame:SetScript("OnEnter", showCellTooltip)
        frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
        pools.cell[used.cell] = frame
    end
    frame:ClearAllPoints()
    frame:Show()
    return frame
end

-- Symbols per coverage state; "!" and the dash are plain text, the tick is a texture
-- because the client font may lack the glyph (check noted in docs/testing.md).
local function paintCell(frame, cell)
    frame.cell = cell
    if cell.state == "ok" then
        frame.text:SetText(CHECK)
        frame.text:SetTextColor(unpack(T.good))
    elseif cell.state == "stale" then
        frame.text:SetText("!")
        frame.text:SetTextColor(unpack(T.quest))
    else
        frame.text:SetText("–")
        frame.text:SetTextColor(unpack(T.muted))
    end
end

local function height(text, minimum)
    local value = text.GetStringHeight and text:GetStringHeight()
    return type(value) == "number" and math.max(value, minimum) or minimum
end

local function drawCoverage(rows, y)
    coverageButton:ClearAllPoints()
    coverageButton:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
    coverageButton.label:SetText((coverageOpen and "- " or "+ ") .. L.CRAFT_COVERAGE)
    y = y + 28
    if not coverageOpen then return y end
    for _, row in ipairs(rows or {}) do
        local name = takeText(11)
        name:SetPoint("TOPLEFT", content, "TOPLEFT", 8, -y)
        name:SetWidth(120)
        name:SetWordWrap(false)
        name:SetTextColor(unpack(T.text))
        name:SetText(plainName(row.key))
        for index, cell in ipairs(row.cells) do
            local frame = takeCell()
            frame:SetPoint("TOPLEFT", content, "TOPLEFT", 130 + (index - 1) * 24, -y + 2)
            paintCell(frame, cell)
        end
        y = y + 20
    end
    return y + 6
end

local function drawSection(title, entries, section, y)
    if #entries == 0 then return y end
    local heading = takeText(13)
    heading:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
    heading:SetWidth(CONTENT_WIDTH)
    heading:SetTextColor(unpack(T.goldLight))
    heading:SetText(title)
    y = y + 24
    for _, entry in ipairs(entries) do
        local main, status, who, changes = View.Format(entry, ns.CraftItems.Info, section)
        local top = y
        local right = takeText(11)
        right:SetPoint("TOPRIGHT", content, "TOPLEFT", CONTENT_WIDTH, -y)
        right:SetWidth(210)
        right:SetJustifyH("RIGHT")
        right:SetWordWrap(false)
        right:SetTextColor(unpack(T.muted))
        right:SetText(who)
        local line = takeText(12)
        line:SetPoint("TOPLEFT", content, "TOPLEFT", 6, -y)
        line:SetWidth(CONTENT_WIDTH - 226)
        line:SetTextColor(unpack(T.text))
        line:SetText(main)
        y = y + height(line, 16)
        if changes ~= "" then
            local stats = takeText(11)
            stats:SetPoint("TOPLEFT", content, "TOPLEFT", 20, -y)
            stats:SetWidth(CONTENT_WIDTH - 24)
            stats:SetTextColor(unpack(T.text))
            stats:SetText(changes)
            y = y + height(stats, 14)
        end
        if status ~= "" and section ~= "soon" then
            local detail = takeText(11)
            detail:SetPoint("TOPLEFT", content, "TOPLEFT", 20, -y)
            detail:SetWidth(CONTENT_WIDTH - 24)
            detail:SetTextColor(unpack(stateColor(entry.status.state)))
            detail:SetText(status)
            y = y + height(detail, 14)
        end
        if entry.diff or (entry.others and #entry.others > 0) then
            local hover = takeHover()
            hover.entry = entry
            hover:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -top)
            hover:SetSize(CONTENT_WIDTH, y - top)
        end
        y = y + 6
    end
    return y + 8
end

-- Draws a built list and coverage rows into the pooled widgets.
function View.Render(list, rows)
    if not content then return end
    for size, pool in pairs(pools.text) do
        for index = 1, #pool do pool[index]:Hide() end
        used.text[size] = 0
    end
    for index = 1, #pools.cell do pools.cell[index]:Hide() end
    used.cell = 0
    for index = 1, #pools.hover do pools.hover[index]:Hide(); pools.hover[index].entry = nil end
    used.hover = 0

    local y = drawCoverage(rows, 0)
    if list.loading and list.loading > 0 then
        local loading = takeText(11)
        loading:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
        loading:SetWidth(CONTENT_WIDTH)
        loading:SetTextColor(unpack(T.muted))
        loading:SetText(L.CRAFT_LOADING:format(list.loading))
        y = y + 20
    end
    local before = y
    y = drawSection(L.CRAFT_UPGRADES, list.upgrades or {}, "upgrades", y)
    y = drawSection(L.CRAFT_SOON, list.soon or {}, "soon", y)
    y = drawSection(L.CRAFT_CONSUMABLES, list.consumables or {}, "consumables", y)
    if y == before and not (list.loading and list.loading > 0) then
        local empty = takeText(11)
        empty:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
        empty:SetWidth(CONTENT_WIDTH)
        empty:SetTextColor(unpack(T.muted))
        empty:SetText(L.CRAFT_EMPTY)
        y = y + 20
    end
    content:SetHeight(math.max(y, 1))
end

local function resolveRecipient(keys)
    for _, key in ipairs(keys) do
        if key == recipient then return recipient end
    end
    local current = ns.Crafting and ns.Crafting.CurrentKey()
    for _, key in ipairs(keys) do
        if key == current then recipient = key; return key end
    end
    recipient = keys[1]
    return recipient
end

function View.Refresh()
    if not panel or not panel:IsShown() then return end
    if tab == "overview" then
        local rows, loading = ns.Overview.Rows()
        ns.OverviewView.Render(rows, loading, CONTENT_WIDTH)
        return
    end
    local db = ForeverUIAltsDB
    local now = R.Number(R.Call(time))
    if type(db) ~= "table" or type(db.characters) ~= "table" or not now then return end
    local keys = ns.CraftStore.List(db)
    resolveRecipient(keys)
    forButton.label:SetText(L.CRAFT_FOR .. " " .. (recipient and plainName(recipient) or "–"))
    local list = ns.CraftList.Build(db.characters, recipient, ns.CraftItems.Info, now)
    View.Render(list, ns.CraftCoverage.Rows(db.characters, now))
end

local function scheduleRefresh()
    if pendingInfo then return end
    pendingInfo = true
    local function run()
        pendingInfo = false
        View.Refresh()
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(0.5, function() ns.Modules.Call("crafting:refresh", run) end)
    else
        run()
    end
end

local function buildScrollBar(parent)
    bar = CreateFrame("Slider", nil, parent)
    bar:SetOrientation("VERTICAL")
    bar:SetWidth(10)
    bar:SetPoint("TOPRIGHT", -18, -60)
    bar:SetPoint("BOTTOMRIGHT", -18, 18)
    UI.Rect(bar, {0.07, 0.13, 0.15, 1}, "BACKGROUND"):SetAllPoints()
    local thumb = UI.Rect(bar, T.gold, "OVERLAY")
    thumb:SetSize(10, 42)
    bar:SetThumbTexture(thumb)
    bar:SetValueStep(1)
    bar:SetObeyStepOnDrag(true)
    bar:SetScript("OnValueChanged", function(_, value) scroll:SetVerticalScroll(value) end)
    local function updateRange()
        local maximum = scroll:GetVerticalScrollRange() or 0
        bar:SetMinMaxValues(0, maximum)
        bar:SetShown(maximum > 0)
        if bar:GetValue() > maximum then bar:SetValue(maximum) end
    end
    scroll:SetScript("OnScrollRangeChanged", updateRange)
    scroll:SetScript("OnMouseWheel", function(_, delta)
        local _, maximum = bar:GetMinMaxValues()
        bar:SetValue(math.max(0, math.min(maximum, bar:GetValue() - delta * 48)))
    end)
end

local function finite(value)
    return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function clamp(value, low, high, default)
    if not finite(value) then return default end
    return math.max(low, math.min(high, value))
end

-- Position and size of the window from ForeverUIAltsDB.window, with defaults and limits.
function View.WindowLayout(saved)
    saved = type(saved) == "table" and saved or {}
    local valid = ANCHORS[saved.point] and ANCHORS[saved.relativePoint] and finite(saved.x) and finite(saved.y)
    return {
        point = valid and saved.point or "CENTER", relativePoint = valid and saved.relativePoint or "CENTER",
        x = valid and saved.x or 0, y = valid and saved.y or 0,
        width = clamp(saved.width, MIN_WIDTH, MAX_WIDTH, WIDTH),
        height = clamp(saved.height, MIN_HEIGHT, MAX_HEIGHT, HEIGHT),
    }
end

local function saveLayout()
    local db = ForeverUIAltsDB
    if type(db) ~= "table" or not panel then return end
    local point, _, relativePoint, x, y = panel:GetPoint()
    db.window = View.WindowLayout({point = point, relativePoint = relativePoint, x = R.Number(x), y = R.Number(y),
        width = R.Number(panel:GetWidth()), height = R.Number(panel:GetHeight())})
end

local function applyWidth(width)
    width = R.Number(width)
    if not width then return end
    local contentWidth = math.max(width - CONTENT_MARGIN, MIN_WIDTH - CONTENT_MARGIN)
    if contentWidth == CONTENT_WIDTH then return end
    CONTENT_WIDTH = contentWidth
    if content then content:SetWidth(CONTENT_WIDTH) end
    View.Refresh()
end

-- Dragging the title area moves the window; the grip in the corner resizes it.
local function makeMovable(layout)
    panel:SetMovable(true)
    panel:SetClampedToScreen(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", function(self)
        if not (InCombatLockdown and InCombatLockdown()) then self:StartMoving() end
    end)
    panel:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        saveLayout()
    end)
    panel:SetResizable(true)
    if type(panel.SetResizeBounds) == "function" then
        panel:SetResizeBounds(MIN_WIDTH, MIN_HEIGHT, MAX_WIDTH, MAX_HEIGHT)
    else
        if type(panel.SetMinResize) == "function" then panel:SetMinResize(MIN_WIDTH, MIN_HEIGHT) end
        if type(panel.SetMaxResize) == "function" then panel:SetMaxResize(MAX_WIDTH, MAX_HEIGHT) end
    end
    local grip = CreateFrame("Button", nil, panel)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -4, 4)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function()
        if not (InCombatLockdown and InCombatLockdown()) then panel:StartSizing("BOTTOMRIGHT") end
    end)
    grip:SetScript("OnMouseUp", function()
        panel:StopMovingOrSizing()
        saveLayout()
    end)
    panel:SetScript("OnSizeChanged", function(_, width) applyWidth(width) end)
    applyWidth(layout.width)
end

local function build()
    local name = "ForeverUI_Crafting"
    panel = UI.CreatePanel(UIParent, name)
    panel:Hide()
    local layout = View.WindowLayout(type(ForeverUIAltsDB) == "table" and ForeverUIAltsDB.window or nil)
    panel:SetSize(layout.width, layout.height)
    panel:SetPoint(layout.point, UIParent, layout.relativePoint, layout.x, layout.y)
    panel:SetFrameStrata("DIALOG")
    panel:EnableMouse(true)
    if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, name) end

    local title = UI.Text(panel, 18, T.goldLight)
    title:SetPoint("TOPLEFT", 23, -17)
    title:SetText(L.OV_TITLE)
    UI.CloseButton(panel, function() panel:Hide() end)

    forButton = UI.Button(panel, L.CRAFT_FOR, 150)
    forButton:SetPoint("TOPRIGHT", -46, -13)
    forButton:SetScript("OnClick", function()
        local db = ForeverUIAltsDB
        if type(db) ~= "table" then return end
        local keys = ns.CraftStore.List(db)
        for index, key in ipairs(keys) do
            if key == recipient then recipient = keys[index % #keys + 1]; break end
        end
        View.Refresh()
    end)

    scroll = CreateFrame("ScrollFrame", nil, panel)
    scroll:SetPoint("TOPLEFT", 20, -60)
    scroll:SetPoint("BOTTOMRIGHT", -34, 18)
    scroll:EnableMouseWheel(true)
    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(CONTENT_WIDTH, 1)
    scroll:SetScrollChild(content)
    buildScrollBar(panel)
    if ns.OverviewView and ns.Overview then
        overviewPage = ns.OverviewView.Create(scroll, function(key) View.Open("crafting", key) end)
        local before = title
        for _, id in ipairs({"overview", "crafting"}) do
            local button = UI.Button(panel, id == "overview" and L.OV_TAB or L.CRAFT_TITLE, 88)
            button:SetPoint("LEFT", before, "RIGHT", before == title and 10 or 4, 0)
            button:SetScript("OnClick", function() View.Open(id) end)
            tabButtons[id], before = button, button
        end
    end

    coverageButton = UI.Button(content, L.CRAFT_COVERAGE, 150)
    coverageButton:SetSize(150, 24)
    coverageButton:SetScript("OnClick", function()
        coverageOpen = not coverageOpen
        View.Refresh()
    end)

    makeMovable(layout)
    panel:SetScript("OnShow", function() View.Refresh() end)
    ns.Crafting.OnChange(function() View.Refresh() end)
    local events = CreateFrame("Frame")
    events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    events:SetScript("OnEvent", function()
        if panel:IsShown() then scheduleRefresh() end
    end)
end

local function craftingOn()
    return ns.db and ns.db.comfort and ns.db.comfort.crafting == true
end

local function showTab(wanted)
    local changed = tab ~= wanted
    tab = wanted
    local overview = tab == "overview"
    if overviewPage then
        content:SetShown(not overview)
        overviewPage:SetShown(overview)
        scroll:SetScrollChild(overview and overviewPage or content)
        for id, button in pairs(tabButtons) do
            button.label:SetTextColor(unpack(id == tab and T.goldLight or T.muted))
        end
        tabButtons.crafting:SetShown(craftingOn())
    end
    forButton:SetShown(not overview)
    if changed then bar:SetValue(0) end
end

-- Opens a page, "overview" or "crafting"; key selects the character to craft for.
function View.Open(wanted, key)
    if wanted == "crafting" and not craftingOn() then return end
    if not panel then build() end
    if wanted == "overview" and not overviewPage then return end
    if key then recipient = key end
    showTab(wanted)
    if panel:IsShown() then View.Refresh() else panel:SetShown(true) end
end

local function toggle(wanted)
    if panel and panel:IsShown() and tab == wanted then panel:SetShown(false) else View.Open(wanted) end
end

function View.Toggle() toggle("crafting") end
function View.ToggleOverview() toggle("overview") end
