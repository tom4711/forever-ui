test("coverage marks missing, stale and current areas", function()
    local ns = {}; loadAddon("Modules/Crafting/Coverage.lua", ns)
    local NOW = 1000000
    local chars = {
        Ylva = {professions = {Leatherworking = {skill = 110}, Skinning = {skill = 218}},
            recipes = {Leatherworking = {skill = 105, scannedAt = NOW}},
            scanned = {bags = NOW, bank = NOW - 8 * 86400}},
        Otto = {professions = {}, recipes = {}, scanned = {bags = NOW}},
    }
    local rows = ns.CraftCoverage.Rows(chars, NOW)
    local function cell(key, area)
        for _, row in ipairs(rows) do if row.key == key then
            for _, c in ipairs(row.cells) do if c.area == area then return c end end end end
    end
    assert(cell("Ylva", "bags").state == "ok")
    assert(cell("Ylva", "bank").state == "stale")
    assert(cell("Ylva", "mail").state == "missing" and cell("Ylva", "mail").hint == "CRAFT_HINT_MAIL")
    assert(cell("Ylva", "Leatherworking").state == "stale", "skill rose since the scan")
    assert(cell("Ylva", "Skinning") == nil)
    assert(cell("Otto", "bank").state == "missing")
end)

test("coverage orders rows, cells and handles profession edge cases", function()
    local ns = {}; loadAddon("Modules/Crafting/Coverage.lua", ns)
    local NOW = 1000000
    local chars = {
        Zed = {professions = {Mining = {skill = 50}, Alchemy = {skill = 10}, Angeln = {skill = 5}},
            recipes = {Alchemy = {skill = 10, scannedAt = NOW - 5}, Mining = {skill = 50}},
            scanned = {bags = NOW, bank = NOW - 7 * 86400, mail = NOW}},
        Abe = {professions = {}, recipes = {}, scanned = {}},
    }
    local rows = ns.CraftCoverage.Rows(chars, NOW)
    assert(rows[1].key == "Abe" and rows[2].key == "Zed")
    local areas = {}
    for _, c in ipairs(rows[2].cells) do areas[#areas + 1] = c.area end
    assert(table.concat(areas, ",") == "bags,bank,mail,Alchemy,Mining", table.concat(areas, ","))
    local c = rows[2].cells
    assert(c[2].state == "ok" and c[2].at == NOW - 7 * 86400, "exactly 7 days is not stale")
    assert(c[4].state == "ok" and c[4].at == NOW - 5)
    assert(c[5].state == "missing" and c[5].at == nil and c[5].hint == "CRAFT_HINT_RECIPES", "no scannedAt")
    assert(rows[1].cells[1].state == "missing" and rows[1].cells[1].hint == "CRAFT_HINT_BAGS")
    assert(rows[1].cells[2].hint == "CRAFT_HINT_BANK")
end)
