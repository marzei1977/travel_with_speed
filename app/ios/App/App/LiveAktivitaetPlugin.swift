// Live-Aktivität (Sperrbildschirm, Dynamic Island) für die laufende Aufzeichnung.
// Die Seite aufzeichnen/ ruft das über plattform.js auf; im Browser gibt es
// das nicht. Aktualisiert wird nur lokal aus der App – Push bräuchte ein
// bezahltes Entwicklerkonto und einen Server.
import Foundation
import Capacitor
#if canImport(ActivityKit)
import ActivityKit
#endif

@objc(LiveAktivitaetPlugin)
public class LiveAktivitaetPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "LiveAktivitaetPlugin"
    public let jsName = "LiveAktivitaet"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "starten", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "aktualisieren", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "beenden", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "aufraeumen", returnType: CAPPluginReturnPromise),
    ]

    /// Activity<FahrtAttributes>, als Any wegen der Verfügbarkeit erst ab iOS 16.2.
    private var aktivitaet: Any?

    /// Ohne neue Meldung gilt der Stand nach fünf Minuten als veraltet – das
    /// Widget zeigt dann, dass es nichts Neues weiß, statt alte Zahlen.
    private static let veraltetNach: TimeInterval = 300

    @objc func starten(_ call: CAPPluginCall) {
        NSLog("LiveAktivitaet: starten")
        #if canImport(ActivityKit)
        guard #available(iOS 16.2, *) else { call.resolve(["laeuft": false, "grund": "iOS zu alt"]); return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            NSLog("LiveAktivitaet: in den Einstellungen ausgeschaltet")
            call.resolve(["laeuft": false, "grund": "Live-Aktivitäten sind in den Einstellungen aus"]); return
        }
        let attr = FahrtAttributes(titel: call.getString("titel") ?? "Fahrt",
                                   unter: call.getString("unter") ?? "",
                                   mitPlan: call.getBool("mitPlan") ?? false)
        let stand = Self.stand(aus: call)
        Task {
            // Reste einer abgebrochenen Aufzeichnung zuerst wegräumen.
            for alt in Activity<FahrtAttributes>.activities { await alt.end(nil, dismissalPolicy: .immediate) }
            do {
                let neu = try Activity.request(
                    attributes: attr,
                    content: ActivityContent(state: stand, staleDate: Date().addingTimeInterval(Self.veraltetNach)),
                    pushType: nil)
                self.aktivitaet = neu
                NSLog("LiveAktivitaet: läuft (%@)", neu.id)
                call.resolve(["laeuft": true])
            } catch {
                NSLog("LiveAktivitaet: abgelehnt – %@", String(describing: error))
                call.resolve(["laeuft": false, "grund": error.localizedDescription])
            }
        }
        #else
        call.resolve(["laeuft": false])
        #endif
    }

    @objc func aktualisieren(_ call: CAPPluginCall) {
        #if canImport(ActivityKit)
        guard #available(iOS 16.2, *), let a = aktivitaet as? Activity<FahrtAttributes> else { call.resolve(); return }
        let stand = Self.stand(aus: call)
        Task {
            await a.update(ActivityContent(state: stand, staleDate: Date().addingTimeInterval(Self.veraltetNach)))
            call.resolve()
        }
        #else
        call.resolve()
        #endif
    }

    /// Mit Schlussstand beenden; er bleibt eine Viertelstunde auf dem Sperrbildschirm.
    @objc func beenden(_ call: CAPPluginCall) {
        #if canImport(ActivityKit)
        guard #available(iOS 16.2, *) else { call.resolve(); return }
        let stand = Self.stand(aus: call)
        let a = aktivitaet as? Activity<FahrtAttributes>
        aktivitaet = nil
        Task {
            let alle = a.map { [$0] } ?? Activity<FahrtAttributes>.activities
            for x in alle {
                await x.end(ActivityContent(state: stand, staleDate: nil), dismissalPolicy: .after(Date().addingTimeInterval(15 * 60)))
            }
            call.resolve()
        }
        #else
        call.resolve()
        #endif
    }

    /// Alles sofort entfernen – beim Öffnen der Seite ohne laufende Aufzeichnung.
    @objc func aufraeumen(_ call: CAPPluginCall) {
        #if canImport(ActivityKit)
        guard #available(iOS 16.2, *) else { call.resolve(); return }
        if aktivitaet != nil { call.resolve(); return }   // läuft gerade, nicht anfassen
        Task {
            for x in Activity<FahrtAttributes>.activities { await x.end(nil, dismissalPolicy: .immediate) }
            call.resolve()
        }
        #else
        call.resolve()
        #endif
    }

    #if canImport(ActivityKit)
    @available(iOS 16.1, *)
    private static func stand(aus call: CAPPluginCall) -> FahrtAttributes.ContentState {
        let datum = { (k: String) -> Date? in call.getDouble(k).map { Date(timeIntervalSince1970: $0 / 1000) } }
        let fahrzeit = call.getInt("fahrzeitSek") ?? 0
        return FahrtAttributes.ContentState(
            zustand: call.getString("zustand") ?? "fahrt",
            deltaSek: call.getInt("deltaSek"),
            km: call.getDouble("km") ?? 0,
            gesamtKm: call.getDouble("gesamtKm"),
            fahrzeitSek: fahrzeit,
            zeitBasis: Date().addingTimeInterval(-Double(fahrzeit)),
            ankunft: datum("ankunft"),
            ankunftPlan: datum("ankunftPlan"),
            pauseMin: call.getInt("pauseMin") ?? 0)
    }
    #endif
}
