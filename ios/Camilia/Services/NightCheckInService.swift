import Foundation

@MainActor
final class NightCheckInService: ObservableObject {
    static let shared = NightCheckInService()

    @Published var hasCheckedInToday = false
    @Published var isSubmitting = false
    @Published var lastReply: String?

    private let lastCheckInKey = "nightCheckInLastDate"

    private init() {
        refreshTodayStatus()
    }

    func refreshTodayStatus() {
        if let last = UserDefaults.standard.object(forKey: lastCheckInKey) as? Date {
            hasCheckedInToday = Calendar.current.isDateInToday(last)
        } else {
            hasCheckedInToday = false
        }
    }

    /// Es ventana de check-in nocturno (desde las 20:00).
    var isEveningWindow: Bool {
        Calendar.current.component(.hour, from: Date()) >= 20
    }

    func submit(transcript: String) async {
        guard let token = await AuthService.shared.accessToken else { return }
        isSubmitting = true
        defer { isSubmitting = false }

        var request = URLRequest(url: SupabaseConfig.functionsURL.appendingPathComponent("night-checkin"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["transcript": transcript])

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse,
              http.statusCode == 200 else { return }

        struct CheckInResponse: Decodable {
            let reply: String?
        }

        lastReply = (try? JSONDecoder().decode(CheckInResponse.self, from: data))?.reply
        UserDefaults.standard.set(Date(), forKey: lastCheckInKey)
        hasCheckedInToday = true
        ModuleService.shared.trackEvent("night_checkin_completed")
    }
}
