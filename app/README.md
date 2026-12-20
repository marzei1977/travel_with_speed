# Freie Bahn als iPhone-App (Capacitor)

Native Hülle um die Web-App in `../routenplaner`. Sie bringt genau eines mit,
das der Browser nicht kann: **Ortung im Hintergrund** – die Aufzeichnung läuft
bei gesperrtem Bildschirm weiter.

**Stand 20.12.2026: auf dem eigenen iPhone (iOS 27.3) installiert und
gestartet; eine echte Fahrt damit steht aus.** Vorher im Simulator
(iPhone 18 Pro, iOS 27.2) Im Simulator geprüft, mit vorgetäuschter Fahrt
(144 km/h über `xcrun simctl location`):

- Planer startet, holt die Live-Daten, rechnet Routen mit Fahrstreifen
- Links zu Aufzeichnung und Auswertung führen auf die richtige Seite
- Standortabfrage erscheint mit dem deutschen Text aus der `Info.plist`
- Aufzeichnung läuft im Hintergrund und **bei gesperrtem Bildschirm** ohne
  Lücke weiter (183 Punkte in 3:03 min, einer je Sekunde)
- Fahrt bleibt über einen Neustart der App erhalten, Auswertung mit Karte geht

Offen ist, was nur ein echtes Gerät zeigt: echtes GPS, Akkuverbrauch auf
langer Fahrt, ob iOS die App nach Stunden im Hintergrund beendet.

## Aufbau

- `capacitor.config.json` – Kennung `de.marzei1977.freiebahn`, Web-Inhalt aus `../routenplaner`
- `ios/` – das Xcode-Projekt. `ios/App/App/Info.plist` enthält die Texte der
  Standortabfrage und den Hintergrundmodus `location`
- Plugin: `@capacitor-community/background-geolocation`
- **Live-Aktivität** (Sperrbildschirm, Dynamic Island) während der Aufzeichnung:
  - eigenes Plugin `ios/App/App/LiveAktivitaetPlugin.swift` (JS-Name `LiveAktivitaet`)
  - Widget-Erweiterung `ios/App/FahrtWidget/` (Ziel `FahrtWidget`, Kennung
    `de.marzei1977.freiebahn.Fahrt`)
  - die gemeinsamen Daten in `ios/App/Shared/FahrtAttributes.swift`
  - `NSSupportsLiveActivities` in der Info.plist
  - Die Seite schickt den Stand bei jeder Änderung von Minute, km oder Zustand,
    spätestens alle 30 s. Die Fahrzeit-Uhr zählt das System selbst.
  - Ohne bezahlten Entwickler-Account gibt es keine Push-Updates. Die Anzeige
    lebt also nur, solange die Aufzeichnung im Hintergrund läuft. Kommt 5 min
    nichts, steht „keine neuen Daten" da.
- `../routenplaner/plattform.js` – die einzige Stelle, an der die Seiten zwischen
  Browser und Hülle unterscheiden (Ortung, Datenquelle)

## Erster Bau

1. Xcode aus dem App Store installieren (rund 12 GB), einmal öffnen und die
   iOS-Plattform nachladen lassen.
2. Hier im Ordner:

   ```bash
   npm install
   npx cap sync ios
   npx cap open ios
   ```

3. In Xcode unter *Signing & Capabilities* mit der eigenen Apple-ID ein Team
   wählen. Ein kostenloses Konto genügt für das eigene iPhone; die App läuft
   dann jeweils 7 Tage.
4. iPhone anschließen, als Ziel wählen, starten. Bei der ersten Aufzeichnung
   den Standort erlauben.

### Stolpersteine beim ersten Mal

- **Entwicklermodus fehlt in den Einstellungen:** iOS zeigt ihn erst, nachdem
  Xcode das iPhone einmal angesprochen hat (Window → Devices and Simulators,
  iPhone auswählen, ▶ drücken). Danach unter Datenschutz & Sicherheit ganz unten.
- **`xcodebuild` nimmt ein iPhone ohne Entwicklermodus nicht an** („Timed out
  waiting for all destinations") – erst den Modus einschalten.
- **„invalid code signature … not been explicitly trusted":** auf dem iPhone
  unter Allgemein → VPN & Geräteverwaltung der eigenen Apple-ID vertrauen.
- **`de.freiebahn.app` war bei Apple vergeben**, deshalb `de.marzei1977.freiebahn`.
- Mit kostenloser Apple-ID läuft die App 7 Tage, dann neu installieren.

### Von der Kommandozeile aufs iPhone

```bash
cd app/ios/App
xcodebuild -project App.xcodeproj -scheme App -configuration Debug \
  -destination "id=<UDID>" -derivedDataPath /tmp/freiebahn-device \
  -allowProvisioningUpdates -allowProvisioningDeviceRegistration build
xcrun devicectl device install app --device <UDID> /tmp/freiebahn-device/Build/Products/Debug-iphoneos/App.app
xcrun devicectl device process launch --device <UDID> de.marzei1977.freiebahn
```

Die UDID zeigt `xcrun devicectl list devices`.

## Nach jeder Änderung an der Web-App

```bash
npx cap sync ios
```

Das kopiert `../routenplaner` in die App. Die Daten (`data/*.json`) holt die App
bei jedem Start frisch von der Live-Seite und nimmt die eingepackten nur ohne Netz.

## Was beim ersten Test zu prüfen ist

- Startet die App und zeigt den Planer mit Karte?
- Führen die Links zu „Fahrt aufzeichnen" und „auswerten" auf die richtige Seite?
  (Die Hülle liefert für Adressen ohne Dateiname immer die Startseite – deshalb
  nennen alle Seitenlinks `index.html` ausdrücklich.)
- Läuft die Aufzeichnung bei gesperrtem Bildschirm lückenlos weiter? Prüfen über
  die Punktzahl und über die Auswertung der Fahrt.
- Akkuverbrauch auf einer langen Fahrt.

## Fallen

- **App-eigene Plugins meldet `ViewController.swift` an** (`registerPluginInstance`),
  denn `cap sync` kennt nur Plugins aus npm-Paketen. Den Controller setzt
  **`SceneDelegate.swift`** ein. Das Storyboard verweist zwar auch darauf, wird
  aber nie geladen. Stand dort weiter `CAPBridgeViewController()`, kam der Aufruf
  ins Leere, und `plattform.js` schluckt solche Fehler. Im Protokoll steht beim
  Start „LiveAktivitaet: Plugin angemeldet".
- **Fahrzeit auf dem Sperrbildschirm mit `Text(timerInterval:…)`**, nicht mit
  `Text(datum, style: .timer)`. Letzteres zeigte dort „<1 Minute".
- **`Capacitor.registerPlugin` gibt es ohne Bundler nicht.** Die Seiten laden
  kein `@capacitor/core`; die native Bridge bietet nur `nativeCallback` und
  `nativePromise`. `plattform.js` spricht das Plugin darüber an. Im Browser fiel
  das nicht auf, erst im Simulator („cap.registerPlugin is not a function").
- **Testfahrten im Simulator unter 5 km wertet die Auswertung nicht aus**
  (`MIN_BLOCK_KM` in `fahrt/index.html`, gegen Rangieren und Parkplatzsuche).
  Für einen vollständigen Test gut drei Minuten mit `--speed=40` fahren lassen.
- **iCloud lagert Projektdateien aus** (siehe CLAUDE.md); dann hängt
  `npx cap sync` ohne Meldung.

## Bekannte Grenzen

- Schließt iOS die App im Hintergrund ganz, endet die Aufzeichnung. Gesichert
  ist dann alles bis zur letzten vollen Minute; die Fahrt steht als
  „unvollständig beendet" in der Liste.
- Start und Stopp nur per Knopf. Automatischer Start an einem Lieblingsort fehlt.
- Die Kennung `de.marzei1977.freiebahn` lässt sich nach der ersten Einreichung im Store
  nicht mehr ändern. Die Markenrecherche zum Namen steht noch aus.
