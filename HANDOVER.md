# Übergabe – Freie Bahn

Stand: 20.12.2026. Für die nächste Sitzung oder jemanden, der übernimmt.
Dauerhafte Regeln und Modellstand stehen in `CLAUDE.md`, Modellannahmen in
`routenplaner/README.md`, der App-Weg in `APP-PLAN.md`. Diese Datei sagt nur, **wo
die Arbeit gerade steht und was als Nächstes kommt.**

## In einem Satz

Der Routenplaner läuft live als Web-App; als iPhone-App („Freie Bahn") ist er
auf dem eigenen iPhone installiert und gestartet. Ob die Aufzeichnung auf einer
echten Fahrt bei gesperrtem Bildschirm durchhält, ist noch nicht geprüft.

## Was seit Mitte November dazukam

| Bereich | Stand |
|---|---|
| Verkehrsmodell | an fünf GPX-Fahrten kalibriert, LKW-Gewicht 15, Rohrbrunn 3 Spuren |
| Fahrstreifen | je Kilometer aus OSM (`speedgrid.json`, Feld `spuren`); Anteil „3 Spuren" und „3 Spuren + unbegrenzt" je Route, Sortierung danach |
| Abgleichswerkzeug | `scripts/abgleich-fahrt.mjs`, mit Baustellenstand des Fahrttags und Niederschlag je Kilometer (Open-Meteo) |
| Lieblingsorte/-strecken | in der Suche, lokal gespeichert (Baustein 1) |
| Fahrtauswertung | Tempoprofil, Vorhersage gegen gefahren, Verlauf je Strecke (Baustein 3) |
| Rechenkern | `routenplaner/modell.js` für Browser und Node; `index.html` und `audit-route.mjs` haben noch eigene Kopien |
| Name | „Freie Bahn" statt „Linke Spur" (technische Kennungen behalten den alten Namen) |
| iPhone-App | Capacitor-Hülle in `app/`, Hintergrund-Ortung über Plugin, im Simulator voll geprüft, auf dem iPhone installiert (Baustein 2) |
| Plan | `APP-PLAN.md` mit Recht und Diensten, Namen, Store-Texten |
| Bedienung | untere Leiste (`leiste.js`): Navigation, Aufzeichnen, Auswerten, Über; Über-Seite mit Datenstand; neues Icon (`icons/icon.svg`) |
| Live-Vergleich | „Diese Route fahren" legt den Plan je km ab (`routenplaner:fahrplan`), Aufzeichnen zeigt ± Minuten gegen den Plan; Pausen ab 3 min herausgerechnet. Nur im Browser mit vorgetäuschter Fahrt geprüft |
| Live-Aktivität | Sperrbildschirm und Dynamic Island zeigen während der Aufzeichnung ± Minuten, km, Fahrzeit und Ankunft (`app/README.md`). Im Simulator gesperrt und im Hintergrund geprüft; auf dem iPhone installiert, eine echte Fahrt steht aus |
| Wunschtempo | Schieberegler 110–180 km/h in 5er-Schritten (vorher Zahlenfeld 80–260; ältere Werte außerhalb werden auf den Rand gesetzt) |

Alles ist gepusht (letzter eigener Commit `98883d7`).

## Nächste Schritte, in dieser Reihenfolge

1. **Erste echte Fahrt mit der iPhone-App.** Aufzeichnung starten, Standort
   erlauben (später „Immer"), iPhone sperren, mindestens 5 km fahren, beenden,
   auswerten. Lückenlos heißt rund ein Punkt je Sekunde. GPX über den Knopf
   „GPX" exportieren und nach `Strecken GPS/` legen.
2. **Diese Fahrt abgleichen:**
   `node routenplaner/scripts/abgleich-fahrt.mjs "Strecken GPS/<datei>.gpx"`.
   Eine Werktagsfahrt über die **A61** wäre besonders wertvoll (LKW-Abzug dort
   unbelegt), ebenso weitere **nasse** Fahrten (Regenabschlag bisher nur an
   einer Fahrt belegt).
3. **Store-Fassung vorbereiten** (siehe `APP-PLAN.md`, „Was dafür in der App
   anders sein muss"): Wunschtempo-Feld umbenennen, Vorgabe 130 in der
   Store-Fassung, Texte ohne „Ø 147 km/h". Noch nichts davon umgesetzt.
4. **Vor jedem Verkauf:** Lizenz der Autobahn-GmbH-Daten klären (offen, wichtigster
   Punkt), OSRM-Demo, OSM-Kacheln und Photon durch bezahlte Dienste ersetzen,
   Markenrecherche „Freie Bahn" beim DPMA.
5. Danach Baustein 4 (Datenspende, Empfangsdienst in der EU) und 5 (TestFlight, Store).

## Offene Entscheidungen beim Nutzer

- Nur iPhone oder auch Android?
- Wer ist Verantwortlicher für gespendete Daten (Datenschutzerklärung)?
- Kostenlos oder bezahlt? Apple-Entwicklerkonto (99 $/Jahr) ab TestFlight nötig.
- Ohne Konto starten (Empfehlung im Plan) oder mit?

## iPhone-App: das Wichtigste zum Betrieb

- Kennung `de.marzei1977.freiebahn` (`de.freiebahn.app` war bei Apple vergeben).
  Signiert mit der kostenlosen Apple-ID → **läuft 7 Tage**, dann neu installieren.
- Neu bauen und aufs angeschlossene iPhone bringen: Befehle in `app/README.md`,
  Abschnitt „Von der Kommandozeile aufs iPhone". UDID: `xcrun devicectl list devices`.
- Änderungen an der Web-App kommen nur per `npx cap sync ios` (im Ordner `app/`)
  und Neuinstallation in die App. Die Daten (`data/*.json`) holt die App bei
  jedem Start von der Live-Seite.
- Im Simulator testen: `xcrun simctl location booted start --speed=40 …` täuscht
  eine Fahrt vor; unter 5 km wertet die Auswertung nicht aus.

## Fallen, die in diesen Sitzungen Zeit gekostet haben

- **iCloud lagert Projektdateien aus** (`ls -lO` zeigt `dataless`). Dann hängen
  `git status`, `npx cap sync` und der Vorschau-Server ohne Meldung. Zweimal
  passiert. Abhilfe steht in `CLAUDE.md`; dauerhaft hilft nur, das Projekt aus
  `Documents` herauszulegen (nicht gemacht, Entscheidung des Nutzers).
  Dabei entstehen auch Doppelkopien mit „ 2" im Namen.
- **`npx cap …` nur im Ordner `app/`**, im Projektordner scheitert es mit
  „could not determine executable to run".
- **Kein `Capacitor.registerPlugin` ohne Bundler** – `plattform.js` nutzt
  `nativeCallback`/`nativePromise`. Fiel im Browser nicht auf.
- **Seitenlinks immer mit `index.html`**, die Hülle liefert sonst die Startseite.
- **`sw.js` `VERSION` hochzählen** bei jeder Änderung an geladenen Dateien (jetzt v12).
- **Entwicklermodus** am iPhone erscheint erst, nachdem Xcode das Gerät angesprochen hat.

## Daten, die nicht im Repo liegen

- `Strecken GPS/` – sechs GPX-Dateien (Sept. bis 15.11.2026), Grundlage der Kalibrierung.
- IndexedDB `linke-spur` auf den Geräten – selbst aufgezeichnete Fahrten.
- localStorage `routenplaner:favoriten`, `routenplaner:fahrten`,
  `routenplaner:wunschgeschwindigkeit` – Lieblingsorte, gespeicherte Auswertungen.

## Arbeitsweise mit dem Nutzer

Antworten auf Deutsch. Lokal committen, **nur auf ausdrückliche Aufforderung
pushen**, vorher `git pull --rebase origin main` (der Bot committet laufend in
`data/`). Datendateien nie per `Read` öffnen, nur gezielt per `node` abfragen.
