local function withButton(body, opts)
    opts = opts or {}
    local shift, toggled, settings, menu, lines = false, 0, 0, 0, {}
    local button = {scripts = {}, hooks = {}}
    function button:SetSize() end
    function button:SetFrameStrata() end
    function button:SetFrameLevel() end
    function button:RegisterForClicks() end
    function button:RegisterForDrag() end
    function button:ClearAllPoints() end
    function button:SetPoint(_, _, _, x, y) self.x, self.y = x, y end
    function button:Show() end
    function button:SetScript(event, fn) self.scripts[event] = fn end
    function button:HookScript(event, fn) self.hooks[event] = fn end
    button.icon = {SetTexture = function() end}
    local minimap = {GetWidth = function() return 140 end, GetFrameLevel = function() return 1 end}
    local ns = {db = {minimapButton = {angle = 0, collect = false},
            comfort = {crafting = opts.crafting ~= false}},
        L = {OPTIONS = "Options", MINIMAP_ADDONS_HINT = "addons", CRAFT_MINIMAP_HINT = "Shift-click: crafting"},
        Theme = {icons = {}},
        UI = {CreateIconButton = function() return button end, Tooltip = function() end},
        Options = {Toggle = function() settings = settings + 1 end},
        MinimapMenu = {Toggle = function() menu = menu + 1 end, Close = function() end, Init = function() end},
        CraftingView = {Toggle = function() toggled = toggled + 1 end}}
    if opts.noShiftFunction then ns.CraftingView = nil end
    withGlobals({
        Minimap = minimap,
        IsShiftKeyDown = (not opts.noShiftFunction) and function() return shift end or nil,
        GameTooltip = {AddLine = function(_, text) lines[#lines + 1] = text end, Show = function() end},
    }, function()
        loadAddon("Core/Read.lua", ns)
        loadAddon("UI/MinimapButton.lua", ns)
        ns.MinimapButton.Init()
        body({button = button, shift = function(v) shift = v end, lines = lines,
            counts = function() return toggled, settings, menu end, ns = ns})
    end)
end

test("shift-click on the minimap button opens crafting even without collecting addon buttons", function()
    withButton(function(f)
        assert(f.ns.db.minimapButton.collect == false)
        f.shift(true)
        f.button.scripts.OnClick(f.button, "LeftButton")
        local crafting, settings, menu = f.counts()
        assert(crafting == 1 and settings == 0 and menu == 0, "shift-click must only toggle crafting")
    end)
end)

test("plain left-click opens settings and right-click the menu", function()
    withButton(function(f)
        f.button.scripts.OnClick(f.button, "LeftButton")
        f.shift(true)
        f.button.scripts.OnClick(f.button, "RightButton")
        local crafting, settings, menu = f.counts()
        assert(crafting == 0 and settings == 1 and menu == 1)
    end)
end)

test("the minimap tooltip names shift-click only when crafting is enabled", function()
    withButton(function(f)
        f.button.hooks.OnEnter(f.button)
        assert(#f.lines == 1 and f.lines[1] == "Shift-click: crafting")
    end)
    withButton(function(f)
        f.button.hooks.OnEnter(f.button)
        assert(#f.lines == 0)
    end, {crafting = false})
end)

test("the minimap button follows the edge of a square map", function()
    withButton(function(f)
        f.ns.db.minimapButton.angle = 225
        f.ns.MinimapButton.Refresh()
        assert(math.abs(f.button.x + 74 * math.sqrt(0.5)) < 0.01)
        f.ns.MinimapSkin = {IsSquare = function() return true end}
        f.ns.MinimapButton.Refresh()
        assert(math.abs(f.button.x + 74) < 0.01 and math.abs(f.button.y + 74) < 0.01)
    end)
end)
