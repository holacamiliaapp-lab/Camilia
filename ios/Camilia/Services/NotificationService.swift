import Foundation
import UserNotifications

@MainActor
final class NotificationService: ObservableObject {
    static let shared = NotificationService()

    @Published private(set) var isAuthorized = false

    private init() {}

    func requestAuthorizationIfNeeded() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            isAuthorized = true
            await rescheduleCriticalHourReminders()
        case .denied:
            isAuthorized = false
        case .notDetermined:
            await requestAuthorization()
        @unknown default:
            isAuthorized = false
        }
    }

    func requestAuthorization() async {
        let center = UNUserNotificationCenter.current()
        do {
            isAuthorized = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            if isAuthorized {
                await rescheduleCriticalHourReminders()
            }
        } catch {
            isAuthorized = false
        }
    }

    func rescheduleCriticalHourReminders() async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: pendingIds())

        guard isAuthorized else { return }

        await ModuleProfileService.shared.loadAllActive()
        await DailyProtocolService.shared.loadSugarProfile()

        var scheduledHours = Set<Int>()
        for module in WellnessModule.allCases {
            for hourText in ModuleProfileService.shared.criticalHours(for: module) {
                if let hour = parseHour(from: hourText) {
                    scheduledHours.insert(hour)
                }
            }
        }
        if let sugarHours = DailyProtocolService.shared.sugarProfile?.personalizedProtocol.criticalHours {
            for hourText in sugarHours {
                if let hour = parseHour(from: hourText) {
                    scheduledHours.insert(hour)
                }
            }
        }

        for hour in scheduledHours {
            var date = DateComponents()
            date.hour = hour
            date.minute = 0

            let content = UNMutableNotificationContent()
            content.title = "Camilia"
            content.body = "Es tu hora crítica. ¿2 minutos para un paso pequeño?"
            content.sound = .default

            let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
            let request = UNNotificationRequest(
                identifier: "critical_hour_\(hour)",
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        }

        await scheduleNightCheckInReminder()
    }

    /// Recordatorio diario del check-in de voz nocturno (21:30).
    private func scheduleNightCheckInReminder() async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["night_checkin"])
        guard isAuthorized else { return }

        var date = DateComponents()
        date.hour = 21
        date.minute = 30

        let content = UNMutableNotificationContent()
        content.title = "Camilia"
        content.body = "Cuéntame tu día en 30 segundos. Mañana tu pronóstico lo tendrá en cuenta."
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
        let request = UNNotificationRequest(identifier: "night_checkin", content: content, trigger: trigger)
        try? await center.add(request)
    }

    private func pendingIds() -> [String] {
        (0...23).map { "critical_hour_\($0)" }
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
