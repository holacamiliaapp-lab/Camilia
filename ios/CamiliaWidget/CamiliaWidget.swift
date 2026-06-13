import WidgetKit
import SwiftUI

struct StreakEntry: TimelineEntry {
    let date: Date
    let streak: Int
    let clarity: Double
    let insight: String
}

struct StreakProvider: TimelineProvider {
    func placeholder(in context: Context) -> StreakEntry {
        StreakEntry(date: Date(), streak: 7, clarity: 0.45, insight: "Cada día aclara tu mente.")
    }

    func getSnapshot(in context: Context, completion: @escaping (StreakEntry) -> Void) {
        completion(currentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StreakEntry>) -> Void) {
        let entry = currentEntry()
        let timeline = Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(3600)))
        completion(timeline)
    }

    private func currentEntry() -> StreakEntry {
        let defaults = UserDefaults(suiteName: "group.com.camilia.app")
        return StreakEntry(
            date: Date(),
            streak: defaults?.integer(forKey: "currentStreak") ?? 0,
            clarity: defaults?.double(forKey: "clarityLevel") ?? 0,
            insight: defaults?.string(forKey: "lastInsight") ?? "Cada día sin azúcar aclara tu mente."
        )
    }
}

struct CamiliaWidgetView: View {
    let entry: StreakEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "leaf.fill")
                    .foregroundStyle(.green)
                Text("Camilia")
                    .font(.caption.bold())
                Spacer()
                Text("\(entry.streak)d")
                    .font(.title2.bold())
                    .foregroundStyle(.green)
            }

            ProgressView(value: entry.clarity)
                .tint(.green)

            Text(entry.insight)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            Link(destination: URL(string: "camilia://sos")!) {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                    Text("SOS Antojo")
                        .font(.caption.bold())
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(Color.red.opacity(0.9))
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding()
    }
}

struct CamiliaHomeWidget: Widget {
    let kind = "CamiliaWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: StreakProvider()) { entry in
            CamiliaWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Camilia")
        .description("Tu racha y botón SOS rápido.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct CamiliaWidgetBundle: WidgetBundle {
    var body: some Widget {
        CamiliaHomeWidget()
        SOSLiveActivityWidget()
    }
}
