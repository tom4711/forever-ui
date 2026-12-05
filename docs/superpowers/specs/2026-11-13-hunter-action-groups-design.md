# Hunter-Aktionsgruppen

## Ziel

Die Hunter-Anzeige soll bei 100 % UI-Skalierung ruhiger und klarer wirken. Aspekte und Pet-Aktionen werden als zwei getrennte, kompakte Gruppen dargestellt. Beide Gruppen bleiben am Hunter-Control verankert, können aber unabhängig voneinander verschoben werden. Ein aktiver Aspekt soll auf einen Blick erkennbar sein.

## Umfang

- Die Aspektgruppe enthält ausschließlich gelernte Aspekte.
- Die Pet-Gruppe enthält Füttern und Futterauswahl sowie Mend Pet/Heilen und Revive Pet/Wiederbeleben, sofern die jeweiligen Aktionen verfügbar sind.
- Die Einstellungen-Schaltfläche bleibt eigenständig außerhalb beider Gruppen.
- Beide Aktionsgruppen behalten sichere manuelle Klickaktionen. Drag-Griffe verschieben Gruppen nur, wenn Positionen entsperrt sind und der Client nicht im Kampf ist.
- Gruppenpositionen werden pro Charakter relativ zum Hunter-Control gespeichert. Beim Verschieben des Hunter-Controls folgen beide Gruppen ihren gespeicherten Offsets.
- Aspekt- und Pet-Gruppe lassen sich unabhängig in den Einstellungen ein- und ausblenden.
- Aktive Aspekte erhalten eine zurückhaltende türkise Kontur oder einen türkisen Akzent. Der Status wird aus den aktiven Spieler-Auren abgeleitet; alle bekannten Ränge eines Aspekts werden berücksichtigt.
- Die Buttonrahmen verwenden kleinere, unaufdringliche goldene Eckdetails statt der großen hervorstehenden Diamanten. Der Petrol-/Gold-Stil bleibt erhalten.

## Ansätze

1. **Eine gemeinsame Leiste:** Aspekte, Pet-Aktionen und Werkzeuge bleiben gemeinsam verschiebbar. Das ist kompakt, bietet aber keine unabhängige Positionierung.
2. **Zwei getrennte Gruppen plus eigenständige Einstellungen-Schaltfläche (gewählt):** Aspekte und Pet-Aktionen bekommen je einen eigenen Griff, gespeicherten Offset und Sichtbarkeitsschalter; Füttern und Futterwahl gehören zur Pet-Gruppe. Die Einstellungen bleiben separat. Das entspricht dem gewünschten Layout B.
3. **Jede Schaltfläche einzeln verschieben:** Das bietet maximale Freiheit, würde aber unnötig viele gespeicherte Positionen und Ziehgriffe erzeugen.

## Erfolgskriterien

- Auf der 100-%-Ansicht berühren sich die Rahmen nicht; Aspekte und Pet-Aktionen sind optisch unterscheidbar.
- Heilen, Wiederbeleben, Füttern und Futterwahl erscheinen in der Pet-Gruppe; Aspekte bleiben in ihrer eigenen Gruppe und Einstellungen separat.
- Beide Gruppen lassen sich unabhängig verschieben, bleiben bei einer Verschiebung des Hunter-Controls daran ausgerichtet und behalten ihre Position nach `/reload`.
- Jede Gruppe lässt sich unabhängig über die Einstellungen ein- und ausblenden.
- Beim Wechsel des aktiven Aspekts wandert die türkise Markierung korrekt; ein fehlender/unlesbarer Aura-Status wird nicht als inaktiv ausgegeben.
- Drag- oder Layoutänderungen verursachen weder Kampf- noch Secure-Action-Probleme.

## Offen für die Umsetzung

Die genaue türkise Kontur und Eckgröße werden aus dem bestehenden Gold-/Petrol-System abgeleitet. Für die Aura-Erkennung wird die im Forever-Client verfügbare Aura-API genutzt und im Client geprüft.
