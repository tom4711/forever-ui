local _, ns = ...
local M = ns.TalentGuide
local T = ns.Theme
ns.Talents = M

local muted = {0.53, 0.65, 0.65, 1}
local gold = {1, 0.82, 0.42, 1}
local text = {0.79, 0.85, 0.84, 1}
local marked

local function hide(border)
    if not border then return end
    if border.Hide and pcall(border.Hide, border) then return end
    if border.SetShown then pcall(border.SetShown, border, false) end
end

function M.Mark(buttons, name)
    hide(marked)
    marked = nil
    if not name then return end
    for _, button in ipairs(buttons or {}) do
        local border = button.talentMark or button
        if not marked and M.Matches(name, button.spellName) then
            local colored = not border.SetVertexColor or pcall(border.SetVertexColor, border, unpack(gold))
            if colored and border.Show and pcall(border.Show, border) then
                marked = border
            else
                hide(border)
            end
        elseif border ~= marked then
            hide(border)
        end
    end
end

local function label(entry)
    local locale = type(GetLocale) == "function" and GetLocale()
    if type(locale) == "string" and locale ~= "deDE" and entry.en then return entry.en end
    return entry.name
end

function M.Rows(class, rankOf, availableOf, spec)
    local rows = {}
    local order = M.OrderFor(class, spec) or {}
    local _, nextIndex = M.NextEntry(class, rankOf, spec)
    local locked = M.Locked(class, rankOf, availableOf, spec)
    local alternative = M.OpenAlternative(class, rankOf, availableOf, spec)
    local alternativeShown, count = false, {}
    for _, entry in ipairs(order) do count[entry.name] = (count[entry.name] or 0) + 1 end
    for index, entry in ipairs(order) do
        local rank = rankOf and M.Rank(entry, rankOf)
        local isAlternative = not alternativeShown and entry.name == alternative
            and type(rank) == "number" and rank < entry.need
        if isAlternative then alternativeShown = true end
        local color = text
        if rank == false or rank == nil then color = text
        elseif index == nextIndex or isAlternative then color = gold
        elseif type(rank) == "number" and rank >= entry.need then color = muted end
        local name = label(entry)
        -- A talent listed twice (e.g. 2 points now, 3 later) shows the points this row asks for.
        if count[entry.name] > 1 then name = name .. " " .. entry.need end
        if locked and index == nextIndex and ns.L and ns.L.TALENT_LOCKED then
            name = name .. " (" .. ns.L.TALENT_LOCKED .. ")"
        elseif isAlternative and ns.L and ns.L.TALENT_OPEN_NOW then
            name = name .. " (" .. ns.L.TALENT_OPEN_NOW .. ")"
        end
        rows[#rows + 1] = {name = name, color = color}
    end
    return rows
end

-- The player's spec key (e.g. "SHADOW") for classes with spec lists: the client's
-- specialization if it can be read, otherwise the spec with the most learned recommended points.
function M.CurrentSpec(class, rankOf)
    if not M.SpecOrder[class] then return end
    local tabs = ns.CraftWeights and ns.CraftWeights.Specs and ns.CraftWeights.Specs[class]
    if tabs and type(GetSpecialization) == "function" then
        local ok, index = pcall(GetSpecialization)
        if ok and type(index) == "number" and not (issecretvalue and issecretvalue(index)) then
            local key = tabs.tabs[index]
            if key then return key end
        end
    end
    return M.GuessSpec(class, rankOf)
end

local function spellName(spellID)
    if type(spellID) ~= "number" then return end
    if issecretvalue and issecretvalue(spellID) then return false end
    local info
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, value = pcall(C_Spell.GetSpellInfo, spellID)
        if not ok then return false end
        info = value
    elseif GetSpellInfo then
        local ok, value = pcall(GetSpellInfo, spellID)
        if not ok then return false end
        info = value
    end
    if issecretvalue and issecretvalue(info) then return false end
    if type(info) == "table" then info = info.name end
    if issecretvalue and issecretvalue(info) then return false end
    if type(info) == "string" and info ~= "" then return info end
end

local function nodeRank(node)
    local rank = node.currentRank
    if issecretvalue and issecretvalue(rank) then return false end
    if rank == nil then rank = node.ranksPurchased end
    if issecretvalue and issecretvalue(rank) then return false end
    if rank == nil then rank = 0 end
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

local function availability(node)
    local result
    for _, key in ipairs({"isAvailable", "meetsEdgeRequirements"}) do
        local value = node[key]
        if issecretvalue and issecretvalue(value) then return end
        if value == false then return false end
        if value == true then result = true end
    end
    return result
end

local function unreadableRank()
    return false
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
        return unreadableRank
    end
    local okInfo, info = pcall(traits.GetConfigInfo, config)
    local trees = okInfo and type(info) == "table" and info.treeIDs
    if type(trees) ~= "table" then return function() return nil end end
    local ranks, open = {}, {}
    for _, treeID in ipairs(trees) do
        local okNodes, nodes = pcall(traits.GetTreeNodes, treeID)
        if not okNodes then return unreadableRank end
        if type(nodes) == "table" then
            for _, nodeID in ipairs(nodes) do
                local okNode, node = pcall(traits.GetNodeInfo, config, nodeID)
                if not okNode then return unreadableRank end
                if type(node) == "table" then
                    local rank = nodeRank(node)
                    local activeID = activeEntryID(node)
                    local available = availability(node)
                    if rank == false or activeID == false then return unreadableRank end
                    local entryIDs = node.entryIDs
                    if issecretvalue and issecretvalue(entryIDs) then return unreadableRank end
                    for _, entryID in ipairs(entryIDs or {}) do
                        if issecretvalue and issecretvalue(entryID) then return unreadableRank end
                        local okEntry, entry = pcall(traits.GetEntryInfo, config, entryID)
                        if not okEntry then return unreadableRank end
                        local definitionID = type(entry) == "table" and entry.definitionID
                        if issecretvalue and issecretvalue(definitionID) then return unreadableRank end
                        if definitionID then
                            local okDef, definition = pcall(traits.GetDefinitionInfo, definitionID)
                            if not okDef then return unreadableRank end
                            if type(definition) == "table" then
                                local name = spellName(definition.spellID)
                                if name == false then return unreadableRank end
                                if name then
                                    local entryRank = activeID and entryID ~= activeID and 0 or rank
                                    ranks[name] = math.max(ranks[name] or 0, entryRank)
                                    if available ~= nil and open[name] ~= true then open[name] = available end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return function(name)
        return ranks[name]
    end, function(name)
        return open[name]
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

local function walk(frame, seen, found)
    if not frame or seen[frame] then return end
    seen[frame] = true
    found[#found + 1] = frame
    if type(frame.GetChildren) ~= "function" then return end
    local ok, children = pcall(function() return {frame:GetChildren()} end)
    if ok and type(children) == "table" then
        for _, child in ipairs(children) do walk(child, seen, found) end
    end
end

local function frameIsVisible(frame)
    if type(frame.IsVisible) ~= "function" then return false end
    local ok, visible = pcall(frame.IsVisible, frame)
    if not ok or (issecretvalue and issecretvalue(visible)) then return false end
    return visible == true
end

local function talentButtons()
    local seen, found, buttons = {}, {}, {}
    local indexByName, visibleByName = {}, {}
    walk(_G.PlayerSpellsFrame, seen, found)
    walk(_G.ClassTalentFrame, seen, found)
    for _, frame in ipairs(found) do
        local name = buttonName(frame)
        if type(name) == "string" then
            if not frame.talentMark and type(frame.CreateTexture) == "function" then
                local ok, border = pcall(frame.CreateTexture, frame, nil, "OVERLAY")
                if ok and border then
                    local setup = pcall(function()
                        -- The action button border is a glow ring on an opaque black square:
                        -- it needs additive blending, and the ring only fills the middle of
                        -- the texture, so crop it to sit on the button edge.
                        border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
                        if border.SetBlendMode then border:SetBlendMode("ADD") end
                        if border.SetTexCoord then border:SetTexCoord(0.14, 0.86, 0.14, 0.86) end
                        border:SetAllPoints(frame)
                        border:Hide()
                    end)
                    if setup then
                        -- Make it stand out: draw the ring outside the button and let it pulse.
                        -- Both steps are optional; a client without them keeps the plain ring.
                        pcall(function()
                            local width = type(frame.GetWidth) == "function" and frame:GetWidth()
                            if type(width) ~= "number" or width <= 0 then width = 36 end
                            local pad = math.floor(width * 0.3 + 0.5)
                            border:ClearAllPoints()
                            border:SetPoint("TOPLEFT", frame, -pad, pad)
                            border:SetPoint("BOTTOMRIGHT", frame, pad, -pad)
                        end)
                        pcall(function()
                            local pulse = border:CreateAnimationGroup()
                            pulse:SetLooping("BOUNCE")
                            local fade = pulse:CreateAnimation("Alpha")
                            fade:SetFromAlpha(1)
                            fade:SetToAlpha(0.35)
                            fade:SetDuration(0.6)
                            pulse:Play()
                        end)
                        frame.talentMark = border
                    else
                        hide(border)
                    end
                end
            end
            local border = frame.talentMark
            if border then
                local index = indexByName[name]
                local visible = frameIsVisible(frame)
                if visible and (not index or not visibleByName[name]) then
                    index = index or #buttons + 1
                    border.spellName = name
                    buttons[index] = border
                    indexByName[name], visibleByName[name] = index, visible
                end
            end
        end
    end
    return buttons
end

local window, rowsParent
local function ensureWindow()
    if window then return end
    local name = "ForeverUIRecommendedTalents"
    window = CreateFrame("Frame", name, UIParent)
    window:SetSize(320, 420)
    window:SetPoint("CENTER")
    window:SetFrameStrata("FULLSCREEN_DIALOG")
    window:EnableMouse(true)
    window:Hide()
    if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, name) end
    local background = window:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(unpack(T.background))
    local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -12)
    title:SetText(ns.L.RECOMMENDED_TALENTS)
    ns.UI.CloseButton(window, function() window:Hide() end)
    local scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 12, -36)
    scroll:SetPoint("BOTTOMRIGHT", -30, 12)
    rowsParent = CreateFrame("Frame", nil, scroll)
    rowsParent:SetSize(278, 1)
    scroll:SetScrollChild(rowsParent)
end

function M.Refresh()
    if type(InCombatLockdown) == "function" and InCombatLockdown() then
        M.pending = true
        return
    end
    M.pending = nil
    local _, class = UnitClass("player")
    local ranksOK, rankOf, availableOf = pcall(M.RankLookup)
    if ranksOK then
        local spec = M.CurrentSpec(class, rankOf)
        local nextName = M.Next(class, rankOf, spec)
        if M.Locked(class, rankOf, availableOf, spec) then nextName = M.OpenAlternative(class, rankOf, availableOf, spec) end
        local ok, buttons = pcall(talentButtons)
        M.Mark(ok and buttons or nil, nextName)
    else
        M.Mark(nil, nil)
        rankOf, availableOf = unreadableRank, nil
    end
    if window and window:IsShown() then M.Paint(class, rankOf, availableOf) end
end

function M.Paint(class, rankOf, availableOf)
    ensureWindow()
    if rowsParent.rows then
        for _, row in ipairs(rowsParent.rows) do row:Hide() end
    end
    rowsParent.rows = rowsParent.rows or {}
    local spec
    if rankOf ~= unreadableRank then
        local ok, value = pcall(M.CurrentSpec, class, rankOf)
        if ok then spec = value end
    end
    local rows = M.Rows(class, rankOf, availableOf, spec)
    rowsParent:SetHeight(math.max(1, #rows * 16))
    for index, row in ipairs(rows) do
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
        local ok, rankOf, availableOf = pcall(M.RankLookup)
        if ok then M.Paint(class, rankOf, availableOf) else M.Paint(class, unreadableRank) end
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
    for _, event in ipairs({"TRAIT_CONFIG_UPDATED", "PLAYER_TALENT_UPDATE", "SPELLS_CHANGED", "ADDON_LOADED", "PLAYER_REGEN_ENABLED"}) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", function(_, event)
        if event == "ADDON_LOADED" then hookTalentWindows() else M.Refresh() end
    end)
    hookTalentWindows()
end
