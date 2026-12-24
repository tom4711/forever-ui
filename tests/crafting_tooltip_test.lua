local function withTooltip(body)
    local namespace = {db = {comfort = {crafting = true, tooltipCraftedBy = true, tooltipOwned = true}},
        L = {CRAFT_TOOLTIP_BY = "Herstellbar von", CRAFT_TOOLTIP_OWNED = "Im Besitz"},
        Theme = {muted = {0.5, 0.6, 0.7}}, Crafting = {CurrentKey = function() return "Ylva" end}}
    local lines, postCall = {}, nil
    local tooltip = {}
    function tooltip:GetItem() return "Item", self.link end
    function tooltip:AddDoubleLine(label, value) lines[#lines + 1] = {label = label, value = value} end
    local context = {
        render = function(data) postCall(tooltip, data) end,
        lines = lines, tooltip = tooltip, comfort = namespace.db.comfort, ns = namespace,
    }
    withGlobals({
        GameTooltip = tooltip, ItemRefTooltip = false, ShoppingTooltip1 = false, ShoppingTooltip2 = false,
        Enum = {TooltipDataType = {Item = 0}},
        ForeverUIAltsDB = {version = 1, characters = {
            Ylva = {name = "Ylva", items = {bags = {[2300] = 5}, bank = {}, mail = {}},
                recipes = {Leatherworking = {list = {{item = 2300, made = 1}}}}},
            Nixie = {name = "Nixie", scanned = {bank = 1000000 - 100}, items = {bags = {[2300] = 1}, bank = {[2300] = 2}, mail = {}},
                recipes = {Tailoring = {list = {{item = 2300, made = 1}, {item = 5, made = 1}}}}},
            Otto = {scanned = {mail = 1000000 - 100}, items = {bags = {[2300] = 7}, bank = {}, mail = {[2300] = 5}}, recipes = {}},
        }},
        TooltipDataProcessor = {AddTooltipPostCall = function(kind, callback)
            assert(kind == 0 and not postCall, "item post-call is registered once")
            postCall = callback
        end},
    }, function()
        loadAddon("Core/Read.lua", namespace)
        loadAddon("Modules/Crafting/Tooltip.lua", namespace)
        namespace.CraftTooltip.Init()
        namespace.CraftTooltip.Init()
        body(context)
    end)
end

test("Lines names crafters in key order and owners by count", function()
    withTooltip(function(context)
        local lines = context.ns.CraftTooltip.Lines(ForeverUIAltsDB.characters, 2300, "Ylva", 1000000)
        assert(#lines == 2)
        assert(lines[1].label == "Herstellbar von" and lines[1].value == "Nixie (Tailoring), Ylva (Leatherworking)")
        assert(lines[1].kind == "crafters" and lines[2].kind == "owners")
        assert(lines[2].label == "Im Besitz" and lines[2].value == "Otto 12, Nixie 3")
    end)
end)

test("Lines marks a count with ! when its bank or mail part is stale or undated", function()
    withTooltip(function(context)
        local characters = ForeverUIAltsDB.characters
        local lines = context.ns.CraftTooltip.Lines(characters, 2300, "Ylva", 1000000 + 8 * 86400)
        assert(lines[2].value == "Otto 12!, Nixie 3!", lines[2].value)
        characters.Nixie.scanned = nil
        characters.Otto.items.mail = {}
        lines = context.ns.CraftTooltip.Lines(characters, 2300, "Ylva", 1000000)
        assert(lines[2].value == "Otto 7, Nixie 1!", "bags never go stale, an undated bank is left out: " .. lines[2].value)
    end)
end)

test("Lines omits empty lines", function()
    withTooltip(function(context)
        local lines = context.ns.CraftTooltip.Lines(ForeverUIAltsDB.characters, 99, "Ylva")
        assert(#lines == 0)
        local alone = {Ylva = ForeverUIAltsDB.characters.Ylva}
        lines = context.ns.CraftTooltip.Lines(alone, 2300, "Ylva")
        assert(#lines == 1 and lines[1].label == "Herstellbar von")
    end)
end)

test("tooltip adds lines once and respects the settings", function()
    withTooltip(function(context)
        local data = {hyperlink = "item:2300:0:0"}
        context.render(data)
        assert(#context.lines == 2)
        context.tooltip.GetProcessingTooltipInfo = function() return {append = true} end
        context.render(data)
        assert(#context.lines == 2, "append pass must not add lines again")
        context.tooltip.GetProcessingTooltipInfo = nil
        context.comfort.tooltipOwned = false
        context.render({id = 2300})
        assert(#context.lines == 3 and context.lines[3].label == "Herstellbar von")
        context.comfort.crafting = false
        context.render(data)
        assert(#context.lines == 3)
    end)
end)

test("tooltip crafted-by toggle hides only the crafters line", function()
    withTooltip(function(context)
        context.comfort.tooltipCraftedBy = false
        context.ns.L.CRAFT_TOOLTIP_OWNED = "Owned (renamed)"
        context.render({hyperlink = "item:2300:0:0"})
        assert(#context.lines == 1 and context.lines[1].label == "Owned (renamed)")
    end)
end)
