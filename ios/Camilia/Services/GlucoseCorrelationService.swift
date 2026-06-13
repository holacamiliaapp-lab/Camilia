import Foundation

struct GlucoseReading: Identifiable, Codable {
    let id: UUID
    let valueMgDl: Double
    let recordedAt: Date
    let source: String?
    let bundleId: String?

    init(id: UUID, valueMgDl: Double, recordedAt: Date, source: String?, bundleId: String? = nil) {
        self.id = id
        self.valueMgDl = valueMgDl
        self.recordedAt = recordedAt
        self.source = source
        self.bundleId = bundleId
    }

    enum CodingKeys: String, CodingKey {
        case id
        case valueMgDl = "value_mg_dl"
        case recordedAt = "recorded_at"
        case source
        case bundleId = "bundle_id"
    }
}

struct FoodGlucoseCorrelation: Identifiable {
    let id: UUID
    let foodName: String
    let loggedAt: Date
    let peakMgDl: Double?
    let peakAt: Date?
    let insight: String
}

@MainActor
final class GlucoseCorrelationService: ObservableObject {
    static let shared = GlucoseCorrelationService()

    @Published private(set) var recentReadings: [GlucoseReading] = []
    @Published private(set) var correlations: [FoodGlucoseCorrelation] = []
    @Published private(set) var stabilityScore: Int?

    private init() {}

    func refresh() async {
        await HealthKitService.shared.fetchGlucoseReadings()
        recentReadings = HealthKitService.shared.glucoseReadings
        await syncReadingsToSupabase()
        await FoodLogService.shared.loadLogs()
        correlations = buildCorrelations()
        stabilityScore = computeStabilityScore()
    }

    var latestInsightLine: String? {
        correlations.first?.insight
    }

    private func buildCorrelations() -> [FoodGlucoseCorrelation] {
        let readings = recentReadings
        guard !readings.isEmpty else { return [] }

        return FoodLogService.shared.remoteLogs.prefix(10).compactMap { log in
            let windowEnd = log.loggedAt.addingTimeInterval(3 * 3600)
            let windowStart = log.loggedAt.addingTimeInterval(30 * 60)
            let inWindow = readings.filter { $0.recordedAt >= windowStart && $0.recordedAt <= windowEnd }
            guard let peak = inWindow.max(by: { $0.valueMgDl < $1.valueMgDl }) else {
                return FoodGlucoseCorrelation(
                    id: log.id,
                    foodName: log.name,
                    loggedAt: log.loggedAt,
                    peakMgDl: nil,
                    peakAt: nil,
                    insight: "\(log.name): sin lecturas de glucosa en las 3h siguientes."
                )
            }

            let insight: String
            if peak.valueMgDl >= 180 {
                insight = "\(log.name) (\(timeString(log.loggedAt))) → pico \(Int(peak.valueMgDl)) mg/dL a las \(timeString(peak.recordedAt))"
            } else if peak.valueMgDl >= 140 {
                insight = "\(log.name): subida moderada a \(Int(peak.valueMgDl)) mg/dL. Caminar 10 min puede ayudar."
            } else {
                insight = "\(log.name): respuesta estable (máx. \(Int(peak.valueMgDl)) mg/dL)."
            }

            return FoodGlucoseCorrelation(
                id: log.id,
                foodName: log.name,
                loggedAt: log.loggedAt,
                peakMgDl: peak.valueMgDl,
                peakAt: peak.recordedAt,
                insight: insight
            )
        }
    }

    private func computeStabilityScore() -> Int? {
        guard recentReadings.count >= 3 else { return nil }
        let values = recentReadings.map(\.valueMgDl)
        let avg = values.reduce(0, +) / Double(values.count)
        let variance = values.map { pow($0 - avg, 2) }.reduce(0, +) / Double(values.count)
        let stdDev = sqrt(variance)
        let score = max(0, min(100, Int(100 - stdDev)))
        return score
    }

    private func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

    private func syncReadingsToSupabase() async {
        guard let userId = AuthService.shared.currentProfile?.id,
              let token = await AuthService.shared.accessToken else { return }

        let formatter = ISO8601DateFormatter()
        let rows = recentReadings.prefix(50).map { reading in
            [
                "user_id": userId.uuidString,
                "value_mg_dl": reading.valueMgDl,
                "source": reading.source ?? "healthkit",
                "recorded_at": formatter.string(from: reading.recordedAt)
            ] as [String: Any]
        }
        guard !rows.isEmpty else { return }

        var request = URLRequest(url: SupabaseConfig.url.appendingPathComponent("rest/v1/glucose_readings"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("resolution=merge-duplicates", forHTTPHeaderField: "Prefer")
        request.httpBody = try? JSONSerialization.data(withJSONObject: rows)

        _ = try? await URLSession.shared.data(for: request)
    }
}
