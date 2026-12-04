# Forever UI – Empfohlene Skillung

Stand: 4. Dezember 2026. Thomas hat diesen Umfang bestätigt.

## Ziel

Ist das Talentfenster offen, bekommt der nächste empfohlene Talentpunkt dieser Klasse eine goldene Umrandung. Die Klasseneinstellungen öffnen ein Fenster mit der ganzen Level-Reihenfolge. Die Reihenfolge steht fest im Addon. Sie ist die Level-Empfehlung von https://wow-forever-charakterubersicht-neqo.pages.grok.bot. Das Addon lädt diese Seite nicht.

## Reihenfolge

Jede Klasse, für die die Seite eine Level-Reihenfolge nennt, hat eine Liste deutscher Zaubernamen in genau dieser Reihenfolge. Der Klassenschlüssel ist der zweite Rückgabewert von `UnitClass("player")`.

Der nächste Punkt ist der erste Name der Liste, der noch nicht gelernt ist. Hat der Spieler einen früheren empfohlenen Punkt ausgelassen, bleibt die Markierung auf diesem frühesten fehlenden Talent. Sind alle empfohlenen Talente gelernt, gibt es keinen nächsten Punkt.

Gelernt heißt: das Talent hat mindestens einen Punkt. Der Vergleich läuft über den Zaubernamen. Ein geheimer oder nicht lesbarer Lernstatus wird nicht verglichen. Dann gibt es keinen nächsten Punkt, und nichts wird umrandet. Die Liste im Fenster bleibt sichtbar.

## Talentfenster

Die Umrandung gilt für den Knopf im offenen Talentfenster, dessen Zaubernamen der nächste Punkt ist. Die Farbe ist das Gold des Addons, `{1, 0.82, 0.42, 1}`. Es wird genau ein Knopf umrandet.

Das Addon klickt kein Talent, vergibt keinen Punkt und verschiebt nichts. Gibt kein Knopf diesen Namen her, bleibt die Umrandung aus, und es gibt keine Fehlermeldung. Schlägt eine geschützte Änderung am Fenster fehl, bleibt die Umrandung ebenfalls aus.

## Klasseneinstellungen

Auf der Klassenseite steht unter den vorhandenen Optionen der Knopf „Empfohlene Skillung“, „Recommended talents“. Er öffnet ein scrollbares Fenster mit einem Namen pro Zeile. Gelernte Namen nutzen das gedämpfte Grau `{0.53, 0.65, 0.65, 1}`. Der nächste Name nutzt dasselbe Gold wie die Umrandung. Die übrigen Namen bleiben in der normalen Textfarbe. Das Fenster ändert keine Talente.

Hat die Klasse keine Liste, gibt es den Knopf nicht. Eine Klasse ohne andere Einstellungen zeigt den Knopf trotzdem, wenn sie eine Liste hat.

## Tests

Die Offline-Tests prüfen:

- In einer Liste aus drei Namen ist der erste nicht gelernte der nächste Punkt.
- Sind alle gelernt, gibt es keinen nächsten Punkt.
- Ein nicht lesbarer Lernstatus ergibt keinen nächsten Punkt.
- Ein Talentknopf mit dem Namen des nächsten Punkts bekommt die goldene Umrandung. Ein anderer Knopf bleibt ohne.
- Fehlt ein passender Knopf, bleibt die Umrandung aus, und der Aufruf wirft nicht.
- Die Klassenseite zeigt den Knopf, wenn eine Liste existiert, und das Fenster zeichnet gelernte Namen gedämpft und den nächsten gold.

## Bewusst draußen

Zauber, die nur beim Lehrer gelernt werden, bleiben draußen. Das Addon vergibt keine Talentpunkte und lädt die Seite nicht. Es gibt eine Empfehlung pro Klasse. Andere Klassen als die des Spielers werden nicht gezeigt.
