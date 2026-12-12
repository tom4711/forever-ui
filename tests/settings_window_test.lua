-- Builds the settings window against a permissive widget stub and checks the two-column layout.
local function stubWidget(parent)
    local w = {parent = parent, children = {}, points = {}, scripts = {}, width = 0, height = 0}
    if parent then table.insert(parent.children, w) end
    return setmetatable(w, {__index = function(_, name)
        if name == "SetPoint" then
            return function(self, ...) self.points[#self.points + 1] = {...} end
        elseif name == "SetSize" then
            return function(self, width, height) self.width, self.height = width, height end
        elseif name == "SetWidth" then
            return function(self, width) self.width = width end
        elseif name == "SetHeight" then
            return function(self, height) self.height = height end
        elseif name == "GetHeight" then
            return function(self) return self.height end
        elseif name == "SetScript" or name == "HookScript" then
            return function(self, event, handler) self.scripts[event] = handler end
        elseif name == "CreateTexture" or name == "CreateFontString" or name == "GetCheckedTexture"
            or name == "GetHighlightTexture" then
            return function(self) return stubWidget(self) end
        elseif name == "GetMinMaxValues" then
            return function() return 0, 0 end
        elseif name:match("^Get") then
            return function() return 0 end
        elseif name == "HasFocus" or name == "IsShown" then
            return function() return false end
        end
        return function() end
    end})
end

local function buildWindow(class, setup)
    local ns = {}
    loadAddon("Core/Settings.lua", ns)
    ns.db = ns.Settings.Load(nil)
    ns.L = setmetatable({}, {__index = function(_, key) return key end})
    ns.Theme = setmetatable({icons = {}}, {__index = function() return {1, 1, 1, 1} end})
    local created = {}
    ns.UI = setmetatable({
        BuildBindingOptions = function(parent) ns.bindingParent = stubWidget(parent).parent; return 120 end,
    }, {__index = function()
        return function(parent)
            local widget = stubWidget(type(parent) == "table" and parent or nil)
            widget.label, widget.icon = stubWidget(widget), stubWidget(widget)
            return widget
        end
    end})
    ns.Refresh = function() end
    if setup then setup(ns) end
    ns.ActionBars, ns.Inventory = {Refresh = ns.Refresh}, {Refresh = ns.Refresh}
    local root
    withGlobals({
        UIParent = stubWidget(),
        UISpecialFrames = {},
        CreateFrame = function(_, _, parent)
            local widget = stubWidget(parent)
            created[#created + 1] = widget
            return widget
        end,
        UnitClass = function() return class, class end,
        IsMacClient = function() return false end,
        InCombatLockdown = function() return false end,
    }, function()
        loadAddon("UI/Settings.lua", ns)
        ns.Options.Refresh = function() end
        ns.Options.Toggle()
    end)
    return ns, created
end

local function columnsOf(content)
    local found = {}
    for _, child in ipairs(content.children) do
        local point = child.points[1]
        if child.width and child.width > 300 and point and point[1] == "TOPLEFT" and point[3] == 0 then
            found[#found + 1] = child
        end
    end
    table.sort(found, function(a, b) return a.points[1][2] < b.points[1][2] end)
    return found
end

test("every settings tab lays out its controls in two side-by-side columns", function()
    local _, created = buildWindow("HUNTER")
    local pages = 0
    for _, widget in ipairs(created) do
        local columns = columnsOf(widget)
        if #columns > 0 then
            pages = pages + 1
            assert(#columns == 2, "expected two columns, got " .. #columns)
            local left, right = columns[1], columns[2]
            assert(left.points[1][2] == 0, "left column starts at the content edge")
            assert(right.points[1][2] >= left.width + 20, "columns must not overlap")
            assert(#left.children > 0 and #right.children > 0, "both columns hold controls")
            assert(widget.height == math.max(left.height, right.height), "content fits the taller column")
        end
    end
    assert(pages == 4, "expected four tab pages, got " .. pages)
end)

test("class settings sit beside the key bindings", function()
    local ns = buildWindow("PALADIN")
    local right = ns.bindingParent
    assert(right and right.width > 300 and right.points[1][2] > 0, "bindings fill the right column")
end)

test("classes without options still build the settings window", function()
    buildWindow("DEMONHUNTER")
end)

test("healer classes get the healing section in the class column", function()
    local calls = {}
    local function setup(ns)
        loadAddon("Modules/Healing/Model.lua", ns)
        ns.Healing = {Slots = function() return ns.HealingModel.Defaults("PRIEST") end, IsEnabled = function() return true end}
        ns.UI.BuildHealingOptions = function(parent, y) calls[#calls + 1] = {parent = parent, y = y}; return 300 end
    end
    buildWindow("PRIEST", setup)
    assert(#calls == 1 and type(calls[1].y) == "number" and calls[1].y < 0)
    calls = {}
    buildWindow("WARRIOR", setup)
    assert(#calls == 0)
end)
