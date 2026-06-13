import ActivityKit
import Foundation

@MainActor
final class SOSLiveActivityManager {
    static let shared = SOSLiveActivityManager()
    private var activity: Activity<SOSActivityAttributes>?

    func start(message: String = "Respira... el antojo pasará") {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let attributes = SOSActivityAttributes(startedAt: Date())
        let state = SOSActivityAttributes.ContentState(
            message: message,
            elapsedSeconds: 0,
            phase: "breathing"
        )

        activity = try? Activity.request(
            attributes: attributes,
            content: .init(state: state, staleDate: nil),
            pushType: nil
        )
    }

    func update(message: String, elapsed: Int, phase: String) {
        let state = SOSActivityAttributes.ContentState(
            message: message,
            elapsedSeconds: elapsed,
            phase: phase
        )
        Task {
            await activity?.update(.init(state: state, staleDate: nil))
        }
    }

    func end(success: Bool) {
        let state = SOSActivityAttributes.ContentState(
            message: success ? "¡Antojo superado!" : "Sesión terminada",
            elapsedSeconds: 0,
            phase: "complete"
        )
        Task {
            await activity?.end(.init(state: state, staleDate: nil), dismissalPolicy: .after(.now + 5))
        }
    }
}
