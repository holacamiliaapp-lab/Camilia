import ActivityKit
import Foundation

struct SOSActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var message: String
        var elapsedSeconds: Int
        var phase: String
        /// Fin de la ventana vulnerable (solo para phase "critical_hour").
        var windowEndsAt: Date?

        init(message: String, elapsedSeconds: Int, phase: String, windowEndsAt: Date? = nil) {
            self.message = message
            self.elapsedSeconds = elapsedSeconds
            self.phase = phase
            self.windowEndsAt = windowEndsAt
        }
    }

    var startedAt: Date
}
