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
        row("Verbessertes Entziehen", "Improved Drains"),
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

-- Spec lists for classes whose leveling order depends on the spec. Source: talentsforever.com
-- "<class>/leveling", most common order per level bracket, counted 5 Nov 2026, up to the first
-- bracket without an agreed order. German names: Wowhead WoW Forever talent calculator (deDE).
M.SpecOrder = {
    WARRIOR = {
        PROTECTION = {
            row("Schild-Spezialisierung", "Shield Specialization", 5), row("Verbesserte Rache", "Improved Revenge", 3),
            row("Verbesserter Donnerknall", "Improved Thunder Clap", 3),
            row("Verbesserter Blutrausch", "Improved Bloodrage", 2),
            row("Meister der Verteidigung", "Master of Defense", 2), row("Trotz", "Defiance", 3),
            row("Letztes Gefecht", "Last Stand"), row("Frontkämpfer", "Vanguard"),
            row("Erschütternder Schlag", "Concussion Blow"), row("Fokussierte Wut", "Focused Rage", 3),
            row("Verbesserter Schildwall", "Improved Shield Wall"), row("Bastion", "Bastion", 5),
        },
        FURY = {
            row("Grausamkeit", "Cruelty", 5), row("Entfesselter Zorn", "Unbridled Wrath", 5),
            row("Zornige Präzision", "Furious Precision", 3), row("Blutwahnsinn", "Blood Craze", 2),
            row("Beidhändigkeits-Spezialisierung", "Dual Wield Specialization", 5),
        },
        ARMS = {
            row("Verbessertes Verwunden", "Improved Rend", 3), row("Abwehr", "Deflection", 2),
            row("Verbesserter Taktiker", "Improved Tactical Mastery", 3),
            row("Verbessertes Überwältigen", "Improved Overpower", 2), row("Abwehr", "Deflection", 3),
            row("Tiefe Wunden", "Deep Wounds", 3), row("Aggressionskontrolle", "Anger Management"),
            row("Durchbohren", "Impale", 2), row("Zweihandwaffen-Spezialisierung", "Two-Handed Weapon Specialization", 3),
            row("Weitreichende Stöße", "Sweeping Strikes"), row("Waffenmeister", "Weaponmaster", 5),
            row("Rausch des Blutes", "Bloodthrill", 2), row("Verbessertes Zerschmettern", "Improved Slam", 2),
        },
    },
    ROGUE = {
        SUBTLETY = {
            row("Günstige Gelegenheit", "Opportunity", 5), row("Verbesserter Hinterhalt", "Improved Ambush", 3),
            row("Gemeinheiten", "Dirty Deeds", 2), row("Gezahnte Klingen", "Serrated Blades", 3),
            row("Initiative", "Initiative", 3), row("Konzentration", "Premeditation"),
            row("Geisterhafter Stoß", "Ghostly Strike"), row("Flüchtigkeit", "Elusiveness", 2),
            row("Camouflage", "Camouflage", 3), row("Blutsturz", "Hemorrhage"), row("Vorbereitung", "Preparation"),
            row("Stiefelmesser", "Boot Knife", 5),
        },
        COMBAT = {
            row("Effiziente Schläge", "Efficient Strikes", 2), row("Gnadenstoß", "Coup de Grace", 3),
            row("Abwehr", "Deflection", 3), row("Präzision", "Precision", 3), row("Riposte", "Riposte"),
            row("Gelassenheit", "Composure", 2), row("Durchhaltevermögen", "Endurance", 2),
            row("Perfekte Ausführung", "Flawless Execution"), row("Aggression", "Aggression", 3),
            row("Klingenwirbel", "Blade Flurry"), row("Beidhändigkeitsspezialisierung", "Dual Wield Specialization", 2),
            row("Niedermetzeln", "Hack and Slash", 2), row("Blitzender Stahl", "Flash of Steel", 5),
        },
        ASSASSINATION = {
            row("Tücke", "Malice", 5), row("Skrupellosigkeit", "Ruthlessness", 3),
            row("Verbessertes Zerhäckseln", "Improved Slice and Dice", 3), row("Lebenskraft", "Vigor", 2),
            row("Tödlichkeit", "Lethality", 2), row("Üble Gifte", "Vile Poisons", 5),
            row("Kaltblütigkeit", "Cold Blood"), row("Unerbittliche Stöße", "Relentless Strikes", 5),
            row("Toxin", "Venom"), row("Schicksal besiegeln", "Seal Fate", 3),
        },
    },
    PRIEST = {
        SHADOW = {
            row("Blackout", "Blackout", 5), row("Verbessertes Schattenwort: Schmerz", "Improved Shadow Word: Pain", 2),
            row("Schattenreichweite", "Shadow Reach", 2), row("Schattenfokus", "Shadow Focus", 2),
            row("Verbesserter psychischer Schrei", "Improved Psychic Scream", 2),
            row("Gedankenschinden", "Mind Flay"), row("Verbessertes Gedankenschinden", "Improved Mind Flay", 2),
            row("Vampirumarmung", "Vampiric Embrace"), row("Schattenwirken", "Shadow Weaving", 3),
            row("Schattenfokus", "Shadow Focus", 4), row("Verschlingende Ansteckung", "Devouring Contagion", 2),
            row("Stille", "Silence"), row("Dunkelheit", "Darkness", 5), row("Zwielichtfokus", "Twilight Focus", 3),
            row("Schattengestalt", "Shadowform"), row("Zwillingsdisziplinen", "Twin Disciplines", 5),
            row("Schweigsame Entschlossenheit", "Silent Resolve", 3), row("Märtyrertum", "Martyrdom", 2),
            row("Innerer Fokus", "Inner Focus"), row("Verbessertes Machtwort: Schild", "Improved Power Word: Shield", 3),
            row("Mentale Beweglichkeit", "Mental Agility"), row("Verbessertes inneres Feuer", "Improved Inner Fire", 2),
        },
    },
}
-- Without a readable spec these classes use the spec the addon assumes elsewhere (CraftWeights).
M.Order.WARRIOR = M.SpecOrder.WARRIOR.FURY
M.Order.ROGUE = M.SpecOrder.ROGUE.COMBAT

-- The list for this class and spec; a spec without its own list uses the class list.
function M.OrderFor(class, spec)
    local specs = M.SpecOrder[class]
    return specs and spec and specs[spec] or M.Order[class]
end

local function points(order, rankOf)
    local total, seen = 0, {}
    for _, entry in ipairs(order) do
        if not seen[entry.name] then
            seen[entry.name] = true
            local rank = M.Rank(entry, rankOf)
            if type(rank) == "number" then total = total + rank end
        end
    end
    return total
end

-- Spec whose list has the most learned points; nil means the class list (also on a tie).
function M.GuessSpec(class, rankOf)
    local specs = M.SpecOrder[class]
    if not specs or type(rankOf) ~= "function" then return end
    local default = M.Order[class] or {}
    local best, bestPoints, tie = nil, points(default, rankOf), false
    local keys = {}
    for key in pairs(specs) do keys[#keys + 1] = key end
    table.sort(keys)
    for _, key in ipairs(keys) do
        if specs[key] ~= default then
            local value = points(specs[key], rankOf)
            if value > bestPoints then best, bestPoints, tie = key, value, false
            elseif value == bestPoints and value > 0 then tie = true end
        end
    end
    if tie then return end
    return best
end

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
    local lists = {}
    for _, order in pairs(M.Order) do lists[#lists + 1] = order end
    for _, specs in pairs(M.SpecOrder) do
        for _, order in pairs(specs) do lists[#lists + 1] = order end
    end
    for _, order in ipairs(lists) do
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

-- The next entry itself and its position, so a name listed twice (5/5 split) is told apart.
function M.NextEntry(class, rankOf, spec)
    local order = M.OrderFor(class, spec)
    if not order or type(rankOf) ~= "function" then return end
    for index, entry in ipairs(order) do
        local rank = M.Rank(entry, rankOf)
        if rank == false then return end
        if type(rank) == "number" and rank < entry.need then return entry, index end
    end
end

function M.Next(class, rankOf, spec)
    local entry = M.NextEntry(class, rankOf, spec)
    return entry and entry.name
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

function M.Locked(class, rankOf, availableOf, spec)
    local entry = M.NextEntry(class, rankOf, spec)
    if not entry then return false end
    return M.Available(entry, availableOf) == false
end

-- When the next recommended talent is still gated, the first unfinished recommended
-- talent that the client reports open, so the player can spend points towards the gate.
function M.OpenAlternative(class, rankOf, availableOf, spec)
    if not M.Locked(class, rankOf, availableOf, spec) then return end
    local nextName = M.Next(class, rankOf, spec)
    for _, entry in ipairs(M.OrderFor(class, spec)) do
        if entry.name ~= nextName then
            local rank = M.Rank(entry, rankOf)
            if type(rank) == "number" and rank < entry.need and M.Available(entry, availableOf) == true then
                return entry.name
            end
        end
    end
end
