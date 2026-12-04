# Forever UI – Bedrohung auf der Gruppenkarte

Stand: 3. Dezember 2026. Thomas hat diesen Umfang bestätigt.

## Ziel

Jede Gruppenkarte zeigt die Bedrohung dieses Mitglieds gegen das aktuelle Ziel als Prozentzahl neben der Rolle. Die Karte ändert ihre Größe nicht. Der Balken am Ziel bleibt, wie er ist.

## Abfrage

`TargetModel.UnitThreat(unit)` ist neu. `TargetModel.Threat` bleibt für den Spieler und prüft weiterhin die Spezialisierung. `UnitThreat` übernimmt die bestehende Kampfprüfung: der Spieler ist im Kampf, das Ziel ist angreifbar, kein Spieler und nicht tot. Sonst ist das Ergebnis `nil`.

Die Rolle ist nur `UnitGroupRolesAssigned` dieser Einheit. Die Spezialisierung des Spielers gilt für Gruppenmitglieder nicht.

Der Zustand folgt der bestehenden Leiter:

- Aggro und Tankrolle: `tanking`.
- Aggro ohne Tankrolle, verlorene Aggro einer Tankrolle, oder mindestens 90%: `warning`.
- Mindestens 75% oder Bedrohungsstufe 1: `attention`.
- Sonst `normal`.

Eine negative Prozentzahl wird wie am Ziel aus dem Feld genommen. Das Ergebnis bleibt, wenn Aggro oder eine andere vorhandene Zahl bekannt ist. Fehlen Aggro und eine vorhandene Zahl, ist das Ergebnis `nil`. Eine lesbare `0` bleibt eine Zahl. Ein geheimer Wert wird nicht verglichen. Ist er vorhanden, bleibt er im Feld `percent`, der Zustand ist `normal`, und `tanking` bleibt leer, solange die Aggro selbst nicht lesbar ist.

## Anzeige

Die Zahl ist eine Schrift auf der Karte, rechts an die Rolle geheftet, vier Pixel links davon. Eine Aktualisierung setzt nur Text, Farbe und Sichtbarkeit. Sie verschiebt weder die Karte noch die Rolle.

Die Farbe ist Petrol für `normal`, Gold für `attention`, Grün für `tanking` und das Rot des Zielbalkens `{0.80, 0.30, 0.25, 1}` für `warning`. Der Text ist die gerundete Prozentzahl mit Prozentzeichen, auch bei Aggro. „Aggro bei dir“ bleibt der Satz auf dem Ziel. Eine vorhandene, nicht numerische Zahl wird mit dem bestehenden geschützten Schreibversuch gezeigt. Schlägt der fehl, steht dort `–`.

`party.showThreat` ist standardmäßig an, liegt im Gruppenprofil und hat den Schalter „Gruppenbedrohung einblenden“, „Show party threat“, direkt nach dem Schalter für Gruppenzauber. Aus schaltet die Zahl auf allen Karten ab, auch in der Vorschau. Die Vorschau zeigt auf der zweiten Karte `92%` in der Warnfarbe.

`UNIT_THREAT_LIST_UPDATE` und `UNIT_THREAT_SITUATION_UPDATE` werden registriert. Beide zeichnen alle vier Karten neu, auch wenn die Einheit im Ereignis `target` ist. Zielwechsel und Kampfbeginn tun dasselbe.

## Tests

Die Offline-Tests prüfen:

- `UnitThreat` ist `nil`, wenn der Spieler nicht kämpft, das Ziel freundlich ist, ein Spieler ist oder tot ist.
- `party1` mit 93,4% und der Rolle Schaden ist `warning` und hat keine Aggro. Dieselbe Aggro mit der Rolle Tank ist `tanking`. Aggro mit der Rolle Heiler ist `warning`. Eine Tankrolle ohne Aggro bei 26% ist `warning`. 75% ist `attention`. 26% bei Stufe 0 ist `normal`. Eine lesbare 0 bleibt 0.
- Eine negative Zahl liefert keine Prozent. Ein geheimer Wert bleibt im Feld `percent`, wirft nicht und setzt den Zustand auf `normal`.
- Die Gruppenkarte zeigt für `party1` den Text `93%` in der Warnfarbe. Die Kartenhöhe bleibt. Die Rolle bleibt stehen. Ohne Kampf ist der Text versteckt. Mit ausgeschaltetem Schalter auch.
- Die Vorschau der zweiten Karte zeigt `92%` in der Warnfarbe und bei ausgeschaltetem Schalter nichts.
- Der Gruppencontroller registriert beide Bedrohungsereignisse. Ein Ereignis mit der Einheit `target` zeichnet die Karten neu.

## Bewusst draußen

Begleiter der Gruppenmitglieder und eigene Schlachtzugsrahmen bleiben eigene Schritte. Der Zielbalken, seine Rangliste und die Bedrohung auf dem Spielerfenster bleiben unverändert.
