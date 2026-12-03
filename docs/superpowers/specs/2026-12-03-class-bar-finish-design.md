# Forever UI – Rufe, Schildhand und Gifttasten

Stand: 3. Dezember 2026. Thomas hat diesen Umfang bestätigt.

## Ziel

Die Klassenleisten bekommen die drei fehlenden Krieger-Rufe, einen Rechtsklick für die Schildhand und eine Taste pro Giftfamilie. Es kommt kein neues Modul dazu. Gruppenbedrohung, Gruppenbegleiter, eigene Schlachtzugsrahmen, der Tooltip bei gleichbleibendem Icon und die Ersatzgrafik `134400` bleiben draussen.

## Rufe

Die drei Rufe hängen an der bestehenden `shoutGroup`. Position, Schalter und Titel bleiben. Die Reihenfolge nach Schlachtruf und Befehlsruf ist Demoralisierender Ruf, Herausfordernder Ruf, Drohruf. Fünf Knöpfe füllen eine Zeile. Jeder Ruf wirkt auf den Spieler selbst, hat kein Makro und keinen Umriss. Der Knopf zeigt den höchsten bekannten Rang. `SPELLS_CHANGED` bleibt das einzige Ereignis.

- Demoralisierender Ruf: `1160`, `6190`, `11554`, `11555`, `11556`, `25202`, `25203`, `47437`. Taste `WarriorDemoralizingShout`. „Demoralisierender Ruf“, „Demoralizing Shout“.
- Herausfordernder Ruf: `1161`. Taste `WarriorChallengingShout`. „Herausfordernder Ruf“, „Challenging Shout“.
- Drohruf: `5246`. Taste `WarriorIntimidatingShout`. „Drohruf“, „Intimidating Shout“.

Die drei höheren Demoralisierungsränge bleiben im Katalog, auch wenn Forever 1.60.1 sie noch nicht lehrt. Ein unbekannter Rang ergibt keinen Knopf. Kennt der Krieger `11556` und `47437`, ist der Knopf `47437`.

## Gifte

Ein Giftknopf bleibt einer pro Familie. Der Linksklick und die Taste behalten `/use item:<id>` und danach `/use 16`. Der Rechtsklick setzt ein zweites Makro, `/use item:<id>` und danach `/use 17`. Nur Giftknöpfe registrieren `RightButtonUp` zusätzlich zu `LeftButtonDown` und `LeftButtonUp`. Andere Klassenknöpfe bleiben beim linken Klick.

Die Taste hängt am vorhandenen Knopfnamen und löst `LeftButton` aus. Jede Familie hat eine Taste, auch solange der Gegenstand fehlt. Ohne Gegenstand in den Taschen gibt es keinen Knopf, und die Taste trifft nichts, bis `BAG_UPDATE` den Knopf baut.

- Sofort: `RogueInstantPoison`, „Sofort wirkendes Gift“, „Instant Poison“.
- Tödlich: `RogueDeadlyPoison`, „Tödliches Gift“, „Deadly Poison“.
- Wunde: `RogueWoundPoison`, „Wundgift“, „Wound Poison“.
- Betäubung: `RogueAnestheticPoison`, „Betäubungsgift“, „Anesthetic Poison“.
- Verkrüppeln: `RogueCripplingPoison`, „Verkrüppelndes Gift“, „Crippling Poison“.
- Gedankenbenebeln: `RogueMindNumbingPoison`, „Gedankenbenebelndes Gift“, „Mind-numbing Poison“.

Der Hinweis der Giftknöpfe lautet „Linksklick Haupthand, Rechtsklick Schildhand.“ und „Left-click main hand, right-click off-hand.“ Der Umriss bleibt: die vierte oder achte Rückgabe von `GetWeaponEnchantInfo` markiert die Familie. Eine unlesbare Rückgabe markiert nichts. Die Vorschau setzt keine sicheren Attribute.

## Tests

Die Offline-Tests prüfen:

- Kennt der Krieger `11556` und `47437`, wirkt der Demoralisierungsruf `47437` auf den Spieler und hat kein Makro. Kennt er nur `1160`, ist der Knopf `1160`.
- Herausfordernder Ruf ist `1161`, Drohruf ist `5246`. Beide wirken auf den Spieler und haben kein Makro.
- Die drei Ruftasten stehen im Kriegerkatalog. Ein Rufknopf registriert keinen Rechtsklick.
- Liegt Tödliches Gift `43233` in den Taschen, bleibt `macrotext1` genau `/use item:43233\n/use 16`. `macrotext2` ist genau `/use item:43233\n/use 17`. Die Testhilfe merkt sich `RegisterForClicks`. Der Giftknopf enthält `RightButtonUp`, ein Rufknopf nicht. Der bisherige Hinweis „Click to cast.“ gilt für Giftknöpfe nicht mehr.
- `RogueDeadlyPoison` steht im Schurkenkatalog. Die Taste löst weiter `LeftButton` aus.
- Der Hinweis nennt Haupthand und Schildhand. Die Verzauberung `3771` auf der Schildhand lässt den Umriss aktiv. Ohne Gegenstand fehlt der Knopf.
- Die deutschen Texte haben ein englisches Original.

## Bewusst draußen

Gruppenbedrohung, Begleiter der Gruppenmitglieder und eigene Schlachtzugsrahmen bleiben eigene Schritte. Ein offener Tooltip, dessen Zaubername sich ändert, ohne dass das Icon wechselt, wird nicht nachgezogen. Die Ersatzgrafik `134400` bleibt.
