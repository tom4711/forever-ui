# Paladin- und Hexer-Controls

## Ziel

ForeverUI ergänzt die bestehende Hunter-Ansicht um passende Paladin- und Hexer-Controls im gleichen Petrol-Gold-Stil. Auf jedem Charakter wird anhand der aktiven Klasse automatisch das richtige Klassen-Control aktiviert. Sichtbarkeit und Position bleiben pro Charakter einstellbar.

## Bestätigter Umfang

- Die aktive Klasse wird mit `UnitClass("player")` erkannt. Das Paladin-Control lädt nur für `PALADIN`, das Hexer-Control nur für `WARLOCK`. Die vorhandenen Hunter-Einstellungen bleiben erhalten.
- Die Module sind für passende neue Charaktere standardmäßig eingeschaltet. Ihre Checkboxen in den Settings können sie je Charakter ausblenden.
- Paladin: gelernte Auren und Segen werden als manuell anklickbare Spell-Buttons angeboten; die aktive Aura wird markiert.
- Paladin: ein Ausrüstungsbutton wechselt zwischen einem ausgewählten Schild-Set und einem ausgewählten Zweihand-Set aus dem WoW-Equipment-Manager. Das Control erkennt den Schildzustand und bietet das andere Set an. Der Wechsel erfolgt nur nach einem Klick.
- Hexer: Anzeige des aktiven Dämonenstatus und der getragenen Seelensplitter; gelernte Dämonen-Beschwörungen erscheinen als manuelle Spell-Buttons.
- Die Anzeigen nutzen das bestehende ForeverUI-Layout, sichere Klickbuttons, klassenbezogene Positionen und deutsche/englische Beschriftungen.
- Die Vorschau zeigt das Control der aktiven Klasse mit Beispieldaten; Vorschauschaltflächen führen keine Zauber- oder Ausrüstungsaktionen aus.

## Ansätze

1. **Automatische Klassenwahl mit manueller Sichtbarkeit pro Charakter (gewählt):** Der passende Control erscheint von selbst; der Nutzer kann es in den Settings abschalten. Das folgt der bestehenden Hunter-Erkennung.
2. **Alle Klassen-Controls standardmäßig aus:** Jede Klasse müsste erst manuell aktiviert werden und die Klassenwahl würde nur beeinflussen, welche Controls verfügbar sind.
3. **Automatische Aktionen:** Ausrüstungs- oder Zauberaktionen würden ohne Klick ausgelöst. Dieser Ansatz wird ausgeschlossen; Aktionen bleiben an bewusste Klicks gebunden.

## Paladin-Ausrüstungswechsel

Die beiden WoW-Equipment-Sets werden in den ForeverUI-Settings ausgewählt. Eine fehlende oder nicht mehr vorhandene Set-Auswahl blendet den Wechselbutton aus und führt keinen Ausrüstungswechsel aus. Das Button-Makro wird außerhalb des Kampfes konfiguriert; beim Klick nutzt es den nativen konditionalen `/equipset`-Wechsel anhand des Schildzustands. Die tatsächliche Secure-Button- und Kampfinteraktion muss im Forever-Client geprüft werden.

## Grenzen und Abnahme

- Kein Zauber und kein Ausrüstungswechsel wird automatisch ausgelöst.
- Spell-Buttons erscheinen nur für gelernte Zauber. Nicht lesbare Zustände werden als unbekannt dargestellt.
- Der Hexer-Umfang der ersten Version beschränkt sich auf Dämonenstatus, Seelensplitter und Beschwörungszauber. Weitere Pet-Kommandos können später ergänzt werden.
- Im Forever-Client sind Klassenfilter, gelernte Zauber, Aura-Markierung, Seelensplitterzählung und beide Ausrüstungs-Sets zu prüfen, einschließlich Klickverhalten im Kampf und außerhalb.

## Referenz

Der Forever-Client unterstützt konditionale Equipment-Set-Makros wie `/equipset [noequipped:shield] Shield-Set; DPS-Set`; siehe [WeaponSetsForever](https://github.com/jbedworth/WeaponSetsForever).
