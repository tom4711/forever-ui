# Forever UI – Buff-Hinweise und Zielressource nachziehen

Stand: 2. Dezember 2026. Thomas hat diesen Umfang bestätigt.

## Ziel

Vier Korrekturen am Stand, der schon installiert ist. Keine neuen Klassenleisten, keine Zauberleisten, keine Bedrohung und keine Begleiter an der Gruppe, keine Schlachtzugsrahmen.

1. Die Tasten für Arkane Brillanz und Gabe der Wildnis heißen wie die anderen Freund-Buffs.
2. Name und Rolle im Gruppenrahmen rücken nur so weit nach links, wie fehlende Buff-Icons wirklich sichtbar sind.
3. Das Segen-Icon nimmt einen großen Segen vor einem normalen.
4. Ein Gestaltwechsel des Ziels setzt die Ressourcenfarbe neu.

## Tasten

`BIND_ARCANE_BRILLIANCE` wird „Arcane Brilliance on an ally“ und „Arkane Brillanz auf Verbündete“. `BIND_GIFT_OF_THE_WILD` wird „Gift of the Wild on an ally“ und „Gabe der Wildnis auf Verbündete“. Die Tasten-IDs bleiben `MageBrilliance` und `DruidGift`.

## Platz im Gruppenrahmen

Der Schalter `showMissingBuff` bleibt der einzige Schalter. Die rechte Kante von Name und Rolle hängt an der Zahl der gerade gezeigten Icons, nicht am Schalter allein. Die Y-Position bleibt die bisherige.

- Kein Icon: Name `TOPRIGHT` bei `-66`, Rolle bei `-11`. Das sind die Anker, die heute gelten, wenn der Hinweis aus ist.
- Ein Icon: Name `-83`, Rolle `-27`.
- Zwei Icons: Name `-97`, Rolle `-41`.
- Drei Icons: Name `-111`, Rolle `-55`. Das ist der heutige Abstand bei eingeschaltetem Hinweis.

Die Anker werden neu gesetzt, sobald sich die Zahl der sichtbaren Icons ändert, im selben Ablauf, der die Icons platziert. Vorschau und Live-Ansicht nutzen denselben Weg. Sind keine Icons sichtbar, bleibt der Name so breit wie bei ausgeschaltetem Hinweis.

## Segen-Icon

Welche Segen eine Person abdecken, bleibt unverändert. Nur der Zauber, dessen Symbol das Icon zeigt, wird anders gewählt. Die anderen Familien bleiben bei der höchsten Zauber-ID.

Die Linien stehen in dieser Reihenfolge. Große Segen stehen vor dem normalen Segen derselben Art. Innerhalb einer Linie gilt der letzte bekannte Eintrag der bestehenden Liste, weil diese Listen nach Rang aufsteigen:

1. Große Macht: `25782`, `25916`
2. Macht: `19740`, `19834`, `19835`, `19836`, `19837`, `19838`, `25291`, `27140`, `48931`, `48932`
3. Große Weisheit: `25894`, `25918`
4. Weisheit: `19742`, `19850`, `19852`, `19853`, `19854`, `25290`, `27142`, `48935`, `48936`
5. Große Könige: `25898`
6. Könige: `20217`
7. Große Erlösung: `25895`
8. Erlösung: `1038`

Die erste Linie, die der Spieler kennt, liefert das Icon. Kennt er große Macht `25782` und normale Macht `48932`, zeigt das Icon `25782`. Kennt er von der Macht nur `19740` und `48932`, zeigt es `48932`. Kennt er nur Könige `20217` und Erlösung `1038`, zeigt es `20217`.

## Zielressource

`UNIT_DISPLAYPOWER` für `target` wird neben `UNIT_POWER_UPDATE` und `UNIT_MAXPOWER` angemeldet und ruft denselben Pfad auf, der die Ressourcenleiste neu zeichnet. Farbe und Sichtbarkeit folgen weiter dem gelesenen Ressourcentyp. Ein geschützter Wert geht weiter an die Leiste durch. Ohne lesbaren Typ oder ohne positives Maximum bleibt die Leiste verborgen.

## Tests

Die Offline-Tests prüfen die X-Position. Die Y-Position bleibt die bisherige.

- Die beiden Tastenbezeichnungen in Englisch und Deutsch.
- Hinweis an und kein fehlendes Icon: Name `-66`, Rolle `-11`.
- Ein fehlendes Icon: Name `-83`, Rolle `-27`.
- Drei fehlende Icons: Name `-111`, Rolle `-55`.
- Große Macht `25782` schlägt normale Macht `48932` als Icon.
- In der Macht-Linie schlägt `48932` den Rang `19740`.
- Könige `20217` schlägt Erlösung `1038`, wenn keine frühere Linie bekannt ist.
- `UNIT_DISPLAYPOWER` zeichnet die Zielressource neu.

## Bewusst draußen

Druiden-Gestalten, Kombopunkte, Verstohlenheit, Gifte, Krieger-Rufe, Gruppen-Zauberleisten, Bedrohung, Begleiter der Gruppe und echte Schlachtzugsrahmen bleiben eigene Schritte. Ein offener Tooltip, dessen Zaubername sich ändert, ohne dass das Icon wechselt, wird nicht nachgezogen. Fehlt eine Zaubergrafik, bleibt der bisherige Ersatz.
