# Forever UI – Buffs, Knöpfe und Zielressource

Stand: 2. Dezember 2026. Thomas hat diesen Umfang bestätigt.

## Ziel

Drei Stellen, die das Addon schon halb kennt, werden geschlossen. Es kommen keine neuen Rahmenarten, keine Schurken- oder Krieger-Leisten und keine Segen-Zuteilung dazu.

1. Der Magier bekommt einen Knopf für Arkane Brillanz, der Druide Knöpfe für Gabe der Wildnis und Wiedergeburt.
2. Die Markierung fehlender Gruppenbuffs folgt denselben Familien wie Grid2 und Unbuffed.
3. Der Zielrahmen zeigt unter der Gesundheit eine Ressourcenleiste.

## Buff-Familien

Eine Familie ist erfüllt, sobald irgendein Zauber dieser Familie auf der Person liegt. Die Markierung zeigt nur Familien, deren Zauber der Spieler kennt.

- **Seelenstärke:** die Ränge aus `PriestModel` (`fortitude`) plus die Gebete `21562`, `21564`, `25392`, `48161`, `48162`. Gilt für jede Klasse.
- **Göttlicher Willen:** die Ränge aus `PriestModel` (`divineSpirit`) plus die Gebete `27681`, `32999`, `48073`, `48074`. Nur auf Klassen mit Mana: Jäger, Paladin, Schamane, Magier, Hexer, Priester, Druide.
- **Schattenschutz:** die Ränge aus `PriestModel` (`shadowProtection`) plus die Gebete `27683`, `39374`, `48169`, `48170`. Gilt für jede Klasse.
- **Intelligenz:** die Einzelränge aus `ClassSupport` (`MAGE`) plus Arkane Brillanz `23028`, `27126`, `27127`, `42995`, `43002`. Nur auf Klassen mit Mana.
- **Mal der Wildnis:** die Einzelränge aus `ClassSupport` (`DRUID`) plus Gabe der Wildnis `21849`, `21850`, `26990`, `26991`, `48469`, `48470`. Gilt für jede Klasse. Dornen gehören nicht dazu.
- **Segen:** Macht, Weisheit, Könige und Erlösung einschließlich der großen Segen und `25895`. Ein beliebiger davon erfüllt die Familie. Schutz, Freiheit und Opferung gehören nicht dazu.

Ist die Klasse einer Person nicht lesbar, entfallen die Familien, die Mana voraussetzen. Wasserwandeln, Unterwasseratmung und Unendlicher Atem bleiben ohne Markierung.

Die bisherige Prüfung, die alle Zauber-IDs in eine Menge legt und beim ersten Treffer abbricht, wird pro Familie getrennt. Eine vorhandene Seelenstärke verdeckt keinen fehlenden Willen. Tote, getrennte und unsichtbare Gruppenmitglieder bleiben unmarkiert.

## Anzeige am Gruppenrahmen

Der einzelne goldene Punkt wird durch bis zu drei Zaubericons ersetzt, eines pro fehlender Familie. Die Reihenfolge ist fest: Seelenstärke, Göttlicher Willen, Schattenschutz, Intelligenz, Mal, Segen. Jedes Icon nutzt das Symbol des höchsten bekannten Rangs dieser Familie. Der Tooltip der Karte nennt die fehlenden Buffs mit dem Namen aus dem Client. Fehlt der Name, bleibt die bisherige allgemeine Zeile. Der vorhandene Schalter `showMissingBuff` bleibt der einzige Schalter.

## Neue Klassenknöpfe

Arkane Brillanz steht in der Magier-Buffgruppe neben Intelligenz. Gabe der Wildnis steht in der Druiden-Buffgruppe neben Mal der Wildnis. Beide sind Freund-Makros wie die bestehenden Einzelbuffs und wählen den höchsten bekannten Rang. Brillanz und Gabe erhalten Tastenkürzel nach dem Muster der vorhandenen Freund-Buffs.

Wiedergeburt steht in einer eigenen Druiden-Gruppe `supportGroup`. Der Knopf ist ein normaler Zauber auf das aktuelle Ziel, wie die priesterliche Wiederbelebung, und verwendet die Ränge aus `Reagents.Groups.DRUID` für `REBIRTH`: `20748`, `20747`, `20742`, `20739`, `20484`. Er bekommt kein Freund-Makro für lebende Ziele.

Die Druiden-Einstellungen zeigen zwei Gruppenschalter, Buffs und Wiedergeburt. Der Modulschalter heißt wie bei den anderen Klassen „Druiden-Anzeige einblenden“ und blendet beide Gruppen aus. Die Reagenzienwarnung bleibt unverändert.

## Zielressource

Unter der Gesundheitsleiste des Zielrahmens liegt eine Ressourcenleiste, 8 Pixel hoch wie die Gesundheitsleiste, mit 4 Pixel Abstand. Sie nutzt dieselben Farben wie Spieler- und Gruppenrahmen für Mana, Wut, Energie und Fokus. Ohne lesbaren Ressourcentyp oder ohne positives Maximum bleibt sie verborgen. Der Rahmen wird um 12 Pixel höher, die Zeile „Ziel des Ziels“ rückt um denselben Betrag nach unten. Es gibt keinen eigenen Schalter.

## Tests

Die Offline-Tests prüfen:

- Brillanz und Gabe erscheinen als höchster bekannter Rang mit Freund-Makro.
- Wiedergeburt erscheint als Zielzauber ohne Freund-Makro.
- Ein Priester mit Seelenstärke und ohne Willen markiert nur den Willen.
- Brillanz erfüllt Intelligenz, Gabe erfüllt Mal.
- Ein beliebiger Paladin-Segen entfernt die Segen-Markierung.
- Krieger und Schurken werden nicht für Intelligenz oder Willen markiert.
- Die Zielressource zeigt Mana und Wut und bleibt bei einem unlesbaren Wert leer.

## Bewusst draußen

Gestalten, Kombopunkte, Verstohlenheit, Gifte, Krieger-Rufe, Gruppen-Zauberleisten, Bedrohung, Begleiter der Gruppe und echte Schlachtzugsrahmen gehören nicht zu diesem Schritt.
