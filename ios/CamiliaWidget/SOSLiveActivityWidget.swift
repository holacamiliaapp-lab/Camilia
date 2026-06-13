import ActivityKit
import SwiftUI
import WidgetKit

struct SOSLiveActivityView: View {
    let context: ActivityViewContext<SOSActivityAttributes>

    private var isCriticalHour: Bool { context.state.phase == "critical_hour" }

    var body: some View {
        if isCriticalHour {
            criticalHourView
        } else {
            sosView
        }
    }

    private var sosView: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
            VStack(alignment: .leading) {
                Text("Modo SOS")
                    .font(.headline)
                Text(context.state.message)
                    .font(.caption)
            }
            Spacer()
            Text("\(context.state.elapsedSeconds)s")
                .font(.caption.monospacedDigit())
        }
        .padding()
    }

    private var criticalHourView: some View {
        HStack(spacing: 12) {
            Image(systemName: "clock.badge.exclamationmark.fill")
                .font(.title2)
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 2) {
                Text("Tu hora crítica")
                    .font(.headline)
                Text(context.state.message)
                    .font(.caption)
                if let end = context.state.windowEndsAt {
                    Text(timerInterval: Date()...end, countsDown: true)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Text("Surfear ahora")
                .font(.caption.bold())
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.orange)
                .foregroundStyle(.white)
                .clipShape(Capsule())
        }
        .padding()
        .widgetURL(URL(string: "camilia://sos"))
    }
}

struct SOSLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SOSActivityAttributes.self) { context in
            SOSLiveActivityView(context: context)
                .activityBackgroundTint(Color.red.opacity(0.15))
        } dynamicIsland: { context in
            let isCritical = context.state.phase == "critical_hour"
            let icon = isCritical ? "clock.badge.exclamationmark.fill" : "exclamationmark.triangle.fill"
            let tint: Color = isCritical ? .orange : .red

            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: icon)
                        .foregroundStyle(tint)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.message)
                        .font(.caption)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if isCritical, let end = context.state.windowEndsAt {
                        Text(timerInterval: Date()...end, countsDown: true)
                            .font(.caption.monospacedDigit())
                    } else {
                        Text("\(context.state.elapsedSeconds)s")
                            .font(.caption.monospacedDigit())
                    }
                }
            } compactLeading: {
                Image(systemName: icon)
                    .foregroundStyle(tint)
            } compactTrailing: {
                if isCritical {
                    Image(systemName: "figure.surfing")
                        .foregroundStyle(tint)
                } else {
                    Text("\(context.state.elapsedSeconds)s")
                        .font(.caption2.monospacedDigit())
                }
            } minimal: {
                Image(systemName: icon)
                    .foregroundStyle(tint)
            }
        }
    }
}
