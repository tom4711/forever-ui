local _, ns = ...
local UI, T, L = ns.UI, ns.Theme, ns.L

-- Small window listing the stored characters, each with a delete button.
-- The current character cannot be deleted; its data is rebuilt on every login.
local Manage = {}
ns.CraftManage = Manage

local ROW = 30
local panel, rows

local function current()
    return ns.Crafting and ns.Crafting.CurrentKey()
end

local function refresh()
    if not panel then return end
    local db = ForeverUIAltsDB
    local keys = type(db) == "table" and type(db.characters) == "table" and ns.CraftStore.List(db) or {}
    local protected = current()
    for index, key in ipairs(keys) do
        local row = rows[index]
        if not row then
            row = {name = UI.Text(panel, 12, T.text), button = UI.Button(panel, L.CRAFT_DELETE, 110)}
            row.name:SetPoint("TOPLEFT", 24, -(58 + (index - 1) * ROW))
            row.button:SetPoint("TOPRIGHT", -24, -(52 + (index - 1) * ROW))
            row.button:SetScript("OnClick", function()
                if ns.CraftStore.Delete(ForeverUIAltsDB, row.key, current()) then
                    if ns.Journey then ns.Journey.Forget(row.key) end
                    refresh()
                    if ns.CraftingView then ns.CraftingView.Refresh() end
                end
            end)
            rows[index] = row
        end
        row.key = key
        local character = db.characters[key]
        local level = type(character.level) == "number" and (" · " .. L.LEVEL_PREFIX .. " " .. character.level) or ""
        row.name:SetText(key .. level)
        row.name:Show()
        row.button:SetShown(key ~= protected)
    end
    for index = #keys + 1, #rows do
        rows[index].key = nil
        rows[index].name:Hide()
        rows[index].button:Hide()
    end
    panel:SetHeight(80 + math.max(#keys, 1) * ROW)
end

function Manage.Refresh() refresh() end

function Manage.Toggle()
    if not panel then
        local name = "ForeverUI_CraftManage"
        panel = UI.CreatePanel(UIParent, name)
        rows = {}
        panel:Hide()
        panel:SetSize(380, 140)
        panel:SetPoint("CENTER")
        panel:SetFrameStrata("DIALOG")
        panel:EnableMouse(true)
        if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, name) end
        local title = UI.Text(panel, 18, T.goldLight)
        title:SetPoint("TOPLEFT", 23, -17)
        title:SetText(L.CRAFT_MANAGE)
        UI.CloseButton(panel, function() panel:Hide() end)
        panel:SetScript("OnShow", refresh)
    end
    panel:SetShown(not panel:IsShown())
end
