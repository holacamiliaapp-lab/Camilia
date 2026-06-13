import Foundation

/// Datos compartidos entre la app y el widget via App Group
enum SharedDataStore {
    static let suiteName = "group.com.camilia.app"

    private static var defaults: UserDefaults? {
        UserDefaults(suiteName: suiteName)
    }

    static func save(profile: UserProfile) {
        defaults?.set(profile.currentStreak, forKey: "currentStreak")
        defaults?.set(profile.clarityLevel, forKey: "clarityLevel")
        defaults?.set(profile.isPremium, forKey: "isPremium")
    }

    static var currentStreak: Int {
        defaults?.integer(forKey: "currentStreak") ?? 0
    }

    static var clarityLevel: Double {
        defaults?.double(forKey: "clarityLevel") ?? 0
    }

    static var lastInsight: String {
        defaults?.string(forKey: "lastInsight") ?? "Cada día sin azúcar aclara tu mente."
    }

    static func saveInsight(_ insight: String) {
        defaults?.set(insight, forKey: "lastInsight")
    }

    static func triggerSOS() {
        defaults?.set(true, forKey: "triggerSOS")
        defaults?.set(Date().timeIntervalSince1970, forKey: "sosTriggeredAt")
    }

    static var shouldOpenSOS: Bool {
        let triggered = defaults?.bool(forKey: "triggerSOS") ?? false
        if triggered {
            defaults?.set(false, forKey: "triggerSOS")
            return true
        }
        return false
    }
}
