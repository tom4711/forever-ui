# Flugzeit in der Forever-UI-XP-Leiste

## Absicht

Während einer Flugroute soll die XP-Leiste dezent zeigen, wie lange der Flug schon läuft und, sobald ForeverUI die Route kennt, wie lang sie voraussichtlich insgesamt dauert. Die Anzeige ergänzt die XP-Werte, verändert aber keine XP- oder Sitzungsauswertung.

## Ansätze

1. **Laufzeit-Anbindung an ForeverXPBar.** Weniger Code und sofortige Schätzungen, solange das andere Addon und sein Timing-Modul aktiv sind; das wäre eine laufende Addon-Abhängigkeit.
2. **Einmaliger optionaler Import plus eigene Schätzung — gewählt.** Wenn `ForeverXPBarDB.flightRouteDurations` beim Start vorliegt, kopiert ForeverUI die Zeitwerte einmal in die eigenen per-Charakter-Daten. Danach fragt es ForeverXPBar nicht mehr ab. Ohne importierte Zeit schätzt ForeverUI die Routenlänge aus den Taxikarten-Knoten und verbessert den eigenen Sekunden-pro-Strecke-Wert anhand abgeschlossener Flüge.
3. **Nur Flugzeit ohne Gesamtzeit.** Einfacher und unabhängig, zeigt aber keinen Routenfortschritt.

## Darstellung und Verhalten

- Während `UnitOnTaxi("player")` wahr ist, erscheint unter dem XP-Balken eine schmale türkise Fortschrittslinie mit einer kompakten Zeitangabe.
- Die Route wird über Start- und Zielknoten identifiziert. Eine abgeschlossene Fahrt aktualisiert die persönliche Zeit dieser Route; unplausible Dauern werden verworfen.
- Falls ForeverXPBar beim ersten Laden Routenzeiten bereitstellt, werden gültige Werte einmalig übernommen und danach ausschließlich von ForeverUI verwendet.
- Unbekannte Routen werden aus der Länge ihrer Taxikarten-Hops und einem Startwert für Sekunden pro Kartenstrecke geschätzt. Abgeschlossene Flüge verbessern diesen Startwert und die jeweilige Routenzeit.
- Bei verfügbarer importierter oder eigener Routenschätzung zeigt der Text verstrichene Zeit und geschätzte Gesamtdauer; die Füllung entspricht `elapsed / estimate` und wird bei 100 % begrenzt.
- Ist auch die Streckengeometrie nicht lesbar, bleibt nur die verstrichene Flugzeit sichtbar. Es wird keine erfundene Gesamtdauer angezeigt.
- Nach der Landung verschwindet die Anzeige. Sie wird einmal pro Sekunde aktualisiert und nutzt `GetTime()` für die laufende Messung.
- Flugrouten-Daten werden in den SavedVariables des Charakters gespeichert. Es gibt keine neue Einstellung und keine Abhängigkeit von ForeverXPBar.

## Grenzen

- Neue Routen starten mit einer groben Geometrieschätzung; ihre persönliche Routendauer wird nach abgeschlossenen Flügen genauer.
- Die XP-Sitzungszeit, XP/h, Level-Prognose und XP-Segmente bleiben unverändert.
- ForeverUI nutzt Spielinformationen für Taxiknoten und kann die SavedVariables-Zeitwerte des installierten ForeverXPBar einmalig migrieren. Es kopiert weder ForeverXPBar-Code noch dessen Repository-Inhalte.

## Implementierungsumfang

Änderungen betreffen XP-Modell/Controller, die XP-Ansicht, Einstellungen-Normalisierung, Lokalisierung, Offline-Tests und Prüfdokumentation. Tests decken Routenschätzung, Import-Normalisierung, Taxi-Erkennung, fehlende Streckendaten, Fortschrittsbegrenzung und das Ausblenden nach der Landung ab. Ein echter Forever-Client-Flug bleibt als Abnahme nötig.
