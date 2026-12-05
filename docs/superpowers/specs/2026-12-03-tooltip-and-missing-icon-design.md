# Forever UI – Tooltip und leere Zaubergrafik

Stand: 3. Dezember 2026. Thomas hat diesen Umfang bestätigt.

## Ziel

Ein offener Tooltip der Gruppenkarte übernimmt einen neuen Namen eines fehlenden Buffs, auch wenn das Icon sichtbar bleibt. Fehlt die Grafik eines Klassenknopfs, einer Gruppen- oder Zielaura, eines fehlenden Gruppenbuffs oder eines Gruppen- oder Zielzaubers, bleibt die Fläche leer. Porträts behalten das Fragezeichen `134400`.

## Leere Grafik

`Theme.icons.xp` bleibt `134400`. `Widgets.lua` bleibt: `SetTexture` bekommt `texture or fallbackIcon`, und `nil` räumt die Textur ab.

Diese Aufrufe geben kein Fragezeichen mehr weiter:

- `CreateClassAction` in `ClassSupport.lua`, `Paladin/View.lua` und `Warlock/View.lua` bekommt `nil` als Ersatz. Der Parameter bleibt.
- Priester-Icons, Spieler-Buffs und Totems lassen das angehängte `or T.icons.xp` weg.
- Gruppen-Auren geben `nil` an `setDisplay`. `spellTexture` gibt nur die API-Rückgabe zurück. Ein fehlender Buff setzt diese Rückgabe, auch wenn sie `nil` ist, und bleibt sichtbar.
- Die Gruppen-Zauberleiste gibt `nil` an `setDisplay` statt `134400`.
- Ziel-Auren und der Zielzauber geben `nil` an `setValue`.

Eine vorhandene Grafik wird weiter gesetzt. Schlägt `SetTexture` bei einem unlesbaren Wert fehl, räumt der bestehende `pcall` die Textur mit dem neuen Ersatz `nil` ab.

Das lebende Spielerporträt ohne `SetPortraitTexture` und ohne eigene Grafik bleibt `T.icons.xp`. Die Spielervorschau bleibt beim Jäger-Icon. Das Zielporträt ohne `SetPortraitTexture` bleibt `unknownIcon`.

Die Spieler-Zauberleiste mit `136243`, die Jäger-Icons und `Theme.lua` bleiben unangetastet.

## Tooltip

Nur `showMissingBuffs` ändert sich. Der neue Name ist `entry.spellName` oder `false`. `spellName` liefert weiterhin nur eine nichtleere Zeichenkette oder `nil`. Vor dem Speichern gilt die Karte als geändert, wenn dieser Name vom gespeicherten abweicht oder die Sichtbarkeit wechselt. Ist `GameTooltip` dann Eigentümer des Kartenknopfs, baut `showUnitTooltip` ihn neu auf.

Ein reiner Bildwechsel ohne neuen Namen baut ihn nicht neu. Der erste Aufbau darf die Karte als geändert markieren, weil der gespeicherte Name anfangs leer ist. Ohne offenen Tooltip passiert dabei nichts. Geheime API-Werte werden nicht verglichen. `spellName` wird nicht gehärtet.

## Tests

Die Offline-Tests prüfen:

- Ein Gruppenzauber ohne Icon speichert `nil`, nicht `134400`.
- Ist der Tooltip der Gruppenkarte offen und der Name eines fehlenden Buffs ändert sich, zeigt er den neuen Namen und nicht den alten. Das Icon bleibt sichtbar. Ein zweites Update mit demselben Namen baut den Tooltip nicht neu auf.
- Ein fehlender Buff ohne Grafik bleibt sichtbar, seine Textur ist `nil`, und sein Name steht im Tooltip.
- Ein Klassenknopf, eine Ziel-Aura und ein Zielzauber ohne Grafik speichern `nil`.
- Das lebende Spielerporträt ohne `SetPortraitTexture` und ohne eigene Grafik speichert `134400`. Die Spielervorschau speichert das Jäger-Icon. Das Zielporträt ohne `SetPortraitTexture` speichert `134400`.

## Bewusst draußen

Gruppenbedrohung, Begleiter der Gruppenmitglieder und eigene Schlachtzugsrahmen bleiben eigene Schritte. Andere Tooltips bleiben, wie sie sind. Die Abfrage in `spellName` bleibt.
