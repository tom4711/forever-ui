# Forever UI – Begleiter auf der Gruppenkarte

Stand: 4. Dezember 2026. Thomas hat diesen Umfang bestätigt.

## Ziel

Unter der Karte eines Gruppenmitglieds steht die Zeile seines Begleiters, solange einer da ist. Die Mitgliedskarte selbst ändert ihre Größe nicht. Die Karten darunter rücken nur um diese Zeile. Der eigene Begleiter bleibt am Spielerrahmen. Im Schlachtzug bleiben die Gruppenkarten aus, wie bisher.

## Zeile

Die Einheiten sind `partypet1` bis `partypet4` für `party1` bis `party4`.

Die Zeile ist ein eigener sicherer Knopf auf demselben Halter wie die Mitgliedskarte, direkt darunter. Sie ist 18 Pixel hoch. Links steht der Name, rechts ein Lebensbalken in dem Grün der Mitgliedskarte. Kein Porträt, keine Energie, keine Zahl, keine Auren und keine Bedrohung.

Ein Linksklick wählt diesen Begleiter als Ziel. Es wird keine Menüfunktion übergeben, ein Rechtsklick öffnet kein Einheitenmenü.

Die Zeile ist sichtbar, wenn der Begleiter existiert und der Schalter an ist. Ein toter Begleiter existiert weiter: die Zeile bleibt, der Name bleibt, der Balken ist leer. Ohne Begleiter ist die Zeile versteckt, und die nächste Karte rückt nicht nach unten.

Ein geheimer Lebenswert wird nicht verglichen. Der Balken benutzt denselben geschützten Schreibweg wie das Leben der Mitgliedskarte. Schlägt der fehl, bleibt der Balken leer.

`RegisterUnitWatch` wird für den Begleiterknopf nicht verwendet. Ein sicherer Treiber soll ihn im Kampf nicht über die nächste Karte legen.

## Kampf

Einblenden, Ausblenden, Größe und Position von Zeile und Halter laufen nur außerhalb des Kampfes. Name und Leben werden im Kampf weiter gesetzt. Ein Linksklick auf eine schon sichtbare Zeile wählt den Begleiter auch im Kampf.

Erscheint der Begleiter im Kampf, bleibt die Zeile versteckt, bis der Kampf endet. Danach wird sie eingeblendet, und die Karten darunter rücken nach.

Verschwindet er im Kampf, behält die Zeile ihren Platz bis zum Kampfende. Der Name wird geleert, der Balken wird leer. Nach dem Kampf verschwindet die Zeile, und die Karten schließen auf.

## Schalter

`party.showPets` ist standardmäßig an, liegt im Gruppenprofil und hat den Schalter „Gruppenbegleiter einblenden“, „Show party pets“, direkt nach dem Schalter für die Gruppenbedrohung. Aus blendet jede Zeile aus, auch die Vorschau, und die Karten darunter rücken nicht um diese Zeile. Der Schalter speichert den Wert sofort. Läuft der Kampf, wartet das Ein- und Ausblenden bis zum Kampfende.

## Vorschau

Die zweite Vorschaukarte zeigt bei eingeschaltetem Schalter ein Beispiel: der Name ist `Wolf`, der Balken steht auf 60 Prozent. Aus blendet dieses Beispiel aus. Die Vorschau verwendet keinen sicheren Knopf.

## Ereignisse

`UNIT_PET` für `party1` bis `party4` aktualisiert die Zeile dieses Mitglieds. Außerhalb des Kampfes rückt das Layout danach neu.

`UNIT_HEALTH`, `UNIT_MAXHEALTH` und `UNIT_NAME_UPDATE` für `partypet1` bis `partypet4` aktualisieren diese Zeile. Sie müssen die Mitgliedskarte nicht neu zeichnen.

`PLAYER_REGEN_ENABLED` rückt das Layout neu, wie die Zauberzeile. Ein Begleiter, der im Kampf erschienen oder verschwunden ist, wird dann übernommen.

## Tests

Die Offline-Tests prüfen:

- Ein vorhandener Begleiter zeigt unter `party1` den Namen und einen Lebensbalken. Die Höhe des Mitgliedsknopfs bleibt. Die nächste Karte steht 18 Pixel tiefer.
- Ohne Begleiter ist die Zeile versteckt, und die nächste Karte bleibt stehen.
- Ein toter Begleiter bleibt sichtbar, der Balken steht auf 0.
- Der Knopf hat die Einheit `partypet1`, der Linksklick wählt das Ziel, und es ist keine Menüfunktion gesetzt.
- `party.showPets` ist standardmäßig an. Ein gespeichertes `false` bleibt `false`. Das Profilfeld ist `true`.
- Aus blendet die Zeile und das Vorschau-Beispiel aus.
- Die zweite Vorschaukarte zeigt `Wolf` und einen Balken auf 60 Prozent.
- Während `InCombatLockdown` wahr ist, blendet ein neu vorhandener Begleiter die Zeile nicht ein und vergrößert den Halter nicht. Ein Lebensupdate auf einer schon sichtbaren Zeile ändert den Balken.
- Nach Kampfende ist der neue Begleiter sichtbar.

## Bewusst draußen

Der eigene Begleiter, Begleiterenergie, Begleiterauren, Begleiterbedrohung, Zufriedenheit und ein Rechtsklickmenü bleiben draußen. Begleiter im Schlachtzug und eigene Schlachtzugsrahmen bleiben draußen. Zielbalken, die Bedrohungszahl der Mitgliedskarte, Zauberzeilen und fehlende Buffs bleiben, wie sie sind.
