# Forever UI – Heilen per Klick und Mouseover-Taste

Stand: 12. Dezember 2026. Thomas hat den Weg „beides mit einer Liste“ gewählt. Die mit *(Vorschlag)* markierten Punkte sind Entscheidungen von Claude, die Thomas beim Lesen prüfen soll.

## Ziel

Heiler sollen ein Gruppenmitglied heilen können, ohne es erst als Ziel anzuklicken. Eine Liste pro Charakter legt fest, welcher Zauber auf welcher Maustaste mit Shift, Strg oder Alt liegt und auf welcher Taste. Ein Klick auf eine Gruppenkarte wirkt den Zauber direkt auf dieses Mitglied. Eine Taste wirkt ihn auf die Einheit unter der Maus.

Gedacht für das Leveln in der Fünfergruppe mit Lunessa (Priester), Seraphine (Paladin), Thyra (Schamane) und später einem Druiden.

## Nicht-Ziele

- Keine eigenen Gruppen- oder Schlachtzugsrahmen in diesem Schritt (siehe Folgeschritt).
- Keine Anzeige von Reichweite, Mana-Kosten oder eingehender Heilung.
- Keine freie Auswahl beliebiger Zauber aus dem Zauberbuch. Die Liste bietet einen festen Katalog pro Klasse.
- Kein Ersatz für Clique oder Healbot. Fremde Addons werden nicht erkannt.

## Was schiefgehen darf nicht

- Ein Linksklick auf eine Karte wählt weiterhin das Ziel, solange Thomas ihn nicht umbelegt.
- Das Rechtsklickmenü der Karte bleibt immer erreichbar.
- Nichts davon ändert im Kampf geschützte Frames. Änderungen im Kampf werden vorgemerkt und danach angewendet.
- Andere Klassen merken nichts von der Funktion.

## Vorhandenes, auf dem das aufbaut

- Die Gruppenkarten (`party1` bis `party4`) und ihre Begleiter sind schon `SecureUnitButtonTemplate`-Knöpfe (`Modules/Party/View.lua`). Ziel- und Begleiterrahmen ebenso (`Modules/Target/View.lua`, `Modules/Companion.lua`).
- Tasten laufen heute über `Core/Bindings.lua`: ein fester Katalog pro Klasse, gespeichert in `ns.db.bindings`, angewendet als `SetOverrideBindingClick` auf versteckte sichere Knöpfe, mit Konfliktprüfung gegen normale Belegungen. Die Eingabe der Taste baut `UI/Bindings.lua`.
- Mouseover-Makros baut `Core/FriendlyBuffs.lua` (`MouseoverMacro`). Der Priester hat schon „Schild auf Mouseover“ und „Erneuerung auf Mouseover“.
- `ns.CombatQueue` merkt Änderungen im Kampf vor.

## Die Liste

Pro Charakter gibt es acht Plätze *(Vorschlag)*. Jeder Platz hat:

- eine Aktion: ein Zauber aus dem Klassenkatalog, „Ziel wählen“ oder „Menü öffnen“,
- optional eine Mauskombination: Links, Rechts, Mitte, Taste 4 oder Taste 5, jeweils ohne Zusatz oder mit Shift, Strg oder Alt,
- optional eine Taste, erfasst wie die vorhandenen Tasten.

Eine Mauskombination und eine Taste dürfen jeweils nur einem Platz gehören. Die Liste wird pro Charakter gespeichert und reist nicht im Profil *(Vorschlag: die Zauber sind klassenabhängig)*.

### Klassenkatalog *(Vorschlag, Zauber-IDs prüft der Plan)*

- Priester: Geringes Heilen, Heilen, Blitzheilung, Große Heilung, Erneuerung, Machtwort: Schild, Magiebannung, Krankheit heilen, Auferstehung.
- Paladin: Heiliges Licht, Lichtblitz, Handauflegung, Segen des Schutzes, Läutern, Reinigung des Glaubens, Erlösung.
- Schamane: Welle der Heilung, Geringe Welle der Heilung, Kettenheilung, Vergiftung heilen, Krankheit heilen, Geist der Ahnen.
- Druide: Heilende Berührung, Verjüngung, Nachwachsen, Fluch aufheben, Vergiftung heilen, Wiedergeburt.

Zauber werden über den Namen gewirkt, damit der Client den höchsten gelernten Rang nimmt. Ein Platz mit einem noch nicht gelernten Zauber steht grau mit „nicht gelernt“ in der Liste und wird nicht angewendet, bis der Zauber gelernt ist.

### Startbelegung *(Vorschlag)*

Ein frischer Heiler-Charakter bekommt:

| Platz | Maus | Aktion |
|---|---|---|
| 1 | Links | Ziel wählen |
| 2 | Rechts | kleinster gelernter Direktheilzauber (Priester: Geringes Heilen, Paladin: Heiliges Licht, Schamane: Welle der Heilung, Druide: Heilende Berührung) |
| 3 | Shift+Rechts | Priester: Erneuerung, Druide: Verjüngung, sonst leer |
| 4 | Strg+Rechts | Priester: Machtwort: Schild, sonst leer |
| 5 | Alt+Rechts | Menü öffnen |

Tasten sind anfangs leer, damit keine Belegung von Thomas überschrieben wird.

## Verhalten beim Klick

Die Liste gilt für die Gruppenkarten, die Begleiterzeilen der Gruppe, den Zielrahmen und den eigenen Begleiterrahmen. Auf einem feindlichen Ziel wirkt ein Heilklick nichts, er wählt auch nicht.

Technisch setzt jeder dieser Knöpfe die üblichen Attribute (`type1`, `shift-type2`, `spell`-Varianten, `*type1="target"`, `togglemenu`). Die Attribute werden nur außerhalb des Kampfes gesetzt, über `CombatQueue`. Ändert Thomas die Liste im Kampf, wird das Bearbeiten wie bei den Tasten abgelehnt.

Ein Platz „Menü öffnen“ ist Pflicht. Löscht Thomas den letzten, bekommt Alt+Rechts automatisch das Menü zurück *(Vorschlag)*.

## Verhalten bei der Taste

Für jeden Platz mit Taste gibt es einen versteckten sicheren Knopf mit einem Makro. Es wirkt auf die freundliche, lebende Einheit unter der Maus, sonst auf das freundliche Ziel, sonst auf den Spieler selbst *(Vorschlag: so heilt man sich ohne eigene Karte)*:

```
/cast [@mouseover,help,nodead][@target,help,nodead][@player] <Zauber>
```

Das funktioniert auch auf Blizzard-Rahmen und auf Spielern in der Welt. Die Tasten nutzen denselben Weg wie heute (`Core/Bindings.lua`): Override-Belegung, Konfliktprüfung, Status „Konflikt“ und „inaktiv“. Der feste Katalog wird dafür um bis zu acht Heilplätze ergänzt.

Die Priester-Tasten „Schild auf Mouseover“ und „Erneuerung auf Mouseover“ bleiben, wie sie sind.

## Einstellungen

Auf dem Reiter „Klassen“ steht bei den vier Heilklassen ein neuer Abschnitt „Heilen“ mit:

- einem Schalter „Klick-Heilen auf Rahmen“, Standard an,
- den acht Plätzen als Zeilen: Aktion (Auswahlmenü), Maus (Auswahlmenü), Taste (Knopf wie bei den vorhandenen Tasten), Status.

Ist der Schalter aus, bekommen die Rahmen wieder Links = Ziel und Rechts = Menü. Die Tasten bleiben davon unberührt.

Alle Texte stehen in `Locales.lua` auf Englisch und Deutsch.

## Tests (offline)

- Startbelegung pro Klasse, auch wenn der vorgeschlagene Zauber nicht gelernt ist (Platz bleibt leer).
- Aus einer Liste werden die richtigen Attribute pro Mauskombination gebaut, einschließlich `target` und `togglemenu`.
- Doppelte Mauskombination oder Taste wird abgelehnt.
- Ohne „Menü öffnen“ kommt Alt+Rechts zurück.
- Das Makro für die Taste stimmt und lehnt unsichere Zaubernamen ab (wie `FriendlyBuffs`).
- Im Kampf wird nichts gesetzt, sondern vorgemerkt; nach dem Kampf werden die Attribute angewendet.
- Schalter aus stellt Links = Ziel, Rechts = Menü wieder her.
- Nicht-Heilklassen bekommen keine Liste und keine geänderten Rahmen.
- Neue Texte haben ein deutsches und ein englisches Paar.

## Prüfschritte im Spiel (`docs/testing.md`)

- Rechtsklick auf eine Gruppenkarte im Kampf heilt das Mitglied.
- Alt+Rechts öffnet das Menü.
- Taste über einer Karte, über einem Spieler in der Welt und ohne Mouseover (wirkt auf Ziel bzw. selbst).
- Kurzer Prüfbefehl, ob der Client Blizzards eigenes Klick-Zaubern kennt, damit es sich nicht doppelt: `/run print(type(C_ClickBindings))`.

## Folgeschritt

Thomas möchte als zweiten Schritt eigene, schönere Rahmen für Gruppen- bzw. Schlachtzugsmitglieder und den eigenen Charakter, weil die Standardrahmen nicht schön sind. Die Liste dieses Schritts soll diese Rahmen dann einfach mitversorgen. Dafür wird das Anwenden der Attribute so gebaut, dass jeder sichere Einheitenknopf sich anmelden kann.

## Ansätze

1. Klick-Heilen auf den Karten: direkt, aber nur auf eigenen Rahmen.
2. Mouseover-Tasten: überall, aber nur Tasten.
3. Beides mit einer Liste: gewählt, weil Klick und Taste dieselbe Belegung teilen und der Folgeschritt mit eigenen Rahmen ohne Umbau dazukommt.

## Offen für den Bauenden

- Genaue Zauber-IDs pro Klasse und Rang (Wowhead Forever), Namen auf Deutsch kommen aus dem Client.
- Aufbau der Zeilen im Einstellungsfenster innerhalb der vorhandenen Widgets.
- Ob die acht Heilplätze den vorhandenen Bindings-Katalog erweitern oder einen zweiten, gleich gebauten Katalog bekommen.
