local _, ns = ...
local UI, T, L, R = ns.UI, ns.Theme, ns.L, ns.Read

-- The panel beside the mail window: one block per recipient with what and why.
local View = {}
ns.MailView = View

local WIDTH, HEIGHT, CONTENT = 370, 424, 326
local panel, scroll, content, status, menu
local pools, used = {title = {}, row = {}, button = {}}, {}
local dismissed, pending = false, false

local function shortName(key) return tostring(key):match("^([^%-]+)") or tostring(key) end

local function itemName(id)
    local item = ns.CraftItems.Info(id)
    return item and item.name or ("#" .. tostring(id))
end

-- An estimate needs no copper once there is silver.
local function coins(copper)
    return ns.Format.Coins(copper < 100 and copper or math.floor(copper / 100 + 0.5) * 100)
end

local function disenchantReason(reason)
    if reason.materials and reason.sale then return L.MAIL_DISENCHANT:format(coins(reason.materials), coins(reason.sale)) end
    if reason.materials then return L.MAIL_DISENCHANT_NO_SALE:format(coins(reason.materials)) end
    return L.MAIL_DISENCHANT_UNKNOWN
end

local REASONS = {
    disenchant = disenchantReason,
    sell = function(reason)
        return (reason.vendor and L.MAIL_SELL_VENDOR or L.MAIL_SELL):format(coins(reason.sale), coins(reason.materials))
    end,
    craft = function(reason) return L.MAIL_FOR_CRAFT:format(reason.name or "?") end,
    profession = function(reason) return L.MAIL_PROFESSION:format(reason.profession) end,
    upgrade = function() return L.MAIL_UPGRADE end, consumable = function() return L.MAIL_CONSUMABLE end,
    always = function() return L.MAIL_ALWAYS end, bank = function() return L.MAIL_BANK end,
}

function View.Reason(reason) return REASONS[reason.kind](reason) end

function View.Hold(hold)
    return L.MAIL_HOLD:format(shortName(hold.key), hold.profession)
end

local function take(kind, create)
    used[kind] = (used[kind] or 0) + 1
    local widget = pools[kind][used[kind]]
    if not widget then widget = create(); pools[kind][used[kind]] = widget end
    widget:ClearAllPoints()
    widget:Show()
    return widget
end

local function closeMenu() if menu then menu:Hide() end end

-- Choices for one item: never, always to one character, or no rule.
local function openMenu(row)
    if not menu then
        menu = UI.CreatePanel(panel, "ForeverUI_MailMenu")
        menu:SetFrameStrata("DIALOG")
        menu:EnableMouse(true)
        menu.buttons = {}
    end
    local db, choices = ForeverUIAltsDB, {{L.MAIL_SET_NEVER, function() ns.Mail.SetNever(row.item, true) end}}
    local current = ns.Crafting.CurrentKey()
    for _, key in ipairs(ns.CraftStore.List(db)) do
        choices[#choices + 1] = {key == current and L.MAIL_SET_STAY or L.MAIL_SET_ALWAYS:format(shortName(key)),
            function() ns.Mail.SetAlways(row.item, key) end}
    end
    if ns.Mail.HasRule(row.item) then
        choices[#choices + 1] = {L.MAIL_SET_NONE, function() ns.Mail.SetNever(row.item, false); ns.Mail.SetAlways(row.item, nil) end}
    end
    for index, choice in ipairs(choices) do
        local button = menu.buttons[index]
        if not button then
            button = UI.Button(menu, "", 200)
            button:SetSize(200, 24)
            button:SetPoint("TOPLEFT", 12, -12 - (index - 1) * 27)
            menu.buttons[index] = button
        end
        button.label:SetText(choice[1])
        button:SetScript("OnClick", function() closeMenu(); choice[2]() end)
        button:Show()
    end
    for index = #choices + 1, #menu.buttons do menu.buttons[index]:Hide() end
    menu:SetSize(224, 21 + #choices * 27)
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", row, "BOTTOMLEFT", 20, 0)
    menu:Show()
end

local function createRow()
    local row = CreateFrame("Button", nil, content)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.name = UI.Text(row, 12, T.text)
    row.name:SetPoint("TOPLEFT", 8, -2)
    row.name:SetWidth(CONTENT - 16)
    row.name:SetJustifyH("LEFT")
    row.why = UI.Text(row, 11, T.muted)
    row.why:SetPoint("TOPLEFT", 20, -17)
    row.why:SetWidth(CONTENT - 28)
    row.why:SetJustifyH("LEFT")
    row:SetScript("OnClick", function(self, button)
        closeMenu()
        if button == "RightButton" then ns.Mail.SetNever(self.item, true) else openMenu(self) end
    end)
    row:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if not R.Try(GameTooltip.SetItemByID, GameTooltip, self.item) then GameTooltip:SetText(itemName(self.item)) end
        GameTooltip:AddLine(L.MAIL_ROW_HINT, T.muted[1], T.muted[2], T.muted[3], true)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return row
end

local function drawTitle(label, y)
    local title = take("title", function() return UI.Text(content, 13, T.goldLight) end)
    title:SetPoint("TOPLEFT", 0, -y)
    title:SetText(label)
    return y + 20
end

local function drawRow(item, count, why, y)
    local row = take("row", createRow)
    row.item = item
    row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
    row.name:SetText(itemName(item) .. "  " .. count)
    row.why:SetText(why)
    local height = 19 + math.max(R.Number(row.why:GetStringHeight()) or 0, 13)
    row:SetSize(CONTENT, height)
    return y + height + 2
end

local function setStatus(message, good)
    status:SetText(message or "")
    status:SetTextColor(unpack(good and T.good or T.quest))
end

function View.ClearStatus() if status then setStatus() end end

local function draw(plan)
    for kind, pool in pairs(pools) do
        used[kind] = 0
        for _, widget in ipairs(pool) do widget:Hide() end
    end
    local y = 0
    for _, letter in ipairs(plan.letters) do
        y = drawTitle(L.MAIL_TO:format(shortName(letter.to)), y)
        for _, item in ipairs(letter.items) do y = drawRow(item.item, item.count, View.Reason(item.reason), y) end
        local button = take("button", function() return UI.Button(content, L.MAIL_PREPARE, 150) end)
        button:SetPoint("TOPRIGHT", content, "TOPLEFT", CONTENT, -y)
        button:SetScript("OnClick", function()
            closeMenu()
            local ok, message = ns.Mail.Prepare(letter)
            setStatus(message, ok)
        end)
        y = y + 40
    end
    if #plan.holds > 0 then
        y = drawTitle(L.MAIL_HOLDS, y)
        for _, hold in ipairs(plan.holds) do y = drawRow(hold.item, hold.count, View.Hold(hold), y) end
        y = y + 8
    end
    if #plan.kept > 0 then
        y = drawTitle(L.MAIL_KEPT, y)
        for _, kept in ipairs(plan.kept) do
            y = drawRow(kept.item, kept.count, kept.rule == "never" and L.MAIL_SET_NEVER or L.MAIL_SET_STAY, y)
        end
    end
    content:SetHeight(math.max(y, 1))
end

-- Mastercraft brings its own mail helper; whether that one is switched on is not known.
local function hint(plan)
    if plan.loading > 0 then return L.CRAFT_LOADING:format(plan.loading) end
    if R.Call(C_AddOns and C_AddOns.IsAddOnLoaded, "Mastercraft") == true then return L.MAIL_MASTERCRAFT end
    if not ns.Mail.Bank() then return L.MAIL_NO_BANK end
    return ""
end

local function build()
    panel = UI.CreatePanel(MailFrame or UIParent, "ForeverUI_Mail")
    panel:Hide()
    panel:SetSize(WIDTH, HEIGHT)
    if MailFrame then panel:SetPoint("TOPLEFT", MailFrame, "TOPRIGHT", 8, 0) else panel:SetPoint("CENTER") end
    panel:EnableMouse(true)
    local title = UI.Text(panel, 18, T.goldLight)
    title:SetPoint("TOPLEFT", 20, -16)
    title:SetText(L.MAIL_TITLE)
    UI.CloseButton(panel, function() dismissed = true; panel:Hide() end)
    scroll = CreateFrame("ScrollFrame", nil, panel)
    scroll:SetPoint("TOPLEFT", 20, -48)
    scroll:SetPoint("BOTTOMRIGHT", -20, 64)
    scroll:EnableMouseWheel(true)
    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(CONTENT, 1)
    scroll:SetScrollChild(content)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        closeMenu()
        local maximum = R.Number(self:GetVerticalScrollRange()) or 0
        self:SetVerticalScroll(math.max(0, math.min(maximum, (R.Number(self:GetVerticalScroll()) or 0) - delta * 40)))
    end)
    status = UI.Text(panel, 11, T.quest)
    status:SetPoint("BOTTOMLEFT", 20, 16)
    status:SetWidth(CONTENT)
    status:SetJustifyH("LEFT")
    status:SetWordWrap(true)
    panel.hint = UI.Text(panel, 11, T.muted)
    panel.hint:SetPoint("BOTTOMLEFT", 20, 46)
    panel.hint:SetWidth(CONTENT)
    panel.hint:SetJustifyH("LEFT")
    panel.hint:SetWordWrap(false)
end

function View.Refresh()
    if not ns.Mail.IsOpen() then
        dismissed = false
        if panel then closeMenu(); setStatus(); panel:Hide() end
        return
    end
    if dismissed or not ns.db.comfort.mailHelper then
        if panel then panel:Hide() end
        return
    end
    local plan = ns.Mail.Plan()
    local nothing = not plan or #plan.letters + #plan.holds + #plan.kept + plan.loading == 0
    -- Once shown, the panel stays so that the note about the prepared letter remains readable.
    if nothing and not (panel and panel:IsShown()) then return end
    if not panel then build() end
    if plan then
        draw(plan)
        panel.hint:SetText(hint(plan))
    end
    panel:Show()
end

-- Item data arrives in bursts; one redraw per half second is enough.
local function later()
    if pending or not ns.Mail.IsOpen() then return end
    pending = true
    local function run() pending = false; View.Refresh() end
    if C_Timer and C_Timer.After then
        C_Timer.After(0.5, function() ns.Modules.Call("mail:refresh", run) end)
    else
        run()
    end
end

function View.Init()
    ns.Mail.OnChange(View.Refresh)
    local events = CreateFrame("Frame")
    events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    events:SetScript("OnEvent", later)
end
