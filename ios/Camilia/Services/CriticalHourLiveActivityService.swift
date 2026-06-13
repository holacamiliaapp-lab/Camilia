import ActivityKit
import Foundation

/// Lanza una Live Activity en la pantalla de bloqueo cuando el usuario
/// está dentro de su ventana de hora crítica (del fingerprint/perfiles).
/// Es un recordatorio de hábito con protocolo de 2 minutos, no una alerta médica.
@MainActor
final class CriticalHourLiveActivityService {
    static let shared = CriticalHourLiveActivityService()

    private var activity: Activity<SOSActivityAttributes>?
    private let lastShownKey = "criticalHourActivityLastShown"

    private init() {}

    /// Llamar al abrir la app o volver a foreground. Si estamos dentro de
    /// una ventana crítica (hora crítica → +60 min) y hoy no se mostró ya
    /// para esa hora, lanza la Live Activity con countdown.
    func checkAndStartIfNeeded() async {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        await ModuleProfileService.shared.loadAllActive()
        await DailyProtocolService.shared.loadSugarProfile()

        var criticalHours = Set<Int>()
        for module in WellnessModule.allCases {
            for text in ModuleProfileService.shared.criticalHours(for: module) {
                if let hour = parseHour(from: text) { criticalHours.insert(hour) }
            }
        }
        if let sugarHours = DailyProtocolService.shared.sugarProfile?.personalizedProtocol.criticalHours {
            for text in sugarHours {
                if let hour = parseHour(from: text) { criticalHours.insert(hour) }
            }
        }

        let now = Date()
        let calendar = Calendar.current
        let currentHour = calendar.component(.hour, from: now)

        guard criticalHours.contains(currentHour) else { return }

        // Una vez al día por hora crítica
        let marker = "\(calendar.startOfDay(for: now).timeIntervalSince1970)_\(currentHour)"
        guard UserDefaults.standard.string(forKey: lastShownKey) != marker else { return }

        let windowEnd = calendar.date(
            bySettingHour: currentHour,
            minute: 59,
            second: 59,
            of: now
        ) ?? now.addingTimeInterval(3600)

        let attributes = SOSActivityAttributes(startedAt: now)
        let state = SOSActivityAttributes.ContentState(
            message: "Es tu hora crítica. 2 minutos contigo y pasa.",
            elapsedSeconds: 0,
            phase: "critical_hour",
            windowEndsAt: windowEnd
        )

        activity = try? Activity.request(
            attributes: attributes,
            content: .init(state: state, staleDate: windowEnd),
            pushType: nil
        )

        if activity != nil {
            UserDefaults.standard.set(marker, forKey: lastShownKey)
        }
    }

    func end() {
        guard let activity else { return }
        let state = SOSActivityAttributes.ContentState(
            message: "Ventana superada",
            elapsedSeconds: 0,
            phase: "complete"
        )
        Task {
            await activity.end(.init(state: state, staleDate: nil), dismissalPolicy: .immediate)
        }
        self.activity = nil
    }

    private func parseHour(from text: String) -> Int? {
        let lower = text.lowercased()
        if let match = lower.range(of: #"\d{1,2}"#, options: .regularExpression) {
            let num = Int(lower[match]) ?? 0
            if lower.contains("pm") || lower.contains("tarde"), num < 12 { return num + 12 }
            return num
        }
        switch lower {
        case let s where s.contains("mañana"): return 9
        case let s where s.contains("tarde"): return 17
        case let s where s.contains("noche"): return 21
        default: return nil
        }
    }
}
