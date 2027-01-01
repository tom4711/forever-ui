# Forever UI – eckige Minikarte

Stand: 1. Januar 2027. Wunsch von Thomas: Minikarte im Forever-UI-Design, eckig, weniger Platzverbrauch, einstellbar, „mit fading oder so“. Was genau ausgeblendet wird, war offen; die Auswahl unten ist ein Vorschlag.

## Verhalten

- Quadratische Maske, Goldrahmen wie bei den Fenstern (`UI.DecorateBorder`). Der runde Ring und die Tag-/Nacht-Anzeige verschwinden.
- Gebietsname, Verfolgung, Kalender, Uhr, Post und Addon-Liste liegen in der Karte statt darüber. Der Rahmenblock schrumpft auf Karte plus Rand.
- `minimap.enabled` (an), `minimap.hideButtons` (an), `minimap.opacity` (1): Stil, Knöpfe nur bei Mauskontakt, Deckkraft der ganzen Karte ohne Maus. Alle drei wandern in Profilen mit.
- Post, Uhr und Koordinaten gehören nicht zu den ausgeblendeten Knöpfen.
- Größe und Position bleiben beim Bearbeitungsmodus von WoW.

## Ansätze

1. Blizzards Rahmen umgestalten (gewählt): Alle Funktionen bleiben, abschaltbar ohne Rest.
2. Eigener Kartenrahmen mit umgehängter `Minimap`: mehr Freiheit, aber Bearbeitungsmodus, Post und Verfolgung müssten nachgebaut werden.
3. Nur Maske und Rahmen: spart keinen Platz.

## Technik

- `Modules/MinimapSkin.lua` merkt sich jeden geänderten Wert und gibt ihn beim Abschalten zurück. Schreibt Blizzard dazwischen einen neuen Wert, gilt dieser als Original.
- `SetHeaderUnderneath` und `UpdateMinimapConfig` werden nachverfolgt, weil beide das Blizzard-Layout wiederherstellen.
- Änderungen an Lage und Größe laufen über `CombatQueue`; im Kampf ändert sich nur die Deckkraft.
- `GetMinimapShape` ist die einzige neue Globale. LibDBIcon liest sie, um Symbole an der eckigen Kante zu halten.

## Nicht enthalten

Pings in den Ecken und die Sonderkarte `HybridMinimap` (bleibt rund, falls Forever sie überhaupt nutzt).
