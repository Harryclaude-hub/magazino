# Rework 02: Gewicht, Handy und Laptop (Plan, 07.12.2026)

Auslöser: Prüfung auf alten Code und Gewicht, Frage nach dem besten Aufbau für Handy und Laptop, Produkt-QR, Druck, Apple-Optik,
Funktionen je Konto. Dieser Plan ist die Grundlage; gebaut wird in Stufen, jede Stufe einzeln geprüft und veröffentlicht.

## 1. Messung (Stand 07.12.2026)

| Was | Messwert | Urteil |
|---|---|---|
| Startpaket (index) | war 980 kB (272 kB gzip), jetzt 502 kB (146 kB gzip) | Hauptgewicht war die QR-Leseroutine (zxing, 1,5 MB Quelltext), jetzt erst beim Öffnen der Kamera geladen |
| api-Teil | 501 kB (142 kB gzip): Supabase (auth, realtime, storage, postgrest), react-router, qrcode | nötig, aber `realtime` (100 kB) und `storage` (116 kB) werden kaum genutzt: prüfen |
| 3D (Raum3D) | 830 kB, lädt nur beim Öffnen des Grundrisses | ok |
| Code | 205 Dateien, 0 tote Dateien nach Importgraph (Design-Teile laden per Glob) | sauber |
| Größter Brocken | `plan3d/motor.ts` 7.068 Zeilen (Begehen mit Resten für Mehrspieler, Fahrzeuge, Stockwerke) | schneiden, wenn 3D überarbeitet wird |
| Wörterbuch | 2.701 Einträge, davon ca. 1.085 ohne erkennbare Verwendung (Führung 256 von 262, Zeichner-Katalog, Umzüge, Figur) | aufräumen mit Prüfskript, vorsichtig (dynamische Schlüssel) |
| Datenbank | alle 33 Tabellen werden vom Code oder von Funktionen benutzt; Kistli-Reste entfernt (0065) | schlank, bis auf 2 leere Speicherordner |

## 2. Die Lücken gegen den Wunsch

1. **Produkte haben keinen eigenen QR-Code.** Es gibt Etiketten für Kisten (A4 bis A7, Raster 2x4, 3x7, 4x10, hoch und quer) und das
   Tür-Etikett, aber nicht für Bestandsposten, und der Scanner kennt nur Kisten und die Tür.
2. **Der Weg "scannen oder suchen, ändern, fertig" ist mehrere Seiten lang** (Tür, Bestand, Mitnehmen-Dialog). Ziel: ein Blatt.
3. **Funktionen je Konto gibt es nicht.** Zugang ist heute: Admin oder nicht, dazu Rolle je Lager. Das genügt, solange es nur das Lager
   gibt; eine zweite Funktion braucht eine Tabelle `funktionen` und `konto_funktionen` (Admin vergibt). Erst bauen, wenn die zweite kommt.
4. **Apple-Ecken:** Die Radien sind feste Werte (10 bis 24 px). Apples Ecken sind "continuous" (Superellipse), nicht kreisrund.
5. **Handy und Laptop sind nicht getrennt gedacht.** Laptop-Aufgaben (Lager einrichten, Grundriss, Etiketten drucken, Jahresinventur)
   und Handy-Aufgaben (rein, raus, scannen, mitnehmen) liegen in derselben Navigation.

## 3. Empfehlung

**Handy = Arbeit im Lager.** Eine Startseite mit drei großen Handgriffen: *Im Lager* (Status, eintragen oder austragen), *Scannen*,
*Suchen*. Nach dem Scan oder der Suche öffnet sich ein Blatt von unten mit dem Produkt, Menge mit Plus und Minus, "Mitnehmen" oder
"Dazulegen", ein Tipp zum Speichern. Bei "Im Lager" bleibt der Status oben sichtbar ("Du bist drin seit 14:05", Knopf "Verlassen").
Alles Weitere (Verlauf, Unterwegs) hinter einer Tab-Leiste unten, nicht im Menü.

**Laptop = Einrichten und Überblick.** Breite Ansicht mit Seitenleiste: Bestand als Tabelle (sortieren, filtern, mehrfach
auswählen), Grundriss und 3D, Etiketten drucken, Bundesländer, Konten und Rechte. Seltene, große Aufgaben (Inventur, Umzug des Lagers:
Ort je Produkt neu festlegen) bekommen eigene Seiten mit Massenänderung.

**Funktionen je Konto** (später): Tabelle `funktionen(key, titel)` und `konto_funktionen(user_id, key)`; der Admin schaltet je Konto
Funktionen ein. Die Navigation zeigt nur, was freigeschaltet ist; die Datenbank prüft es zusätzlich (Zeilenregel), nicht nur die Oberfläche.

**Apple-Ecken:** `border-radius` bleibt als Rückfall, dazu `corner-shape: superellipse(1.6)` (continuous corners) überall, wo es der
Browser kann; einheitliche Radius-Leiter nach Größe des Elements (Kachel 20, Karte 18, Knopf 13, Feld 12, Chip 999), konzentrische
Radien bei verschachtelten Flächen (Außenradius gleich Innenradius plus Abstand).

## 4. Stufen (je Stufe: bauen, prüfen, veröffentlichen)

| Stufe | Inhalt | Datenbank | Aufwand |
|---|---|---|---|
| 0 | Startpaket halbiert (erledigt 07.12.), tote Wörterbuch-Einträge entfernen, Realtime und Storage-Anteil prüfen | nein | klein |
| 1 | **Produkt-QR:** Adresse `/s/p/<id>`, Scanner löst Produkte auf, Produktblatt mit Mitnehmen; Etiketten für Produkte (klein, Raster 3x7 und 4x10, auch A5/A4) in `Labels` | nein (nur Lesen) | mittel |
| 2 | **Handy-Start und Ein-Blatt-Workflow:** Startseite mit Status "Im Lager", Scannen, Suchen; Tab-Leiste unten; Blatt für Menge und Mitnehmen | nein | mittel bis groß |
| 3 | **Laptop-Ansicht:** Seitenleiste, Tabelle mit Mehrfachauswahl, Inventur- und Umzugsseite (Ort je Produkt setzen) | evtl. Sammelfunktion | groß |
| 4 | **Apple-Ecken und Abstände:** Variablen, `corner-shape`, konzentrische Radien, Abstandsleiter; Sichtprüfung mit Bildschirmfotos auf Handy- und Laptop-Breite | nein | mittel |
| 5 | **Funktionen je Konto** (erst wenn die zweite Funktion kommt) | ja, 0066 | klein |

Jede Stufe: `npm run pruefen`, Bildschirmfotos (Handy 375 px, Laptop 1440 px, hell und dunkel), danach `veroeffentlichen`.
Echte Bedienprüfung mit Konto bleibt Sache des Besitzers (Claude tippt keine Passwörter).

## 5. Was dagegen spricht

- Stufe 2 und 3 verändern die Bedienung, die Nutzer schon kennen: vorher mit ein bis zwei echten Nutzern klären, nicht auf Verdacht.
- `corner-shape` kennt Safari noch nicht; dort bleibt es bei runden Ecken (kaum sichtbar, aber nicht identisch mit Apple).
- Ein Produkt-QR am Produkt selbst bedeutet viele kleine Aufkleber: bei einigen hundert Posten ist Drucken und Kleben die eigentliche Arbeit.
