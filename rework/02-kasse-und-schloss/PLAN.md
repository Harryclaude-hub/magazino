# Plan: Kasse härten und Schloss (nur Planung, nichts gebaut)

Stand 10.12.2026. Entscheidung pro Punkt bei Karam: bauen, verschieben oder streichen.

## A. Kasse (Migration 0067, erst nach "stell live", vorher Probelauf)
1. Datum beim Eintragen begrenzen: `zeit` nur "jetzt" (plus/minus 1 Minute). Schließt das Rückdatieren.
2. Löschen mit Rückfrage (`ConfirmDialog`, ca. 12 Zeilen, 2 Texte).
3. Wert: Kasse zeigt Soll (Preis x Menge) gegen Ist (eingetragenes Geld). Ohne 1 ist der Unterschied manipulierbar.
4. Offene Frage: Soll ein Admin Einträge nur "stornieren" (Gegenbuchung) statt löschen? Prüfspur für Geld.

## B. Schloss (Karam: unter 50 Euro, Handy-Karte, ohne Internet am Schloss)
- Apple Wallet und Google Wallet: für uns nicht möglich (Apple-Zugangsprogramm für Firmen).
- Weg 1: TTLock-Schloss mit Zahlentasten, Code mit Ablauf über die TTLock-Schnittstelle, Edge Function, Schlüssel nur als Function Secret.
- Weg 2: digitaler Schlüssel per Bluetooth in der TTLock-App, Entzug beim nächsten Online-Gehen.
- Zuerst klären: Was soll das Schloss verschließen (Tür, Tor, Schlüsselbox)? Dann 2 bis 3 Modelle prüfen.
