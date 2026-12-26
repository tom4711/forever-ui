# Forever UI – „Wo war ich?“

Stand: 26. Dezember 2026. Entwurf, noch nicht freigegeben. Mit *(Vorschlag)* markierte Punkte hat Claude entschieden; Thomas prüft sie beim Lesen.

## Warum

Thomas wechselt oft den Charakter. Der Spickzettel bringt die Fähigkeiten zurück, aber nicht das Vorhaben: Wo war ich unterwegs, woran habe ich gearbeitet, was wollte ich als Nächstes tun? Gelungen ist das, wenn er nach dem Einloggen weiterspielt, ohne erst Questlog und Karte zu durchsuchen.

## Was Thomas sieht

Der Spickzettel bekommt oben einen Bereich „Wo war ich?“. Die Zauber stehen unverändert darunter.

```
┌ Thyra · Schamanin 10 · Verstärkung ───── zuletzt vor 6 Tagen ┐
│ WO WAR ICH?                                                   │
│  Notiz      [ als Nächstes Stoff für Nixie farmen ] [Erledigt]│
│  Unterwegs  Silberwald, Das Grabmal                           │
│  Zuletzt an Wolfsplage              Wölfe getötet: 7/10       │
│             Die verlorene Kiste     Kiste gefunden: 0/1       │
│  Fertig     Brief an den Hauptmann · +2 weitere               │
│  Questlog   9 offen, 3 fertig                                 │
│───────────────────────────────────────────────────────────────│
│ EIN GEGNER                         VORHER                     │
│  1  Blitzschlag [2] …               …                         │
└───────────────────────────────────────────────────────────────┘
```

Die Skizze zeigt den Aufbau, Orte und Quests darin sind erfunden.

- **Notiz:** ein Feld auf der Karte, bis 200 Zeichen. Eingabetaste speichert, „Erledigt“ löscht. Ohne Karte geht es mit `/fui note <Text>`; `/fui note` allein öffnet die Karte.
- **Unterwegs:** das letzte Gebiet außerhalb von Gasthaus und Hauptstadt. Wo der Charakter jetzt steht, sieht man ohnehin; wichtig ist, wo er vor dem Ausloggen gespielt hat. Überflogene Gebiete zählen nicht.
- **Zuletzt an:** bis zu drei offene Quests, bei denen sich zuletzt ein Ziel bewegt hat oder die zuletzt angenommen wurden *(Vorschlag)*, mit dem Stand der offenen Ziele.
- **Fertig:** Quests, die nur noch abgegeben werden müssen, höchstens drei und dann „+N weitere“.
- Leere Zeilen fehlen. Ist das Questlog nicht lesbar, steht das dort.

### Wann die Karte erscheint *(Vorschlag)*

| Situation beim Einloggen | Was erscheint |
|---|---|
| Pause ab 2 Tagen oder neue Zauber (wie bisher) | ganze Karte mit „Wo war ich?“ und Zaubern |
| Pause ab 8 Stunden oder eine offene Notiz | nur „Wo war ich?“, mit Knopf „Zauber zeigen“ |
| kürzere Pause ohne Notiz, `/reload`, im Kampf | nichts |

Esc und Kampfbeginn schließen die Karte wie bisher. `/fui help` öffnet immer die ganze Karte. Die Stunden sind einstellbar, „Wo war ich?“ und der Spickzettel lassen sich getrennt abschalten.

## Die Phasen

| Phase | Ergebnis |
|---|---|
| 1. Merken und zeigen | Notiz, Gebiet und Quests des eingeloggten Charakters auf der Karte |
| 2. Übersicht | `/fui chars` zeigt je Charakter Notiz, letztes Gebiet und Zahl der fertigen Quests; der Tooltip nennt die Quests. Rechtsklick ändert die Notiz auch für andere Charaktere, etwa auf Ylva: „Otto: Leder verkaufen“ |

Jede Phase bekommt einen eigenen Umsetzungsplan und Pull Request und wird im Spiel geprüft, bevor die nächste folgt. Nach Phase 1 füllt sich die Übersicht erst, wenn jeder Charakter einmal eingeloggt war.

## Was der Client hergibt

Geprüft am veröffentlichten Oberflächen-Code des Forever-Clients (Zweig `forever` von [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source/tree/forever), Build 1.60.1.71619), nicht im Spiel:

| Angabe | Quelle | Heute im Addon |
|---|---|---|
| Titel, Stufe, Überschrift je Quest | `C_QuestLog.GetInfo` | wird gelesen, aber nur ID und Überschrift genutzt (EP-Balken) |
| Quest fertig, fehlgeschlagen | `C_QuestLog.IsComplete`, `IsFailed` | „fertig“ wird genutzt (EP-Balken) |
| Ziele mit Text und Zählerstand | `C_QuestLog.GetQuestObjectives` | neu |
| Gebiet und Teilgebiet | `GetRealZoneText`, `GetSubZoneText` | neu |
| Ausgeruht, auf Flug | `IsResting`, `UnitOnTaxi` | vorhanden |
| Tage seit dem letzten Spielen | `cheatSheet.lastPlayed` | vorhanden |

**Welche Quest zuletzt dran war, liefert der Client nicht.** Das Addon merkt es sich, indem es die Zählerstände bei jeder Änderung vergleicht. Beim ersten Einloggen nach dem Update fehlen deshalb „Unterwegs“ und „Zuletzt an“; Fertiges und Zahlen stehen sofort da.

## Regeln

- Der eingeloggte Charakter wird aus dem aktuellen Questlog angezeigt, gespeichert ist nur die Reihenfolge des Fortschritts. Andere Charaktere zeigen den Stand vom letzten Ausloggen.
- Kurz nach dem Einloggen kann das Questlog leer oder unvollständig sein. Ein solcher Stand überschreibt nie den gespeicherten. Die Karte wartet kurz und zeigt sonst „Questlog gerade nicht lesbar“.
- Der erste vollständige Stand einer Sitzung zählt nicht als Fortschritt, sonst wären nach jedem Einloggen alle Quests „zuletzt dran“.
- Abgegebene und abgebrochene Quests verschwinden sofort.
- Gespeichert wird bei Änderungen, nicht erst beim Ausloggen.
- „Fertig“ kommt von `IsComplete`, nicht aus den Zählerständen: Manche Quests haben weitere Bedingungen.
- Notizen gehören dem Charakter und reisen nicht im Profil.

## Nicht-Ziele

- Keine Wegweiser, Kartenpunkte oder Angaben, wo eine Quest abgegeben wird. Diese Daten hat der Client nicht vollständig, dafür gibt es Questie.
- Kein Tagebuch und keine Questhistorie.
- Keine automatische Abfrage beim Ausloggen: Das Addon kann den Vorgang nicht zuverlässig anhalten.

## Ansätze

| Ansatz | Dafür | Dagegen |
|---|---|---|
| **A: Oben auf dem Spickzettel (Vorschlag)** | Eine Karte beim Einloggen, Pausenlogik ist schon da | Die Karte wird höher; sie verkleinert sich schon heute, wenn sie nicht passt |
| B: Eigenes Fenster | Unabhängig vom Spickzettel | Nach einer Pause gingen zwei Fenster auf |
| C: Nur eine Chatzeile | Stört nie | Zu wenig Platz für Quests, geht im Chat unter, Notiz nicht direkt änderbar |
| D: Fertiges Addon | Kein Bauaufwand; [Forever Journal](https://www.curseforge.com/wow/addons/forever-journal) hat laut seiner Seite Notizen mit Erinnerung beim Einloggen und eine Questliste | Ein ganzes Tagebuch, eigene Optik, keine Verbindung zu Spickzettel und Charakter-Übersicht; nicht getestet |

## Für den Bau

- Neues Modul `Modules/Journey/` mit `Model` (Vergleich, Reihenfolge, Auswahl, wann die Karte erscheint; ohne WoW-API) und `Controller`. Die Anzeige erweitert `CheatSheet/View.lua`, Phase 2 `Overview/Model.lua` und `Overview/View.lua`.
- Neue accountweite Speichervariable `ForeverUIJourneyDB`, je Charakter mit demselben Schlüssel wie `CraftStore.Key` (Forever nennt keinen Realm, dort nur der Name). Eigener Speicher statt `ForeverUIAltsDB`, damit es auch ohne die Herstellung läuft. Wird ein Charakter dort gelöscht, verschwindet auch sein Eintrag hier.
- `/reload` erkennt das Anmelde-Flag von `PLAYER_ENTERING_WORLD`, wie bei der Chatzeile der Übersicht.
- Neue Dateien: Der Client braucht nach dem Update einen Neustart.

## Im Spiel zu prüfen

- Liefert `GetQuestObjectives` deutsche Texte und Zählerstände? `/run local q=C_QuestLog for i=1,q.GetNumQuestLogEntries() do local n=q.GetInfo(i) if n and not n.isHeader then for _,o in ipairs(q.GetQuestObjectives(n.questID) or {}) do print(n.title,o.text,o.finished) end end end`
- Enthält die Liste auch Quests unter eingeklappten Überschriften?
- Stimmt „Unterwegs“ nach Ruhestein, Flug und Ausloggen im Gasthaus?
- Erscheint die Karte bei `/reload` nicht?
