import Foundation
import WatchConnectivity

final class WatchConnectivityManager: NSObject, ObservableObject {
    static let shared = WatchConnectivityManager()

    @Published var streak: Int = 0
    @Published var insight: String = "Cada día aclara tu mente."
    @Published var checkIn: String = ""

    private override init() {
        super.init()
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
        }
        loadFromDefaults()
    }

    func sendCheckIn(_ value: String) {
        DispatchQueue.main.async {
            self.checkIn = value
        }
        send(action: "check_in", value: value)
    }

    func sendSOS() {
        send(action: "sos", value: nil)
    }

    private func send(action: String, value: String?) {
        guard WCSession.default.activationState == .activated else { return }
        var message: [String: Any] = ["action": action]
        if let value { message["value"] = value }

        if WCSession.default.isReachable {
            WCSession.default.sendMessage(message, replyHandler: nil, errorHandler: nil)
        } else {
            try? WCSession.default.updateApplicationContext(message)
        }
    }

    private func loadFromDefaults() {
        let defaults = UserDefaults(suiteName: "group.com.camilia.app")
        DispatchQueue.main.async {
            self.streak = defaults?.integer(forKey: "currentStreak") ?? 0
            self.insight = defaults?.string(forKey: "lastInsight") ?? self.insight
        }
    }

    private func applyContext(_ context: [String: Any]) {
        DispatchQueue.main.async {
            if let streak = context["streak"] as? Int { self.streak = streak }
            if let insight = context["insight"] as? String { self.insight = insight }
            if let checkIn = context["check_in"] as? String { self.checkIn = checkIn }
        }
    }
}

extension WatchConnectivityManager: WCSessionDelegate {
    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {}

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        applyContext(applicationContext)
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        applyContext(message)
    }

    #if os(iOS)
    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
    #endif
}
