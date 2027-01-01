local function region(parent)
    local w = {parent = parent, points = {}, width = 0, height = 0, scale = 1, level = 1, alpha = 1, shown = true, scripts = {}}
    function w:GetObjectType() return "Frame" end
    function w:GetNumPoints() return #self.points end
    function w:GetPoint(index) return unpack(self.points[index], 1, 5) end
    function w:ClearAllPoints() self.points = {} end
    function w:SetPoint(...) self.points[#self.points + 1] = {...} end
    function w:SetAllPoints() end
    function w:GetWidth() return self.width end
    function w:GetHeight() return self.height end
    function w:SetSize(width, height) self.width, self.height = width, height end
    function w:SetHeight(height) self.height = height end
    function w:GetScale() return self.scale end
    function w:SetScale(scale) self.scale = scale end
    function w:GetFrameLevel() return self.level end
    function w:SetFrameLevel(level) self.level = level end
    function w:GetAlpha() return self.alpha end
    function w:SetAlpha(alpha) self.alpha = alpha end
    function w:Show() self.shown = true end
    function w:Hide() self.shown = false end
    function w:IsShown() return self.shown end
    function w:SetScript(name, fn) self.scripts[name] = fn end
    function w:RegisterEvent() end
    function w:IsMouseOver() return self.over == true end
    return w
end

local function withSkin(body, options)
    local combat, frames = false, {}
    local cluster = region()
    cluster:SetSize(256, 256)
    local container = region(cluster)
    container:SetSize(215, 226)
    container:SetPoint("TOP", cluster, "TOP", 10, -30)
    local map = region(container)
    map:SetSize(198, 198)
    function map:SetMaskTexture(mask) self.mask = mask end
    local zone = region(cluster)
    zone:SetPoint("TOP", cluster, "TOP", 10, 0)
    zone.StateTexture = region()
    cluster.MinimapContainer, cluster.ZoneTextButton = container, zone
    cluster.Tracking, cluster.IndicatorFrame, cluster.DielFrame = region(cluster), region(cluster), region(container)
    cluster.Tracking.Button = {IsMenuOpen = function(self) return self.open == true end}
    container.PlayerCoords = region(container)
    container.PlayerCoords:SetPoint("BOTTOM", map, "BOTTOM", 0, -18)
    -- What Blizzard's Edit Mode does to the two frames the skin moves.
    function cluster:SetHeaderUnderneath(under)
        container:ClearAllPoints()
        container:SetPoint(under and "BOTTOM" or "TOP", self, under and "BOTTOM" or "TOP", 10, under and 30 or -30)
        zone:ClearAllPoints()
        zone:SetPoint(under and "BOTTOM" or "TOP", self, under and "BOTTOM" or "TOP", 0, under and 8 or 0)
    end
    function cluster:UpdateMinimapConfig()
        container:SetSize(215, 226)
        map:SetMaskTexture("round")
    end

    local ns = {db = {minimap = options or {enabled = true, hideButtons = true, opacity = 1}},
        Theme = {background = {0, 0, 0, 1}},
        UI = {Rect = function() return region() end, DecorateBorder = function() end},
        MinimapButton = {button = region(map), Refresh = function() end}}
    local calendar, clock, ring = region(cluster), region(cluster), region()
    withGlobals({
        Minimap = map, MinimapCluster = cluster, MinimapCompassTexture = ring, MinimapCompassTextureUnderlay = region(),
        GameTimeFrame = calendar, TimeManagerClockButton = clock, AddonCompartmentFrame = false, EditModeManagerFrame = false,
        InputUtil = false, LibStub = false, GetMinimapShape = false,
        InCombatLockdown = function() return combat end,
        CreateFrame = function(_, _, parent)
            local frame = region(parent)
            frames[#frames + 1] = frame
            return frame
        end,
        hooksecurefunc = function(object, name, after)
            local original = object[name]
            object[name] = function(...) original(...); after(...) end
        end,
    }, function()
        AddonCompartmentFrame, EditModeManagerFrame = nil, nil
        loadAddon("Core/Read.lua", ns)
        loadAddon("Core/CombatQueue.lua", ns)
        loadAddon("Modules/MinimapSkin.lua", ns)
        ns.MinimapSkin.Init()
        body({ns = ns, cluster = cluster, container = container, map = map, zone = zone, calendar = calendar,
            clock = clock, ring = ring, chrome = frames[2], driver = frames[1], button = ns.MinimapButton.button,
            combat = function(value) combat = value end,
            run = function(seconds)
                for _ = 1, seconds * 20 do frames[1].scripts.OnUpdate(frames[1], 0.05) end
            end})
    end)
end

test("the square minimap moves the header into the map and shrinks the cluster", function()
    withSkin(function(f)
        assert(f.map.mask == "Interface\\Buttons\\WHITE8X8" and f.ring.alpha == 0)
        assert(f.zone.points[1][2] == f.map and f.container.points[1][1] == "TOPRIGHT")
        assert(f.cluster.width == 230 and f.cluster.height == 210)
        assert(GetMinimapShape() == "SQUARE")
    end)
end)

test("zone and buttons fade without the mouse while the clock stays", function()
    withSkin(function(f)
        f.run(1)
        assert(f.zone.alpha == 0 and f.calendar.alpha == 0 and f.button.alpha == 0)
        assert(f.clock.alpha == 1 and f.cluster.IndicatorFrame.alpha == 1 and f.cluster.alpha == 1)
        f.chrome.over = true
        f.run(1)
        assert(f.zone.alpha == 1 and f.button.alpha == 1)
        f.chrome.over, f.cluster.Tracking.Button.open = false, true
        f.run(1)
        assert(f.zone.alpha == 1, "an open tracking menu must keep the buttons")
    end)
end)

test("the whole map fades to the chosen opacity and back on mouseover", function()
    withSkin(function(f)
        f.run(1)
        assert(f.cluster.alpha == 0.3 and f.zone.alpha == 1)
        f.chrome.over = true
        f.run(1)
        assert(f.cluster.alpha == 1)
    end, {enabled = true, hideButtons = false, opacity = 0.3})
end)

test("edit mode and map rotation keep the square layout and switching off returns their values", function()
    withSkin(function(f)
        f.container:SetScale(1.5)
        f.cluster:SetHeaderUnderneath(true)
        f.cluster:UpdateMinimapConfig()
        assert(f.map.mask ~= "round" and f.zone.points[1][2] == f.map and f.zone.scale == 1.5)
        assert(f.container.width == 210 and f.cluster.width == 335)
        f.run(1)
        f.ns.db.minimap.enabled = false
        f.ns.MinimapSkin.Refresh()
        assert(f.zone.points[1][1] == "BOTTOM" and f.zone.points[1][5] == 8 and f.zone.scale == 1 and f.zone.alpha == 1)
        assert(f.container.points[1][1] == "BOTTOM" and f.container.width == 215 and f.cluster.width == 256)
        assert(f.ring.alpha == 1 and f.map.mask == "ui-hud-minimap-frame-generic-mask")
        assert(not f.driver.shown and not f.chrome.shown and GetMinimapShape() == "ROUND")
    end)
end)

test("the minimap layout waits for the end of combat", function()
    withSkin(function(f)
        f.combat(true)
        f.cluster:UpdateMinimapConfig()
        assert(f.container.width == 215)
        f.combat(false)
        f.ns.CombatQueue.Flush()
        assert(f.container.width == 210)
    end)
end)

test("a minimap left in the stock style is not touched", function()
    withSkin(function(f)
        assert(not f.map.mask and f.zone.points[1][2] == f.cluster and not f.driver.shown)
        assert(GetMinimapShape() == "ROUND")
    end, {enabled = false, hideButtons = true, opacity = 1})
end)
