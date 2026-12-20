// Live-Aktivität der laufenden Aufzeichnung: Sperrbildschirm und Dynamic Island.
// Die eine Zahl, die beim Fahren zählt, ist die Abweichung zum Plan – groß,
// grün wenn schneller, orange wenn langsamer. Ohne Plan: Kilometer und Fahrzeit.
import ActivityKit
import SwiftUI
import WidgetKit

@main
struct FahrtWidgetBundle: WidgetBundle {
    var body: some Widget { FahrtLiveActivity() }
}

private let gruen = Color(red: 0.19, green: 0.82, blue: 0.35)
private let orange = Color(red: 1.0, green: 0.62, blue: 0.04)
private let blau = Color(red: 0.04, green: 0.52, blue: 1.0)

extension FahrtAttributes.ContentState {
    /// "−4 min", "+3 min", "±0 min"
    var deltaText: String {
        guard let d = deltaSek else { return "–" }
        let m = Int((Double(abs(d)) / 60).rounded())
        return m == 0 ? "±0 min" : "\(d < 0 ? "−" : "+")\(m) min"
    }
    var deltaKurz: String {
        guard let d = deltaSek else { return "–" }
        let m = Int((Double(abs(d)) / 60).rounded())
        return m == 0 ? "±0" : "\(d < 0 ? "−" : "+")\(m)"
    }
    var deltaFarbe: Color {
        guard let d = deltaSek, zustand == "fahrt" || zustand == "ziel" || zustand == "pause" else { return .secondary }
        return abs(d) < 30 ? .primary : (d < 0 ? gruen : orange)
    }
    var hinweis: String {
        switch zustand {
        case "wartet": return "Vergleich beginnt auf der Route"
        case "abseits": return "abseits der Route"
        case "pause": return "Pause \(pauseMin) min"
        case "ziel": return "am Ziel"
        case "ohnePlan": return "ohne Plan"
        default:
            guard let d = deltaSek else { return "" }
            return abs(d) < 30 ? "genau im Plan" : (d < 0 ? "schneller als geplant" : "langsamer als geplant")
        }
    }
    var kmText: String {
        let k = Int(km.rounded())
        if let g = gesamtKm { return "\(k) von \(Int(g.rounded())) km" }
        return "\(k) km"
    }
    var uhrLaeuft: Bool { zustand != "pause" && zustand != "ziel" }
}

/// Fahrzeit: läuft im Widget selbst weiter (Text mit Zeitstil), in der Pause steht sie.
struct FahrzeitText: View {
    let s: FahrtAttributes.ContentState
    var body: some View {
        if s.uhrLaeuft {
            // Ausdrücklich ein vorwärts zählender Zeitraum – der bloße Zeitstil
            // erscheint auf dem Sperrbildschirm als "<1 Minute".
            Text(timerInterval: s.zeitBasis...Date.distantFuture, countsDown: false, showsHours: true)
                .monospacedDigit()
        } else {
            Text(String(format: "%d:%02d", s.fahrzeitSek / 3600, (s.fahrzeitSek / 60) % 60)).monospacedDigit()
        }
    }
}

struct SperrbildschirmAnsicht: View {
    let context: ActivityViewContext<FahrtAttributes>
    var body: some View {
        let s = context.state
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "road.lanes")
                Text(context.attributes.titel).lineLimit(1)
                Spacer()
                FahrzeitText(s: s).frame(maxWidth: 80, alignment: .trailing)
            }
            .font(.caption).foregroundStyle(.secondary)

            if context.attributes.mitPlan {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(s.zustand == "wartet" ? "–" : s.deltaText)
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(s.deltaFarbe)
                        .monospacedDigit()
                    Text(context.isStale ? "keine neuen Daten" : s.hinweis)
                        .font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                }
                ProgressView(value: min(s.km, s.gesamtKm ?? s.km), total: max(s.gesamtKm ?? 1, 0.1))
                    .tint(blau)
                HStack {
                    Text(s.kmText)
                    Spacer()
                    if let a = s.ankunft {
                        Text("Ankunft ") + Text(a, style: .time)
                        if let p = s.ankunftPlan { Text("(Plan ") + Text(p, style: .time) + Text(")") }
                    }
                }
                .font(.caption).foregroundStyle(.secondary)
            } else {
                HStack(alignment: .firstTextBaseline) {
                    Text(s.kmText).font(.system(size: 34, weight: .bold, design: .rounded)).monospacedDigit()
                    Spacer()
                    Text(context.isStale ? "keine neuen Daten" : "wird aufgezeichnet")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
    }
}

struct FahrtLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FahrtAttributes.self) { context in
            SperrbildschirmAnsicht(context: context)
                .activityBackgroundTint(Color.black.opacity(0.75))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let s = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(context.attributes.mitPlan ? s.deltaText : s.kmText)
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundStyle(context.attributes.mitPlan ? s.deltaFarbe : .primary)
                            .monospacedDigit()
                        Text(s.hinweis).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        FahrzeitText(s: s).font(.headline)
                        if let a = s.ankunft {
                            (Text("an ") + Text(a, style: .time)).font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    if let g = s.gesamtKm {
                        VStack(spacing: 4) {
                            ProgressView(value: min(s.km, g), total: max(g, 0.1)).tint(blau)
                            Text(s.kmText).font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                }
            } compactLeading: {
                Image(systemName: "road.lanes").foregroundStyle(blau)
            } compactTrailing: {
                Text(context.attributes.mitPlan ? s.deltaKurz : "\(Int(s.km.rounded()))")
                    .foregroundStyle(context.attributes.mitPlan ? s.deltaFarbe : .primary)
                    .monospacedDigit()
            } minimal: {
                Text(context.attributes.mitPlan ? s.deltaKurz : "\(Int(s.km.rounded()))")
                    .foregroundStyle(context.attributes.mitPlan ? s.deltaFarbe : .primary)
                    .monospacedDigit()
            }
        }
    }
}
