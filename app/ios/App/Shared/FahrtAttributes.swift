// Datenmodell der Live-Aktivität. Liegt in beiden Targets (App und
// FahrtWidget): mit kostenloser Apple-ID gibt es keine App Group, also teilen
// beide nur diesen Typ, keine Daten. Die App schickt den Stand, das Widget
// zeichnet ihn.
import Foundation
#if canImport(ActivityKit)
import ActivityKit

@available(iOS 16.1, *)
struct FahrtAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// wartet · fahrt · abseits · pause · ziel · ohnePlan
        var zustand: String
        /// Abweichung zum Plan in Sekunden, negativ = schneller. nil ohne Plan.
        var deltaSek: Int?
        /// Gefahrene Kilometer (mit Plan: auf der Route).
        var km: Double
        var gesamtKm: Double?
        /// Fahrzeit ohne Pausen beim letzten Stand …
        var fahrzeitSek: Int
        /// … und der Zeitpunkt, ab dem sie gezählt wird (Stand minus Fahrzeit).
        /// Damit läuft die Uhr im Widget selbst weiter, ohne sekündliche Updates.
        var zeitBasis: Date
        var ankunft: Date?
        var ankunftPlan: Date?
        var pauseMin: Int
    }

    var titel: String
    var unter: String
    var mitPlan: Bool
}
#endif
