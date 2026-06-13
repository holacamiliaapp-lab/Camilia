import Foundation

struct ProgramEnrollment: Decodable {
    let startedAt: Date
    let rewardClaimedAt: Date?

    enum CodingKeys: String, CodingKey {
        case startedAt = "started_at"
        case rewardClaimedAt = "reward_claimed_at"
    }
}

@MainActor
final class Program90Service: ObservableObject {
    static let shared = Program90Service()

    @Published var enrollment: ProgramEnrollment?
    @Published var sessionsCompleted = 0
    @Published var isLoading = false
    @Published var rewardMessage: String?

    /// Objetivo para la recompensa: ~80% de 90 sesiones (validado también en servidor).
    static let targetSessions = 72

    private init() {}

    var daysElapsed: Int {
        guard let start = enrollment?.startedAt else { return 0 }
        return min(90, Calendar.current.dateComponents([.day], from: start, to: Date()).day ?? 0)
    }

    var canClaimReward: Bool {
        guard let enrollment else { return false }
        return enrollment.rewardClaimedAt == nil
            && daysElapsed >= 90
            && sessionsCompleted >= Self.targetSessions
    }

    func load() async {
        guard let userId = AuthService.shared.currentProfile?.id else { return }
        isLoading = true
        defer { isLoading = false }

        enrollment = try? await AuthService.shared.client
            .from("program_enrollments")
            .select("started_at, reward_claimed_at")
            .eq("user_id", value: userId.uuidString)
            .single()
            .execute()
            .value

        if let start = enrollment?.startedAt {
            let formatter = ISO8601DateFormatter()
            struct SessionRow: Decodable {
                let completedAt: Date?
                enum CodingKeys: String, CodingKey {
                    case completedAt = "completed_at"
                }
            }
            let rows: [SessionRow] = (try? await AuthService.shared.client
                .from("session_logs")
                .select("completed_at")
                .eq("user_id", value: userId.uuidString)
                .gte("created_at", value: formatter.string(from: start))
                .execute()
                .value) ?? []
            sessionsCompleted = rows.filter { $0.completedAt != nil }.count
        }
    }

    /// Inscribe al usuario tras comprar el producto program90.
    func enroll() async {
        guard let userId = AuthService.shared.currentProfile?.id else { return }

        struct EnrollInsert: Encodable {
            let user_id: String
        }

        _ = try? await AuthService.shared.client
            .from("program_enrollments")
            .upsert(EnrollInsert(user_id: userId.uuidString), onConflict: "user_id")
            .execute()

        await load()
        ModuleService.shared.trackEvent("program90_enrolled")
    }

    func claimReward() async {
        guard let token = await AuthService.shared.accessToken else { return }

        var request = URLRequest(url: SupabaseConfig.functionsURL.appendingPathComponent("claim-program-reward"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: [:])

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse else { return }

        struct RewardResponse: Decodable {
            let success: Bool?
            let message: String?
            let error: String?
        }

        let result = try? JSONDecoder().decode(RewardResponse.self, from: data)
        if http.statusCode == 200, result?.success == true {
            rewardMessage = result?.message ?? "¡Recompensa activada!"
            await AuthService.shared.refreshProfile()
            await load()
        } else {
            rewardMessage = result?.error ?? "No se pudo reclamar todavía."
        }
    }
}
