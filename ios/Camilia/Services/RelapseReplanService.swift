import Foundation

@MainActor
final class RelapseReplanService: ObservableObject {
    static let shared = RelapseReplanService()

    @Published private(set) var todayHabitOverride: String?
    @Published private(set) var todayMessage: String?

    private init() {
        loadToday()
    }

    private var dateKey: String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        return df.string(from: Date())
    }

    func loadToday() {
        guard UserDefaults.standard.string(forKey: "replan_date") == dateKey else {
            todayHabitOverride = nil
            todayMessage = nil
            return
        }
        todayHabitOverride = UserDefaults.standard.string(forKey: "replan_habit")
        todayMessage = UserDefaults.standard.string(forKey: "replan_message")
    }

    func applyReplan(habit: String, message: String, coachPrompt: String?) {
        UserDefaults.standard.set(dateKey, forKey: "replan_date")
        UserDefaults.standard.set(habit, forKey: "replan_habit")
        UserDefaults.standard.set(message, forKey: "replan_message")
        todayHabitOverride = habit
        todayMessage = message
        objectWillChange.send()
        if let coachPrompt {
            UserDefaults.standard.set(coachPrompt, forKey: "replan_coach_prompt")
        }
    }

    var coachPrompt: String? {
        guard UserDefaults.standard.string(forKey: "replan_date") == dateKey else { return nil }
        return UserDefaults.standard.string(forKey: "replan_coach_prompt")
    }

    func requestReplan(
        module: WellnessModule,
        whatHappened: String,
        emotionalState: String
    ) async {
        guard let token = await AuthService.shared.accessToken else { return }

        var request = URLRequest(url: SupabaseConfig.functionsURL.appendingPathComponent("replan-after-relapse"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: String] = [
            "module": module.rawValue,
            "what_happened": whatHappened,
            "emotional_state": emotionalState
        ]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse,
              http.statusCode == 200,
              let json = try? JSONDecoder().decode(ReplanResponse.self, from: data) else {
            applyReplan(
                habit: "Bebe un vaso de agua y respira 3 veces",
                message: "Hoy vamos con un paso más pequeño. Sin culpa.",
                coachPrompt: nil
            )
            return
        }

        applyReplan(
            habit: json.micro_habit,
            message: json.message,
            coachPrompt: json.coach_prompt
        )
    }

    private struct ReplanResponse: Decodable {
        let micro_habit: String
        let message: String
        let coach_prompt: String?
    }
}
