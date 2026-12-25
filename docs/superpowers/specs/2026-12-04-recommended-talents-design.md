# Forever UI – Empfohlene Skillung

Stand: 4. Dezember 2026. Thomas hat diesen Umfang bestätigt.

## Ziel

Ist das Talentfenster offen, bekommt der nächste empfohlene Talentpunkt dieser Klasse eine goldene Umrandung. Die Klasseneinstellungen öffnen ein Fenster mit der ganzen Level-Reihenfolge. Die Reihenfolge steht fest im Addon. Sie ist die Level-Empfehlung von https://wow-forever-charakterubersicht-neqo.pages.grok.bot. Das Addon lädt diese Seite nicht.

## Reihenfolge

Jede Klasse, für die die Seite eine Level-Reihenfolge nennt, hat eine Liste deutscher Zaubernamen in genau dieser Reihenfolge. Der Klassenschlüssel ist der zweite Rückgabewert von `UnitClass("player")`.

Der nächste Punkt ist der erste Name der Liste, der seine verlangte Stufe noch nicht erreicht hat. Hat der Spieler einen früheren empfohlenen Punkt ausgelassen, bleibt die Markierung auf diesem frühesten fehlenden Talent. Sind alle empfohlenen Talente weit genug gelernt, gibt es keinen nächsten Punkt.

Steht an einem Namen auf der Seite eine Punktzahl wie 5/5, bleibt er der nächste Punkt, bis er diese Stufe erreicht hat. Zauberstab-Spezialisierung braucht 2 Punkte, weil die Seite das so sagt. Jeder andere Name braucht einen Punkt. Ein Name, der im Talentbaum dieses Charakters kein Knoten ist, steht in der Liste in der normalen Textfarbe und ist nicht der nächste Punkt. Ein geheimer oder nicht lesbarer Lernstatus wird nicht verglichen. Dann gibt es keinen nächsten Punkt, und nichts wird umrandet. Die Liste im Fenster bleibt sichtbar.

## Talentfenster

Die Umrandung gilt für den Knopf im offenen Talentfenster, dessen Zaubernamen der nächste Punkt ist. Die Farbe ist das Gold des Addons, `{1, 0.82, 0.42, 1}`. Es wird genau ein Knopf umrandet.

Das Addon klickt kein Talent, vergibt keinen Punkt und verschiebt nichts. Gibt kein Knopf diesen Namen her, bleibt die Umrandung aus, und es gibt keine Fehlermeldung. Schlägt eine geschützte Änderung am Fenster fehl, bleibt die Umrandung ebenfalls aus.

Nachtrag 7. Dezember 2026: Ist der nächste Punkt laut Client noch gesperrt (`isAvailable` oder `meetsEdgeRequirements` ist `false`), bleibt die Umrandung aus, und die Liste hängt „noch gesperrt: erst freie Punkte im Baum verteilen“ an den goldenen Namen. Unbekannte Werte sperren nicht.

## Klasseneinstellungen

Auf der Klassenseite steht unter den vorhandenen Optionen der Knopf „Empfohlene Skillung“, „Recommended talents“. Er öffnet ein scrollbares Fenster mit einem Namen pro Zeile. Gelernte Namen nutzen das gedämpfte Grau `{0.53, 0.65, 0.65, 1}`. Der nächste Name nutzt dasselbe Gold wie die Umrandung. Die übrigen Namen bleiben in der normalen Textfarbe. Das Fenster ändert keine Talente.

Hat die Klasse keine Liste, gibt es den Knopf nicht. Eine Klasse ohne andere Einstellungen zeigt den Knopf trotzdem, wenn sie eine Liste hat.

## Tests

Die Offline-Tests prüfen:

- In einer Liste aus drei Namen ist der erste mit zu wenig Punkten der nächste Punkt. Ein Talent mit verlangter Stufe 5 und aktuellem Rang 1 bleibt der nächste Punkt.
- Sind alle weit genug gelernt, gibt es keinen nächsten Punkt. Ein Name ohne Knoten im Baum wird übersprungen.
- Ein nicht lesbarer Lernstatus ergibt keinen nächsten Punkt.
- Ein Talentknopf mit dem Namen des nächsten Punkts bekommt die goldene Umrandung. Ein anderer Knopf bleibt ohne.
- Fehlt ein passender Knopf, bleibt die Umrandung aus, und der Aufruf wirft nicht.
- Die Klassenseite zeigt den Knopf, wenn eine Liste existiert, und das Fenster zeichnet gelernte Namen gedämpft und den nächsten gold.

## Bewusst draußen

Zauber, die nur beim Lehrer gelernt werden, bleiben draußen. Das Addon vergibt keine Talentpunkte und lädt die Seite nicht. Es gibt eine Empfehlung pro Klasse. Andere Klassen als die des Spielers werden nicht gezeigt.

Nachtrag 12. Dezember 2026: Ist der nächste Punkt gesperrt, wird das erste unfertige empfohlene Talent umrandet, das der Client sicher als frei meldet. Die Liste hängt „jetzt frei: hier Punkte verteilen, um das nächste freizuschalten“ an. Unbekannte Freigabe zählt nicht als frei.

Nachtrag 12. Dezember 2026: Krieger, Schurke und Schattenpriester bekommen Listen pro Spezialisierung (Quelle und Regeln in `docs/testing.md`). Ein Talent, das zweimal in der Liste steht (z. B. erst 2, später 3 Punkte), zeigt im Fenster die Punktzahl dieser Zeile.

Nachtrag 25. Dezember 2026: Jede der 27 Spezialisierungen hat eine eigene Liste mit vollen Punktzahlen; vorher galten viele Talente schon nach einem Punkt als erledigt. Die Listen werden im Test gegen die Talentbäume geprüft. Das Fenster ist breiter und zeigt Stufe, Talent und Punkte in Spalten, Hinweise in einer eigenen Zeile und die Spezialisierung in der Überschrift. Reicht die Empfehlung nicht bis Stufe 60, sagt das eine Zeile am Ende. Sind zwei gleichnamige Talente sichtbar, wird keines umrandet.
