local _, ns = ...
local M = {}
ns.TalentGuide = M

local function row(name, en, need)
    return {name = name, en = en, need = need or 1}
end

-- Leveling order per class and spec; "need" is the total rank at that point of the order.
-- Source: "WoW Forever talent builds" by talentsforever.com (talentsforever.com/<class>/leveling),
-- CC BY 4.0 (creativecommons.org/licenses/by/4.0), most common order per level bracket, counted
-- 5 Nov 2026. Our changes:
--   * Up to the first bracket without an agreed order; a talent that at least 92 % of these
--     builds (for Arms and Protection: Icy Veins) take next is still added.
--   * Fury from level 30 follows the Icy Veins leveling guide, which names every point.
--   * Beast Mastery takes Summon Hawk as soon as the tree allows it (Icy Veins).
--   * Discipline starts with Wand Specialization and takes Penance at 30 (Icy Veins).
--   * Balance: Moonfury no longer exists; Genesis fills the points Moonkin Form needs.
-- German names: Wowhead WoW Forever talent calculator. tests/talent_trees.lua checks every order.
M.SpecOrder = {
    HUNTER = {
        BEAST_MASTERY = {
            row("Tödliche Aspekte", "Deadly Aspects", 5), row("Konzentriertes Feuer", "Focused Fire", 2),
            row("Verbessertes Tier wiederbeleben", "Improved Revive Pet", 2),
            row("Belastbarkeit-Ausbildung", "Endurance Training"), row("Entfesselter Zorn", "Unleashed Fury", 5),
            row("Falke beschwören", "Summon Hawk"), row("Erhöhte Tiergeschwindigkeit", "Bestial Swiftness"),
            row("Wildheit", "Ferocity", 5), row("Einschüchterung", "Intimidation"),
            row("Wildtierdisziplin", "Bestial Discipline", 2), row("Raserei", "Frenzy", 5),
            row("Zorn des Wildtiers", "Bestial Wrath"), row("Tödliche Angriffe", "Lethal Attacks", 5),
            row("Sorgfältiges Zielen", "Careful Aim", 5), row("Verbesserte Stiche und Bisse", "Improved Stings", 3),
            row("Schneller Tod", "Rapid Killing", 2), row("Todbringende Schüsse", "Mortal Shots", 4),
            row("Aura des Volltreffers", "Trueshot Aura"),
        },
        MARKSMANSHIP = {
            row("Tödliche Angriffe", "Lethal Attacks", 5), row("Sorgfältiges Zielen", "Careful Aim", 5),
            row("Falkenauge", "Hawk Eye", 3), row("Schneller Tod", "Rapid Killing", 2),
            row("Aura des Volltreffers", "Trueshot Aura"), row("Todbringende Schüsse", "Mortal Shots", 5),
        },
        SURVIVAL = {
            row("Verbessertes Fährtenlesen", "Improved Tracking", 5), row("Wilde Schläge", "Savage Strikes", 2),
            row("Überlebenskünstler", "Survivalist", 3), row("Sicherer Stand", "Surefooted", 3),
            row("Falleneffizienz", "Clever Traps", 2), row("Vorteil des Raubtiers", "Predator's Edge", 5),
            row("Beute aufspüren", "Expose Prey", 2), row("Streichertritt", "Strider Kick"),
            row("Einfallsreichtum", "Resourcefulness", 2), row("Blitzartige Reflexe", "Lightning Reflexes", 5),
            row("Tödliche Angriffe", "Lethal Attacks", 5), row("Aufschlitzende Schläge", "Lacerating Strikes"),
            row("Sorgfältiges Zielen", "Careful Aim", 4),
            row("Disziplin des Überlebenskünstlers", "Survivalist's Discipline", 2),
            row("Überlebenstaktik", "Survival Tactics", 2), row("Tödliche Aspekte", "Deadly Aspects", 5),
            row("Sorgfältiges Zielen", "Careful Aim", 5), row("Einsamer Wolf", "Lone Wolf"),
        },
    },
    PALADIN = {
        RETRIBUTION = {
            row("Segnung", "Benediction", 5), row("Verbessertes Richturteil", "Improved Judgement", 2),
            row("Überzeugung", "Conviction", 3), row("Gesegnetes Richturteil", "Sanctified Judgement", 3),
            row("Siegel des Befehls", "Seal of Command"), row("Streben nach Gerechtigkeit", "Pursuit of Justice", 2),
            row("Zweihandwaffen-Spezialisierung", "Two-Handed Weapon Specialization", 3),
            row("Heiliger Richter", "Sacred Arbiter"), row("Rache", "Vengeance", 3), row("Buße", "Repentance"),
            row("Rechtschaffene Schwächung", "Vindication"), row("Champion des Lichts", "Champion of the Light", 5),
            row("Göttliche Stärke", "Divine Strength", 5), row("Entfesselter Zorn", "Unsealed Wrath"),
            row("Verbesserte Siegel", "Improved Seals", 4), row("Göttliche Weisheit", "Divine Intellect", 5),
            row("Verbesserte Siegel", "Improved Seals", 5), row("Präzision", "Precision", 3),
            row("Heiliges Medium", "Holy Conduit", 2),
        },
        PROTECTION = {
            row("Verschanzen", "Redoubt", 5), row("Präzision", "Precision", 3),
            row("Heilige Pflicht", "Sacred Duty", 2), row("Schild-Spezialisierung", "Shield Specialization", 2),
            row("Bollwerk des Templers", "Templar's Bulwark"), row("Zähigkeit", "Toughness", 2),
            row("Verbesserter Zorn der Gerechtigkeit", "Improved Righteous Fury", 3),
            row("Schnelles Richturteil", "Swift Judgement"), row("Vorahnung", "Anticipation", 2),
            row("Heiliger Schild", "Holy Shield"), row("Abrechnung", "Reckoning", 5),
            row("Eiserner Glaube", "Iron Creed", 3), row("Abwehr", "Deflection", 5),
            row("Schildgeschworen", "Shieldsworn"), row("Verbessertes Richturteil", "Improved Judgement", 2),
            row("Überzeugung", "Conviction", 2), row("Zähigkeit", "Toughness", 3),
            row("Vorahnung", "Anticipation", 5), row("Überzeugung", "Conviction", 3),
            row("Gesegnetes Richturteil", "Sanctified Judgement", 3),
            row("Streben nach Gerechtigkeit", "Pursuit of Justice", 2), row("Heiliger Richter", "Sacred Arbiter"),
        },
        HOLY = {
            row("Spiritueller Fokus", "Spiritual Focus", 5), row("Andacht", "Reverence", 2),
            row("Heilendes Licht", "Healing Light", 3), row("Illumination", "Illumination", 5),
            row("Göttliche Gunst", "Divine Favor"), row("Lichtinfusion", "Infusion of Light", 2),
            row("Eid des Lichts", "Oath of Light"), row("Göttliche Präzision", "Divine Precision", 2),
            row("Heiliger Schock", "Holy Shock"), row("Grenzenloses Licht", "Boundless Light", 2),
            row("Reinigende Macht", "Purifying Power"), row("Heilige Kraft", "Holy Power", 5),
            row("Göttliche Weisheit", "Divine Intellect", 5), row("Lichtwacht", "Light's Vigil"),
            row("Segnung", "Benediction", 4), row("Reinigende Macht", "Purifying Power", 2),
            row("Segnung", "Benediction", 5), row("Gunst des Hüters", "Guardian's Favor", 2),
            row("Überzeugung", "Conviction", 3), row("Heilige Pflicht", "Sacred Duty", 2),
            row("Präzision", "Precision"), row("Bollwerk des Templers", "Templar's Bulwark"),
        },
    },
    WARLOCK = {
        DEMONOLOGY = {
            row("Unheilige Macht", "Unholy Power", 5), row("Dämonische Energien", "Demonic Energies", 2),
            row("Teuflische Vitalität", "Fel Vitality", 3), row("Verbesserte Sayaad", "Improved Sayaad", 3),
            row("Meister der Beschwörung", "Master Summoner", 2), row("Dämonische Opferung", "Demonic Sacrifice"),
            row("Dämonisches Brandmal", "Demonic Brand", 3), row("Teufelsbeherrschung", "Fel Domination"),
            row("Seelenverbindung", "Soul Link"), row("Dämonisches Wissen", "Demonic Knowledge", 3),
            row("Dämonische Umarmung", "Demonic Embrace"), row("Meister der Dämonologie", "Master Demonologist", 5),
            row("Verbesserte Verderbnis", "Improved Corruption", 5), row("Dämonischer Pakt", "Demonic Pact"),
            row("Unterdrückung", "Suppression", 5), row("Pandemie", "Pandemic", 3),
            row("Verbessertes Omen der Pein", "Improved Bane of Agony", 2), row("Böswilligkeit", "Malevolence", 5),
        },
        AFFLICTION = {
            row("Verbesserte Verderbnis", "Improved Corruption", 5), row("Unterdrückung", "Suppression", 5),
            row("Verbessertes Entziehen", "Improved Drains", 3),
            row("Verbessertes Omen der Pein", "Improved Bane of Agony", 2), row("Pandemie", "Pandemic", 3),
            row("Böswilligkeit", "Malevolence", 5), row("Einbruch der Nacht", "Nightfall", 2),
            row("Lebensentzug", "Siphon Life"), row("Seelenentzug", "Soul Siphon", 3),
            row("Schattenbeherrschung", "Shadow Mastery", 5), row("Dämonische Umarmung", "Demonic Embrace", 5),
            row("Dämonische Ägide", "Demonic Aegis"), row("Zermürben", "Wrack"),
            row("Dämonische Ägide", "Demonic Aegis", 2), row("Teuflische Vitalität", "Fel Vitality", 3),
            row("Verbesserter Schattenblitz", "Improved Shadow Bolt", 5),
            row("Dämonische Opferung", "Demonic Sacrifice"),
        },
        DESTRUCTION = {
            row("Dunkle Macht", "Bane", 5), row("Nachwirkung", "Aftermath", 5), row("Verderben", "Ruin", 5),
            row("Schattenbrand", "Shadowburn"), row("Feuersbrunst", "Conflagrate"),
            row("Peinigende Flammen", "Agonizing Flames", 3), row("Feuer und Schwefel", "Fire and Brimstone", 3),
            row("Omen der Verwüstung", "Bane of Havoc"), row("Zerstörerische Reichweite", "Destructive Reach"),
            row("Schatten und Flamme", "Shadow and Flame", 5), row("Verbrennen", "Incinerate"),
            row("Dämonische Umarmung", "Demonic Embrace", 5), row("Teuflische Vitalität", "Fel Vitality", 3),
            row("Dämonische Ägide", "Demonic Aegis"), row("Zerstörerische Reichweite", "Destructive Reach", 2),
            row("Unterdrückung", "Suppression", 5), row("Katastrophe", "Cataclysm", 3),
            row("Dämonische Ägide", "Demonic Aegis", 2), row("Dämonische Opferung", "Demonic Sacrifice"),
        },
    },
    PRIEST = {
        DISCIPLINE = {
            row("Zauberstab-Spezialisierung", "Wand Specialization", 2),
            row("Zwillingsdisziplinen", "Twin Disciplines", 5), row("Mentale Stärke", "Mental Strength", 5),
            row("Verbessertes Machtwort: Schild", "Improved Power Word: Shield", 3),
            row("Meditation", "Meditation", 3), row("Innerer Fokus", "Inner Focus"),
            row("Seelenwehr", "Soul Warding"), row("Sühne", "Penance"),
            row("Mentale Beweglichkeit", "Mental Agility", 3), row("Erneuerte Hoffnung", "Renewed Hope", 5),
            row("Göttliche Aegis", "Divine Aegis", 3), row("Seele der Macht", "Power Infusion"),
            row("Heiligspezialisierung", "Holy Specialization", 5), row("Göttlicher Furor", "Divine Fury", 5),
            row("Verbesserte Erneuerung", "Improved Renew", 3), row("Inspiration", "Inspiration", 3),
            row("Verbesserte Heilung", "Improved Healing", 2),
        },
        SHADOW = {
            row("Blackout", "Blackout", 5),
            row("Verbessertes Schattenwort: Schmerz", "Improved Shadow Word: Pain", 2),
            row("Schattenreichweite", "Shadow Reach", 2), row("Schattenfokus", "Shadow Focus", 2),
            row("Verbesserter psychischer Schrei", "Improved Psychic Scream", 2),
            row("Gedankenschinden", "Mind Flay"), row("Verbessertes Gedankenschinden", "Improved Mind Flay", 2),
            row("Vampirumarmung", "Vampiric Embrace"), row("Schattenwirken", "Shadow Weaving", 3),
            row("Schattenfokus", "Shadow Focus", 4), row("Verschlingende Ansteckung", "Devouring Contagion", 2),
            row("Stille", "Silence"), row("Dunkelheit", "Darkness", 5), row("Zwielichtfokus", "Twilight Focus", 3),
            row("Schattengestalt", "Shadowform"), row("Zwillingsdisziplinen", "Twin Disciplines", 5),
            row("Schweigsame Entschlossenheit", "Silent Resolve", 3), row("Märtyrertum", "Martyrdom", 2),
            row("Innerer Fokus", "Inner Focus"),
            row("Verbessertes Machtwort: Schild", "Improved Power Word: Shield", 3),
            row("Mentale Beweglichkeit", "Mental Agility"),
            row("Verbessertes inneres Feuer", "Improved Inner Fire", 2),
        },
        HOLY = {
            row("Heiligspezialisierung", "Holy Specialization", 5), row("Göttlicher Furor", "Divine Fury", 5),
            row("Verbesserte Erneuerung", "Improved Renew", 3), row("Inspiration", "Inspiration", 3),
            row("Heilige Nova", "Holy Nova"), row("Verbesserte Heilung", "Improved Healing", 3),
            row("Geistige Führung", "Spiritual Guidance", 5), row("Geist der Erlösung", "Spirit of Redemption"),
            row("Spirituelle Heilung", "Spiritual Healing", 3), row("Litanei des Lichts", "Litany of Light"),
            row("Gebet der Besserung", "Prayer of Mending"),
        },
    },
    MAGE = {
        FROST = {
            row("Verbesserter Frostblitz", "Improved Frostbolt", 5), row("Eissplitter", "Ice Shards", 5),
            row("Erfrierung", "Frostbite", 3), row("Verbesserte Frostnova", "Improved Frost Nova", 2),
            row("Eislanze", "Ice Lance"), row("Zertrümmern", "Shatter", 3), row("Eisblock", "Ice Block"),
            row("Arktische Reichweite", "Arctic Reach", 2), row("Eisige Finger", "Fingers of Frost", 2),
            row("Kälteeinbruch", "Cold Snap"), row("Winterkälte", "Winter's Chill", 5),
            row("Eisbarriere", "Ice Barrier"),
        },
        ARCANE = {
            row("Verbesserte Kanalisierung", "Improved Channeling", 5),
            row("Arkane Konzentration", "Arcane Concentration", 5), row("Geschosssalve", "Missile Barrage", 2),
            row("Arkanschlag", "Arcane Blast"), row("Arkaner Einschlag", "Arcane Impact", 3),
            row("Arkane Meditation", "Arcane Meditation", 3), row("Arkaner Zorn", "Arcane Wrath"),
            row("Arkaner Geist", "Arcane Mind", 5), row("Geistesgegenwart", "Presence of Mind"),
            row("Arkane Instabilität", "Arcane Instability", 3), row("Arkanes Feingefühl", "Arcane Subtlety", 2),
            row("Präzision", "Precision", 3), row("Verbrennung", "Incineration", 5),
            row("Arkane Macht", "Arcane Power"), row("Arkane Geometrie", "Arcane Geometry", 2),
            row("Magische Vereinnahmung", "Magic Absorption", 2), row("Beschleuniger", "Accelerant", 5),
            row("Arkane Schilde", "Arcane Shielding", 2),
        },
        FIRE = {
            row("Beschleuniger", "Accelerant", 5), row("Entzünden", "Ignite", 5),
            row("Brennende Seele", "Burning Soul", 3), row("Flammenwerfen", "Flame Throwing"),
            row("Pyroschlag", "Pyroblast"), row("Verbessertes Versengen", "Improved Scorch", 3),
            row("Aufwärmen", "Heating Up"), row("Meister der Elemente", "Master of Elements", 3),
            row("Kritische Masse", "Critical Mass", 3), row("Feuermacht", "Fire Power", 3),
            row("Präzision", "Precision", 2), row("Schutz des Frostes", "Frost Warding", 2),
            row("Präzision", "Precision", 3), row("Eissplitter", "Ice Shards", 5), row("Erfrierung", "Frostbite", 2),
        },
    },
    SHAMAN = {
        ENHANCEMENT = {
            row("Donnernde Stöße", "Thundering Strikes", 5), row("Geistige Gewandtheit", "Mental Dexterity", 3),
            row("Wissen der Ahnen", "Ancestral Knowledge", 3), row("Schamanistischer Fokus", "Shamanistic Focus"),
            row("Elementarwaffen", "Elemental Weapons", 3), row("Sturmschlag", "Stormstrike"),
            row("Schlaghagel", "Flurry", 5), row("Verbesserter Sturmschlag", "Improved Stormstrike", 2),
            row("Geistige Schnelligkeit", "Mental Quickness", 2), row("Waffe des Mahlstroms", "Maelstrom Weapon", 5),
            row("Waffen der Geister", "Spirit Weapons"), row("Erschütterung", "Concussion", 5),
            row("Zorn des Scharfsehers", "Rage of the Farseer"),
            row("Elementarverwüstung", "Elemental Devastation", 3), row("Wissen der Ahnen", "Ancestral Knowledge", 5),
            row("Gezeitenfokus", "Tidal Focus", 5), row("Ruf der Flamme", "Call of Flame", 3),
            row("Elementarfokus", "Elemental Focus"),
        },
        RESTORATION = {
            row("Verbesserte Welle der Heilung", "Improved Healing Wave", 5), row("Achtsamkeit", "Mindfulness", 3),
            row("Gezeitenfokus", "Tidal Focus", 5), row("Wasserschild", "Water Shield"),
            row("Heilung der Ahnen", "Ancestral Healing", 3), row("Heilfokus", "Healing Focus", 3),
            row("Gezeitenbeherrschung", "Tidal Mastery", 5), row("Totem der Manaflut", "Mana Tide Totem"),
            row("Pfad der Heilung", "Healing Way", 3), row("Schnelligkeit der Natur", "Nature's Swiftness"),
            row("Regenerationstotems", "Restorative Totems", 5), row("Läuterung", "Purification", 5),
            row("Wissen der Ahnen", "Ancestral Knowledge", 5), row("Springflut", "Riptide"),
            row("Donnernde Stöße", "Thundering Strikes", 5),
        },
        ELEMENTAL = {
            row("Konvektion", "Convection", 5), row("Erschütterung", "Concussion", 5),
            row("Elementare Geschwindigkeit", "Elemental Alacrity", 3), row("Ruf der Flamme", "Call of Flame", 3),
            row("Elementarfokus", "Elemental Focus"), row("Auge des Sturms", "Eye of the Storm", 3),
            row("Blitzschlag-Überladung", "Lightning Overload", 3), row("Ruf des Donners", "Call of Thunder"),
            row("Elementare Reichweite", "Elemental Reach"), row("Elementarfuror", "Elemental Fury", 5),
            row("Elementare Reichweite", "Elemental Reach", 2), row("Blitzbeherrschung", "Lightning Mastery"),
            row("Donnernde Stöße", "Thundering Strikes", 5), row("Gezeitenfokus", "Tidal Focus", 3),
            row("Wissen der Ahnen", "Ancestral Knowledge", 5), row("Gezeitenfokus", "Tidal Focus", 5),
            row("Achtsamkeit", "Mindfulness", 3), row("Schamanistischer Fokus", "Shamanistic Focus"),
        },
    },
    WARRIOR = {
        PROTECTION = {
            row("Schild-Spezialisierung", "Shield Specialization", 5),
            row("Verbesserte Rache", "Improved Revenge", 3),
            row("Verbesserter Donnerknall", "Improved Thunder Clap", 3),
            row("Verbesserter Blutrausch", "Improved Bloodrage", 2),
            row("Meister der Verteidigung", "Master of Defense", 2), row("Trotz", "Defiance", 3),
            row("Letztes Gefecht", "Last Stand"), row("Frontkämpfer", "Vanguard"),
            row("Erschütternder Schlag", "Concussion Blow"), row("Fokussierte Wut", "Focused Rage", 3),
            row("Verbesserter Schildwall", "Improved Shield Wall"), row("Bastion", "Bastion", 5),
            row("Schildschlag", "Shield Slam"),
        },
        FURY = {
            row("Grausamkeit", "Cruelty", 5), row("Entfesselter Zorn", "Unbridled Wrath", 5),
            row("Zornige Präzision", "Furious Precision", 3), row("Blutwahnsinn", "Blood Craze", 2),
            row("Beidhändigkeits-Spezialisierung", "Dual Wield Specialization", 5), row("Todeswunsch", "Death Wish"),
            row("Blutwahnsinn", "Blood Craze", 3), row("Blutgier", "Gore Drinker", 2),
            row("Tollkühne Schwünge", "Reckless Swings"), row("Verbesserter Wirbelwind", "Improved Whirlwind", 2),
            row("Schlaghagel", "Flurry", 3), row("Blutdurst", "Bloodthirst"),
            row("Verbesserte Berserkerwut", "Improved Berserker Rage", 2), row("Abwehr", "Deflection", 5),
            row("Verbesserter Sturmangriff", "Improved Charge", 2),
            row("Verbesserter Taktiker", "Improved Tactical Mastery", 3),
            row("Aggressionskontrolle", "Anger Management"), row("Verbesserter Blutrausch", "Improved Bloodrage", 2),
            row("Wutanfall", "Enrage", 5),
        },
        ARMS = {
            row("Verbessertes Verwunden", "Improved Rend", 3), row("Abwehr", "Deflection", 2),
            row("Verbesserter Taktiker", "Improved Tactical Mastery", 3),
            row("Verbessertes Überwältigen", "Improved Overpower", 2), row("Abwehr", "Deflection", 3),
            row("Tiefe Wunden", "Deep Wounds", 3), row("Aggressionskontrolle", "Anger Management"),
            row("Durchbohren", "Impale", 2),
            row("Zweihandwaffen-Spezialisierung", "Two-Handed Weapon Specialization", 3),
            row("Weitreichende Stöße", "Sweeping Strikes"), row("Waffenmeister", "Weaponmaster", 5),
            row("Rausch des Blutes", "Bloodthrill", 2), row("Verbessertes Zerschmettern", "Improved Slam", 2),
            row("Tödlicher Stoß", "Mortal Strike"),
        },
    },
    ROGUE = {
        SUBTLETY = {
            row("Günstige Gelegenheit", "Opportunity", 5), row("Verbesserter Hinterhalt", "Improved Ambush", 3),
            row("Gemeinheiten", "Dirty Deeds", 2), row("Gezahnte Klingen", "Serrated Blades", 3),
            row("Initiative", "Initiative", 3), row("Konzentration", "Premeditation"),
            row("Geisterhafter Stoß", "Ghostly Strike"), row("Flüchtigkeit", "Elusiveness", 2),
            row("Camouflage", "Camouflage", 3), row("Blutsturz", "Hemorrhage"), row("Vorbereitung", "Preparation"),
            row("Stiefelmesser", "Boot Knife", 5), row("Todesmal", "Death Mark"),
        },
        COMBAT = {
            row("Effiziente Schläge", "Efficient Strikes", 2), row("Gnadenstoß", "Coup de Grace", 3),
            row("Abwehr", "Deflection", 3), row("Präzision", "Precision", 3), row("Riposte", "Riposte"),
            row("Gelassenheit", "Composure", 2), row("Durchhaltevermögen", "Endurance", 2),
            row("Perfekte Ausführung", "Flawless Execution"), row("Aggression", "Aggression", 3),
            row("Klingenwirbel", "Blade Flurry"),
            row("Beidhändigkeitsspezialisierung", "Dual Wield Specialization", 2),
            row("Niedermetzeln", "Hack and Slash", 2), row("Blitzender Stahl", "Flash of Steel", 5),
            row("Adrenalinrausch", "Adrenaline Rush"),
        },
        ASSASSINATION = {
            row("Tücke", "Malice", 5), row("Skrupellosigkeit", "Ruthlessness", 3),
            row("Verbessertes Zerhäckseln", "Improved Slice and Dice", 3), row("Lebenskraft", "Vigor", 2),
            row("Tödlichkeit", "Lethality", 2), row("Üble Gifte", "Vile Poisons", 5),
            row("Kaltblütigkeit", "Cold Blood"), row("Unerbittliche Stöße", "Relentless Strikes", 5),
            row("Toxin", "Venom"), row("Schicksal besiegeln", "Seal Fate", 3), row("Verstümmeln", "Mutilate"),
        },
    },
    DRUID = {
        FERAL = {
            row("Wildheit", "Ferocity", 5), row("Instinkt der Wildnis", "Feral Instinct", 3),
            row("Schnelligkeit der Wildnis", "Feral Swiftness", 2), row("Ungezähmte Wut", "Savage Fury", 2),
            row("Geschärfte Klauen", "Sharpened Claws", 2), row("Wilde Attacke", "Feral Charge"),
            row("Blutraserei", "Blood Frenzy", 2), row("Raubtierschläge", "Predatory Strikes", 3),
            row("Aufschlitzen", "Lacerate"), row("Disziplin des Raubtiers", "Predatory Discipline"),
            row("Rudelführer", "Leader of the Pack"), row("Instinkt der Natur", "Natural Instinct", 2),
            row("Beißen und Reißen", "Rend and Tear", 5), row("Urtümlicher Biss", "Primal Bite"),
            row("Machtverschiebung", "Shifting Power"), row("Herz der Wildnis", "Heart of the Wild", 5),
            row("Naturalist", "Naturalist", 3), row("Genesis", "Genesis", 5), row("Naturalist", "Naturalist", 5),
            row("Erhabenheit der Natur", "Nature's Majesty", 2), row("Reichweite der Natur", "Nature's Reach", 2),
        },
        BALANCE = {
            row("Zorn des Sternenlichts", "Starlight Wrath", 5), row("Mondschein", "Moonglow", 3),
            row("Mond und Sterne", "Moon and Stars", 2), row("Erhabenheit der Natur", "Nature's Majesty", 2),
            row("Reichweite der Natur", "Nature's Reach", 2), row("Pracht der Natur", "Nature's Splendor"),
            row("Insektenschwarm", "Insect Swarm"), row("Rache", "Vengeance", 5),
            row("Anmut der Natur", "Nature's Grace"), row("Finsternis", "Eclipse", 3),
            row("Verbessertes Sternenfeuer", "Improved Starfire", 2), row("Genesis", "Genesis", 3),
            row("Moonkingestalt", "Moonkin Form"), row("Naturfokus", "Nature's Focus", 5),
            row("Naturalist", "Naturalist", 5), row("Reflexion", "Reflection", 3), row("Genesis", "Genesis", 5),
            row("Feingefühl", "Subtlety", 3),
        },
        RESTORATION = {
            row("Naturfokus", "Nature's Focus", 5), row("Naturalist", "Naturalist", 5),
            row("Reflexion", "Reflection", 3), row("Geschenk der Natur", "Gift of Nature", 5),
            row("Verbesserte Verjüngung", "Improved Rejuvenation", 3), row("Rasche Heilung", "Swiftmend"),
            row("Geist des Lebens", "Living Spirit", 3), row("Schnelligkeit der Natur", "Nature's Swiftness"),
            row("Verbessertes Nachwachsen", "Improved Regrowth", 4), row("Herz der Wildnis", "Heart of the Wild", 5),
            row("Verbessertes Nachwachsen", "Improved Regrowth", 5), row("Wildwuchs", "Wild Growth"),
            row("Genesis", "Genesis", 3), row("Blüte", "Bloom"), row("Genesis", "Genesis", 5),
            row("Erhabenheit der Natur", "Nature's Majesty", 2),
            row("Verbesserte Gelassenheit", "Improved Tranquility", 2),
            row("Reichweite der Natur", "Nature's Reach", 2), row("Mondschein", "Moonglow"),
            row("Pracht der Natur", "Nature's Splendor"),
        },
    },
}

-- Without a readable spec: the spec the addon assumes elsewhere (CraftWeights).
M.DefaultSpec = {
    HUNTER = "BEAST_MASTERY", PALADIN = "RETRIBUTION", WARLOCK = "AFFLICTION", PRIEST = "DISCIPLINE", MAGE = "FROST",
    SHAMAN = "ENHANCEMENT", WARRIOR = "FURY", ROGUE = "COMBAT", DRUID = "FERAL",
}
M.Order = {}
for class, spec in pairs(M.DefaultSpec) do M.Order[class] = M.SpecOrder[class][spec] end

M.FIRST_LEVEL, M.MAX_POINTS = 10, 51

-- The list for this class and spec; an unknown spec uses the default one.
function M.OrderFor(class, spec)
    local specs = M.SpecOrder[class]
    return specs and spec and specs[spec] or M.Order[class]
end

-- Points and level range of each row: the first point comes at level 10, one per level.
-- Returns the ranges {from, to} by position and the number of points in the whole order.
function M.Levels(order)
    local ranges, reached, total = {}, {}, 0
    for index, entry in ipairs(order) do
        local count = entry.need - (reached[entry.name] or 0)
        reached[entry.name] = entry.need
        ranges[index] = {from = M.FIRST_LEVEL + total, to = M.FIRST_LEVEL + total + count - 1}
        total = total + count
    end
    return ranges, total
end

-- Learned points among the first 20 of an order. Those always lie in the spec's own tree;
-- later ones often belong to another tree and would point to the wrong spec.
local function points(order, rankOf)
    local ranges, total, ranks = M.Levels(order), 0, {}
    for index, entry in ipairs(order) do
        if ranges[index].from >= M.FIRST_LEVEL + 20 then break end
        local rank = M.Rank(entry, rankOf)
        if type(rank) == "number" then
            rank = math.min(rank, entry.need)
            total = total + math.max(0, rank - (ranks[entry.name] or 0))
            ranks[entry.name] = math.max(rank, ranks[entry.name] or 0)
        end
    end
    return total
end

-- Spec whose own talents have the most learned points; nil means the default list (also on a tie).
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
