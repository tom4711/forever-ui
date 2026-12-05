# Forever UI – Klassenleisten für Druide, Schurke und Krieger

Stand: 2. Dezember 2026. Thomas hat diesen Umfang bestätigt.

## Ziel

Die gemeinsamen Klassenleisten bekommen die Knöpfe, die Jäger, Paladin und Priester in ihren eigenen Modulen schon haben. Es kommt kein neues Modul dazu. Gruppenrahmen, Schlachtzug, der Tooltip bei gleichbleibendem Icon und die Ersatzgrafik für fehlende Zauber bleiben draussen.

1. Der Druide bekommt eine Gestalt pro Familie. Die aktive Gestalt ist markiert. Kombopunkte stehen nur in Katzengestalt.
2. Der Schurke bekommt Verstohlenheit und einen Knopf pro Giftfamilie, die in den Taschen liegt.
3. Der Krieger bekommt Schlachtruf und Befehlsruf.

## Gemeinsame Leiste

Neue Gruppen hängen an `ClassSupport`, mit demselben Schalter wie die vorhandenen Gruppen. Der Modulschalter blendet sie mit aus. Jede Gruppe ist verschiebbar, reist im Profil und steht in der Rücksetzschleife der Positionen. Ein Knopf zeigt den höchsten bekannten Rang. Unbekannte Zauber und Gifte, die nicht in den Taschen liegen, ergeben keinen Knopf. Druide und Schurke bleiben eingeblendet, solange ihr Modul an ist, weil ihre Leiste eine Statuszeile trägt. Das gilt für den Krieger schon heute.

Der Titel auf der Leiste ist „Gestalten“, „Verstohlenheit“, „Gifte“ oder „Rufe“, auf Englisch „Forms“, „Stealth“, „Poisons“ und „Shouts“.

Die aktiven Markierungen nutzen den vorhandenen Umriss der Haltungen. Gestalten und Verstohlenheit vergleichen ihn mit dem Zauber, den `GetShapeshiftFormInfo` für die aktive Gestalt liefert. Gifte vergleichen ihn mit der Verzauberung der Waffen. Rufe bekommen keinen Umriss.

## Druide

`formGroup` steht bei `{x = 14, y = -107}`. Der Schalter heisst „Gestalten einblenden“ und „Show forms“. Die Familien stehen in dieser Reihenfolge. Die Listen steigen nach Rang. Der letzte bekannte Eintrag ist der Knopf:

1. Katze `768`, Taste `DruidCat`, „Katzengestalt“, „Cat Form“.
2. Bär `5487`, `9634`, Taste `DruidBear`, „Bärengestalt“, „Bear Form“.
3. Reise `783`, Taste `DruidTravel`, „Reisegestalt“, „Travel Form“.
4. Wasser `1066`, Taste `DruidAquatic`, „Wassergestalt“, „Aquatic Form“.
5. Flug `33943`, `40120`, Taste `DruidFlight`, „Fluggestalt“, „Flight Form“.
6. Mondkin `24858`, Taste `DruidMoonkin`, „Mondkingestalt“, „Moonkin Form“.
7. Baum `33891`, Taste `DruidTree`, „Baum des Lebens“, „Tree of Life“.

Die Druidenleiste bekommt dieselbe Statuszeile wie die Schurkenleiste. Ist der Gestaltzauber `768`, zeigt sie den vorhandenen Kombopunktetext. Ist eine andere Gestalt aktiv, zeigt sie den Zaubernamen aus dem Client. Ohne Gestalt bleibt die Zeile leer. Ein unlesbarer Gestaltzauber zeigt keine Kombopunkte. Geschützte Punktwerte laufen durch denselben Weg wie beim Schurken.

`UPDATE_SHAPESHIFT_FORM`, `UPDATE_SHAPESHIFT_FORMS`, `UNIT_POWER_UPDATE`, `UNIT_MAXPOWER` und `PLAYER_TARGET_CHANGED` halten Status und Umriss aktuell. Die vorhandenen Buff- und Wiedergeburtsgruppen bleiben an ihrem Platz.

## Schurke

`stealthGroup` steht bei `{x = 90, y = -39}`. Der Schalter heisst „Verstohlenheit einblenden“ und „Show Stealth“. Der Knopf nutzt die Ränge `1784`, `1785`, `1786`, `1787`, die Taste `RogueStealth` und die Texte „Verstohlenheit“ und „Stealth“. Der Umriss ist aktiv, wenn der Gestaltzauber einer dieser Ränge ist.

`poisonGroup` steht bei `{x = 14, y = -107}`. Der Schalter heisst „Gifte einblenden“ und „Show poisons“. Es gibt keine Taste. Eine Familie erscheint, wenn `GetItemCount` für mindestens einen ihrer Gegenstände in den Taschen grösser als null ist. Die Bank zählt nicht. Der Knopf nimmt den letzten Gegenstand der Liste, der in den Taschen liegt. Das Symbol kommt von diesem Gegenstand. Fehlt das Symbol, bleibt der bisherige Ersatz. Der Klick ist das Makro `/use item:<id>` und danach `/use 16`. In der Vorschau gibt es keine sichere Aktion.

Der Umriss ist aktiv, wenn die vierte oder achte Rückgabe von `GetWeaponEnchantInfo` eine Verzauberung dieser Familie ist. Eine unlesbare Rückgabe markiert kein Gift. `BAG_UPDATE` baut die Knöpfe neu. `UNIT_INVENTORY_CHANGED` für `player` setzt die Umrisse neu.

Die Familien, Gegenstände und Verzauberungen:

- Sofort: Gegenstände `6947`, `6949`, `6950`, `8926`, `8927`, `8928`, `21927`, `43230`, `43231`. Verzauberungen `323`, `324`, `325`, `623`, `624`, `625`, `2641`, `3768`, `3769`.
- Tödlich: Gegenstände `2892`, `2893`, `8984`, `8985`, `20844`, `22053`, `22054`, `43232`, `43233`. Verzauberungen `7`, `8`, `626`, `627`, `2630`, `2642`, `2643`, `3770`, `3771`.
- Wunde: Gegenstände `10918`, `10920`, `10921`, `10922`, `22055`, `43234`, `43235`. Verzauberungen `703`, `704`, `705`, `706`, `2644`, `3772`, `3773`.
- Betäubung: Gegenstände `21835`, `43237`. Verzauberungen `2640`, `3774`.
- Verkrüppeln: Gegenstände `3775`, `3776`. Verzauberungen `22`, `603`.
- Gedankenbenebeln: Gegenstände `5237`, `6951`, `9186`. Verzauberungen `35`, `23`, `643`.

Die Trittgruppe bleibt an ihrem Platz.

## Krieger

`shoutGroup` steht bei `{x = 14, y = -107}`. Der Schalter heisst „Rufe einblenden“ und „Show shouts“. Beide Knöpfe wirken auf den Spieler selbst und haben kein Freund-Makro.

- Schlachtruf: `6673`, `5242`, `6192`, `11549`, `11550`, `11551`, `25289`, `2048`, `47436`. Taste `WarriorBattleShout`, „Schlachtruf“, „Battle Shout“.
- Befehlsruf: `469`, `47439`, `47440`. Taste `WarriorCommandingShout`, „Befehlsruf“, „Commanding Shout“.

Haltungen und Unterbrechungen bleiben an ihrem Platz. `SPELLS_CHANGED` reicht, weil die Rufe keinen eigenen Zustand haben.

## Profile und Einstellungen

`Profiles` nimmt die neuen Gruppen in die Klassenlayouts auf: Druide `formGroup`, Schurke `stealthGroup` und `poisonGroup`, Krieger `shoutGroup`. Die Rücksetzschleife in den Einstellungen nennt dieselben Schlüssel. Jede neue Gruppe hat einen eigenen Schalter neben den vorhandenen.

## Tests

Die Offline-Tests prüfen:

- Kennt der Druide `5487` und `9634`, ist der Bärenknopf `9634`. Kennt er nur `5487`, ist er `5487`.
- In Katzengestalt steht der Kombopunktetext, in Bärengestalt nicht.
- Der Umriss der Gestalt folgt dem Zauber aus `GetShapeshiftFormInfo`.
- Verstohlenheit ist aktiv, wenn der Gestaltzauber `1784` ist.
- Liegt nur Tödliches Gift `43233` in den Taschen, nutzt der Knopf das Makro mit `item:43233` und `/use 16`. Die Verzauberung `3771` auf der Schildhand macht den Umriss aktiv. Ohne einen Gegenstand der Familie fehlt der Knopf.
- Der höchste bekannte Schlachtruf `47436` wirkt auf den Spieler und hat kein Makro.
- Die neuen Gruppen reisen im Profil oder sind ausdrücklich pro Charakter. Die deutschen Texte haben ein englisches Original.

## Bewusst draußen

Demoralisierender Ruf, Herausfordernder Ruf, Drohruf, ein Klick auf die Schildhand und Tasten für Gifte gehören nicht dazu. Gruppen-Zauberleisten, Bedrohung, Begleiter der Gruppe und echte Schlachtzugsrahmen bleiben eigene Schritte. Ein offener Tooltip, dessen Zaubername sich ändert, ohne dass das Icon wechselt, wird nicht nachgezogen.
