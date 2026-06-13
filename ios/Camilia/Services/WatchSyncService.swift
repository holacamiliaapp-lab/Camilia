import Foundation
import WatchConnectivity

@MainActor
final class WatchSyncService: NSObject, ObservableObject {
    static let shared = WatchSyncService()

    @Published private(set) var isWatchReachable = false
    @Published private(set) var isWatchPaired = false

    private var session: WCSession?

    private override init() {
        super.init()
        activateIfNeeded()
    }

    func activateIfNeeded() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
        self.session = session
        isWatchPaired = session.isPaired
    }

    func pushStateToWatch() {
        guard let session, session.activationState == .activated else { return }

        let checkIn = DailyProtocolService.shared.checkInToday?.rawValue ?? ""
        let payload: [String: Any] = [
            "streak": SharedDataStore.currentStreak,
            "insight": SharedDataStore.lastInsight,
            "check_in": checkIn,
            "updated_at": Date().timeIntervalSince1970
        ]

        UserDefaults(suiteName: SharedDataStore.suiteName)?.set(checkIn, forKey: "lastWatchCheckIn")

        if session.isReachable {
            session.sendMessage(payload, replyHandler: nil) { _ in
                try? session.updateApplicationContext(payload)
            }
        } else {
            try? session.updateApplicationContext(payload)
        }
    }

    private func handleWatchMessage(_ message: [String: Any]) {
        if let action = message["action"] as? String {
            switch action {
            case "check_in":
                if let raw = message["value"] as? String, let checkIn = DailyCheckIn(rawValue: raw) {
                    DailyProtocolService.shared.saveCheckIn(checkIn)
                    pushStateToWatch()
                }
            case "sos":
                SharedDataStore.triggerSOS()
                NotificationCenter.default.post(name: .camiliaWatchSOS, object: nil)
            default:
                break
            }
        }
    }
}

extension WatchSyncService: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { @MainActor in
            self.isWatchPaired = session.isPaired
            self.isWatchReachable = session.isReachable
            if activationState == .activated {
                self.pushStateToWatch()
            }
        }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in
            self.isWatchReachable = session.isReachable
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        Task { @MainActor in
            self.handleWatchMessage(message)
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        Task { @MainActor in
            self.handleWatchMessage(applicationContext)
        }
    }
}

extension Notification.Name {
    static let camiliaWatchSOS = Notification.Name("camiliaWatchSOS")
}
