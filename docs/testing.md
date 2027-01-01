# Prüfung

## Heilen per Klick und Taste

Neue Dateien: **Client komplett neu starten**, `/reload` reicht nicht. Mit einem Heiler (z. B. Lunessa) in einer Gruppe prüfen:

- `/run print(type(C_ClickBindings))`: Kommt `table`, hat der Client Blizzards eigenes Klick-Zaubern. Dann prüfen, ob es sich mit Forever UI in die Quere kommt, und melden.
- Rechtsklick auf eine Gruppenkarte heilt das Mitglied, auch im Kampf, ohne das Ziel zu wechseln. Linksklick wählt weiter das Ziel.
- Alt+Rechtsklick öffnet das Menü der Karte. Den Menü-Platz auf „Leer“ stellen: Alt+Rechts öffnet trotzdem das Menü.
- Rechtsklick auf das Porträt einer Gruppenkarte und des Zielrahmens öffnet das Menü (Flüstern, Einladen), auch im Kampf. Linksklick aufs Porträt wählt das Ziel. Der Tooltip erscheint auch über dem Porträt der Gruppenkarte.
- Rechtsklick auf ein feindliches Ziel im Zielrahmen (außerhalb des Porträts) wirkt nichts.
- Schalter „Klick-Heilen auf Rahmen“ aus: Rechtsklick öffnet wieder das Menü.
- Eine Taste für „Heilen 2“ belegen. Maus über eine Karte: heilt das Mitglied. Maus über einen Spieler in der Welt: heilt ihn. Ohne Mouseover mit freundlichem Ziel: heilt das Ziel; ohne Ziel: heilt dich.
- Einen neuen Zauber lernen (Lehrer): Der Platz verliert „nicht gelernt“ ohne `/reload`.
- Im Kampf die Liste ändern: Meldung „Tastenkürzel lassen sich nach dem Kampf ändern.“, die Liste bleibt unverändert.
- Wird beim Rechtsklick der höchste gelernte Rang gewirkt? Der Klick nutzt den Zaubernamen ohne Rang.
- Auferstehung, Erlösung, Geist der Ahnen und Wiedergeburt wirken auf ein totes Ziel. Heilzauber wirken weiter nur auf lebende Ziele.
- Ein Magier mit Arkane Intelligenz Rang 6, aber ohne Arkane Brillanz Rang 2: der Brillanz-Knopf bleibt auf Rang 1. Der Intelligenz-Knopf nimmt Rang 6.

## Klick auf den eigenen Rahmen

Neue Dateien: Client neu starten.

- Linksklick neben dem Porträt wählt dich als Ziel, Rechtsklick öffnet dein Menü (bei Heilern: kleine Heilung, Alt+Rechts das Menü). Rechtsklick auf das Porträt öffnet das Menü wie bisher. Auch im Kampf.
- Mouseover-Taste („Heilen 1“) mit der Maus über dem eigenen Rahmen heilt dich.
- Rahmen entsperren, mit Alt ziehen und die Skalierung ändern: Der klickbare Bereich wandert mit. Die Goldanzeige zeigt beim Drüberfahren weiter ihren Tooltip.
- In einem längeren Kampf darf keine Meldung „Aktion wurde blockiert“ für Forever UI erscheinen.

## Schlachtzugsrahmen

Offline geprüft sind Anordnung, Anzeige und das Warten auf das Kampfende gegen nachgebaute Rahmen, nicht das Verhalten im Client.

- `/fui preview` zeigt zehn Beispielkacheln (nur wenn „Kacheln im Schlachtzug zeigen“ an ist). Mit Alt am Kopf „Schlachtzug“ ziehen, wenn die Rahmen entsperrt sind.
- Schon eine Gruppe aus zwei Spielern lässt sich in einen Schlachtzug umwandeln. Dann verschwinden die Gruppenkarten und die Kacheln erscheinen, auch für dich selbst.
- Leben ändert sich im Kampf auf den Kacheln. Prüfen, welche Werte verdeckt sind: `/run local h=UnitHealth("raid1") print(issecretvalue and issecretvalue(h))`.
- Klick wählt das Mitglied, die Heilplätze wirken, auch im Kampf.
- Tritt jemand im Kampf bei oder wechselt die Gruppe, ordnen sich die Kacheln erst nach dem Kampf neu, ohne Fehlermeldung.
- „Blizzards Schlachtzugsrahmen ausblenden“ entfernt sie nur im Schlachtzug; danach und beim Abschalten sind sie zurück.
- Bei 25 und 40 Spielern: Bleibt das Spiel flüssig? Bedrohung wird höchstens etwa dreimal pro Sekunde neu gezeichnet.

## Erholungsbonus aller Charaktere

Neue Dateien und eine neue SavedVariables-Datei: **Client komplett neu starten**, `/reload` reicht nicht.

- Eine Schnittstelle für den Vermächtnis-Rang gibt es nicht (im Spiel geprüft am 7. Dezember 2026, kein `C_…Legacy…`-Namespace).
- Auf zwei Charakteren nacheinander einloggen und im Gasthaus bzw. draußen ausloggen. Danach auf einem dritten den EP-Tooltip öffnen: beide stehen unter „Andere Charaktere“, der im Gasthaus wächst viermal so schnell.
- Einen Charakter nach mindestens 8 Stunden wieder einloggen, ohne Rang einzutragen: In `ForeverUIRestedDB` steht danach `learnedRank`, „Rang ?“ verschwindet aus dem Tooltip. Passt der gelernte Rang nicht zu dem im Vermächtnis-Fenster, bitte melden (dann stimmen die Regeln aus den Guides nicht).
- `/fui rested rank <Name> 3` und `/fui rested rank <Name> ?` setzen bzw. löschen den Rang; das Zahlenfeld in den Einstellungen setzt ihn für den aktuellen Charakter.
- Direkt nach dem Einloggen `/run print(GetXPExhaustion())` auf einem Charakter mit Bonus: Kommt `nil`, obwohl die EP-Leiste Bonus zeigt, wird der Stand beim Einloggen fälschlich als 0 gespeichert (bitte melden).
- Konnte der Client beim Ausloggen nicht melden, ob der Charakter in einem Erholungsbereich steht, zeigt der Tooltip für ihn „–“ statt einer Schätzung. Erscheint „–“ regelmäßig, bitte melden.
- Einen eingetragenen Rang löscht nur `/fui rested rank <Name> ?`, nicht das Zahlenfeld.
- „voll in“ der EP-Leiste des aktuellen Charakters rechnet mit dem Rang (bei Rang 5 Obergrenze 180 %).


## Prüfrunde 0.1.35-alpha

- XP verdienen, die Sitzungswerte ablesen und `/reload` ausführen. XP-Gewinn und Sitzungszeit sollen erhalten bleiben. Bei einer neuen Anmeldung beginnt eine neue Sitzung.
- Mit Jäger oder Hexer einen Begleiter rufen und den Forever-Spielerrahmen wechselweise aktivieren und deaktivieren. Den sichtbaren Blizzard-Begleiterrahmen anklicken und sein Rechtsklickmenü öffnen.
- Die Blizzard-Zauberleiste im Bearbeitungsmodus am Spielerrahmen andocken. Einen Zauber mit aktivierter Forever-Leiste abschließen und die Forever-Leiste abschalten. Der beendete Zauber soll verschwunden bleiben und der nächste Zauber wieder über Blizzard angezeigt werden.
- Eine Flugroute mit Zwischenhalt einmal vollständig fliegen und später vorzeitig landen. Das verkürzte Teilstück soll die gelernte Gesamtdauer nicht verändern.
- Einen unterbrechbaren Gegnerspruch in und außerhalb der Reichweite testen. Der goldene Rand soll nur bei verfügbarer Unterbrechung und bestätigter Reichweite erscheinen.
- Bei gleichzeitig aktiver Wick-Gestaltung die Taschen neu gestalten lassen und den Forever-Taschenstil ausschalten. Das zuletzt gesetzte native Aussehen soll erhalten bleiben.

Die Lua-Suite prüft die nachgestellten Abläufe inklusive fehlgeschlagener Warteschlangeneinträge mit `lua tests/run.lua`. Die obigen Schritte prüfen zusätzlich den echten Client.

## Entwicklungsprüfungen

- Lua-5.1-kompatible Syntax und keine Laufzeitabhängigkeiten von anderen Addons.
- `lua tests/run.lua` prüft gespeicherte Einstellungen und die Normalisierung lesbarer API-Werte.
- `luac -p DATEI.lua` prüft die Syntax einzelner ausgelieferter Dateien.
- Die Browseransicht unter `preview/index.html` dient zur Designabstimmung. Ihre Daten sind Beispiele; sie simuliert nicht die WoW-Engine.

## Stand der Designbasis

- 10 Logiktests bestanden, jeweils zuerst gegen die fehlende Implementierung fehlgeschlagen.
- Lua-Dateien mit Lua 5.1 syntaktisch geprüft.
- Browservorschau visuell geprüft; Einstellungen öffnen/schließen und XP-Anzeige aus-/einblenden geprüft.
- Nutzer hat die Stilrichtung der Vorschau bestätigt.
- Noch kein Test in WoW; Live-Module folgen in den nächsten Schritten.

## Spätere Spielprüfung

Anmeldung, UI-Neuladen, Zonenwechsel, Charakterklassen, vier Reichweiten und unbekannte Werte, Munitionswarnung, Begleiterzustände, Futterwahl, echtes Füttern und Kampfwechsel prüfen. Beim XP-Modul Gewinne, Levelaufstieg, Neuanmeldung, UI-Neuladen und Maximallevel prüfen. Layout bei unterschiedlichen UI-Skalierungen und langen Texten kontrollieren.

## Hunter-Anbindung

18 Offline-Tests bestehen, einschließlich unbekannter Reichweite, leerem versus unzugänglichem Munitionsplatz, wiederholter Warnungen und Begleiterzuständen. Die API-Anbindung und tatsächlichen Entfernungsgrenzen sind vor einer Freigabe im Client zu prüfen. Keine fremden Module wurden übernommen.

## Fütterfunktion

28 Offline-Tests bestehen. Hinzugekommen sind Kampfsperre/erneuter Kampfbeginn, Ersetzen vorgemerkter Einstellungen, Futterstapel, nicht geladene Gegenstandsnamen und gesicherte Futterwahl. Der geschützte Button wird ohne Verankerung an den verschiebbaren Normalframe positioniert. Die WoW-Sicherheitsmechanik und echtes Füttern sind damit nicht offline bestätigt; diese Spieltests bleiben offen.

## XP-Modul

40 Offline-Tests bestehen, darunter ein Levelübergang mit exakt 20 XP Gewinn, unveränderte Folgemeldungen, Erholungsdeckelung, mehrstufige Sprünge, Maximallevel sowie getrennte Behandlung von Reload und neuer Anmeldung. Ein vorübergehender Verlust lesbarer Daten führt zu einer gekennzeichneten neuen Messung. Das Zusammenspiel echter XP-/Level-Ereignisse ist noch im Client zu prüfen.

## Paketprüfung

Das Alpha-ZIP enthält 22 deklarierte Dateien unter genau einem `ForeverUI/`-Wurzelordner. TOC und Laufzeitdateien wurden auf Vollständigkeit geprüft. Referenzbilder, Browservorschau, Tests, Arbeitsdateien und Blizzard-Mediendateien werden nicht ausgeliefert. Der vollständige Spieltest ist noch offen; es wird ausdrücklich kein stabiler Release zugesagt.

## Erste Prüfung im Spiel und Folgekorrekturen

Vom Nutzer im Spiel bestätigt: Addon startet, beide Anzeigen und Einstellungen sind sichtbar, Füttern funktioniert, geeignetes Futter lässt sich auswählen, und der Reichweitenzustand „zu weit“ passt im geprüften Fall. Die grundsätzliche Gestaltung ist bestätigt.

Das anschließende Feedback führte zu schlichten kleinen Settings-Controls und einer unabhängig von der Skalierung gespeicherten XP-Breite (620–1600 Pixel). Die unabhängige Codeprüfung führte zu ausdrücklichen Fütterzuständen und Bildschirmbegrenzung des vollständigen Hunter-Bereichs.

48 Logiktests bestehen. Die neue Anordnung, die Breitenbedienung und das Verhalten direkt am Bildschirmrand müssen nach dem Aktualisieren noch im Client bestätigt werden. Kampfwechsel, Instanzreichweiten, XP-Ereignisse beim echten Levelaufstieg, neue Anmeldung versus Reload und nicht verfügbare Charakterklassen/Maximallevel sind weiterhin offene Abnahmefälle. Eine vollständige Client-Build-ID ist noch nicht protokolliert.

Die Alpha 0.1.1 wurde nach der Korrektur aktualisiert. Die beiden wichtigen Reviewbefunde sind behoben und durch Regressionstests abgesichert. Der im Umfang vorgesehene Begleiter-Tooltip wurde ergänzt. Für die kleinen Controls wird die vorhandene Client-Checkbox-Textur statt eines möglicherweise fehlenden Häkchen-Schriftzeichens verwendet.

## Schließen-Schaltfläche

In Alpha 0.1.2 wurde die rote Fläche mit kleinem Schriftzeichen durch ein gleichmäßig gezeichnetes goldenes Kreuz auf demselben Petrol-/Gold-Control wie die übrigen Settings-Buttons ersetzt. Es gibt einen lokalisierten Schließen-Tooltip. Die verwendeten Line-Anker wurden mit der Forever-API-Dokumentation abgeglichen; die endgültige optische Beurteilung erfolgt nach dem UI-Neuladen im Spiel.

## XP-Segmente und kompaktere Anzeige (Alpha 0.1.3)

Auf ausdrücklichen Nutzerwunsch ergänzt: fertige Quest-XP zusätzlich zur aktuellen Erfahrung und dem Erholungsbonus. Die Farbbereiche überlappen nicht mehr; Questbelohnungen nutzen vor dem Erholungsbonus den noch freien Vorschauplatz bis zur nächsten Stufe. Vollständige Werte bleiben numerisch sichtbar. Eine unbekannte Questbelohnung wird nicht als null ausgegeben; die Quest-Auswahl wird nicht verändert.

Das Layout nutzt den Balken über fast die volle Breite, die XP-Zahlen im Kopfbereich und eine gemeinsame Statistikzeile. Höhe 132 statt 145 UI-Einheiten, Balkenhöhe 23 statt 16. Breite und Skalierung bleiben getrennt. Die reale Farbzuordnung und Questbelohnungen müssen nach dem Neuladen im Client geprüft werden.

59 Logiktests bestehen, einschließlich disjunkter Segmente, Begrenzung, Quest-ID statt Logindex, doppelter/fehlender Daten und bereits abgegebener Quests. Es wird keine zusätzliche Laufzeitdatei benötigt; die Erweiterung liegt in den vorhandenen XP-Modell-/Controller-Dateien und kann per `/reload` geladen werden.


## XP-Einheiten und Hunter-Klickaktionen (Alpha 0.1.8)

72 Offline-Tests bestehen. Hinzugekommen sind unabhängige SavedVariables-Auswahl für Quest- und Ruhebonus in XP/Prozent sowie Hunter-Modelltests für höchste erlernte Aspektränge und Pet-Zustände. Sichere Klickbuttons für Aspekte, Mend Pet und Revive Pet werden außerhalb des Kampfes konfiguriert. Der neue Aspektbereich hat eine eigene Zeile oberhalb der Futter- und Werkzeugbuttons. Das tatsächliche Zauberwirken, Zielverhalten und Layout im Forever-Client müssen im Spiel bestätigt werden.

Die Abschlussprüfung hat die Pet-Button-Slots über wiederholte Aktualisierungen, die Hunter-Skalierung und den Abstand zum Futterbutton durch zusätzliche Offline-Tests abgesichert.

Der XP-Controller initialisiert die normale XP-Leiste sofort aus einem lesbaren Snapshot; ein Test deckt den Fall ab, dass das Welt-Ereignis später eintrifft.

Ein Startfehler durch das Forever-unbekannte `LEARNED_SPELL_IN_TAB` wurde durch die gültige Forever-Eventvariante `LEARNED_SPELL_IN_SKILL_LINE` ersetzt. Der Regressionstest prüft die registrierten Spell-Events.

## Hunter-Buttonreihe (Alpha 0.1.9)

Die gelernten Aspekte und verfügbaren Pet-Aktionen sowie Füttern, Futterwahl und Einstellungen stehen jetzt in einer gemeinsamen Reihe unter dem Hunter-Statusfeld. Die Aktionen behalten ihre Reihenfolge; die nachfolgenden Werkzeuge rücken abhängig von der Zahl erlernter Aktionen mit. Die Offline-Tests decken fünf und acht Aktionen ab. 74 Tests bestehen; Lua-5.1-Syntax und Paketinhalt wurden geprüft. Die tatsächliche Anordnung und Abstände sind nach `/reload` noch im Forever-Client zu bestätigen.

## Getrennte Hunter-Aktionsgruppen (Alpha 0.1.10)

Aspekte haben eine eigene Box; die Pet-Box enthält Mend Pet, Revive Pet, Füttern und Futterwahl. Die Einstellungen-Schaltfläche bleibt separat. Beide Boxen lassen sich unabhängig über Settings ein-/ausblenden und bei entsperrten Positionen per Alt/Option ziehen; ihre Offsets bleiben relativ zum Hunter-Control gespeichert. Ein aktiver Aspekt erhält eine türkise Kontur, ein nicht lesbarer Aura-Status einen gedämpften Hinweisrahmen.

88 Offline-Tests bestehen, darunter unabhängige Gruppenpositionen, Sichtbarkeitseinstellungen, nicht verfügbare Aura-Daten, die Abfrage aller erlernten Aspektränge und root-relative Drag-Koordinaten. Revive Pet nutzt nun den direkten sicheren Spell-Klick per ID 982 statt eines Makros mit Pet-Zielbedingung. Drag-Ende wird bei Kampfbeginn bis nach Kampfende aufgeschoben. Lua-5.1-Syntax und Paketinhalt sind geprüft; der installierte Ordner stimmt mit dem Paket überein. Im Forever-Client müssen Wiederbeleben, 100-%-Abstände, Draggen der Gruppen, Settings-Schalter, aktive Aspektmarkierung sowie Füttern und Zauberklicks bestätigt werden.

## Flugzeit in der XP-Leiste (Alpha 0.1.11)

Die XP-Leiste ergänzt während des Flugs eine türkise Fortschrittslinie und die vergangene Zeit. Ist eine gelernte oder aus ForeverXPBar einmalig importierte Route verfügbar, erscheint zusätzlich deren Gesamtdauer; sonst schätzt ForeverUI die Route aus den Taxikarten-Knoten und kennzeichnet die Schätzung. Ohne lesbare Routengeometrie bleibt nur die verstrichene Zeit. Die XP-Leiste wächst während dieser Anzeige um 26 UI-Einheiten und kehrt nach der Landung auf ihre vorherige Höhe zurück. Der zusätzliche Abstand hält den Flugzeittext sichtbar von der unteren Rahmenkante fern.

Die erste Schätzung ist grob; abgeschlossene, von ForeverUI beobachtete Flüge kalibrieren die Routendauer. Offline-Tests decken Modellgrenzen, Import, Taxiübergänge, partielle Flüge, Zeittext und Fortschrittsbreite ab. Im Forever-Client sind eine neue und eine bekannte Route, Anzeige ohne ForeverXPBar, Verbergen nach der Landung sowie unveränderte XP-/Sitzungswerte zu prüfen.

## Paladin- und Hexer-Controls (Alpha 0.1.12)

Klassenanzeigen erscheinen nur auf der passenden Klasse und lassen sich pro Charakter in den Settings ausblenden. Paladine erhalten manuelle Buttons für gelernte Auren und Segen sowie eine aktive-Aura-Markierung. Der Ausrüstungsbutton erscheint nur mit zwei aktuellen Equipment-Sets und wechselt sie per Klick anhand des Schildstatus. Hexer sehen Dämonenstatus, Seelensplitter und gelernte Beschwörungen. Die Vorschau nutzt Beispieldaten und reine Anzeige-Buttons.

112 Offline-Tests decken Klassenfilter, Set-Normalisierung und Makros, Aura- und Dämonenzustände, CombatQueue, `C_Item`-Fallbacks, Live-/Vorschau-Buttonmodi und das Layout ab. Im Client bleiben Zauberklicks, der Equipment-Wechsel inklusive Kampfverhalten und die Darstellung bei vielen gelernten Zaubern zu prüfen.

## Review-Umsetzung (nach 0.1.55)

Neu: Fehlerisolierung pro Modul beim Laden und Aktualisieren, gedrosselter Junk-Verkauf mit Rücksicht auf Mastercraft, gefilterte Jäger-Unit-Events, Esc schließt die Einstellungen, keine doppelte Zauberleiste beim Angeln mit Forever Fishing, versionierte Einstellungsmigrationen, Profil-Vollständigkeitstest, Zahlenformat aus den Client-Trennzeichen, Reagenzienwarnung für alle Klassen, Erholungsprognose, XP aller Quests im Log, geschätzte Gegner bis zum Aufstieg sowie Begleiter-XP und Treue.

223 Offline-Tests bestehen mit LuaJIT 2.1 (`luajit tests/run.lua`); alle ausgelieferten Lua-Dateien kompilieren, das Paket baut mit 64 Dateien. Der neue Lokalisierungstest fand dabei einen fehlenden englischen Text für den Segen des Lichts. Im Forever-Client zu prüfen: Zauber-IDs der Reagenziengruppen, `GetPetExperience`/`GetPetLoyalty`, `IsResting` im Gasthaus, Verkaufsabstand beim Händler, Angeln mit Forever Fishing und Esc im Einstellungsfenster.

## Einstellungsfenster in zwei Spalten

Das Fenster ist jetzt 880 Pixel breit, und jeder Reiter zeigt zwei Spalten wie Forever Fishing. Allgemein: links Spieler-, Ziel- und Gruppenrahmen sowie Zauberleiste, rechts Erfahrung, Layout und Komfort. Klassen: links die Klassenanzeige, rechts die Tastenkürzel. Aussehen: links Klassenfarbe, Aktionsleisten und Minikarte, rechts Inventar und Einheitenrahmen. Profile: links Name und Knöpfe, rechts die Erklärung. Scrollleiste und der Hinweis „Weitere Einstellungen unten“ bleiben gleich.

Ein neuer Offline-Test baut das Fenster mit Platzhalter-Widgets und prüft, dass alle vier Reiter zwei nicht überlappende Spalten haben. Im Client zu prüfen: abgeschnittene oder überlappende deutsche Texte, die Breite auf kleinen Bildschirmen, und ob Scrollleiste und Hinweis auf Allgemein weiter erscheinen.

## Übersicht aller Charaktere

Neue Dateien: Client neu starten. Offline geprüft sind Sortierung, Texte, Reiterwechsel und Chatzeile, nicht das Verhalten im Client.

- `/fui chars` und der Knopf „Charaktere“ im Minimap-Menü öffnen die Übersicht. `/fui craft` und Umschalt-Klick auf den Minimap-Knopf öffnen weiter die Herstellung; ist die Übersicht offen, wechseln sie nur den Reiter.
- Titel, beide Reiter und „Für: …“ überlappen bei der kleinsten Fensterbreite (520) nicht. Lange Zeilen brechen um, ohne in die nächste Zeile zu laufen.
- Klick auf eine Zeile öffnet die Herstellung für diesen Charakter. Der Tooltip nennt jede Verbesserung mit Hersteller.
- Einloggen, während ein anderer Charakter voll erholt ist: Nach etwa 10 Sekunden erscheint genau eine Chatzeile, nicht bei `/reload` oder Zonenwechseln (Anmelde-Flag von `PLAYER_ENTERING_WORLD`).
- Klick auf die Chatzeile öffnet die Übersicht ohne Lua-Fehler. Der Link hat den Typ `addon:` und wird über `hooksecurefunc("SetItemRef", …)` erkannt. Passiert nichts: `/run print(type(SetItemRef), type(hooksecurefunc))`.
- Ablaufende Post: Briefkasten mit einem Anhang öffnen, dann `/run print(GetInboxHeaderInfo(1))`. Der 7. Wert muss die Resttage sein, der 8. die Zahl der Anhänge. In `ForeverUIAltsDB` steht danach `mailExpires`. Post ohne Inhalt und Nachnahme zählen nicht.

## Post-Helfer

Neue Dateien: Client neu starten. Offline geprüft sind die Verteilregeln und das Ausfüllen gegen einen nachgebauten Briefkasten. Ob der Client beim Anhängen genauso reagiert, zeigt nur das Spiel.

- Jeden Charakter einmal einloggen: Erst dann kennt Forever UI den vollen Namen. `/run print(UnitName("player"))` muss Vor- und Nachnamen als zwei Werte ausgeben. Stimmt das nicht, bitte melden, dann passt die Adresse nicht.
- Im Post-Fenster öffnet sich rechts daneben „Post-Helfer“ und verschwindet mit ihm. Steht nichts an, erscheint er nicht. Er überlappt nicht mit den Taschen oder Mastercraft.
- **Erster Versuch mit etwas Wertlosem:** „Brief vorbereiten“ wechselt auf „Brief schreiben“, füllt „Vorname Nachname“, Betreff und Anhänge aus. Gesendet wird nichts, bis du drückst. Kommt der Brief beim richtigen Charakter an?
- Braucht eine Herstellung nur einen Teil eines Stapels, hängt der Brief genau diese Menge an (`SplitContainerItem`). Meldet der Chat „enthält nicht das Geplante“, bitte melden.
- Mehr als 12 Stapel für einen Empfänger: Der Brief wird voll, der Rest steht danach weiter in der Liste (`/run print(ATTACHMENTS_MAX_SEND)`).
- Vor dem Klick etwas aus den Taschen verkaufen oder verschieben, Gold in den Brief eintragen oder selbst etwas anhängen: Der Knopf weigert sich mit einer Meldung.
- Nach dem Senden steht das Material beim Empfänger als „Post“ (Item-Tooltip „Im Besitz“) und wird nicht noch einmal vorgeschlagen.
- Ist Mastercraft geladen, steht ein Hinweis unten im Fenster. Ob dessen Post-Helfer wirklich an ist, erkennt Forever UI nicht. `/dump MastercraftDB.settings` zeigt, wie der Schalter heißt.
- Berufswerkzeuge und Klassenreagenzien (IDs aus Classic) tauchen nie in der Liste auf.
- Entzaubern (neue Dateien: Client neu starten): Ein grünes, nicht seelengebundenes Teil in den Taschen, das keinem hilft, steht unter „An Nixie“ mit „zum Entzaubern“ und zwei Beträgen oder unter dem Bankcharakter mit „besser verkaufen“. Passt der Verkaufspreis ungefähr zu dem, was Mastercraft zeigt (abzüglich 5 %)?
- Steht überall „Preis unbekannt“, obwohl Mastercraft gescannt hat: `/run for k,b in pairs(MastercraftDB.prices) do print(k,b.lastScan,time()) end` und `/run print(UnitFactionGroup("player"))`. Genau ein Name muss auf die Fraktion enden, der Scan höchstens drei Tage alt sein.
- Ohne Mastercraft bleibt der Post-Helfer benutzbar, grüne Teile tragen dann „Preis unbekannt“.
- Mit Nixie am Briefkasten bleiben Teile zum Entzaubern in den Taschen. Nimmt das Spiel ein Teil nicht zum Entzaubern an, bitte melden, das erkennt Forever UI nicht.

## Herstellung (Alts)

Die Erfassung (`Modules/Crafting/Controller.lua`) liest Berufe, Rezepte, Ausrüstung, Taschen, Bank und Post jedes eingeloggten Charakters in `ForeverUIAltsDB`. Sie läuft auch bei ausgeschaltetem Komfort-Modul. Die Berufs-API des Forever-Clients ist nicht dokumentiert; der Controller nutzt `GetProfessions`/`C_TradeSkillUI`, wenn es sie gibt (im Forever-Client bestätigt), sonst die klassischen Namen, und prüft jede Funktion mit `type(fn) == "function"`. Offline-Tests beweisen kein Verhalten im Client. Neue Datei: Client einmal neu starten, `/reload` reicht nicht.

Im Spiel zu prüfen:
- Berufs-API: Der Forever-Client hat `GetProfessions` und `C_TradeSkillUI`, aber kein `GetSkillLineInfo`/`GetTradeSkill*` (im Spiel geprüft am 07.12.2026). Nach dem Einloggen müssen unter „Erfassung“ die Berufe jedes Charakters als Spalten erscheinen. Nach dem Öffnen eines Berufsfensters muss die Spalte des Berufs ein Häkchen bekommen und die Liste Einträge zeigen.
- `C_TradeSkillUI`: Der Rezeptname wird aus `GetBaseProfessionInfo().professionName` gelesen und muss genau dem Namen aus `GetProfessionInfo` entsprechen, sonst bleibt der Beruf unter „Erfassung“ offen. Gezählt werden nur gelernte Rezepte (`GetRecipeInfo().learned`) mit Gegenstand (`GetRecipeSchematic().outputItemID`) und nur Grundmaterialien (`reagentType` = `Enum.CraftingReagentType.Basic`). Prüfen: Stimmen Materialmengen eines bekannten Rezepts? Fehlt ein Rezept, das der Charakter kann?
- Ein verlinkter Beruf eines anderen Spielers (Link im Chat anklicken) darf nichts erfassen.
- Verzauberkunst läuft über die `Craft*`-Funktionen (`GetCraftDisplaySkillLine`, `GetNumCrafts`, `GetCraftInfo` mit dem Typ an dritter Stelle). Prüfen, ob die Liste erfasst wird und Verzauberungen ohne Item-Link übersprungen werden.
- Mining/Verhüttung öffnet ein eigenes Berufsfenster und muss erfasst werden.
- Berufsnamen: Die Tabelle in `Controller.lua` kennt englische und deutsche Namen; stimmt die Schreibweise des Clients (z. B. „Kräuterkunde“, „Erste Hilfe“)? Ist die Berufe-Überschrift im Fertigkeitenfenster eingeklappt, fehlen die Berufe möglicherweise; prüfen.
- Eingeklappte Rezeptgruppen: Ist eine Überschrift im Berufsfenster eingeklappt, wird der Scan abgebrochen und die alte Liste bleibt. `isExpanded` (vierte Stelle bei `GetTradeSkillInfo`, fünfte bei `GetCraftInfo`) ist im Classic-API 1 (ausgeklappt) oder nil (eingeklappt); ein Header ohne 1 gilt als eingeklappt. Prüfen, ob der Client das ebenso liefert. Ein Scan bei aktiver Suche oder aktivem Filter „nur herstellbare“ kann eine kürzere Liste speichern; im Spiel prüfen.
- Post: `GetInboxItem` liefert je nach Client den Anhang anders (Anzahl an dritter oder vierter Stelle); der Controller erkennt das über die Item-ID an zweiter Stelle. Mit einem Brief mit gestapeltem Anhang die gespeicherte Anzahl prüfen.
- `C_Item.GetItemInfo`-Rückgabereihenfolge: itemLevel an 4, minLevel an 5, equipLoc an 9, classID an 12, subclassID an 13, bindType an 14.
- Welche Werte-Funktion hat der Client: `C_Item.GetItemStats` oder nur das globale `GetItemStats`? `Items.lua` nimmt `C_Item.GetItemStats`, sonst das globale (mit `type(...) == "function"` abgesichert). Mit `/dump C_Item.GetItemStats, GetItemStats` prüfen und hier notieren, welche existiert. Hat der Client keine von beiden, erscheinen keine Ausrüstungs-Vorschläge; ein Auslesen der Werte aus Tooltip-Zeilen ist bewusst nicht eingebaut (je nach Sprache zu fehleranfällig).
- `C_Item.GetItemStats` nimmt Link oder ID; Wertnamen `ITEM_MOD_*_SHORT`, `RESISTANCE0_NAME`, `ITEM_MOD_DAMAGE_PER_SECOND_SHORT`. Die Annahmen für Block, Verteidigung und Tempo prüfen.
- `C_TooltipInfo.GetItemByID`: Zeilenform `lines[i].leftText`.
- Locale-Muster an echten Tooltips: Taschenplätze („6 Platz“), Heil- und Manatrank, „Satt“ bei Essen mit Werten. Erscheint eine Tasche nie, das Taschen-Muster prüfen.
- Waffen-Unterklassen-Namen und die Waffenfertigkeiten pro Klasse (aus dem Gedächtnis geschrieben) mit dem Client abgleichen.
- Spezialtaschen: Köcher, Munitionsbeutel und Seelentasche zählen als Verbesserung, wenn keine Tasche dieser Art angelegt ist. `bagFamily` der angelegten Taschen in `bags` prüfen. Ist die Tasche noch nicht geladen, bleibt die Familie leer (nil); solche Taschen zählen nie als kleinste normale Tasche, und Köcher/Seelentaschen werden dann nicht vorgeschlagen. Beim Tauschen einer Tasche und beim Eintreffen der Item-Daten (`GET_ITEM_INFO_RECEIVED`) wird neu erfasst; mit einem frisch gelooteten Köcher prüfen.
- `GetSpecialization` für alle sechs Charaktere prüfen; fehlt die Funktion oder liefert sie nichts, gilt der Talentbaum mit den meisten Punkten (`GetNumTalentTabs`/`GetTalentTabInfo`, Punkte an dritter Stelle). Ohne Punkte bleibt die gespeicherte Spezialisierung leer; für die Gewichte gilt dann die Standard-Spezialisierung der Klasse (z. B. Frost beim Magier).
- Getragene Items werden als Item-Link (`GetInventoryItemLink`) gespeichert, damit Zufallswerte („des Affen“ usw.) mitzählen; alte Daten mit reiner Item-ID werden weiter gelesen. Mit einem getragenen Grün-Item mit Suffix prüfen: Die Verbesserung wird gegen dessen echte Werte gerechnet (nicht gegen 0). Ein belegter Platz mit Wert 0 zeigt den absoluten Gewinn („+3,2“), nur ein wirklich leerer Platz zeigt „neu“. Trägt ein Jäger eine Zweihandwaffe im Hauptfeld, sollen Einhandwaffen und Schilde gegen sie verglichen werden und nicht als „neu“ erscheinen.
- Veraltete Bestände sind überall mit „!“ markiert: in der Statuszeile („Jetzt herstellbar · aus der Post holen!“) und im Item-Tooltip („Im Besitz“: Zahl eines Charakters mit „!“, wenn sein Bank- oder Postanteil älter als 7 Tage oder ohne Zeitstempel ist). Mit einem Charakter prüfen, dessen Bank länger nicht geöffnet wurde.
- Rezepte werden nur aus dem Fenster erfasst, dessen Ereignis kam (`TRADE_SKILL_*` Berufsfenster, `CRAFT_*` Verzauberkunst). Mit Verzauberkunst prüfen: Ein Berufsfenster-Scan darf die gespeicherte Verzauberkunst-Liste nicht leeren.
- „Bestand unklar (Bank/Post nicht erfasst)“ steht hinter einem Material, wenn es nicht reicht und bei einem Charakter Bank oder Post noch nie erfasst wurde. Ist ein Weg über ein Zwischenprodukt bekannt, steht dieser trotzdem da. Nach dem Öffnen von Bank und Briefkasten auf allen Charakteren muss der Hinweis verschwinden oder „Fehlt: …“ erscheinen.
- Mit Nixie erst Verzauberkunst, dann Schneiderei öffnen: Der Hinweis „vor dem Anlegen von Nixie verzaubern lassen: …“ bei anderen Charakteren bleibt samt Verzauberung stehen.
- Zwischenprodukte zeigen den Weg samt Fundort des Rohmaterials („Kupferbarren 4: über Seraphine aus Kupfererz, Otto (Bank) 8“, „!“ bei veraltetem Bestand). Mit einem Charakter prüfen, der Barren herstellen kann, während das Erz bei einem anderen in der Bank liegt.
- Bank: Erfassung beim Öffnen der Bank (`BANKFRAME_OPENED`) und bei Änderungen, nur solange sie offen ist. Der Forever-Client führt die Bank als Fächer `Enum.BagIndex.CharacterBankTab_1` bis `_9` (6 bis 14), Behälter 5 ist die Reagenzientasche (zählt zu den Taschen), −1 ist nicht die Bank. Mit Otto prüfen: Die leere Bank öffnen, die Zeile bekommt bei „Bank“ sofort einen Haken. Etwas einlagern: Der Item-Tooltip zählt es mit. Bankstände aus Versionen vor dieser Korrektur werden einmal verworfen („–“).
- Forever nennt keinen Realm (`GetRealmName()` liefert `""`), Charaktere werden deshalb nur unter dem Vornamen gespeichert. Prüfen: `/run print(GetRealmName(), date("%d.%m. %H:%M", ForeverUIAltsDB.characters[UnitName("player")].scanned.bags))` zeigt nach dem Einloggen die aktuelle Uhrzeit.
- Post: Einen leeren Briefkasten öffnen und zwei Sekunden warten, die Zeile bekommt bei „Post“ einen Haken. Danach einen Brief mit Anhang liegen lassen und den Briefkasten neu öffnen: Der Haken bleibt und der Tooltip zählt den Anhang. Bleibt „!“ oder „–“, am offenen Briefkasten melden, was `/run local n=GetInboxNumItems() print(n,GetInboxItemLink(1,1),GetInboxItem(1,1))` ausgibt.
- Post-Erfassung beim Öffnen und Leeren des Briefkastens.
- Kein Ruckeln beim Plündern mit offener Bank: Taschenänderungen werden auf 0,5 s gebündelt. Dasselbe gilt für `TRADE_SKILL_UPDATE`/`CRAFT_UPDATE` (Berufsfenster); das Öffnen des Fensters scannt sofort.
- Bekannte Schwäche: Der Gleichgewicht-Druide nutzt die Wildheits-Gewichte.
- Angriffskraft: Nennt ein Guide sie nicht, zählt sie halb so viel wie Beweglichkeit (Jäger, Schurke) bzw. Stärke (Krieger, Schamane, Paladin, Druide); bei Jägern zählt Distanzangriffskraft genauso. Prüfen: Liefert `GetItemStats` für „Anlegen: +12 Angriffskraft“ den Schlüssel `ITEM_MOD_ATTACK_POWER_SHORT`? Beispiel Ylva: „Ungleiche Schuhe“ (62 Rüstung, +12 Angriffskraft) dürfen nicht von „Graue Lederstiefel“ (53 Rüstung, +5 Beweglichkeit) verdrängt werden.
- Wertänderungen: Unter jeder Verbesserung steht eine Zeile wie „+3 Bew  -7 Ausd  -5 Rüst  +2 Stä“; zählende Werte grün/rot, nicht zählende grau. Beim Drüberfahren nennt der Tooltip den ersetzten Gegenstand, jeden Wert mit Gewicht („zählt x0,6“ / „zählt nicht“) und die Wertung alt -> neu. Abgleich mit dem Vergleichstooltip des Spiels, z. B. Ylva: Dunkler Lederumhang gegen Umhang des Wachhauptmanns. Unbekannte Werte (z. B. Widerstände) erscheinen mit dem Namen aus dem Client.
- Köcher/Munitionsbeutel: Beide zählen als derselbe Platz. Mit Schusswaffe werden nur Munitionsbeutel vorgeschlagen, mit Bogen/Armbrust nur Köcher, und nur wenn sie mehr Plätze haben als der getragene Köcher oder Beutel. Beispiel Ylva (Schusswaffe, Munitionsbeutel): Der Leichte Lederköcher darf nicht erscheinen.
- Fenster „Herstellung“: An einer freien Stelle ziehen verschiebt es, der Griff unten rechts ändert die Größe (mindestens 520 × 360). Position und Größe bleiben nach `/reload` und Charakterwechsel erhalten (`ForeverUIAltsDB.window`). Prüfen, ob `SetResizeBounds` oder `SetMinResize` greift und die Texte beim Breiterziehen mitwachsen.
- Dopplungen und Filter: Können mehrere Charaktere denselben Gegenstand herstellen (z. B. Gewürztes Wolfsfleisch), erscheint er einmal mit „+N weitere“; der Tooltip nennt die anderen. Je Platz zeigt die Liste höchstens zwei Verbesserungen (beste und beste „Jetzt herstellbar“), bei Taschen je Art (normal, Köcher/Munitionsbeutel, Seelentasche); bei „Bald tragbar“ eine je Platz. Mit einem niedrigen Charakter prüfen, ob die Liste übersichtlich bleibt.
- Elixiere/Fläschchen: Der Wert wird aus dem Tooltip gelesen (Langname aus `CRAFT_STATS` plus erste Zahl der Zeile, z. B. „Erhöht Beweglichkeit um 8“). Angeboten werden sie nur, wenn der Wert für die Spezialisierung mindestens 0,2 zählt; je Wert das Elixier mit der höchsten Gegenstandsstufe. Prüfen: Elixier der Beweglichkeit erscheint bei Ylva, ein Intelligenz-Elixier nie bei einem Krieger. Elixiere mit anderer Wirkung (z. B. „maximale Gesundheit“) werden nicht angeboten.
- Verzauberungs-Hinweis: Bei Verbesserungen, die „Wird beim Anlegen gebunden“ sind, steht in der Statuszeile „vor dem Anlegen von Nixie verzaubern lassen“ (alle anderen Charaktere mit Verzauberkunst). Bei „Beim Aufheben gebunden“ fehlt der Hinweis. Verzauberungen selbst erscheinen nicht in der Liste (Rezepte ohne Gegenstand werden übersprungen). Prüfen, ob `bindType` 2 im Client für „Wird beim Anlegen gebunden“ steht.
- Beste Verzauberung: Beim Öffnen des Verzauberkunst-Fensters speichert das Addon gelernte Verzauberungen ohne Gegenstand (`ForeverUIAltsDB.characters[...].enchants`). Platz kommt aus dem Namen vor „ - “ (z. B. „Brust“, „Armschiene“, „Umhang“), Wert und Menge aus `C_TradeSkillUI.GetRecipeDescription(id, {})` (ohne zweites Argument bricht die Funktion im Client ab). Der Hinweis nennt dann die Verzauberung mit dem höchsten gewichteten Wert, z. B. „vor dem Anlegen von Nixie verzaubern lassen: Umhang - Geringe Beweglichkeit“. Kennt der Verzauberer nichts Passendes für den Platz, entfällt der Hinweis. Effekte ohne eigenes Gewicht werden nach Classic-Regeln umgerechnet: Gesundheit / 10 als Ausdauer, Mana / 15 als Intelligenz, „alle Werte“ als je +1 auf Stärke, Beweglichkeit, Ausdauer, Intelligenz, Willenskraft, zusätzlicher Waffenschaden / Waffentempo als DPS. Das Tempo liest das Addon aus dem Waffen-Tooltip („Tempo 2,90“); fehlt es, zählt Waffenschaden 0. Prüfen: Wie heißen die Beschreibungen im Client wirklich („alle Werte“ oder „alle Attribute“, „Schaden“)? Passt der Wortlaut nicht, fehlt die Verzauberung nur, sie wird nicht falsch bewertet.
- Rüstung allein macht kein Item zur Verbesserung, wenn es andere Werte hat, die für den Empfänger 0 wiegen (Krieger: Stoffarmschiene mit Willenskraft erscheint nicht). Items ganz ohne Werte zählen nach Rüstung. „Bald“ zeigt nur Items, die auf ihrer Stufe eine Verbesserung wären. Mit einem Krieger ohne Armschiene prüfen.
- Fenster „Herstellung“ (`Modules/Crafting/View.lua`, `Manage.lua`; neue Dateien: Client neu starten): Es öffnet über `/fui craft`, per Umschalt-Klick auf den Forever-UI-Minimap-Knopf (unabhängig vom Sammeln der Addon-Knöpfe; ein Klick ohne Umschalt öffnet weiter die Einstellungen, Rechtsklick das Menü; der Tooltip nennt „Umschalt-Klick: Herstellung“) und, wenn „Addon-Symbole in einem Menü sammeln“ aktiv ist, über den Knopf „Herstellung“ oben im Minimap-Menü (das Raster der Addon-Knöpfe darunter bleibt lesbar). Im Spiel prüfen: Umschalt-Klick mit Standardeinstellungen öffnet das Fenster. Bei ausgeschaltetem Komfort-Punkt „Herstellung anzeigen“ passiert nichts und der Menüknopf fehlt.
- Symbole der Erfassungsleiste: Das Häkchen ist eine Textur (`UI-CheckBox-Check`), „!“ und „–“ sind Text, weil die Client-Schrift ✓ vermutlich nicht darstellt. Prüfen, dass alle drei Zustände sichtbar sind und der Tooltip Datum und Hinweis zeigt.
- Item-Tooltips zeigen „Herstellbar von“ und „Im Besitz“ auch bei Gegenständen aus Taschen, Bank und Chat-Links.
- „Für:“ schaltet durch die gespeicherten Charaktere; Einträge mit noch nicht geladenen Items erscheinen nach spätestens einer Sekunde (Hinweis „n Gegenstände werden geladen“ verschwindet).
- Charakterverwaltung (Allgemein → Komfort → „Charakterdaten verwalten“): Löschen entfernt einen Charakter aus Liste, Erfassungsleiste und Tooltips; der aktuelle Charakter hat keinen Löschknopf.

## Talent-Ratgeber: Markierung ohne schwarzes Feld

Der Rahmen um das empfohlene Talent nutzte die Aktionsleisten-Rahmentextur ohne additive Überblendung. Deren schwarzer Hintergrund deckte das Talentsymbol ab, sichtbar als schwarzes Quadrat mit kleinem Goldrahmen (gemeldet bei einer Disziplin-Priesterin auf „Sühne“). Jetzt wird die Textur mit `ADD` gezeichnet und auf den Ring zugeschnitten. Im Client zu prüfen: Talentfenster öffnen, das empfohlene Talent zeigt sein Symbol mit goldenem Rand auf der Buttonkante.

## Talent-Ratgeber: gesperrte Talente

Ist das nächste empfohlene Talent noch gesperrt (Stufe im Baum nicht erreicht oder Pfeil-Voraussetzung fehlt), bekommt es keine goldene Umrandung. Im Fenster „Empfohlene Skillung“ steht es weiter gold, mit dem Zusatz „noch gesperrt: erst freie Punkte im Baum verteilen“. Gelesen werden `isAvailable` und `meetsEdgeRequirements` aus `C_Traits.GetNodeInfo`. Fehlen die Felder oder sind sie geheim, gilt das Talent als unbekannt und wird wie bisher umrandet.

Im Client zu prüfen, ob die Felder geliefert werden (Ausgabe: drei Zahlen, frei / gesperrt / unbekannt; die Zeile passt in die 255 Zeichen des Chats):

`/run C,c=C_Traits,C_ClassTalents.GetActiveConfigID() a={0,0,0} for _,i in ipairs(C.GetTreeNodes(C.GetConfigInfo(c).treeIDs[1])) do v=C.GetNodeInfo(c,i).isAvailable k=v and 1 or v==false and 2 or 3 a[k]=a[k]+1 end print(unpack(a))`

Danach mit einem Priester mit 2/2 Zauberstab-Spezialisierung das Talentfenster öffnen: Sühne ist nicht umrandet, das Fenster zeigt den Hinweis.

## Unterbrechungen bei Paladin und Hexer

Paladine bekommen „Hammer der Gerechtigkeit“ als Schnellzauber auf das aktuelle Ziel, Hexer „Zaubersperre“ des Teufelsjägers. Beide bekommen denselben Unterbrechungs-Hinweis wie Gegenzauber oder Tritt. Zaubersperre wird im Begleiter-Zauberbuch gesucht (`C_SpellBook.IsSpellKnown(id, Enum.SpellBookSpellBank.Pet)`, sonst `IsSpellKnown(id, true)`).

Im Client zu prüfen:
- Paladin ab Stufe 8: Der Knopf erscheint unter „Schnellzauber“, ein Klick betäubt das Ziel.
- Hexer mit Teufelsjäger, der Zaubersperre kann: Der Knopf erscheint und der Teufelsjäger unterbricht das Ziel. Mit einem anderen Dämon verschwindet der Knopf nach dem Wechsel. Falls nicht: `/run print(C_SpellBook.IsSpellKnown(19244, Enum.SpellBookSpellBank.Pet), IsSpellKnown(19244, true))` posten.

## Talent-Ratgeber: freies Ersatz-Talent

Ist das nächste empfohlene Talent gesperrt, bekommt jetzt das erste unfertige Talent aus der Liste den goldenen Rahmen, das der Client als frei meldet (`isAvailable` bzw. `meetsEdgeRequirements` sind `true`). Im Fenster „Empfohlene Skillung“ steht es gold mit „jetzt frei: hier Punkte verteilen, um das nächste freizuschalten“. Das gesperrte Talent bleibt gold mit „noch gesperrt“. Ist kein empfohlenes Talent sicher frei, bleibt der Rahmen aus wie bisher.

Gemeldet bei Seraphine (Paladin, Stufe 13, Segnung 5/5): Kein Rahmen, weil das nächste Talent gesperrt war und nur „Göttliche Stärke“ frei war. Im Client zu prüfen: Talentfenster öffnen, „Göttliche Stärke“ hat den goldenen Rahmen.

## Talent-Ratgeber: auffälligerer Rahmen

Der goldene Ring um das empfohlene Talent war zu unauffällig. Er sitzt jetzt etwas außerhalb des Talentknopfs, ist dicker und pulsiert (Alpha 1 → 0,35, 0,6 s, hin und her). Ring-Position und Animation sind optional: Fehlt `SetPoint` oder `CreateAnimationGroup`, bleibt der bisherige Ring. Im Client zu prüfen: Talentfenster öffnen, der Ring liegt um den Knopf herum, deckt das Symbol nicht ab und pulsiert.

## Talent-Ratgeber: Listen pro Spezialisierung

Alle 27 Spezialisierungen haben eine eigene Reihenfolge mit der vollen Punktzahl je Talent. Quelle: talentsforever.com, „<Klasse>/leveling“ (CC BY 4.0), häufigste Reihenfolge je Stufenbereich, gezählt am 5. November 2026. Eigene Änderungen stehen im Kopf von `M.SpecOrder` in `Modules/Talents/Model.lua`. Endet die Einigkeit der Quellen vor Stufe 60 (Treffsicherheit, Heilig-Priester, Frost, Feuer, Waffen, Schutz-Krieger, alle Schurken, Gleichgewicht), steht am Ende der Liste ein Hinweis.

`tests/talent_trees.lua` enthält die Talentbäume aus Wowheads Forever-Talentrechner (25.12.2026). Der Test lernt jede Liste Punkt für Punkt und prüft Höchstrang, nötige Punkte im Baum, Pfeil-Voraussetzungen, höchstens 51 Punkte und die deutschen Namen.

Die Spezialisierung kommt aus `GetSpecialization()` (Reihenfolge wie im Talentfenster). Fehlt sie, gilt die Liste, von deren ersten 20 Punkten am meisten gelernt ist, ohne Punkte die Standard-Spezialisierung (`M.DefaultSpec`).

Im Spiel zu prüfen (nach `/reload`):
- `/run print(GetSpecialization())`, dann Klasseneinstellungen → „Empfohlene Skillung“: Die Überschrift nennt die richtige Spezialisierung.
- Jede Zeile zeigt Stufe, Talent und Punkte (z. B. „10–14 Tödliche Aspekte 5/5“). Nichts ist abgeschnitten, auch nicht die Hinweise „noch gesperrt“ und „jetzt frei“ unter der Zeile.
- Bei Frost steht unten „Ab Stufe 41 nennen die Quellen keine einheitliche Reihenfolge.“
- „Verbrennung“ heißen beim Magier auf Deutsch zwei Talente. Sind beide sichtbar, wird keines umrandet.

## Spickzettel

Neue Dateien unter `Modules/CheatSheet/`: Der Client braucht einen Neustart, `/reload` reicht nicht. Offline geprüft sind Reihenfolge, Filter nach gelernten Zaubern, „Bald“, „Neu“, wann die Karte erscheint und die Zuordnung von Leistenplatz zu Taste.

Im Spiel zu prüfen:
- Nach dem ersten Einloggen erscheint die Karte nach etwa drei Sekunden. Steht dort „Der Client gibt dein Zauberbuch gerade nicht preis“ oder erscheint sie nie: `/run print(C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and C_SpellBook.GetNumSpellBookSkillLines(), Enum.SpellBookItemType and Enum.SpellBookItemType.Spell)`.
- Tasten: Je ein Zauber auf der Hauptleiste, einer Zusatzleiste und in einem Makro muss die richtige Taste zeigen (`GetActionInfo`, `GetBindingKey`, `GetMacroSpell`). „?“ bedeutet, dass ein Leistenplatz nicht lesbar war. Bei Kriegern und Druiden Zauber auf Haltungs- und Gestaltleisten prüfen (Plätze 73 bis 120).
- Zaubernamen erscheinen auf Deutsch und passen zum Zauberbuch. Fehlt ein gelernter Zauber in der Reihenfolge, stimmt sein Name nicht mit dem der hinterlegten ID überein (`Modules/CheatSheet/Data.lua`).
- Steht oben „Diese Zaubernummern kennt der Client nicht: …“, die Nummern bitte melden. Alle hinterlegten Nummern wurden am 25.12.2026 mit Wowheads Forever-Datenbank abgeglichen.
- Jägerin: Unter „Vorher“ steht „Aspekt des Falken“, unter „Ein Gegner“ endet die Reihenfolge mit „Arkaner Schuss – wenn zwei Falken aktiv sind“ (ohne das Falken-Talent „bei viel Mana“). Automatischer Schuss, Raptorstoß, Einschüchterung und Schnellfeuer stehen darunter bei „Bei Gelegenheit“, die schmale Leiste zeigt sie nicht.
- Andere Klassen: Automatischer Angriff, Exorzismus, Aderlass und Ähnliches stehen ohne Nummer unter „Bei Gelegenheit“. Paladin (Vergeltung) beginnt mit dem Siegel des Kreuzfahrers und richtet es; Diszi-Priesterin wirkt „Göttliche Pein“, solange der Gegner anläuft; Druiden sehen vor der Katzengestalt die Bärenzauber nummeriert, danach die Katzenzauber.
- Gelernte Talentzauber (z. B. Falken beschwören, Sturmschlag) stehen im Zauberbuch und damit in der Reihenfolge.
- Spezialisierung: Otto (unter Stufe 10) sieht den Hinweis „Noch keine Spezialisierung“.
- Esc und Kampfbeginn schließen die Karte. Einloggen oder `/reload` im Kampf öffnet sie nicht.
- Ein neu gelernter Zauber ist beim nächsten Einloggen gold, danach nicht mehr.
- Schmale Leiste einschalten, mit Alt (Option am Mac) verschieben, Abklingzeiten und Tasten prüfen; sie bleibt im Kampf sichtbar.
- Priesterin und Paladin: „Heilen in der Gruppe“ nennt Zauber, Klick und Taste der Heilplätze.
- Texte sind nicht abgeschnitten; die Karte passt auf den Bildschirm.

## „Wo war ich?“

Neue Dateien unter `Modules/Journey/` und neue Speichervariable `ForeverUIJourneyDB`: Der Client braucht einen Neustart. Offline geprüft sind Reihenfolge der Quests, unvollständiges Questlog, Gasthaus und Flug, Notizfeld und wann welche Karte erscheint.

Im Spiel zu prüfen:
- `/fui help`: Oben steht „Wo war ich?“. Die Zahlen offener und fertiger Quests stimmen mit dem Questlog überein, auch mit eingeklappten Überschriften. Steht dort dauerhaft „gerade nicht lesbar“: `/run local q=C_QuestLog print(q.GetNumQuestLogEntries()) for i=1,3 do local n=q.GetInfo(i) print(n and n.title,n and n.isHeader) end`
- Ein Questziel voranbringen: Die Quest steht danach unter „Zuletzt an“ mit dem richtigen Zählerstand auf Deutsch. Direkt nach dem Update ist diese Zeile leer.
- „Unterwegs“ nennt nach Ruhestein, Flug und Ausloggen im Gasthaus weiter das Gebiet, in dem du gespielt hast.
- Notiz tippen: Enter und ein Schließen der Karte speichern, Esc verwirft die Änderung, „Erledigt“ löscht. `/fui note Stoff farmen` speichert ohne Karte.
- Mit Notiz ausloggen und wieder einloggen: Nach etwa drei Sekunden erscheint nur „Wo war ich?“. „Zauber zeigen“ öffnet die ganze Karte. Bei `/reload` und im Kampf erscheint nichts.
- Lange Questnamen und Ziele laufen nicht ineinander; die Karte passt auf den Bildschirm.

Übersicht (`/fui chars`, `/reload` reicht):
- Unter jedem Charakter stehen Notiz (gold), letztes Gebiet und Zahl der fertigen Quests. Charaktere, die seit dem Update nicht eingeloggt waren, zeigen noch nichts.
- Rechtsklick auf eine Zeile öffnet das Notizfeld an dieser Stelle; ein Klick hinein setzt den Cursor und öffnet nicht die Herstellung. Enter speichert, Esc verwirft.
- Notiz für einen anderen Charakter schreiben und umloggen: Dort erscheint „Wo war ich?“ mit der Notiz.
- Der Tooltip nennt „Zuletzt an“ und „Fertig“. Lange Notizen brechen um, ohne in die nächste Zeile zu laufen.

## Gleiche Taste, gleiche Aufgabe

Neue Datei `Core/SharedKeys.lua` und neue Speichervariable `ForeverUISharedKeysDB`: Der Client braucht einen Neustart. Offline geprüft sind Zauberwahl je Klasse, Vorrang der eigenen Taste, Konflikte und das Verhalten im Kampf.

Im Spiel zu prüfen:
- „Unterbrechen“ auf einem Charakter belegen, umloggen: Die Taste steht dort schon und löst den passenden Zauber aus, auch bei ausgeblendeter Klassenanzeige.
- Krieger: In der Berserkerhaltung kommt Zuschlagen, sonst Schildhieb (`[stance:3]`).
- Hexer: Mit Teufelsjäger heißt die Aufgabe „Zaubersperre“, ohne ihn „nicht gelernt“; nach dem Beschwören ändert sich das ohne `/reload` (`UNIT_PET`).
- „Schutz auf mich“ und „Stärkung wirken“ wirken auf dich, ohne dein Ziel zu wechseln. „Stärkung wirken“ bevorzugt die freundliche Einheit unter der Maus, dann ein freundliches Ziel.
- Bestehende eigene Tasten wirken unverändert.
- Eine gemeinsame Taste, die WoW schon nutzt, wird abgelehnt.
- Druide: Haltung oder Gestalt 1 bis 3 ist Bär, Katze, Reisegestalt.

## Aktive Totems verschieben

Die Anzeige „Aktive Totems“ hing fest über den Klassengruppen. Sie hat jetzt links denselben Griff wie die anderen Gruppen und merkt sich ihre Position je Charakter und im Profil. Offline geprüft sind Ziehen, Sperre, Speichern und das Verschieben aller Gruppen mit Umschalt.

Im Spiel zu prüfen (Schamane, `/reload` reicht):
- Positionen entsperren, am Griff mit Alt (Option am Mac) ziehen: Nur „Aktive Totems“ bewegt sich, der Platz bleibt nach `/reload` erhalten.
- Umschalt + Alt (Option) verschiebt alle Klassengruppen zusammen.
- „Positionen zurücksetzen“ stellt sie wieder über die Totem-Gruppe.

## Alle Stärkungen im Spielerrahmen

Der Rahmen zeigte nur eine Reihe mit acht Symbolen, weitere waren nur mit dem Mausrad erreichbar. Beide Boxen bekommen jetzt so viele Reihen, wie Auren aktiv sind (höchstens fünf). Offline geprüft sind Zählung, Rahmenhöhe, geheime Werte und das Verhalten im Kampf.

Im Spiel zu prüfen (`/reload` reicht):
- Mit mehr als acht Stärkungen erscheinen alle Symbole, auch wenn die Blizzard-Leiste ausgeblendet ist. Fällt die Zahl auf acht, verschwindet die zweite Reihe.
- Der Klickbereich neben dem Porträt und angedockte Klassengruppen folgen dem Rahmen.
- Im Kampf ändert sich die Größe nicht und es gibt keine Meldung über eine blockierte Aktion; nach dem Kampf passt sie wieder.
- Steht der Rahmen unten am Bildschirmrand, bleibt er vollständig sichtbar.

## Eckige Minikarte

Neue Datei: **Client komplett neu starten**, `/reload` reicht nicht. Die Frame-Namen stammen aus Blizzards veröffentlichtem Forever-Quelltext. Offline geprüft sind Anordnung, Ausblenden, Zurücksetzen und das Warten auf das Kampfende gegen nachgebaute Rahmen, nicht das Bild im Client.

- Die Karte ist bis in die Ecken gefüllt und hat den Goldrahmen; der runde Blizzard-Ring ist weg. Auch nach einem Zonenwechsel und in einem Gebäude.
- Maus auf die Karte: Gebietsleiste, Verfolgung, Kalender, Addon-Liste und der Forever-UI-Knopf blenden ein. Maus weg: sie blenden aus, Post-Symbol und Uhr bleiben. Ist ein Menü offen (Verfolgung, Addon-Symbole), bleibt alles sichtbar.
- Regler auf 30 % und auf 0 %: Verblassen auch der Spielerpfeil und die Punkte auf der Karte oder nur der Untergrund?
- Bearbeitungsmodus: Größe auf 70 % und 150 % stellen, Karte verschieben, „Kopfzeile darunter“ umschalten. Leiste und Rahmen passen weiter.
- „Minikarte drehen“ ein- und ausschalten: Die Karte bleibt eckig.
- Schalter aus: Die Karte sieht wieder aus wie von Blizzard, auch nach einer Größenänderung im Bearbeitungsmodus.
- Im Kampf ein- und ausblenden und die Größe ändern: keine Meldung über eine blockierte Aktion.
- Ein Klick in die Ecken setzt keinen Ping; Blizzard prüft dort weiter den Kreis.
