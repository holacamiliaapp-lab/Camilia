import Foundation

@MainActor
final class WellnessBriefService: ObservableObject {
    static let shared = WellnessBriefService()

    @Published var brief: HealthInsight?
    @Published var isLoading = false

    private init() {}

    func loadBrief(regenerate: Bool = false) async {
        isLoading = true
        defer { isLoading = false }

        guard let userId = AuthService.shared.currentProfile?.id else { return }

        if !regenerate {
            if let cached = await fetchLatestBrief(userId: userId) {
                brief = cached
                return
            }
        }

        guard let token = await AuthService.shared.accessToken else { return }

        var request = URLRequest(url: SupabaseConfig.functionsURL.appendingPathComponent("generate-wellness-brief"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["regenerate": regenerate])

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse,
              http.statusCode == 200 else { return }

        struct BriefResponse: Decodable {
            let insight: HealthInsight
        }

        if let result = try? JSONDecoder().decode(BriefResponse.self, from: data) {
            brief = result.insight
        }
    }

    private func fetchLatestBrief(userId: UUID) async -> HealthInsight? {
        let rows: [HealthInsight] = (try? await AuthService.shared.client
            .from("health_insights")
            .select()
            .eq("user_id", value: userId.uuidString)
            .eq("insight_type", value: "weekly_brief")
            .order("created_at", ascending: false)
            .limit(1)
            .execute()
            .value) ?? []
        return rows.first
    }
}
