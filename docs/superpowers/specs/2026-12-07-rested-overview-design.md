# Forever UI – Erholungsbonus aller Charaktere

## Warum

Thomas spielt seine Charaktere abwechselnd. Ein Charakter, dessen Erholungsbonus voll ist, verschenkt jede weitere Stunde Ausruhen. Die Übersicht soll zeigen, **welcher Charakter voll ist (oder bald voll wird) und deshalb als Nächstes gespielt werden sollte**, damit der Bonus aufgebraucht wird und wieder laden kann.

Einloggen ist dafür nicht nötig: Der Stand wird beim Ausloggen gespeichert und danach geschätzt.

## Ziele

- Für jeden Charakter des Accounts: geschätzter Erholungsbonus in % einer Stufe, „voll seit …“ oder „voll in …“.
- Sortiert nach Dringlichkeit: am längsten voll zuerst, dann am schnellsten voll.
- Beim Einloggen eine Chatzeile, wenn andere Charaktere voll sind („Thyra ist seit 2 T voll erholt“).
- Vermächtnis-Talent „Gut ausgeruht“ wird pro Charakter berücksichtigt.
- Die bestehende Prognose der EP-Leiste („voll in X“) nutzt dieselbe Rechnung inklusive Vermächtnis.

## Nicht-Ziele

- Keine Anzeige auf dem Charakterauswahl-Bildschirm (dort laufen keine Addons).
- Kein gemeinsamer Speicher mit der Herstellung (PR 6). Zusammenlegen ist später möglich.
- Keine Erinnerung außerhalb des Spiels.

## Anti-Ziele

- Geschätzte Werte dürfen nicht wie gemessene aussehen. Alles, was nicht live gelesen ist, trägt ein „~“.
- Kein erfundener Vermächtnis-Rang: Unbekannt bleibt unbekannt und wird so angezeigt.

## Regeln (Stand 7. Dezember 2026, Drittquellen, keine offizielle Angabe)

- 5 % einer Stufe pro 8 Stunden im Gasthaus, in einer Hauptstadt oder auf dem Gemütlichen Schlafsack (`IsResting()` beim Ausloggen wahr), auch ausgeloggt.
- Ausgeloggt außerhalb: ein Viertel davon.
- Online außerhalb eines Ruhegebiets: nichts.
- Obergrenze 150 % einer Stufe.
- Vermächtnis „Gut ausgeruht“ (Abenteuer-Baum, 5 Ränge, pro Charakter verteilt): je Rang +4 % auf Tempo **und** Obergrenze, also Faktor `1 + 0,04 × Rang` (5/5: Obergrenze 180 %).

Quellen: warcrafttavern.com/forever/guides/experience, coachcarry.com (Rested XP Guide), wow-forever-guide.com/leveling/rested-xp.

## Ansätze

- **A: Eigenständiges Modul mit eigenem accountweitem Speicher.** Gewählt von Thomas. Zeigt die Info dort, wo er beim Spielen hinschaut, und ist unabhängig von PR 6.
- B: Spalte in der Erfassungsübersicht der Herstellung (PR 6). Verworfen: erst nutzbar nach PR 6 und versteckt im Herstellungsfenster.
- C: Charakterauswahl-Bildschirm. Nicht möglich.

## Aufbau

- Neue accountweite Speicherdatei `ForeverUIRestedDB` (`SavedVariables` in der `.toc`). Schlüssel `Name-Realm`.
- Pro Charakter: Name, Klasse, Stufe, EP zur nächsten Stufe (`UnitXPMax`), Erholungsbonus (`GetXPExhaustion`), Ruhegebiet ja/nein, Zeitpunkt (`GetServerTime`), ob die Stufe die Höchststufe ist, Vermächtnis-Rang und dessen Herkunft (`eingetragen`, `gelernt`, `unbekannt`).
- Gespeichert bei `PLAYER_LOGOUT`, zusätzlich bei `PLAYER_UPDATE_RESTING` und `UPDATE_EXHAUSTION`, damit ein Absturz nicht alles verliert.
- `Modules/Rested/Model.lua`: reine Rechnung (Schätzung, Sortierung, Rang lernen), offline getestet. `Controller.lua`: API und Speicher. Anzeige über die EP-Leiste und eine Chatzeile.

## Vermächtnis-Rang ermitteln

1. **Eingetragen**: Pro Charakter lässt sich der Rang (0–5) in den Einstellungen eintragen. Ein eingetragener Rang gilt immer. Eine Schnittstelle zum Auslesen gibt es nicht: Im Spiel geprüft am 7. Dezember 2026, kein `C_…Legacy…`-Namespace, auch nicht nach Öffnen des Vermächtnis-Fensters.
2. **Lernen beim Einloggen**: Gespeicherter Stand beim Ausloggen und echter Stand beim Einloggen ergeben das tatsächliche Tempo. Nur wenn mindestens 8 Stunden vergangen sind und keiner der Werte an der Obergrenze lag. Liegt der echte Wert an einer Obergrenze, ergibt sich der Rang aus `Wert / EP-pro-Stufe / 1,5`. Gewählt wird der Rang 0–5 mit der besten Vorhersage. Gelernt wird nur, wenn benachbarte Ränge mindestens 0,5 % einer Stufe auseinanderliegen und der echte Wert höchstens ein Viertel dieses Abstands daneben liegt. Weicht ein gelernter Rang von einem eingetragenen ab, erscheint ein Hinweis im Chat.
3. Sonst **unbekannt**: Schätzung mit Rang 0, Anzeige „Rang ?“. Die Schätzung ist dann eine Untergrenze.

Die EP-Leiste des aktuellen Charakters nutzt denselben Rang für „voll in X“.

## Anzeige

Abschnitt „Andere Charaktere“ im Tooltip der EP-Leiste, eine Zeile pro Charakter, sortiert nach Dringlichkeit:

```
Andere Charaktere
Thyra (10)     ~180 %  voll seit 2 T
Nixie (10)     ~140 %  voll in 9 Std
Seraphine (13)  ~60 %  voll in 3 T
```

- Charaktere auf Höchststufe werden nicht gezeigt.
- Volle Charaktere in Gold hervorgehoben, „Rang ?“ grau hinter der Zeile.
- Chatzeile beim Einloggen nur, wenn mindestens ein anderer Charakter voll ist.

## Dem Umsetzer überlassen

- Genaue Farben und Abstände nach `UI/Theme.lua`.
- Ob der Abschnitt einen eigenen Einstellungsschalter bekommt (Vorschlag: ein Schalter „Andere Charaktere im EP-Tooltip“, Standard an).
- Löschen alter Charaktere: Vorschlag `/fui rested forget <Name>`.
