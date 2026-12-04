local _, ns = ...
local M = ns.TalentGuide
local T = ns.Theme
ns.Talents = M

local muted = {0.53, 0.65, 0.65, 1}
local gold = {1, 0.82, 0.42, 1}
local text = {0.79, 0.85, 0.84, 1}
local marked

function M.Mark(buttons, name)
    if marked and marked.Hide then marked:Hide() end
    marked = nil
    if not name then return end
    for _, button in ipairs(buttons or {}) do
        local border = button.talentMark or button
        if not marked and button.spellName == name then
            if border.SetVertexColor then border:SetVertexColor(unpack(gold)) end
            if border.Show then border:Show() end
            marked = border
        elseif border ~= marked and border.Hide then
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
    if issecretvalue and issecretvalue(info) then return false end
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

local function activeEntryID(node)
    local entry = node.activeEntry
    if issecretvalue and issecretvalue(entry) then return false end
    if type(entry) == "table" then
        entry = entry.entryID
        if issecretvalue and issecretvalue(entry) then return false end
    end
    if type(entry) == "number" then return entry end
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
                    local activeID = activeEntryID(node)
                    if rank == false or activeID == false then blocked = true end
                    for _, entryID in ipairs(node.entryIDs or {}) do
                        local okEntry, entry = pcall(traits.GetEntryInfo, config, entryID)
                        local definitionID = okEntry and type(entry) == "table" and entry.definitionID
                        if definitionID then
                            local okDef, definition = pcall(traits.GetDefinitionInfo, definitionID)
                            local name = okDef and type(definition) == "table" and spellName(definition.spellID)
                            if name == false then blocked = true
                            elseif type(name) == "string" and type(rank) == "number" then
                                local entryRank = activeID and entryID ~= activeID and 0 or rank
                                ranks[name] = math.max(ranks[name] or 0, entryRank)
                            end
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
                    border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
                    border:SetAllPoints(frame)
                    border:Hide()
                    frame.talentMark = border
                end
            end
            local border = frame.talentMark
            if border then
                border.spellName = name
                buttons[#buttons + 1] = border
            end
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
    window:SetFrameStrata("FULLSCREEN_DIALOG")
    window:Hide()
    local background = window:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(unpack(T.background))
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
    M.Mark(ok and buttons or nil, M.Next(class, rankOf))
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
    local events, hooked = CreateFrame("Frame"), {}
    local function hookTalentWindows()
        for _, name in ipairs({"PlayerSpellsFrame", "ClassTalentFrame"}) do
            local frame = _G[name]
            if frame and frame.HookScript and not hooked[frame] then
                frame:HookScript("OnShow", function() M.Refresh() end)
                hooked[frame] = true
                if frame:IsShown() then M.Refresh() end
            end
        end
    end
    for _, event in ipairs({"TRAIT_CONFIG_UPDATED", "PLAYER_TALENT_UPDATE", "SPELLS_CHANGED", "ADDON_LOADED"}) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", function(_, event)
        if event == "ADDON_LOADED" then hookTalentWindows() else M.Refresh() end
    end)
    hookTalentWindows()
end
