import Foundation

struct CravingForecast: Decodable {
    let riskLevel: String
    let riskPercent: Int
    let peakWindow: String?
    let headline: String
    let reason: String
    let suggestedAction: String

    enum CodingKeys: String, CodingKey {
        case riskLevel = "risk_level"
        case riskPercent = "risk_percent"
        case peakWindow = "peak_window"
        case headline, reason
        case suggestedAction = "suggested_action"
    }

    var icon: String {
        switch riskLevel {
        case "high": return "cloud.bolt.rain.fill"
        case "medium": return "cloud.sun.fill"
        default: return "sun.max.fill"
        }
    }
}

@MainActor
final class CravingForecastService: ObservableObject {
    static let shared = CravingForecastService()

    @Published var forecast: CravingForecast?
    @Published var isLoading = false

    private init() {}

    func load(regenerate: Bool = false) async {
        guard let token = await AuthService.shared.accessToken else { return }
        isLoading = true
        defer { isLoading = false }

        var request = URLRequest(url: SupabaseConfig.functionsURL.appendingPathComponent("craving-forecast"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["regenerate": regenerate])

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse,
              http.statusCode == 200 else { return }

        struct ForecastResponse: Decodable {
            let forecast: CravingForecast
        }
        forecast = (try? JSONDecoder().decode(ForecastResponse.self, from: data))?.forecast
    }
}
