local function format(globals)
    local ns = {}
    withGlobals(globals, function() loadAddon("Core/Format.lua", ns) end)
    return ns.Format, globals
end

test("numbers use the client separators and fall back by locale", function()
    local F = format({})
    withGlobals({GetLocale = function() return "deDE" end}, function()
        assert(F.Number(1234567) == "1.234.567" and F.Decimal(36.4, 1) == "36,4")
    end)
    withGlobals({GetLocale = function() return "enUS" end}, function()
        assert(F.Number(1234) == "1,234" and F.Number(999) == "999" and F.Number(-1500) == "-1,500")
        assert(F.Decimal(58.44, 1) == "58.4")
    end)
    withGlobals({GetLocale = function() return "frFR" end, LARGE_NUMBER_SEPARATOR = "\194\160", DECIMAL_SEPARATOR = ","}, function()
        assert(F.Number(12345) == "12\194\160345", "multi-byte separators stay intact")
        assert(F.Decimal(2.5, 1) == "2,5")
    end)
    assert(F.Number(nil) == "–" and F.Decimal(nil) == "–")
end)

test("every German text has an English original", function()
    local ns = {}
    withGlobals({GetLocale = function() return "deDE" end}, function() loadAddon("Locales.lua", ns) end)
    local english = getmetatable(ns.L).__index
    local orphans = {}
    for key in pairs(ns.L) do
        if english[key] == nil then orphans[#orphans + 1] = key end
    end
    table.sort(orphans)
    assert(#orphans == 0, "German keys without English text: " .. table.concat(orphans, ", "))
end)

test("brilliance and gift bindings name the ally", function()
    local ns = {}
    withGlobals({GetLocale = function() return "deDE" end}, function()
        loadAddon("Locales.lua", ns)
    end)
    local english = getmetatable(ns.L).__index
    assert(english.BIND_ARCANE_BRILLIANCE == "Arcane Brilliance on an ally")
    assert(ns.L.BIND_ARCANE_BRILLIANCE == "Arkane Brillanz auf Verbündete")
    assert(english.BIND_GIFT_OF_THE_WILD == "Gift of the Wild on an ally")
    assert(ns.L.BIND_GIFT_OF_THE_WILD == "Gabe der Wildnis auf Verbündete")
end)

test("spans use hours below a day and days above", function()
    local ns = {}
    withGlobals({GetLocale = function() return "enUS" end}, function()
        loadAddon("Locales.lua", ns); loadAddon("Core/Format.lua", ns)
    end)
    local F = ns.Format
    assert(F.Span(1800) == "<1 h" and F.Span(9 * 3600) == "9 h" and F.Span(50 * 3600) == "2 d" and F.Span(nil) == "–")
end)
