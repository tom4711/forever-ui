local _, ns = ...
local UI, T, R = ns.UI, ns.Theme, ns.Read
local Skin = {}
ns.MinimapSkin = Skin

local border, headerHeight, stripLevel, controlLevel = 6, 24, 5, 9
local squareMask, stockMask = "Interface\\Buttons\\WHITE8X8", "ui-hud-minimap-frame-generic-mask"
local fadeTime, hoverInterval = 0.25, 0.1

local chrome, strip, driver
local styled = false
local saved = {}
local buttonAlpha, mapAlpha, hovered, sinceHover = 1, 1, true, 0

function Skin.IsSquare()
    local options = ns.db and ns.db.minimap
    return options ~= nil and options.enabled == true
end

-- Convention shared by minimap addons: launchers (LibDBIcon) read this global to follow the
-- map edge. It is the one global this file needs.
local previousShape = GetMinimapShape
function GetMinimapShape()
    if Skin.IsSquare() then return "SQUARE" end
    return previousShape and previousShape() or "ROUND"
end

local function pointsOf(frame)
    local points = {}
    for index = 1, frame:GetNumPoints() do points[index] = {frame:GetPoint(index)} end
    return points
end

local function setPoints(frame, points)
    frame:ClearAllPoints()
    for _, point in ipairs(points) do frame:SetPoint(unpack(point, 1, 5)) end
end

local properties = {
    points = {pointsOf, setPoints},
    size = {function(frame) return {frame:GetWidth(), frame:GetHeight()} end,
        function(frame, size) frame:SetSize(size[1], size[2]) end},
    scale = {function(frame) return frame:GetScale() end, function(frame, value) frame:SetScale(value) end},
    level = {function(frame) return frame:GetFrameLevel() end, function(frame, value) frame:SetFrameLevel(value) end},
    alpha = {function(frame) return frame:GetAlpha() end, function(frame, value) frame:SetAlpha(value) end},
}

local function same(a, b)
    if type(a) == "number" and type(b) == "number" then return math.abs(a - b) < 0.01 end
    -- Frames are tables too, and equal only to themselves.
    if a == b or type(a) ~= "table" or type(b) ~= "table" or a.GetObjectType or b.GetObjectType then return a == b end
    for index = 1, math.max(#a, #b, 5) do
        if not same(a[index], b[index]) then return false end
    end
    return true
end

-- A value that is no longer ours was written by Blizzard since (Edit Mode), so it becomes
-- the one to give back.
local function override(frame, property, value)
    if not frame then return end
    local read, write = properties[property][1], properties[property][2]
    saved[frame] = saved[frame] or {}
    local record, current = saved[frame][property], read(frame)
    if not record or not same(current, record.applied) then
        record = {original = current}
        saved[frame][property] = record
    end
    write(frame, value)
    record.applied = read(frame)
end

local function restore()
    for frame, records in pairs(saved) do
        for property, record in pairs(records) do
            local read, write = properties[property][1], properties[property][2]
            if same(read(frame), record.applied) then write(frame, record.original) end
        end
    end
    saved = {}
end

-- Mail, clock and coordinates are information and stay visible.
local function setButtonAlpha(alpha)
    local cluster = MinimapCluster
    local button = ns.MinimapButton and ns.MinimapButton.button
    for _, frame in pairs({strip = strip, zone = cluster.ZoneTextButton, tracking = cluster.Tracking,
        calendar = GameTimeFrame, compartment = AddonCompartmentFrame, own = button}) do
        frame:SetAlpha(alpha)
    end
end

local function menuOpen(button)
    return button ~= nil and R.Boolean(R.Call(button.IsMenuOpen, button)) == true
end

local function isHovered()
    local button = ns.MinimapButton and ns.MinimapButton.button
    return R.Boolean(R.Call(chrome.IsMouseOver, chrome)) == true
        or (button ~= nil and R.Boolean(R.Call(button.IsMouseOver, button)) == true)
        or menuOpen(MinimapCluster.Tracking and MinimapCluster.Tracking.Button)
        or menuOpen(AddonCompartmentFrame)
        or (ns.MinimapMenu and ns.MinimapMenu.IsOpen and ns.MinimapMenu.IsOpen()) == true
        or (EditModeManagerFrame ~= nil and R.Boolean(R.Call(EditModeManagerFrame.IsShown, EditModeManagerFrame)) == true)
        -- A gamepad has no pointer that could bring the controls back.
        or R.Boolean(R.Call(InputUtil and InputUtil.IsGamepadUIEnabled)) == true
end

local function approach(value, target, step)
    if value < target then return math.min(target, value + step) end
    return math.max(target, value - step)
end

local function update(_, elapsed)
    sinceHover = sinceHover + elapsed
    if sinceHover >= hoverInterval then
        sinceHover = 0
        hovered = isHovered()
    end
    local options = ns.db.minimap
    local buttonTarget = (hovered or not options.hideButtons) and 1 or 0
    local mapTarget = hovered and 1 or options.opacity
    if buttonAlpha ~= buttonTarget then
        buttonAlpha = approach(buttonAlpha, buttonTarget, elapsed / fadeTime)
        setButtonAlpha(buttonAlpha)
    end
    if mapAlpha ~= mapTarget then
        mapAlpha = approach(mapAlpha, mapTarget, elapsed / fadeTime)
        MinimapCluster:SetAlpha(mapAlpha)
    end
end

local function createChrome()
    chrome = CreateFrame("Frame", nil, Minimap)
    chrome:SetPoint("TOPLEFT", -border, border)
    chrome:SetPoint("BOTTOMRIGHT", border, -border)
    UI.DecorateBorder(chrome)

    strip = CreateFrame("Frame", nil, Minimap)
    strip:SetPoint("TOPLEFT")
    strip:SetPoint("TOPRIGHT")
    strip:SetHeight(headerHeight)
    local color = T.background
    UI.Rect(strip, {color[1], color[2], color[3], 0.82}, "BACKGROUND"):SetAllPoints()
    local line = UI.Rect(strip, "edge", "BORDER", 0.78)
    line:SetPoint("BOTTOMLEFT")
    line:SetPoint("BOTTOMRIGHT")
    line:SetHeight(1)
end

local function place()
    local cluster = MinimapCluster
    local container, zone = cluster.MinimapContainer, cluster.ZoneTextButton
    local scale = container:GetScale()
    local width, height = Minimap:GetWidth() + 2 * border, Minimap:GetHeight() + 2 * border

    Minimap:SetMaskTexture(squareMask)
    -- Relative to the map: clicking the cluster raises it with everything inside.
    local level = Minimap:GetFrameLevel()
    strip:SetFrameLevel(level + stripLevel)
    override(MinimapCompassTexture, "alpha", 0)
    override(MinimapCompassTextureUnderlay, "alpha", 0)
    override(cluster.DielFrame, "alpha", 0)
    override(zone.StateTexture, "alpha", 0)

    override(container, "size", {width, height})
    override(container, "points", {{"TOPRIGHT", cluster, "TOPRIGHT", -2 / scale, -2 / scale}})
    -- Same result as Blizzard's own layout of the cluster (its width padding is 20).
    override(cluster, "size", {width * scale + 20, height * scale})

    -- Tracking, calendar, clock, mail and addon list hang on the zone button and follow it.
    override(zone, "points", {{"TOP", Minimap, "TOP", 0, 0}})
    for _, frame in pairs({zone = zone, tracking = cluster.Tracking, mail = cluster.IndicatorFrame,
        calendar = GameTimeFrame, compartment = AddonCompartmentFrame, clock = TimeManagerClockButton}) do
        -- The map scales with Edit Mode, its header does not. Inside the map both must match.
        override(frame, "scale", scale)
        override(frame, "level", level + controlLevel + (frame == TimeManagerClockButton and 2 or 0))
    end
    local coords = container.PlayerCoords
    override(coords, "points", {{"BOTTOM", Minimap, "BOTTOM", 0, 5}})
    override(coords, "level", level + controlLevel)
end

local function refreshLaunchers()
    if ns.MinimapButton and ns.MinimapButton.Refresh then ns.MinimapButton.Refresh() end
    local library = LibStub and R.Call(LibStub.GetLibrary, LibStub, "LibDBIcon-1.0", true)
    local names = library and R.Call(library.GetButtonList, library)
    if type(names) ~= "table" then return end
    for _, name in ipairs(names) do R.Try(library.Refresh, library, name) end
end

local function apply()
    if not Skin.IsSquare() then
        if not styled then return end
        styled = false
        driver:Hide()
        chrome:Hide()
        strip:Hide()
        buttonAlpha, mapAlpha = 1, 1
        setButtonAlpha(1)
        MinimapCluster:SetAlpha(1)
        Minimap:SetMaskTexture(stockMask)
        restore()
        refreshLaunchers()
        return
    end
    if not chrome then createChrome() end
    place()
    if not styled then
        styled = true
        chrome:Show()
        strip:Show()
        driver:Show()
        refreshLaunchers()
    end
end

function Skin.Refresh()
    -- Protected frames may be anchored to the cluster, so it only moves out of combat.
    if driver then ns.CombatQueue.Request("minimapSkin", apply) end
end

function Skin.Init()
    local cluster = MinimapCluster
    if driver or not (Minimap and cluster and cluster.MinimapContainer and cluster.ZoneTextButton) then return end
    driver = CreateFrame("Frame")
    driver:Hide()
    driver:SetScript("OnUpdate", update)
    driver:RegisterEvent("ADDON_LOADED")
    driver:SetScript("OnEvent", function(_, _, name)
        if name == "Blizzard_TimeManager" then Skin.Refresh() end
    end)
    -- Edit Mode and the rotation setting put the stock layout back.
    for _, method in ipairs({"SetHeaderUnderneath", "UpdateMinimapConfig"}) do
        if type(cluster[method]) == "function" then
            hooksecurefunc(cluster, method, function() if styled then Skin.Refresh() end end)
        end
    end
    Skin.Refresh()
end
