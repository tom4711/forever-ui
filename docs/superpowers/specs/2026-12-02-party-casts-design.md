# Forever UI – Zauberleisten an den Gruppenkarten

Stand: 2. Dezember 2026. Thomas hat diesen Umfang bestätigt.

## Ziel

Jede Forever-Gruppenkarte zeigt Icon, Zaubername und einen schmalen Balken, solange das Mitglied zaubert oder kanalisiert. Die Zeile sitzt innen unter Leben und Mana. Die Karte wächst nur für dieses Mitglied, die Karten darunter rücken mit. Im Leerlauf bleibt das Layout wie heute. Bedrohung, Begleiter der Gruppe und echte Schlachtzugsrahmen bleiben eigene Schritte.

## Darstellung

Die Karten bleiben `party1` bis `party4`. Der eigene Spieler steht nicht darauf.

Die Zeile ist 22 Pixel hoch: ein Icon von 16 Pixeln, daneben der Zaubername, darunter ein Balken von 3 Pixeln. Sie liegt innerhalb des Kartenrahmens. Eine zaubernde normale Karte wird 94 Pixel hoch, eine kompakte 66. Der Abstand zwischen den Karten bleibt 6 bzw. 4 Pixel. Endet der Zauber, fällt die Zeile weg und die folgenden Karten rücken zurück. Die Gesamthöhe des Gruppenrahmens zählt die gerade sichtbaren Zeilen mit.

Farben liegen nur auf dem Balken. Der Name bleibt in der normalen Textfarbe.

- Unterbrechbarer Zauber: Gold, wie die Ziel-Zauberleiste.
- Kanal: Petrol, damit er sich vom Zauber unterscheidet.
- Nicht unterbrechbar: gedämpft, wie am Ziel.

Es gibt keine Statuszeile „Unterbrechbar“ und keinen Unterbrechungsumriss. Die Zeile informiert, sie ist kein Knopf.

Fehlt der Name, steht der vorhandene Text „Zielzauber“ bzw. „Target cast“. Fehlt das Icon, bleibt die vorhandene Ersatzgrafik `134400`. Ein geheimer Name wird angezeigt, wenn der vorhandene Gegenwartstest ihn durchlässt. Sind Start oder Ende keine lesbaren Zahlen, bleibt der Balken bei 0 und Name sowie Icon bleiben stehen.

Tot und offline blenden die Zeile aus, sobald der Client das als klares Ja meldet. Ein unlesbarer oder geheimer Tot- oder Verbindungsstatus blendet die Zeile nicht allein deshalb aus.

## Schalter

`showCasts` steht bei den Gruppenrahmen, hinter Porträts und fehlenden Buffs. Der Text ist „Gruppenzauber einblenden“ und „Show party casts“. Der Standard ist an. Aus blendet jede Zeile aus, auch in der Vorschau, und die Kartenhöhe bleibt die bisherige. Der Wert reist im Profil zusammen mit den anderen Gruppenschaltern.

Die Vorschau zeigt auf der zweiten Karte, `party2`, einen unterbrechbaren Beispielzauber mit dem vorhandenen Namen „Feuerball“ bzw. „Fireball“ und dem Icon `135812`. Die anderen drei Vorschaukarten bleiben ohne Zeile.

## Datenfluss

`TargetModel.Cast` bekommt die Einheit als Argument. Ohne Argument liest sie `target` und behält die bisherige Regel: ohne angreifbares Ziel kommt kein Zauber zurück. `party1` bis `party4` überspringen diese Regel.

Dieselben Hilfen, die heute `target` fest eintragen, bekommen diese Einheit: `UnitCastingInfo`, `UnitChannelInfo`, `UnitCastingDuration`, `UnitChannelDuration`, `UnitEmpoweredChannelDuration` und `GetUnitEmpoweredHoldAtMaxTime`. Fortschritt, Kanalrichtung und geschützte Werte bleiben der vorhandene Weg.

Der Gruppencontroller hört dieselben Zauberereignisse wie das Ziel, einschließlich Start, Verzögerung, Kanal, Ermächtigung, Unterbrechbarkeit und der Stopp-Ereignisse. Trifft eines `party1` bis `party4`, liest die betroffene Karte neu. Andere Einheiten lässt er liegen. Die Zeile ist kein sicherer Rahmen. Text, Icon und Balken dürfen im Kampf wechseln.

Ist `showCasts` aus, wird nicht gelesen und keine Zeile gezeigt.

## Tests

Die Offline-Tests prüfen:

- `Cast("party1")` liefert einen freundlichen Zauber, auch wenn `UnitCanAttack` falsch ist. `Cast()` und `Cast("target")` bleiben leer, wenn das Ziel nicht angreifbar ist.
- Zaubert `party2`, zeigt die Karte Icon, Name und Balken, und `party3` rückt um 22 Pixel. Das gilt für die normale und die kompakte Karte. Nach dem Stopp ist die Zeile weg und `party3` steht wieder an der alten Stelle.
- Ein Kanal färbt den Balken petrol, ein unterbrechbarer Zauber gold, ein nicht unterbrechbarer Zauber gedämpft.
- Ein geheimer Name bleibt sichtbar. Unlesbare Zeiten lassen den Balken bei 0.
- Tot oder offline blendet die Zeile aus. Ein unlesbarer Status allein nicht.
- `showCasts` ist für einen frischen Charakter an, übersteht das Laden und reist im Profil. Aus lässt die Zeile weg, auch in der Vorschau. Die Vorschau mit an zeigt die Beispielzeile nur auf der zweiten Karte.
- Der neue Text hat ein deutsches und ein englisches Paar.

## Bewusst draußen

Bedrohung an der Gruppe, Begleiter der Gruppenmitglieder und echte Schlachtzugsrahmen bleiben eigene Schritte. Ein offener Tooltip, dessen Zaubername sich ändert, ohne dass das Icon wechselt, wird nicht nachgezogen. Die Ersatzgrafik `134400` bleibt. Demoralisierender Ruf, Herausfordernder Ruf, Drohruf, ein Klick auf die Schildhand und Tasten für Gifte gehören nicht dazu.
