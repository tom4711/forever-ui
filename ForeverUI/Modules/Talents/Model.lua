local _, ns = ...
local M = {}
ns.TalentGuide = M

local function row(name, need)
    return {name = name, need = need or 1}
end

M.Order = {
    HUNTER = {
        row("Tödliche Aspekte", 5), row("Konzentriertes Feuer"), row("Belastbarkeit-Ausbildung"),
        row("Erhöhte Tiergeschwindigkeit"), row("Entfesselter Zorn", 5), row("Falke beschwören"),
        row("Wildheit"), row("Einschüchterung"), row("Geistbande"), row("Wildtierdisziplin"),
        row("Raserei"), row("Zorn des Wildtiers"), row("Tödliche Angriffe"),
        row("Sorgfältiges Zielen"), row("Aura des Volltreffers"),
    },
    PALADIN = {
        row("Segnung", 5), row("Verbessertes Richturteil"), row("Überzeugung"),
        row("Siegel des Befehls"), row("Gesegnetes Richturteil"), row("Streben nach Gerechtigkeit"),
        row("Heiliger Richter"), row("Zweihandwaffen-Spezialisierung"), row("Rache"), row("Buße"),
        row("Entfesselter Zorn"), row("Champion des Lichts"), row("Göttliche Stärke"),
        row("Verbesserte Siegel"), row("Heiliges Medium"),
    },
    WARLOCK = {
        row("Verbesserte Verderbnis", 5), row("Unterdrückung"), row("Verbessertes Entziehen"),
        row("Blutsauger"), row("Lebensentzug"), row("Seelenentzug"), row("Schattenbeherrschung"),
        row("Zermürben"), row("Teufelskonzentration"), row("Einbruch der Nacht"),
        row("Verbesserter Schattenblitz"),
    },
    PRIEST = {
        row("Zauberstab-Spezialisierung", 2), row("Sühne"), row("Schattengestalt"),
        row("Willensentzug"), row("Vorzeitiges Ableben"),
    },
    MAGE = {
        row("Verbesserter Frostblitz", 5), row("Erfrierung"), row("Eissplitter"), row("Eislanze"),
        row("Zertrümmern"), row("Frost-Kanalisierung"), row("Eisige Finger"), row("Kälteeinbruch"),
        row("Eisbarriere"), row("Winterkälte"), row("Präzision"),
    },
    SHAMAN = {
        row("Donnernde Stöße", 5), row("Geistige Gewandtheit"), row("Wissen der Ahnen"),
        row("Elementarwaffen"), row("Schamanistischer Fokus"), row("Schlaghagel"), row("Sturmschlag"),
        row("Verbesserter Sturmschlag"), row("Waffe des Mahlstroms", 5), row("Zorn des Scharfsehers"),
        row("Gezeitenfokus"),
    },
    DRUID = {
        row("Wildheit"), row("Ingrimm"), row("Schnelligkeit der Wildnis"), row("Ungezähmte Wut"),
        row("Geschärfte Klauen"), row("Predatory Discipline"), row("Raubtierschläge"),
        row("Rudelführer"), row("Beißen und Reißen"), row("Machtverschiebung"), row("Genesis"),
        row("Herz der Wildnis"), row("Naturalist"),
    },
}

function M.Next(class, rankOf)
    local order = M.Order[class]
    if not order or type(rankOf) ~= "function" then return end
    for _, entry in ipairs(order) do
        local rank = rankOf(entry.name)
        if rank == false then return end
        if type(rank) == "number" and rank < entry.need then return entry.name end
    end
end
