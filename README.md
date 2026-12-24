# Forever UI

Ein eigenständiges WoW-Forever-Addon für Spieler-, Ziel- und Gruppenrahmen, Klassenaktionen und Erfahrung. Die gemeinsame Fantasy-Gestaltung verwendet dunkles Petrol, Goldrahmen und gut lesbare Serifenschrift. Die vom Nutzer gezeigte ForeverFishing-Ansicht dient als Stilreferenz.

## Stand

**0.2** ist der aktuelle Stand für den eigenen Forever-Client. Das Einstellungsfenster ist 880 Pixel breit; jeder Reiter zeigt zwei Spalten. Allgemein liegt links bei den Rahmen und der Zauberleiste, rechts bei Erfahrung, Layout und Komfort. Klassen zeigt links die Klassenanzeige und rechts die Tastenkürzel. Aussehen trennt Gestaltung und Einheitenrahmen, Profile trennt die Knöpfe von der Erklärung.

Enthalten sind Reagenzien- und Haltbarkeitswarnungen, die zusätzlichen XP-Tooltip-Werte, Begleiter-XP und Treue für Jäger sowie das getrennte Laden der Module. Was im Spiel noch offen ist, steht in [docs/testing.md](docs/testing.md).

## Funktionen

- Hunter: Reichweitenzustände einschließlich unbekannter Werte, Munition mit einstellbarer Warnung und Begleiterstimmung. Eine schmale Leiste unter der Stimmung zeigt die Begleiter-XP; der Tooltip nennt Stufe, XP, Treue und ob die Treue steigt oder sinkt.
- Füttern: geeignete Futterauswahl aus den Taschen und ein sicherer Klickbutton. Geschützte Änderungen werden während des Kampfes vorgemerkt.
- XP: getrennte Vorschausegmente für aktuelle XP (Türkis), fertige Questbelohnungen (Gold) und Erholungsbonus (Blau), dazu Sitzungsgewinn/-dauer, XP pro Stunde und geschätzte Restzeit. Die Vorschau wird auf die nächste Levelgrenze begrenzt; vollständige Bonuswerte stehen als Zahlen daneben. Der Tooltip zeigt zusätzlich die XP aller Quests im Log, beim Ausruhen die Zeit bis zum vollen Erholungsbonus und die geschätzten Gegner bis zum Aufstieg.
- Erholungsbonus aller Charaktere: Beim Ausloggen merkt sich Forever UI den Erholungsbonus jedes Charakters. Der EP-Tooltip listet unter „Andere Charaktere“ den geschätzten Stand (mit „~“) und „voll seit …“ bzw. „voll in …“, am längsten volle zuerst. Das Vermächtnis-Talent „Gut ausgeruht“ (+4 % Tempo und Obergrenze pro Rang) wird berücksichtigt: Rang in den Einstellungen unter **Erfahrung** eintragen oder `/fui rested rank <Name> <0-5|?>`; ohne Eintrag lernt Forever UI den Rang beim Einloggen (nach mindestens 8 Stunden Pause). `/fui rested forget <Name>` entfernt einen Charakter.
- Flugzeit: während des Fluges verstrichene Zeit und eine eigene Routenschätzung aus Taxikarten-Geometrie; abgeschlossene Flüge verbessern die persönlichen Schätzwerte. Bei verfügbarer ForeverXPBar-SavedVariables-Datei können Routendaten einmalig migriert werden.
- Gemeinsamer Spielerrahmen für alle Klassen mit Porträt, Level, Gesundheit, Mana und getrennten Buff-/Debuff-Reihen; Auren sind reine Anzeige. Der Blizzard-Spielerrahmen kann in den allgemeinen Einstellungen wieder aktiviert werden.
- Haltbarkeit: Unter dem Porträt steht die Haltbarkeit des am stärksten abgenutzten Gegenstands, farbig nach Zustand. Der Tooltip nennt den Gegenstand, den Durchschnitt und kaputte Teile. Unter 20 % warnt Forever UI einmal; Grenze und Warnung lassen sich unter **Allgemein → Komfort** ändern.
- Reagenzien: Hexer, Magier, Priester, Paladine, Druiden, Schamanen und Schurken werden gewarnt, wenn ein Klassenreagenz knapp wird. Gezählt wird nur das Reagenz des höchsten bekannten Zauberrangs. Abschaltbar, Grenze einstellbar.
- Übersicht aller Charaktere: Das Fenster „Charaktere“ hat zwei Reiter. **Übersicht** zeigt eine Zeile pro Charakter: Stufe, geschätzter Erholungsbonus, sofort herstellbare Verbesserungen, Material für andere, ablaufende Post (ab 7 Tagen vorher) und veraltete Daten. Oben steht, wer sich gerade lohnt: voll erholte zuerst, dann die mit den meisten Verbesserungen. Ein Klick öffnet die Herstellung für diesen Charakter, der Tooltip nennt alle Einzelheiten. Kurz nach dem Einloggen nennt eine anklickbare Chatzeile die ein oder zwei wichtigsten Dinge (abschaltbar unter **Allgemein → Komfort**). Was nicht erfasst ist, wird nicht geraten.
- Post-Helfer: Am Briefkasten steht neben dem Postfenster, was aus deinen Taschen an welchen eigenen Charakter gehen sollte und warum. Material für eigene Berufe bleibt. Danach zählt der Reihe nach: Material für eine konkrete Herstellung, der Beruf mit passenden erfassten Rezepten (höhere Stufe zuerst), Ausrüstung, die für jemanden besser ist, und zuletzt der Bankcharakter für das, was keiner braucht. Seelengebundenes, Questgegenstände, Graues, Munition, Klassenreagenzien, Händlerware, Berufswerkzeug und eigene Tränke bleiben immer. Fehlen Rezepte eines Charakters, bleibt sein mögliches Material hier und die Zeile sagt, was zu öffnen ist. **Brief vorbereiten** füllt Empfänger, Betreff und Anhänge aus, „Senden“ drückst du selbst. Klick auf einen Eintrag legt „Immer an …“ oder „Nie verschicken“ fest (Rechtsklick: nie). Den Bankcharakter wählst du unter **Allgemein → Komfort**, dort lässt sich der Post-Helfer auch abschalten.
- Herstellung: Der Reiter „Herstellung“ im Fenster „Charaktere“ zeigt, was deine anderen Charaktere für den gewählten Charakter herstellen können: Verbesserungen (mit Wertegewinn in Prozent oder „neu“ und einer Zeile, wie sich die Werte gegenüber dem angelegten Gegenstand ändern; der Tooltip des Eintrags nennt den ersetzten Gegenstand, jeden Wert und ob er für die Spezialisierung zählt), Gegenstände, die bald tragbar sind, und Verbrauchsgüter (Tränke, Essen, Munition und Elixiere für Werte, die für die Spezialisierung zählen). Jeder Gegenstand steht nur einmal da, auch wenn mehrere Charaktere ihn herstellen können („+2 weitere“, Namen im Tooltip); je Ausrüstungsplatz bleiben nur die beste Verbesserung und die beste sofort herstellbare. Jeder Eintrag sagt, ob die Materialien reichen und wo sie liegen (Taschen, Bank, Post, Händler, Zwischenprodukt). Das Fenster lässt sich verschieben und über den Griff unten rechts in der Größe ändern. Eine einklappbare Erfassungsleiste zeigt je Charakter, welche Daten fehlen oder veraltet sind; Item-Tooltips nennen Hersteller und Besitzer. Unter **Allgemein → Komfort** lässt sich alles abschalten und die gespeicherten Charakterdaten verwalten.
- Spickzettel: Hast du einen Charakter seit mindestens zwei Tagen nicht gespielt oder seit dem letzten Blick neue Zauber gelernt, zeigt eine Karte nach dem Einloggen, was du drückst: Reihenfolge gegen einen und mehrere Gegner, was vorher aktiv sein soll, was in Not hilft und was bald dazukommt. Neben jedem Zauber steht seine Taste, neue Zauber sind gold. Nur gelernte Zauber erscheinen in der Reihenfolge; Heiler sehen zusätzlich ihre Heilplätze. Die Listen für alle 27 Spezialisierungen folgen den Leveling-Seiten von Icy Veins für WoW Forever. Die Karte schließt sich mit Esc oder beim ersten Kampf; `/fui help` öffnet sie jederzeit. Unter **Allgemein → Komfort** stellst du die Tage ein, schaltest sie ab oder zeigst die Reihenfolge zusätzlich als schmale Leiste mit Taste und Abklingzeit. Die Leiste sagt nicht, welcher Zauber gerade dran ist.
- Gleiche Taste, gleiche Aufgabe: Unter **Klassen → Für alle Charaktere** belegst du Aufgaben statt Zauber: Unterbrechen, Begleiter heilen, Schutz auf mich, Stärkung wirken, Haltung oder Gestalt 1 bis 3 und bei Heilern die acht Heilplätze. Die Taste gilt accountweit und wirkt auf jeder Klasse mit dem passenden gelernten Zauber, auch wenn die Klassenanzeige ausgeblendet ist. Unter jeder Aufgabe steht, was sie bei diesem Charakter auslöst. Eine eigene Taste des Charakters hat Vorrang, und Tasten, die WoW schon nutzt, bleiben unangetastet. Jäger und Druiden haben in Forever keine Unterbrechung.
- Heilen per Klick und Taste (Priester, Paladin, Schamane, Druide): Unter **Klassen → Heilen** stehen acht Plätze. Jeder Platz bekommt einen Zauber, „Ziel wählen“ oder „Menü öffnen“ und optional einen Klick (Links, Rechts, Mitte, Taste 4/5, jeweils auch mit Shift, Strg oder Alt). Ein Klick auf eine Gruppenkarte, einen Gruppenbegleiter, den Zielrahmen oder den Begleiterrahmen wirkt den Zauber direkt auf diese Einheit, ohne sie als Ziel zu wählen. Start: Links = Ziel, Rechts = kleine Heilung, Shift+Rechts = Erneuerung bzw. Verjüngung, Strg+Rechts = Machtwort: Schild, Alt+Rechts = Menü. Ohne Menü-Platz öffnet Alt+Rechts immer das Menü. Auf dem Porträt einer Gruppenkarte und des Zielrahmens bleibt alles wie gewohnt: Linksklick wählt das Ziel, Rechtsklick öffnet das Menü (Einladen, Flüstern …). In der Tastenspalte rechts bekommt jeder Platz („Heilen 1: …“) eine Taste; sie wirkt auf die Einheit unter der Maus, sonst auf ein freundliches Ziel, sonst auf dich. Noch nicht gelernte Zauber stehen grau mit „nicht gelernt“ und bleiben aus. Im Kampf lässt sich die Liste nicht ändern.
- Ziel- und Gruppenrahmen, eigene Zauberleiste, Aussehen von Aktionsleisten, Taschen sowie Schlachtzugs- und Gegnerrahmen, jeweils einzeln einschaltbar.
- Komfort: automatisch reparieren, graue Gegenstände verkaufen (ein Stapel nach dem anderen, damit der Server keinen Verkauf verwirft) und Gegenstandsstufe im Tooltip.
- Profile übertragen Layout und Anzeigeoptionen zwischen Charakteren; der Layout-Modus (`/fui layout`) hilft mit Raster und Einrasten beim Platzieren. `/fui stats` zeigt Gold- und Levelstatistiken.
- Getrennte Sichtbarkeit, Position und Skalierung pro Modul; zusätzliche XP-Breite von 620 bis 1600 Pixeln ohne Änderung von Höhe oder Schriftgröße; Einstellungen pro Charakter. Hunter wird nur auf Jägern, Paladin nur auf Paladinen und Hexer nur auf Hexern aktiviert; die passende Klassenanzeige ist standardmäßig sichtbar und pro Charakter abschaltbar.
- Deutsch mit englischem Fallback; keine anderen Addons als Voraussetzung.

## Zusammenspiel mit anderen Addons

- **Mastercraft:** Ist dort der Junk-Verkauf oder die Reparatur aktiv, überlässt Forever UI diese Aufgabe Mastercraft und weist beim Einschalten darauf hin.
- **Forever Fishing:** Während dessen Angelleiste sichtbar ist, zeigt die Forever-UI-Zauberleiste den Angel-Kanal nicht, damit nicht zwei Leisten erscheinen.
- **Minimap-Buttons** anderer Addons lassen sich optional im Forever-UI-Menü sammeln, solange kein anderes Sammel-Addon geladen ist.

## Installation und Bedienung

Den Ordner `ForeverUI` nach `Interface/AddOns/` im WoW-Forever-Client kopieren. Das Ergebnis muss `Interface/AddOns/ForeverUI/ForeverUI.toc` sein. Danach den Client neu starten und das Addon aktivieren. Nach einem Update reicht meist `/reload`; kommen neue Dateien hinzu, braucht der Client einen Neustart.

- `/fui` öffnet die Einstellungen; Esc schließt sie. Änderungen werden automatisch gespeichert. Unter **Klassen → Tastenkürzel** lassen sich die Schnellaktionen des aktuellen Charakters belegen. Über **×** entfernst du eine Belegung. Sie wird pro Charakter gespeichert und ist aktiv, solange die Aktion in der Klassenanzeige sichtbar ist.
- `/fui chars` öffnet oder schließt die Übersicht aller Charaktere (auch über den Knopf „Charaktere“ im Minimap-Menü).
- `/fui craft` öffnet die Seite „Herstellung“ (auch per Umschalt-Klick auf den Forever-UI-Minimap-Knopf und, wenn „Addon-Symbole in einem Menü sammeln“ aktiv ist, über den Knopf „Herstellung“ im Minimap-Menü). Jeder Charakter muss einmal eingeloggt gewesen sein und seine Bank, seinen Briefkasten und seine Berufsfenster geöffnet haben; erst dann kennt Forever UI dessen Vorräte und Rezepte.
- `/fui help` öffnet oder schließt den Spickzettel (auch über den Knopf „Spickzettel“ im Minimap-Menü, wenn „Addon-Symbole in einem Menü sammeln“ aktiv ist).
- `/fui preview` schaltet eine ausdrücklich als Beispieldaten gekennzeichnete Vorschau um.
- Rechtsklick auf dein Porträt öffnet das WoW-Spielermenü. Dort kannst du beispielsweise deine Gruppe verlassen.
- Positionen zum Verschieben entsperren und die jeweilige Anzeige mit Alt (Windows) beziehungsweise Option (macOS) ziehen.
- Quest- und Ruhebonus unabhängig in XP oder Prozent der für diese Stufe benötigten XP anzeigen.
- Als Paladin gelernte Auren und Segen anklicken; die aktive Aura erhält eine türkise Markierung. Über die Settings lassen sich zwei Equipment-Sets auswählen und per Klick anhand des Schildstatus wechseln. Als Hexer werden Dämonenstatus und Seelensplitter angezeigt; gelernte Dämonen lassen sich manuell beschwören.
- Beim Priester lassen sich Stärkungen, Gestalt, Unterstützung und Schnellzauber über die jeweiligen Zaubergruppen bedienen. Beim Schnellzauber „Nah“ hat mit Tastenkürzel die freundliche Einheit unter dem Mauszeiger Vorrang. Sonst wählt jeder Druck über die eingebaute WoW-Zielwahl den nächsten nahen freundlichen Spieler. Dieses Ziel bleibt ausgewählt, damit der nächste Druck weiterschalten kann. Unter den Schnellzaubern erscheinen für die Einheit unter der Maus die Zauberreichweite und der Seelenstärke-Status, soweit der Client diese Daten bereitstellt. Die Schnellzauber bieten Seelenstärke für einen nahen freundlichen Spieler und Seelenstärke, Schild und Erneuerung für dich selbst, sobald du diese Zauber gelernt hast.
- In der Begleitergruppe markiert „Mal + Begleiterangriff“ dein aktuelles Gegnerziel und schickt deinen Begleiter darauf. Die Aktion lässt sich unter **Klassen → Tastenkürzel** belegen.
- Als Jäger erlernte Aspekte direkt anklicken; Mend Pet und Revive Pet erscheinen als eigene manuelle Pet-Aktionen.
- Aspekte und Pet-Aktionen einschließlich Füttern unabhängig ein-/ausblenden und verschieben; eine türkise Markierung zeigt den aktiven Aspekt.
- Linksklick auf den Fütterbutton verwendet das gewählte Futter; Rechtsklick wählt anderes geeignetes Futter.

Die Blizzard-XP-Leiste bleibt erhalten. Der Blizzard-Spielerrahmen wird standardmäßig durch den Forever-Spielerrahmen ersetzt; über `/fui` kann die Ersetzung deaktiviert und der ursprüngliche Rahmen wieder angezeigt werden. Ein Maximallevel-Schalter steuert die zusätzliche XP-Anzeige. Auto-Quest und Level-Rennen gehören nicht zu dieser ersten Version. Quest-Vorschau-XP werden erst bei tatsächlicher Belohnung zu verdienten Sitzungs-XP.

## Designvorschau

`preview/index.html` lässt sich direkt im Browser öffnen. Diese Ansicht zeigt die bestätigte Stilrichtung mit Beispieldaten. Sie führt keine Spielaktionen aus; ihre Vektor-Symbole und Schriften können von den Client-Ressourcen der Spielansicht abweichen.

## Entwicklung

Mit einem Lua-5.1-kompatiblen Interpreter: `lua tests/run.lua` oder `luajit tests/run.lua` (auf dem Mac per `brew install luajit`).

Paket bauen: `python3 tools/package.py --output dist`. Python 3.9 oder neuer wird benötigt. Das ZIP enthält genau einen `ForeverUI`-Ordner mit den deklarierten Laufzeitdateien und Lizenzhinweisen.

- [Zielbild und Umfang von v0.1](docs/superpowers/specs/2026-11-13-first-version-design.md)
- [Umsetzungsplan](docs/superpowers/plans/2026-11-13-first-version.md)
- [Gestaltung und Medienherkunft](docs/media-sources.md)

## Lizenz

Eigener Code und die ursprüngliche Gestaltung stehen unter [MIT](LICENSE). Die Hinweise zur technischen ForeverHunter-Referenz bleiben im Addon erhalten. Referenzprojekte und ausschließlich aus dem Client geladene Ressourcen behalten ihre eigenen Rechte; Details stehen in [THIRD_PARTY.md](THIRD_PARTY.md).

Persönliches Projekt von [tom4711](https://github.com/tom4711). Das Repository ist öffentlich und Beiträge sind willkommen. Ein automatisches CurseForge-Release ist nicht eingerichtet.
