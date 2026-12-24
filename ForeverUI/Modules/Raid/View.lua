local _, ns = ...
local UI, T, R, L = ns.UI, ns.Theme, ns.Read, ns.L
local M, Party = ns.RaidModel, ns.PartyView

-- Small secure tiles for raid members. Health and names may be hidden values: they go
-- straight to the widgets and are never read.
local View = {}
ns.RaidView = View

local AURA_SIZE, ICON_SIZE = 14, 12
local HEALTH = {0.16, 0.42, 0.30, 1}
local COLORS = {warning = {0.86, 0.24, 0.18, 1}, attention = {1, 0.78, 0.30, 1}, selected = {0.90, 0.95, 0.95, 1}}

local function classColor(unit)
    local class = R.Call(function() return (select(2, UnitClass(unit))) end)
    if type(class) ~= "string" then return T.text end
    local color = R.Call(C_ClassColor and C_ClassColor.GetClassColor, class) or RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if type(color) ~= "table" then return T.text end
    local r, g, b = R.Number(color.r), R.Number(color.g), R.Number(color.b)
    return r and g and b and {r, g, b, 1} or T.text
end

local function createTile(root, index, preview)
    local unit = "raid" .. index
    local button = CreateFrame("Button", nil, root, not preview and "SecureUnitButtonTemplate" or nil)
    button:SetSize(M.TileWidth, M.TileHeight)
    UI.DecorateGroup(button)
    button:Hide()
    local health = CreateFrame("StatusBar", nil, button)
    health:SetPoint("TOPLEFT", 3, -3)
    health:SetPoint("BOTTOMRIGHT", -3, 3)
    health:SetStatusBarTexture([[Interface\TargetingFrame\UI-StatusBar]])
    health:SetStatusBarColor(unpack(HEALTH))
    local name = UI.Text(health, 11, T.text)
    name:SetPoint("TOPLEFT", 3, -3)
    name:SetPoint("TOPRIGHT", -3, -3)
    name:SetJustifyH("LEFT")
    name:SetWordWrap(false)
    local state = UI.Text(health, 9, T.muted)
    state:SetPoint("BOTTOMLEFT", 3, 3)
    local buff = health:CreateTexture(nil, "OVERLAY")
    buff:SetSize(ICON_SIZE, ICON_SIZE)
    buff:SetPoint("BOTTOMRIGHT", -20, 3)
    buff:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    buff:Hide()
    local dock = CreateFrame("Frame", nil, health)
    dock:SetSize(AURA_SIZE, AURA_SIZE)
    dock:SetPoint("BOTTOMRIGHT", -3, 2)
    local native = not preview and Party.NativeAuras(dock, unit, 1, AURA_SIZE)
    local tile = {button = button, unit = unit, health = health, name = name, state = state, buff = buff,
        auras = not native and Party.FallbackAuras(dock, 1, AURA_SIZE) or nil, outline = UI.ActionOutline(button)}
    if not preview then
        SecureUnitButton_OnLoad(button, unit, Party.OpenMenu)
        button.unit = unit
        button:EnableMouse(true)
        if ns.Healing then ns.Healing.Register(button) end
        button:SetScript("OnEnter", function(self)
            if R.Boolean(R.Call(UnitExists, unit)) ~= true or not GameTooltip then return end
            if GameTooltip_SetDefaultAnchor then GameTooltip_SetDefaultAnchor(GameTooltip, self)
            else GameTooltip:SetOwner(self, "ANCHOR_RIGHT") end
            pcall(GameTooltip.SetUnit, GameTooltip, unit)
            if tile.missing then GameTooltip:AddLine(tile.missing, unpack(T.goldLight)) end
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function(self)
            if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
    end
    return tile
end

local function paintBorder(tile)
    local color = COLORS[tile.threat] or tile.selected and COLORS.selected
    for _, line in ipairs(tile.outline) do
        if color then line:SetColorTexture(unpack(color)) end
        line:SetShown(color ~= nil and color ~= false)
    end
end

local function updateIdentity(tile)
    Party.SetDisplay(tile.name, tile.name.SetText, Party.ReadDisplay(UnitName, tile.unit), L.PARTY_MEMBER)
    tile.name:SetTextColor(unpack(classColor(tile.unit)))
end

local function updateState(tile)
    local text = ""
    if R.Boolean(R.Call(UnitIsConnected, tile.unit)) == false then text = L.PARTY_OFFLINE
    elseif R.Boolean(R.Call(UnitIsDeadOrGhost, tile.unit)) == true then text = L.PARTY_DEAD end
    tile.state:SetText(text)
end

local function updateThreat(tile, enabled)
    local data = enabled and ns.TargetModel and ns.TargetModel.UnitThreat and ns.TargetModel.UnitThreat(tile.unit)
    tile.threat = data and data.state or nil
    paintBorder(tile)
end

local function showMissing(tile, families)
    local missing = families and Party.MissingFamilies(tile.unit, families) or {}
    local entry
    for _, family in ipairs(families or {}) do entry = entry or missing[family.family] end
    tile.missing = entry and entry.spellName or nil
    if entry then tile.buff:SetTexture(entry.texture) end
    tile.buff:SetShown(entry ~= nil)
end

local HEALTH_EVENTS = {UNIT_HEALTH = true, UNIT_MAXHEALTH = true}
local STATE_EVENTS = {UNIT_CONNECTION = true, UNIT_FLAGS = true, UNIT_HEALTH = true}
local RANGE_EVENTS = {UNIT_IN_RANGE_UPDATE = true, UNIT_CONNECTION = true, UNIT_PHASE = true}
local BUFF_EVENTS = {UNIT_AURA = true, UNIT_CONNECTION = true, UNIT_FLAGS = true, UNIT_PHASE = true}

function View.Create(preview)
    local root = CreateFrame("Frame", nil, UIParent, not preview and "SecureHandlerStateTemplate" or nil)
    root:SetClampedToScreen(true)
    UI.MakeMovable(root, "raid")
    root:Hide()
    local title = CreateFrame("Frame", nil, root)
    title:SetPoint("TOPLEFT")
    title:SetPoint("TOPRIGHT")
    title:SetHeight(M.Header)
    UI.DecorateGroup(title)
    local label = UI.Text(title, 12, T.goldLight)
    label:SetPoint("LEFT", 8, 0)
    label:SetText(L.RAID_MEMBERS)
    local tiles = {}
    for index = 1, preview and 10 or M.Size do tiles[index] = createTile(root, index, preview) end

    local view, live, families, config = {frame = root}, false, nil, {}

    -- Out of combat only: moves and sizes secure frames.
    function view.Layout(groups)
        local positions, width, height = M.Layout(groups)
        root:SetSize(width, height)
        root:SetHitRectInsets(0, 0, 0, math.max(height - M.Header, 0))
        for index, tile in ipairs(tiles) do
            local place = positions[index]
            if place then
                tile.button:ClearAllPoints()
                tile.button:SetPoint("TOPLEFT", place.x, -place.y)
            end
        end
    end

    function view.ApplySettings(settings)
        config = settings
        families = config.showMissingBuff and Party.LearnedFamilies() or nil
    end

    function view.SetLive(enabled)
        if live == enabled then return end
        live = enabled
        if enabled then
            for _, tile in ipairs(tiles) do RegisterUnitWatch(tile.button) end
            RegisterStateDriver(root, "visibility", "[group:raid] show; hide")
        else
            UnregisterStateDriver(root, "visibility")
            root:Hide()
            for _, tile in ipairs(tiles) do
                UnregisterUnitWatch(tile.button)
                tile.button:Hide()
            end
        end
    end

    local function update(tile, event)
        local unit = tile.unit
        if R.Boolean(R.Call(UnitExists, unit)) ~= true then return end
        if not event or event == "UNIT_NAME_UPDATE" or event == "UNIT_CONNECTION" then updateIdentity(tile) end
        if not event or HEALTH_EVENTS[event] then
            Party.SetBar(tile.health, Party.ReadDisplay(UnitHealth, unit), Party.ReadDisplay(UnitHealthMax, unit))
        end
        if not event or STATE_EVENTS[event] then updateState(tile) end
        if not event or event == "UNIT_AURA" then Party.UpdateAuras(tile) end
        if not event or BUFF_EVENTS[event] then showMissing(tile, families) end
        if not event or RANGE_EVENTS[event] then Party.UpdateRange(tile) end
        if not event or event == "PLAYER_TARGET_CHANGED" then
            tile.selected = R.Boolean(R.Call(UnitIsUnit, unit, "target")) == true
        end
        if not event or event == "PLAYER_TARGET_CHANGED" or event == "UNIT_THREAT_SITUATION_UPDATE" then
            updateThreat(tile, config.showThreat ~= false)
        end
    end

    -- Without a unit every tile is refreshed.
    function view.Render(event, unit)
        if not live then return end
        if unit then
            local tile = tiles[tonumber(unit:match("^raid(%d+)$"))]
            if tile then update(tile, event) end
            return
        end
        for _, tile in ipairs(tiles) do update(tile, event) end
    end

    function view.ShowPreview()
        local groups = {}
        for index, tile in ipairs(tiles) do
            groups[index] = math.ceil(index / M.GroupSize)
            tile.name:SetText(L.RAID_SAMPLE:format(index))
            Party.SetBar(tile.health, 100 - index * 7, 100)
            tile.state:SetText(index == 10 and L.PARTY_DEAD or "")
            tile.threat = index == 1 and "warning" or nil
            tile.selected = index == 4
            paintBorder(tile)
            tile.button:SetAlpha(index == 7 and 0.55 or 1)
            tile.button:Show()
        end
        view.Layout(groups)
        root:Show()
    end

    return view
end
