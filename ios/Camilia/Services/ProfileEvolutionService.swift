import Foundation

@MainActor
final class ProfileEvolutionService: ObservableObject {
    static let shared = ProfileEvolutionService()

    @Published var showProfileUpdatedBanner = false
    @Published var profileUpdateMessage: String?

    private let lastEvolutionKey = "profile_last_evolution"
    private let relapseCountKey = "relapse_count_since_evolution"

    private init() {}

    func checkAndEvolveIfNeeded() async {
        guard AuthService.shared.currentProfile != nil else { return }

        let relapses = await recentRelapseCount()
        let daysSince = daysSinceLastEvolution()

        guard daysSince >= 30 || relapses >= 3 else { return }

        await evolveActiveProfiles()
        UserDefaults.standard.set(Date(), forKey: lastEvolutionKey)
        UserDefaults.standard.set(0, forKey: relapseCountKey)
        profileUpdateMessage = "Tu perfil se actualizó con tus datos recientes."
        showProfileUpdatedBanner = true
        await ModuleProfileService.shared.loadAllActive()
        await DailyProtocolService.shared.loadSugarProfile()
        await NotificationService.shared.rescheduleCriticalHourReminders()
    }

    func recordRelapseForEvolution() {
        let count = UserDefaults.standard.integer(forKey: relapseCountKey) + 1
        UserDefaults.standard.set(count, forKey: relapseCountKey)
    }

    private func daysSinceLastEvolution() -> Int {
        guard let last = UserDefaults.standard.object(forKey: lastEvolutionKey) as? Date else {
            return 31
        }
        return Calendar.current.dateComponents([.day], from: last, to: Date()).day ?? 0
    }

    private func recentRelapseCount() async -> Int {
        let stored = UserDefaults.standard.integer(forKey: relapseCountKey)
        if stored > 0 { return stored }

        guard let userId = AuthService.shared.currentProfile?.id else { return 0 }
        let since = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
        let formatter = ISO8601DateFormatter()

        struct Row: Decodable { let id: UUID }
        let rows: [Row] = (try? await AuthService.shared.client
            .from("relapse_events")
            .select("id")
            .eq("user_id", value: userId.uuidString)
            .gte("logged_at", value: formatter.string(from: since))
            .execute()
            .value) ?? []
        return rows.count
    }

    private func evolveActiveProfiles() async {
        guard let token = await AuthService.shared.accessToken else { return }

        var request = URLRequest(url: SupabaseConfig.functionsURL.appendingPathComponent("evolve-profiles"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let modules = ModuleService.shared.focusAreas.map(\.rawValue)
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["modules": modules])

        _ = try? await URLSession.shared.data(for: request)
    }
}
