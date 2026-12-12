local _, ns = ...
local M = {}
ns.TalentGuide = M

local function row(name, en, need)
    if type(en) == "number" then return {name = name, need = en} end
    return {name = name, en = en, need = need or 1}
end

M.Order = {
    HUNTER = {
        row("Tödliche Aspekte", "Deadly Aspects", 5), row("Konzentriertes Feuer", "Focused Fire"),
        row("Belastbarkeit-Ausbildung", "Endurance Training"),
        row("Erhöhte Tiergeschwindigkeit", "Bestial Swiftness"), row("Entfesselter Zorn", "Unleashed Fury", 5),
        row("Falke beschwören", "Summon Hawk"), row("Wildheit", "Ferocity"),
        row("Einschüchterung", "Intimidation"), row("Geistbande", "Spirit Bond"),
        row("Wildtierdisziplin", "Bestial Discipline"), row("Raserei", "Frenzy"),
        row("Zorn des Wildtiers", "Bestial Wrath"), row("Tödliche Angriffe", "Lethal Attacks"),
        row("Sorgfältiges Zielen", "Careful Aim"), row("Aura des Volltreffers", "Trueshot Aura"),
    },
    PALADIN = {
        row("Segnung", "Benediction", 5), row("Verbessertes Richturteil", "Improved Judgement"),
        row("Überzeugung", "Conviction"), row("Siegel des Befehls", "Seal of Command"),
        row("Gesegnetes Richturteil", "Sanctified Judgement"),
        row("Streben nach Gerechtigkeit", "Pursuit of Justice"), row("Heiliger Richter", "Sacred Arbiter"),
        row("Zweihandwaffen-Spezialisierung", "Two-Handed Weapon Specialization"),
        row("Rache", "Vengeance"), row("Buße", "Repentance"),
        row("Entfesselter Zorn", "Unsealed Wrath"), row("Champion des Lichts", "Champion of the Light"),
        row("Göttliche Stärke", "Divine Strength"), row("Verbesserte Siegel", "Improved Seals"),
        row("Heiliges Medium", "Holy Conduit"),
    },
    WARLOCK = {
        row("Verbesserte Verderbnis", "Improved Corruption", 5), row("Unterdrückung", "Suppression"),
        row("Verbessertes Entziehen", "Improved Drains"), row("Blutsauger"),
        row("Lebensentzug", "Siphon Life"), row("Seelenentzug", "Soul Siphon"),
        row("Schattenbeherrschung", "Shadow Mastery"), row("Zermürben", "Wrack"),
        row("Teufelskonzentration", "Fel Concentration"), row("Einbruch der Nacht", "Nightfall"),
        row("Verbesserter Schattenblitz", "Improved Shadow Bolt"),
    },
    PRIEST = {
        row("Zauberstab-Spezialisierung", "Wand Specialization", 2), row("Sühne", "Penance"),
        row("Schattengestalt", "Shadowform"), row("Willensentzug", "Spirit Tap"),
        row("Vorzeitiges Ableben", "Early Demise"),
    },
    MAGE = {
        row("Verbesserter Frostblitz", "Improved Frostbolt", 5), row("Erfrierung", "Frostbite"),
        row("Eissplitter", "Ice Shards"), row("Eislanze", "Ice Lance"), row("Zertrümmern", "Shatter"),
        row("Frost-Kanalisierung", "Frost Channeling"), row("Eisige Finger", "Fingers of Frost"),
        row("Kälteeinbruch", "Cold Snap"), row("Eisbarriere", "Ice Barrier"),
        row("Winterkälte", "Winter's Chill"), row("Präzision", "Precision"),
    },
    SHAMAN = {
        row("Donnernde Stöße", "Thundering Strikes", 5), row("Geistige Gewandtheit", "Mental Dexterity"),
        row("Wissen der Ahnen", "Ancestral Knowledge"), row("Elementarwaffen", "Elemental Weapons"),
        row("Schamanistischer Fokus", "Shamanistic Focus"), row("Schlaghagel", "Flurry"),
        row("Sturmschlag", "Stormstrike"), row("Verbesserter Sturmschlag", "Improved Stormstrike"),
        row("Waffe des Mahlstroms", "Maelstrom Weapon", 5), row("Zorn des Scharfsehers", "Rage of the Farseer"),
        row("Gezeitenfokus", "Tidal Focus"),
    },
    DRUID = {
        row("Wildheit", "Ferocity"), row("Ingrimm", "Furor"),
        row("Schnelligkeit der Wildnis", "Feral Swiftness"), row("Ungezähmte Wut", "Savage Fury"),
        row("Geschärfte Klauen", "Sharpened Claws"),
        row("Disziplin des Raubtiers", "Predatory Discipline"),
        row("Raubtierschläge", "Predatory Strikes"), row("Rudelführer", "Leader of the Pack"),
        row("Beißen und Reißen", "Rend and Tear"), row("Machtverschiebung", "Shifting Power"),
        row("Genesis", "Genesis"), row("Herz der Wildnis", "Heart of the Wild"),
        row("Naturalist", "Naturalist"),
    },
}

function M.Names(entry)
    local names, seen = {}, {}
    local function add(name)
        if type(name) == "string" and name ~= "" and not seen[name] then
            seen[name] = true
            names[#names + 1] = name
        end
    end
    add(entry.name)
    add(entry.en)
    return names
end

function M.Matches(wanted, spellName)
    if type(wanted) ~= "string" or type(spellName) ~= "string" then return false end
    if wanted == spellName then return true end
    for _, order in pairs(M.Order) do
        for _, entry in ipairs(order) do
            local hasWanted, hasSpell = false, false
            for _, name in ipairs(M.Names(entry)) do
                if name == wanted then hasWanted = true end
                if name == spellName then hasSpell = true end
            end
            if hasWanted and hasSpell then return true end
        end
    end
end

function M.Rank(entry, rankOf)
    local rank, found
    for _, name in ipairs(M.Names(entry)) do
        local value = rankOf(name)
        if value == false then return false end
        if type(value) == "number" then
            found = true
            rank = rank == nil and value or math.max(rank, value)
        end
    end
    if found then return rank end
end

function M.Next(class, rankOf)
    local order = M.Order[class]
    if not order or type(rankOf) ~= "function" then return end
    for _, entry in ipairs(order) do
        local rank = M.Rank(entry, rankOf)
        if rank == false then return end
        if type(rank) == "number" and rank < entry.need then return entry.name end
    end
end

-- availableOf(name) returns true, false (locked by a tier gate or arrow) or nil (unknown).
function M.Available(entry, availableOf)
    if type(availableOf) ~= "function" then return end
    local result
    for _, name in ipairs(M.Names(entry)) do
        local value = availableOf(name)
        if value == false then return false end
        if value == true then result = true end
    end
    return result
end

function M.Locked(class, rankOf, availableOf)
    local nextName = M.Next(class, rankOf)
    if not nextName then return false end
    for _, entry in ipairs(M.Order[class]) do
        if entry.name == nextName then return M.Available(entry, availableOf) == false end
    end
    return false
end

-- When the next recommended talent is still gated, the first unfinished recommended
-- talent that the client reports open, so the player can spend points towards the gate.
function M.OpenAlternative(class, rankOf, availableOf)
    if not M.Locked(class, rankOf, availableOf) then return end
    local nextName = M.Next(class, rankOf)
    for _, entry in ipairs(M.Order[class]) do
        if entry.name ~= nextName then
            local rank = M.Rank(entry, rankOf)
            if type(rank) == "number" and rank < entry.need and M.Available(entry, availableOf) == true then
                return entry.name
            end
        end
    end
end
