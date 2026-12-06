# Forever UI – Herstellung über alle Charaktere

Stand: 6. Dezember 2026. Entwurf zur Freigabe durch Thomas. Die Tiefe der Materialprüfung (eine Stufe) hat Thomas entschieden.

## Warum

Thomas spielt mehrere Charaktere abwechselnd, meist ein bis zwei Stunden am Stück. Er loggt gezielt um, damit ein Charakter mit seinem Beruf etwas für einen anderen herstellt. Ein Bankcharakter (Otto Taler, unter Stufe 10) verkauft zentral und soll später Materialien verteilen.

Heute ist schwer zu erkennen, welcher Charakter welche Materialien hat und ob ein anderer sie braucht. Mastercraft bietet Teile davon, aber unübersichtlich, und sein Briefkasten-Helfer schickt oft das Falsche.

Forever UI soll beim gerade gespielten Charakter zeigen: **Was können meine anderen Charaktere jetzt für diesen Charakter herstellen, und welche Materialien fehlen dafür noch, und wo liegen sie?**

Stand der Charaktere laut Arsenal (6. Dezember 2026):

| Charakter | Stufe | Klasse, Spezialisierung | Berufe |
|---|---|---|---|
| Ylva Sturmwolf | 33 | Jägerin, Tierherrschaft | Lederverarbeitung, Kürschnerei |
| Pixie Funkenrad | 15 | Magierin, keine | Ingenieurskunst, Bergbau |
| Seraphine Sonnenwacht | 13 | Paladin, Vergeltung | Schmiedekunst, Bergbau |
| Nixie Nachtzahnrad | 10 | Hexenmeisterin, Gebrechen | Schneiderei, Verzauberkunst |
| Lunessa Mondschimmer | 10 | Priesterin, Disziplin | Alchemie, Kräuterkunde |
| Thyra Sturmrune | 10 | Schamanin, Verstärkung | Kürschnerei, Kräuterkunde |
| Otto Taler | < 10 | Bankcharakter | – |

Das ist Kontext für die Gestaltung, keine Datenquelle: Das Addon liest das Arsenal nicht.

## Ziele

- Ein Fenster „Herstellung“ zeigt für einen gewählten Charakter (Standard: den aktuellen) zwei Listen: **Verbesserungen** (Ausrüstung und Taschen) und **Verbrauchsgüter** (Tränke, Essen, Munition).
- Jeder Eintrag nennt den Hersteller, den Status der Materialien und bei fehlenden Materialien, wer welche Menge davon hat.
- Eine **Erfassungsübersicht** zeigt pro Charakter, was schon erfasst ist und was fehlt oder veraltet ist. So weiß Thomas, in welchen Charakter er einloggen und welches Fenster er öffnen muss.
- Der Item-Tooltip nennt zusätzlich, wer das Item herstellen kann und wie viele davon auf welchem Charakter liegen.
- Verbesserungen werden mit Wertegewichten pro Klasse und Spezialisierung bewertet. Die grobe Richtung muss stimmen (kein Intelligenz für Krieger), Bestwerte sind nicht verlangt.

## Nicht-Ziele

- Kein Versand per Post, keine automatische Verteilung an den Bankcharakter. Das bleibt bei Mastercraft oder Thomas.
- Kein automatisches Herstellen, kein Klick auf „Herstellen“.
- Keine Verbände, keine Verzauberungen (das sind Zauber, keine Items), keine Zielfernrohre, Wetzsteine oder Öle.
- Keine Auktionshauspreise, keine Einkaufsliste beim Händler.
- Keine Charaktere anderer Spieler, kein Austausch zwischen Accounts.

## Anti-Ziele

- Eine Empfehlung, die offensichtlich falsch ist (Stoff mit Willenskraft für einen Krieger, Mana-Tränke für einen Krieger, Pfeile für eine Büchse), ist schlimmer als keine Empfehlung.
- Alte Daten dürfen nicht wie aktuelle aussehen. Ist ein Bestand oder eine Rezeptliste veraltet oder fehlt sie, steht das sichtbar da.
- Forever UI darf Mastercraft nicht ins Gehege kommen und keine Post auslösen.
- Kein spürbares Ruckeln beim Öffnen von Bank, Taschen oder Berufsfenster.

## Ansätze

- **A: Neues Modul in Forever UI mit eigenem Fenster.** Gewählt von Thomas. Passt zum bestehenden Aufbau (Model, Controller, View, Locales, Einstellungen), die Bewertung lässt sich offline testen.
- B: Eigenes Zusatz-Addon. Verworfen, weil es Theme und Hilfen doppelt bräuchte oder Forever UI zur Voraussetzung machte; das widerspricht „keine Abhängigkeiten“.
- C: Nur Hinweise im Tooltip und Berufsfenster. Verworfen, weil die Übersicht „was können die anderen für mich bauen“ damit nicht möglich ist. Die Tooltip-Zeile aus C ist als Ergänzung in A enthalten.

## Datenerfassung

Neue accountweite Speicherdatei `ForeverUIAltsDB` (in der `.toc` unter `SavedVariables`). Schlüssel ist der Charakter (Name und, falls lesbar, Realm). Pro Charakter:

- Klasse (Klassenschlüssel aus `UnitClass`), Stufe, Spezialisierung, Fraktion.
- Berufe mit Fertigkeitsstufe.
- Pro Beruf die bekannten Rezepte: hergestelltes Item, Menge pro Herstellung, Materialien (Item und Anzahl). Dazu die Fertigkeitsstufe zum Zeitpunkt der Erfassung.
- Bestand pro Ort: Taschen, Bank, Post (Anhänge im Posteingang), angelegt. Gespeichert werden Item-ID und Anzahl, für angelegte Ausrüstung der Item-Link pro Platz.
- Pro Bereich ein Zeitstempel der letzten Erfassung.

Wann erfasst wird:

| Bereich | Auslöser |
|---|---|
| Klasse, Stufe, Spezialisierung, Berufsstufen, Taschen, angelegt | Einloggen, Stufenaufstieg, Talent- und Taschenänderungen |
| Bank | Bankfenster offen, Änderungen solange es offen ist |
| Post | Posteingang offen |
| Rezepte | Berufsfenster des jeweiligen Berufs offen |

Taschenänderungen werden gebündelt (höchstens einmal pro halbe Sekunde), damit Plündern und Verkaufen nicht ruckelt.

Die Spezialisierung kommt aus `GetSpecialization` (das Zielmodul nutzt es bereits). Liefert der Client nichts, gilt der Talentbaum mit den meisten Punkten. Hat der Charakter keine Punkte verteilt (Pixie), gilt die Spezialisierung, zu der die eingebaute empfohlene Skillung dieser Klasse gehört (Magier: Frost).

Die Berufs-, Post- und Bank-APIs des Forever-Clients sind nicht dokumentiert. Classic-Namen (`GetTradeSkillInfo`, `GetCraftInfo` für Verzauberkunst) und moderne (`C_TradeSkillUI`) werden mit `type(fn) == "function"` geprüft. Welche Variante greift, steht als Prüfschritt in `docs/testing.md`.

## Erfassungsübersicht

Oben im Fenster, einklappbar. Eine Zeile pro Charakter, eine Spalte pro Bereich:

- ✓ erfasst, mit Datum im Tooltip.
- ! veraltet: Bei Rezepten, wenn die Berufsstufe seit der Erfassung gestiegen ist (wahrscheinlich neue Rezepte). Bei Bank und Post, wenn die Erfassung älter als sieben Tage ist.
- – noch nie erfasst. Der Tooltip sagt, was zu tun ist („Bank öffnen“, „Lederverarbeitung öffnen“).

Charaktere, die nicht mehr existieren, lassen sich in den Einstellungen löschen.

## Liste „Für diesen Charakter“

Oben eine Auswahl „Für:“ mit allen erfassten Charakteren, Standard ist der aktuelle. So sieht Thomas auf Ylva auch, was Thyra gerade brauchen könnte.

Berücksichtigt werden alle erfassten Rezepte aller Charaktere, einschließlich des gewählten selbst (als „eigener Beruf“ markiert).

### Verbesserungen

Ein hergestelltes Item zählt als Verbesserung, wenn

1. der Empfänger es tragen kann: Rüstungsart und Waffentyp nach Klasse (Tabelle im Code, Schamane ab Stufe 40 Schwere Rüstung, Paladin ab 40 Platte), Stufenanforderung nicht über der Stufe des Empfängers,
2. es keine Fraktions- oder Bindungssperre gegen den Empfänger hat (beim Hersteller gebundene Items wie „Beim Aufheben gebunden“ zählen nur für den Hersteller selbst),
3. seine Wertung höher ist als die des angelegten Items im selben Platz. Bei zwei gleichen Plätzen (Ringe, Schmuck, Einhandwaffen bei Beidhändigkeit) wird mit dem schwächeren verglichen. Ein leerer Platz gilt als Wertung 0.

Items, deren Stufenanforderung höchstens fünf Stufen über dem Empfänger liegt, stehen gedämpft in einem Abschnitt „Bald“.

Taschen zählen als Verbesserung, wenn sie mehr Plätze haben als die kleinste angelegte Tasche des Empfängers. Spezialtaschen (Köcher, Munitionsbeutel, Seelentaschen) gelten nur für die passende Klasse.

Die Liste ist nach Wertungsgewinn sortiert. Jeder Eintrag zeigt den Gewinn gegenüber dem angelegten Item.

### Verbrauchsgüter

- Heiltränke für alle, Manatränke nur für Klassen mit Mana. Elixiere und andere Tränke bleiben vorerst draußen, weil sie eigene Regeln pro Klasse bräuchten (eigene Entscheidung, später erweiterbar).
- Essen (Kochen). Essen mit Werten ist eine eigene Art neben normalem Essen, damit es nicht von besserem Essen ohne Werte verdrängt wird. Kochen wird dafür wie ein Beruf erfasst.
- Munition nur für Jäger, passend zur angelegten Fernkampfwaffe (Pfeile für Bogen und Armbrust, Kugeln für Büchsen).

Pro Art wird nur die beste Stufe gezeigt, die der Empfänger benutzen kann.

### Status der Materialien

Jeder Eintrag hat einen von drei Zuständen, in dieser Sortierreihenfolge:

1. **Jetzt herstellbar:** Der Hersteller hat alle Materialien selbst, in Taschen, Bank oder Post. Liegt etwas nicht in den Taschen, nennt der Eintrag den Ort („aus der Bank holen“).
2. **Materialien bei anderen:** Alle Materialien existieren auf erfassten Charakteren zusammen. Der Eintrag nennt, wer was hat („Leichtes Leder 6: Otto (Bank) 4, Thyra 2“).
3. **Materialien fehlen:** Mindestens ein Material reicht nirgends. Der Eintrag nennt die fehlende Menge.

Gezählt werden Taschen, Bank und Post aller Charaktere einschließlich Otto. Veraltete Bestände zählen mit, sind aber mit ! markiert.

**Zwischenprodukte, eine Stufe tief:** Fehlt ein Material, das selbst hergestellt wird (Barren, Stoffballen, behandeltes Leder, Teile), prüft Forever UI die erfassten Rezepte einmal: Kennt ein Charakter ein Rezept dafür und liegen dessen Materialien irgendwo, gilt das Material als beschaffbar. Der Eintrag nennt den Weg („Kupferbarren 4: über Seraphine aus Kupfererz, Otto (Bank) 8“). Solche Einträge stehen im Zustand 2, nie in 1. Weiter als eine Stufe wird nicht verfolgt. Gibt es mehrere Rezepte für ein Material, gilt das erste, dessen Materialien reichen.

Materialien, die Händler verkaufen (Faden, Flussmittel, Salz, Farbstoffe, Phiolen), zählen als verfügbar und stehen als „beim Händler“ im Eintrag. Dafür gibt es eine kleine Tabelle bekannter Händlerwaren im Code. Sie verhindern also nie „Jetzt herstellbar“ (eigene Entscheidung, weil fast jedes Rezept welche braucht).

### Skizze

```
┌ Herstellung ─────────────────────────── Für: [Thyra ▾] ┐
│ ▸ Erfassung   Ylva ✓✓✓✓  Pixie ✓–✓!  Otto ✓✓✓·  …       │
│                                                          │
│ VERBESSERUNGEN                                           │
│  Grobe Lederweste      +38 %   Ylva · Lederverarbeitung  │
│    ● Jetzt herstellbar                                   │
│  Zwergische Kniehose   +12 %   Ylva · Lederverarbeitung  │
│    ◐ Leichtes Leder 6: Otto (Bank) 4, Thyra 2            │
│  Leinentasche (6)      +2 Plätze  Nixie · Schneiderei    │
│    ○ Fehlt: Leinenstoff 3                                │
│ BALD                                                     │
│  Dunkle Lederschultern  Stufe 15  Ylva                   │
│                                                          │
│ VERBRAUCHSGÜTER                                          │
│  Schwacher Heiltrank    Lunessa · Alchemie  ● herstellbar│
└──────────────────────────────────────────────────────────┘
```

Gestaltung wie das übrige Addon (Petrol, Goldrahmen, Serifenschrift). Geöffnet über das Minimap-Menü und `/fui craft`.

## Tooltip

Zwei zusätzliche Zeilen, einzeln abschaltbar unter **Allgemein → Komfort**:

- „Herstellbar von: Ylva (Lederverarbeitung)“, wenn ein erfasster Charakter das Rezept kennt.
- „Im Besitz: Otto 12, Ylva 3“, ohne den aktuellen Charakter, wenn andere Charaktere das Item haben.

## Wertegewichte

Die Gewichte stehen als Tabelle im Code, eine pro Klasse und Spezialisierung, mit der Quell-URL als Kommentar. Grundlage sind die Leveling-Guides für WoW Forever von Icy Veins, weil fünf der sechs Charaktere noch leveln.

Umrechnung: Die Reihenfolge eines Guides wird in Gewichte von 1,0 abwärts in Schritten von 0,2 übersetzt (niedrigstes 0,2). Werte, die der Guide nicht nennt, wiegen 0. Rüstung wiegt für alle 0,02 pro Punkt. Waffen werden zusätzlich über ihren Schaden pro Sekunde bewertet. Bei Spezialisierungen mit Waffenschaden an erster Stelle zählt ein Punkt DPS so viel wie zehn Punkte des höchstgewichteten Werts. Sonst zählt Waffen-DPS 0, mit zwei Ausnahmen: Zauberstäbe zählen für Priester, Magier und Hexenmeister mit derselben Gewichtung, weil die Guides sie beim Leveln als Hauptschaden nennen. Beim Jäger zählt nur die Fernkampfwaffe über DPS, Nahkampfwaffen nur über ihre Werte (eigene Entscheidung).

| Klasse, Spezialisierung | Reihenfolge laut Guide | Quelle |
|---|---|---|
| Jäger, Tierherrschaft | Waffenschaden, Trefferchance, Beweglichkeit, kritische Treffer, Intelligenz, Willenskraft, Ausdauer | [Icy Veins](https://www.icy-veins.com/wow-forever/beast-mastery-hunter-leveling) |
| Paladin, Vergeltung | Waffen-DPS, Treffer und Waffenkunde, Zaubermacht, Intelligenz, kritische Treffer, Stärke und Angriffskraft, Beweglichkeit | [Icy Veins](https://www.icy-veins.com/wow-forever/retribution-paladin-leveling) |
| Hexenmeister, Gebrechen | Schattenzaubermacht, kritische Treffer, Trefferchance, Intelligenz und Ausdauer, Willenskraft | [Icy Veins](https://www.icy-veins.com/wow-forever/affliction-warlock-leveling) |
| Priester, Disziplin | Heilmacht, Mana pro 5, Intelligenz, Willenskraft, kritische Treffer | [Icy Veins](https://www.icy-veins.com/wow-forever/discipline-priest-leveling) |
| Magier, Frost | Trefferchance, Zauberschaden und Frostschaden, kritische Treffer, Willenskraft, Intelligenz, Ausdauer | [Icy Veins](https://www.icy-veins.com/wow-forever/frost-mage-leveling) |
| Schamane, Verstärkung | Waffen-DPS, Stärke, Intelligenz, Willenskraft, Beweglichkeit, Ausdauer | [Icy Veins](https://www.icy-veins.com/wow-forever/enhancement-shaman-leveling) |

Zusätzlich gibt es eine Tabelle für jede weitere Spezialisierung dieser Klassen und für Krieger, Schurke und Druide aus denselben Icy-Veins-Leveling-Seiten (Muster `icy-veins.com/wow-forever/<spezialisierung>-<klasse>-leveling`). Für Klassen ohne Mana stehen Intelligenz, Willenskraft und Mana pro 5 immer auf 0, auch wenn ein Guide sie nennen sollte.

Die Werte eines Items kommen aus `C_Item.GetItemStats`, wenn vorhanden, sonst aus den Tooltip-Daten (`C_TooltipInfo`). Unbekannte Wertnamen werden ignoriert, nicht geraten. Ist ein Item noch nicht im Cache, wird es angefordert und der Eintrag zeigt „wird geladen“.

## Einstellungen

Unter **Allgemein → Komfort**:

- Modul „Herstellung“ an/aus (Standard: an). Das schaltet nur Fenster und Tooltip-Zeilen ab. Die Datenerfassung läuft auf jedem Charakter weiter, damit kein Charakter unbemerkt veraltet.
- Tooltip „Herstellbar von“ an/aus, Tooltip „Im Besitz“ an/aus (Standard: an).
- Knopf „Charakterdaten verwalten“: Liste der erfassten Charaktere mit Löschen pro Charakter.

## Tests

Offline (Model, ohne WoW-API):

- Wertung eines Items nach Gewichten; Werte, die eine Klasse nicht nutzt, zählen 0.
- Vergleich mit dem schwächeren von zwei Ringen; leerer Platz zählt 0.
- Tragbarkeit nach Rüstungsart, Waffentyp und Stufe; Platte für Paladin erst ab 40.
- Gebundenes Item zählt nur für den Hersteller.
- Taschen: nur größer als die kleinste angelegte; Köcher nur für Jäger.
- Munition passend zur Fernkampfwaffe; Manatränke nicht für Klassen ohne Mana; nur die beste nutzbare Stufe.
- Drei Materialzustände, einschließlich Verteilung auf mehrere Charaktere und fehlender Menge.
- Zwischenprodukt eine Stufe tief: fehlende Barren werden über ein erfasstes Schmelzrezept und vorhandenes Erz beschaffbar; zwei Stufen tief wird nicht verfolgt; Händlerwaren blockieren „Jetzt herstellbar“ nicht.
- Veraltet-Regeln der Erfassungsübersicht (Berufsstufe gestiegen, älter als sieben Tage, nie erfasst).
- Spezialisierung: Rückfall auf den Baum mit den meisten Punkten und auf die empfohlene Skillung.

Im Spiel (`docs/testing.md`): welche Berufs-API der Client hat, Verzauberkunst getrennt, `GetItemStats` oder Tooltip-Daten, Bank- und Post-Erfassung, `GetSpecialization` für alle sechs Charaktere, kein Ruckeln beim Plündern mit offener Bank.

## Dem Umsetzer überlassen

- Aufteilung in Dateien und genaue Datenstruktur von `ForeverUIAltsDB`.
- Die Rüstungs- und Waffentabelle pro Klasse.
- Die genauen Gewichte für Spezialisierungen, die oben nicht ausgeschrieben sind, nach der beschriebenen Umrechnung.
- Wie Rezepte ohne erkennbares Produkt-Item (reine Zauber) erkannt und übersprungen werden.
- Layout-Details des Fensters im Rahmen der Skizze und des Themes.
