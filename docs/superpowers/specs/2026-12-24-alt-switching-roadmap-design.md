# Forever UI – Phasenplan: leichter zwischen Charakteren wechseln

Stand: 24. Dezember 2026. Entwurf, noch nicht freigegeben. Mit *(Vorschlag)* markierte Punkte hat Claude entschieden; Thomas prüft sie beim Lesen.

## Warum

Thomas spielt fast alle Klassen abwechselnd, meist ein bis zwei Stunden am Stück. Hauptcharakter ist die Jägerin Ylva. Beim Wechsel kostet am meisten Zeit, sich wieder in Fähigkeiten und Rotation des anderen Charakters einzufinden. Danach kommen die verstreuten Informationen über die anderen Charaktere und das Verteilen von Material per Post, mit dem er bei Mastercraft nicht zufrieden ist.

Das Paket ist gelungen, wenn Thomas nach dem Einloggen in unter einer Minute weiß, was er drückt, wo es liegt und was für die anderen Charaktere zu tun ist.

## Die Phasen

| Phase | Ergebnis | Baut auf |
|---|---|---|
| 1. Spickzettel | Rotation, Tasten und neue Zauber des Charakters auf einen Blick | Klassenmodule, Talent-Ratgeber |
| 2. Gleiche Taste, gleiche Aufgabe | „Unterbrechen“ liegt auf jeder Klasse auf derselben Taste | Tastenkürzel, Heilplätze |
| 3. Übersicht aller Charaktere | Ein Fenster statt verteilter Hinweise | Herstellung, Erholungsbonus |
| 4. Post-Helfer | Am Briefkasten: wer braucht was, ein Klick pro Brief | Phase 3, Herstellung |
| 5. Rahmen | Klick-Heilen auf dem eigenen Rahmen, eigene Schlachtzugsrahmen | Klick-Heilen, Gruppenkarten |
| Offen: Schussleiste | Zeigt den nächsten automatischen Schuss | – |

Jede Phase wird einzeln gebaut, im Spiel geprüft und erst dann folgt die nächste. Jede bekommt vor dem Bau einen eigenen Umsetzungsplan und einen eigenen Pull Request. Die Reihenfolge folgt dem größten Zeitverlust *(Vorschlag)*. Nur Phase 4 braucht eine frühere Phase, der Rest lässt sich tauschen.

## Für alle Phasen

**Grenzen des Clients.** Forever versteckt im Kampf einen Teil der Werte vor Addons („secret values“), und das Kampflog ist nicht lesbar. Nichts in diesem Plan darf davon abhängen, dass Leben, Ressourcen oder Stärkungszauber im Kampf lesbar sind.

**Anti-Ziele**

- Keine falschen Empfehlungen. Fehlt eine Angabe, steht das da, statt dass geraten wird.
- Nichts drückt, verschickt oder verkauft von selbst.
- Kein weiteres Dauerfenster, das den Bildschirm füllt. Alles lässt sich einzeln abschalten.
- Vorhandene Einstellungen und Tasten bleiben nach dem Update gültig.

## Phase 1: Spickzettel

### Was Thomas sieht

Nach dem Einloggen erscheint eine Karte, wenn der Charakter seit mindestens zwei Tagen nicht gespielt wurde oder seitdem neue Zauber dazugekommen sind *(Vorschlag, Tage einstellbar)*. Sie schließt sich mit Esc oder beim ersten Kampf. `/fui help` und das Minimap-Menü öffnen sie jederzeit.

```
┌ Thyra · Schamanin 10 · Verstärkung ─── zuletzt vor 6 Tagen ┐
│ EIN GEGNER                                                  │
│  1  Blitzschlag        [2]   aus der Ferne eröffnen         │
│  2  Erdschock          [3]   sobald bereit                  │
│  3  Automatischer Angriff    bis der Gegner liegt           │
│ VORHER      Waffe des Felsbeißers [–] nicht auf der Leiste  │
│ IN NOT      Welle der Heilung [5]                           │
│ BALD        Stufe 25: Sturmschlag (Talent)                  │
│                                            [Leiste zeigen]  │
└─────────────────────────────────────────────────────────────┘
```

Die Skizze zeigt den Aufbau, die Inhalte werden beim Bau gegen die Quelle geprüft.

- **Abschnitte:** Ein Gegner, Mehrere Gegner, Vorher (Stärkungen, Begleiter), In Not, Bald. Leere Abschnitte fehlen.
- **Nur gelernte Zauber** stehen in der Reihenfolge. Spätere stehen höchstens unter „Bald“.
- **Taste:** Neben jedem Zauber steht die Taste, auf der er liegt. Liegt er auf keiner Leiste, steht das dort. Ist das nicht lesbar, steht „?“.
- **Neu seit dem letzten Mal:** Zauber, die seit dem letzten Spielen dazugekommen sind, sind gold markiert.
- **Schmale Leiste (abschaltbar, zuerst aus):** Dieselbe Reihenfolge als Symbole mit Taste und Abklingzeit, frei verschiebbar. Sie ist reine Anzeige und sagt nicht „drück jetzt das“.

### Inhalte

Pro Klasse und Spezialisierung gibt es eine Liste im Code: Zauber-IDs, Bedingung in wenigen Worten, Stufe oder Talent, ab dem der Eintrag gilt. Grundlage sind die Leveling-Seiten von Icy Veins für WoW Forever, die schon die Wertegewichte liefern. Die Quelle steht als Kommentar an der Liste.

Zuerst kommen die sechs gespielten Kombinationen: Jäger Tierherrschaft, Schamane Verstärkung, Paladin Vergeltung, Hexenmeister Gebrechen, Priester Disziplin, Magier Frost. Danach folgen die übrigen Klassen in derselben Phase *(Vorschlag)*. Eine Spezialisierung ohne geprüfte Liste sagt das und zeigt nur neue und nicht belegte Zauber.

Für Priester, Paladin, Schamane und Druide gibt es zusätzlich den Abschnitt „Heilen in der Gruppe“ mit der Belegung der Heilplätze.

### Ansätze

| Ansatz | Dafür | Dagegen |
|---|---|---|
| **A: Karte plus schmale Leiste (Vorschlag)** | Hilft beim Wiederlernen, hängt nicht an versteckten Kampfwerten | Reagiert nicht auf den laufenden Kampf |
| B: „Nächster Zauber“ live | Man folgt nur einem Symbol | Ressourcen und Gegnerleben sind im Kampf verdeckt, Vorschläge wären teils geraten; man lernt die Klasse nicht |
| C: Fertiges Addon | Kein Bauaufwand; [Sonah Forever](https://www.curseforge.com/wow/addons/sonah-forever) nennt alle 27 Spezialisierungen | Eigene Optik, kennt die Tasten und Heilplätze von Forever UI nicht |

Wer B möchte, kann Sonah neben Forever UI nutzen. Sonah ist nicht getestet, die Angaben stammen von seiner Seite.

### Im Spiel zu klären

- Liefern `GetActionInfo` und `GetBindingKey` außerhalb des Kampfes Zauber und Taste jeder Leiste, auch bei Makros sowie Haltungs- und Gestaltleisten?
- Stimmen die deutschen Zaubernamen, wenn sie über die ID aus dem Client kommen?

## Phase 2: Gleiche Taste, gleiche Aufgabe

### Was Thomas sieht

Unter **Klassen → Tastenkürzel** gibt es oben den Abschnitt „Für alle Charaktere“. Dort belegt er Aufgaben statt Zauber:

| Aufgabe *(Vorschlag)* | Beispiele |
|---|---|
| Unterbrechen | Gegenzauber, Tritt, Erdschock, Stille, Zuschlagen, Hammer der Gerechtigkeit, Zaubersperre |
| Begleiter heilen | Tier heilen, Lebenslinie |
| Schutz auf mich | Machtwort: Schild, Segen des Schutzes |
| Stärkung wirken | Seelenstärke, Arkane Intelligenz, Mal der Wildnis, Segen der Macht |
| Haltung oder Gestalt 1–3 | Krieger-Haltungen, Druiden-Gestalten |
| Heilplatz 1–8 | die vorhandenen Heilplätze aller Heiler |

Daneben steht, was die Aufgabe beim aktuellen Charakter auslöst, oder „hat diese Klasse nicht“. Jäger und Druide haben in Forever UI bisher keine Unterbrechung; ob es im Forever-Client eine passende gibt, klärt der Plan.

### Regeln

- Eine eigene Taste des Charakters hat Vorrang vor der gemeinsamen. Vorhandene Belegungen ändern sich also nicht.
- Belegt WoW die Taste schon anders, bleibt es wie heute bei einem Hinweis. Forever UI überschreibt nichts.
- Hat eine Klasse mehrere Zauber für eine Aufgabe, gilt der erste gelernte. Krieger bekommen für „Unterbrechen“ beide, passend zur Haltung.
- Die Belegung liegt accountweit in einer eigenen Speicherdatei und reist nicht im Profil.
- Eine gemeinsame Taste wirkt auch, wenn der zugehörige Knopf ausgeblendet ist. Heute gilt eine Taste nur bei sichtbarem Knopf; das würde hier verwirren.

### Ansätze

- **A: Aufgaben über den vorhandenen Knöpfen (Vorschlag).** Nutzt die sicheren Knöpfe und die Konfliktprüfung weiter.
- B: Tasten eines Charakters auf andere kopieren. Einfacher, aber die Zauber unterscheiden sich je Klasse, und jede Änderung müsste wieder kopiert werden.
- C: Aktionsleisten automatisch gleich sortieren. Greift tief in die Leisten ein und kann Gewohntes zerstören.

## Phase 3: Übersicht aller Charaktere

Die Daten gibt es schon, aber an drei Stellen: Erholungsbonus im EP-Tooltip, Herstellung im eigenen Fenster, Erfassung darin eingeklappt. Das Fenster „Herstellung“ wird zu „Charaktere“ mit zwei Reitern: **Übersicht** und **Herstellung**.

```
┌ Charaktere ───── [Übersicht] [Herstellung] ─────────────────┐
│ Thyra   10  ausgeruht voll seit 2 Tagen   2 Verbesserungen  │
│ Pixie   15  ausgeruht ~80 %               Post läuft ab: 3 T│
│ Ylva    33  –                             hat 14 Leder für … │
│ Otto     6  Bank vor 9 Tagen erfasst !                      │
└─────────────────────────────────────────────────────────────┘
```

- Eine Zeile pro Charakter: Stufe, Erholungsbonus, sofort herstellbare Verbesserungen, Material für andere, ablaufende Post, veraltete Daten.
- Sortiert nach „lohnt sich jetzt“: voll ausgeruht zuerst, dann Verbesserungen *(Vorschlag)*. Ein Klick öffnet die Herstellung für diesen Charakter.
- Die Chatzeile beim Einloggen nennt höchstens zwei Dinge und ist anklickbar. Sie ersetzt die heutige Zeile zum Erholungsbonus.
- `/fui craft` und Umschalt-Klick auf den Minimap-Knopf öffnen weiter die Herstellung.
- Ablaufende Post braucht die Restzeit, die bisher nicht gespeichert wird. Ohne erfasste Post steht dort nichts.

Verworfen: ein drittes, eigenes Fenster (noch eine Stelle mehr) und nur ein längerer Tooltip (nicht anklickbar, wird zu lang).

Die Speicher für Erholungsbonus und Herstellung bleiben getrennt und werden nur gemeinsam angezeigt. Das vermeidet eine Datenumstellung.

## Phase 4: Post-Helfer

Dies hebt das bisherige Nicht-Ziel „kein Versand per Post“ aus der Herstellungs-Spec auf.

### Was Thomas sieht

Am Briefkasten steht neben dem Postfenster eine Liste: je Empfänger, was aus den Taschen an ihn gehen sollte und **warum**.

```
│ An Nixie    Leinenstoff 20   für 2× Leinentasche           │
│             Seltsamer Staub 6  Beruf: Verzauberkunst       │
│                                         [Brief vorbereiten]│
│ An Otto     Wolfsfleisch 9   braucht keiner                │
```

### Regeln

Mastercraft schickt aus Thomas' Sicht zu viel an den Bankcharakter und verteilt Material merkwürdig. Deshalb gilt diese Reihenfolge:

1. Material, das der aktuelle Charakter für eigene Berufe braucht, bleibt.
2. Material für eine konkrete Herstellung aus der Herstellungsliste geht an den Hersteller, in der nötigen Menge.
3. Übriges Berufsmaterial geht an den Charakter, dessen erfasste Rezepte es verwenden. Kommen mehrere infrage, entscheidet die höhere Berufsstufe.
4. Hergestellte Verbesserungen und Verbrauchsgüter gehen an den Empfänger, für den sie gedacht sind.
5. An Otto geht nur Handelbares, das kein erfasster Charakter braucht.

- **Nie verschickt** werden seelengebundene Gegenstände, Questgegenstände, graue Gegenstände, Munition, Reagenzien der eigenen Klasse, Essen und Tränke für den eigenen Gebrauch und alles auf der Liste „Nie verschicken“ (Rechtsklick auf den Eintrag).
- **Fehlen Daten** eines Charakters (Rezepte nie erfasst), wird sein mögliches Material nicht an Otto geschickt. Die Zeile sagt, was zu erfassen ist.
- „Brief vorbereiten“ füllt Empfänger, Betreff und Anhänge aus. Thomas prüft und drückt selbst auf „Senden“. Es gehen nie Gold oder Nachnahme mit.
- Empfänger sind nur eigene, erfasste Charaktere.
- Vor dem Vorbereiten wird der Tascheninhalt noch einmal geprüft. Hat er sich geändert, wird die Liste neu berechnet und nichts angehängt.
- Den Bankcharakter wählt Thomas einmal in den Einstellungen.
- Ist der Post-Helfer von Mastercraft aktiv, weist Forever UI darauf hin, damit nicht beide Vorschläge machen. Abgeschaltet wird Mastercraft nur von Thomas.

### Ansätze

- **A: Vorschlag mit Begründung, ein Klick pro Brief (Vorschlag).** Fehler fallen vor dem Absenden auf.
- B: „Alles verschicken“ mit einem Klick. Schneller, aber genau so entstehen falsche Sendungen. Später möglich, wenn die Vorschläge verlässlich sind.
- C: Feste Regeln je Materialart („Kräuter an Lunessa“), wie sie [Forever Mail Courier](https://www.curseforge.com/projects/1834692) anbietet. Einfach, weiß aber nicht, was gerade gebraucht wird. Als Ausnahme je Gegenstand sinnvoll und in A als „immer an …“ enthalten.

### Im Spiel zu klären

- Funktionieren Anhängen und Ausfüllen aus einem Klick heraus? Andere Forever-Addons beschreiben beides, geprüft ist es für Forever UI nicht.
- Wie viele Anhänge passen in einen Brief? Ein anderes Addon nennt 12.
- Braucht der Empfänger Vor- und Nachnamen, und liefert `UnitName` beide?
- Woran erkennt man, ob Mastercrafts Post-Helfer aktiv ist?

## Phase 5: Rahmen

**Schon vorhanden:** eigener Spieler-, Ziel- und Begleiterrahmen sowie Gruppenkarten. Klick-Heilen geht auf Gruppenkarten, Gruppenbegleitern, Ziel und eigenem Begleiter.

**Es fehlt:**

1. **Klick-Heilen auf dem eigenen Rahmen.** Klein, deshalb zuerst. Auf dem Porträt bleibt der Rechtsklick das Spielermenü. Linksklick wählt dich als Ziel.
2. **Eigene Schlachtzugsrahmen** für 10 bis 40 Spieler. Heute werden nur Blizzards Rahmen eingefärbt. Kleine Kacheln in Gruppenspalten: Name in Klassenfarbe, Leben, Bedrohungsrand, fehlende eigene Stärkung, bannbarer Zauber, außer Reichweite blass. Die Heilplätze gelten sofort mit.

Die bisherigen Gruppenkarten bleiben. In einer Gruppe bis fünf Spieler erscheinen sie, im Schlachtzug die Kacheln.

Schlachtzüge gibt es in Forever ab Stufe 60, Ylva war Anfang Dezember 33. Deshalb steht Teil 2 am Ende *(Vorschlag)*. Teil 1 kann jederzeit vorgezogen werden.

Verworfen: Blizzards Schlachtzugsrahmen weiter umgestalten. Sie lassen sich im Kampf nicht sicher anpassen, und die Heilplätze müssten sich in fremde Rahmen einhängen.

Im Spiel zu klären: Welche Werte sind für Schlachtzugsmitglieder verdeckt, und lassen sie sich wie bei den Gruppenkarten direkt an die Balken übergeben?

## Offen: Schussleiste für Jäger

Der automatische Schuss trifft in festem Takt. Kurz vor jedem Schuss muss die Jägerin stehen, sonst verzögert er sich. Eine Leiste zeigt diesen Moment, damit man dazwischen läuft und gezielte Schüsse nicht im falschen Augenblick beginnt. Beim Leveln macht der automatische Schuss laut Icy Veins den größten Teil des Schadens.

Empfehlung: zuerst [YaHT Forever](https://www.curseforge.com/wow/addons/yaht-forever) ausprobieren. Hilft die Anzeige und stört nur die Optik, kommt sie als Phase 6 dazu. Bis dahin ist sie nicht Teil des Pakets.

## Nicht-Ziele

- Kein automatisches Wirken, Verschicken oder Verkaufen.
- Keine Auktionspreise, kein Ersatz für Questie, OpenMap oder das Auktionshaus von Mastercraft.
- Keine Skillungs- oder Ausrüstungsplanung für Stufe 60.
- Kein Austausch mit anderen Spielern oder Accounts.

## Fertig ist eine Phase, wenn

- alle Tests laufen und die neue Logik (Reihenfolge je Stufe, Vorrang der Tasten, Sortierung, Postregeln) offline getestet ist,
- die Prüfschritte im Spiel in `docs/testing.md` stehen und Thomas sie bestätigt hat,
- alle Texte deutsch und englisch vorliegen und die README stimmt.

## Dem Bauenden überlassen

- Dateiaufteilung, genaue Datenstruktur und Name der neuen Speicherdatei.
- Abstände, Farben und Symbole im Rahmen des vorhandenen Themes.
- Die geprüften Zauber-IDs und die genauen Bedingungen je Eintrag im Spickzettel.
