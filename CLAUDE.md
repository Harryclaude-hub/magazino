# Magazino (bis 14.11.2026 Kistly, danach kurz Fundkiste): Regeln fuer Claude

Diese Datei liest jede Claude-Sitzung in diesem Repo, auch in der Cloud.
Das Repo ist OEFFENTLICH. Was hier steht, darf jeder lesen.

## Mit wem du arbeitest

Karam, Eigentuemer von Magazino. Das Programm hiess bis 14.11.2026 Kistly, am 14.11. kurz Fundkiste; Lagerly ist darin aufgegangen und gibt es nicht mehr. Er spricht Deutsch, oft per Sprachnachricht
(Tippfehler und Woerter wie "TwoXX" sind Spracherkennung).

- **Jede Antwort beginnt mit "Passt, Karam."** Bei einer reinen
  Designaufgabe stattdessen mit "Jawohl, Chef."
- **Kein langer Gedankenstrich (U+2014), nirgends.** Nicht in Antworten,
  nicht im Quelltext, nicht in Kommentaren, nicht in Commit-Nachrichten.
- **Braucht Claude etwas von Karam** (Konto, Schluessel, Klick im
  Dashboard, Foto, Freigabe): immer als nummerierte Schritt-fuer-Schritt-
  Anleitung in Stichpunkten, mit direkten Links zu den Anbietern.
- Einfache Sprache, keine Fachbegriffe ohne Erklaerung.

## Was nie passieren darf

- **Kein Zugangscode, kein API-Schluessel, kein Passwort** in eine Datei,
  eine Commit-Nachricht oder das Repo. Nie nach einem Schluessel im Chat
  fragen; Karam traegt Schluessel selbst als Function Secret ein.
- **Kein `service_role`-Schluessel.** Nie danach fragen, nie benutzen.
- **Nichts gegen eine Datenbank ausfuehren, ohne dass Karam es gesagt
  hat.** Seine stehende Regel fuer diesen Umbau: jede Migration erst in
  einem `do $$`-Block durchspielen, der am Ende mit `raise exception` den
  Bericht ausgibt und damit alles zurueckrollt, Bericht zeigen, dann
  anwenden.
- **Magazino hat genau ein Supabase-Projekt: `vqpirkgvclfsduklnnzv`** (im Dashboard noch "kistly" genannt). Jedes
  andere Supabase-Projekt in Karams Konto gehoert zu anderen Programmen
  und ist tabu, weder lesend noch schreibend, auch nicht "nur kurz".
- Claude tippt keine Passwoerter in Anmeldefelder.

## Hausregeln im Code

- Datenbankzugriffe nur in `src/lib/api.ts` (und `src/lib/bildki.ts` fuer
  die Bilderkennung). Keine zweite Abfrage in einer Seite.
- `prefix`, `seq` und `code` einer Kiste vergibt nur die Datenbank.
- Angewandte Migrationen werden nie geaendert, ein Fehler bekommt eine
  neue Nummer. Angewandt sind 0001 bis 0066 (0050 bis 0055 sind der Lagerumbau, 0066 Zugang je Lager und Geld).
- Woerterbuecher in `src/lib/i18n/bausteine`: jeder Eintrag hat `de`. Arabisch ist seit
  E105 (19.11.2026) entfernt, es gibt nur Deutsch. Der volle zweisprachige Stand liegt im
  Kistli-Repo und in der Git-Marke `kistly-umzugsprogramm`.
- Laden, Fehler und leer sind drei verschiedene Zustaende. Kein Fehler
  wird still geschluckt.
- Dialoge setzen ihren Zustand beim Oeffnen zurueck.
- Design ist eine eigene, loeschbare Schicht in `src/design` (Farben und
  Groessen nur ueber CSS-Variablen, Bewegung hinter den Stufen ruhig,
  normal, voll). Bei Designauftraegen nie Logik aendern.

## Pruefen vor jedem Commit

```
npx tsc -b                        Typpruefung, muss still durchlaufen
npx oxlint                        nur Warnungen erlaubt
npm run build                     wie auf GitHub
node scripts/woerter-pruefen.mjs  bekannt: 8 Meldungen bei *.eins
node scripts/szene-pruefen.mjs    dazu geometrie-, zeichner-, kollision-,
                                  moebel-, aussen-, physik-,
                                  moebel-tragen-, bedienung-, kalender- und
                                  fuzzy-pruefen
(Die Pruefungen der Siedlung, Stadt, Minikarte, Fahrzeuge und Figur sind mit diesem Code entfernt;
sie leben im Kistli-Repo und in der Git-Marke `kistly-umzugsprogramm`.)
Wo jemand wohnt (Siedlung, Adresse, Stockwerk), steht nie im Code, nur
in der Datenbank.
```

Dazu: keine Schluessel im Diff, kein U+2014, keine Wegwerf-Testseiten.
Commit-Nachrichten auf Deutsch, am Ende die Co-Authored-By-Zeile.
Seit 20.11.2026 baut GitHub NICHT mehr bei jedem Push (Rechenzeit kostet Geld, siehe docs/GITHUB-KOSTEN-2026-11-20.md). Veroeffentlichen: `node scripts/veroeffentlichen.mjs` (baut den letzten Commit lokal, legt ihn auf den Zweig gh-pages). **Nach jedem Push von Code immer `node scripts/veroeffentlichen.mjs` ausfuehren** (ohne das kommt die neue Version nicht auf die Seite, weil GitHub Actions fuer das Konto gesperrt sind). Das Repo ist seit 20.11.2026 OEFFENTLICH und muss es bleiben, solange die GitHub-Abrechnung nicht geklaert ist: ein privates Repo verliert die Seite (siehe docs/GITHUB-KOSTEN-2026-11-20.md, Abschnitt 6).

## Wo der Stand steht

- `docs/UEBERGABE.md`: aktueller Stand und naechste Schritte (zuerst lesen).
- `docs/ARCHITEKTUR.md`: wie Magazino gebaut ist und warum (zum Erklaeren, Frontend bis Datenbank).
- `rework/01-lager-umbau/`: Plan und Haekchenliste des Umbaus zum Lagerprogramm (E103).
- `docs/grundriss/BAUPLAN.md`: der Bauplan des Grundrisses (Datenmodell, Regeln).
- `docs/grundriss/STAND.md`: Stand nach der letzten fertigen Etappe.
- `docs/keller/`: Archiv der frueheren Uebergaben und des alten Fahrplans (Kistly-Zeit), nur zum Nachschlagen.
- `docs/ENTSCHEIDUNGEN.md` und `docs/BEKANNTE-SCHULDEN.md`: Entscheidungen mit Herkunft, offene Punkte (fuer Reviewer).

## Name und Adresse (seit 14.11.2026)

- Das Programm heisst **Magazino** (blaues Logo mit M), Adresse https://harryclaude-hub.github.io/magazino/
  (Repo `Harryclaude-hub/magazino`, vorher `fundkiste`, davor `kistly`).
- **Kistli lebt wieder als eigenes Programm** im Repo `Harryclaude-hub/kistly` (privat, Stand
  vor allen Umbauten, mit Zimmern, Moebeln, Chat, 3D-Wohnung, zweisprachig). Es braucht eine
  eigene Datenbank (noch nicht angelegt, siehe docs/UEBERGABE.md); bis dahin baut sein Workflow
  nicht. Das fruehere kleine Weiterleitungs-Repo heisst jetzt `kistly-weiterleitung` (Seite aus).
  /fundkiste/ gibt es nicht mehr.
- Bewusst NICHT umbenannt, weil unsichtbar und mit Daten verknuepft: Ablehnungs-Kennungen
  `kistly:...` in der Datenbank, localStorage-Schluessel `kistly.*`, CSS-Klassen, Ordner
  `C:\Users\Home\kistly`.
