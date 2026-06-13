import Foundation

struct DuoPartner: Decodable {
    let displayName: String
    let currentStreak: Int
    let cravingsOvercomeWeek: Int
    let sessionsCompletedWeek: Int
}

struct DuoPairInfo: Decodable {
    let inviteCode: String
    let status: String
}

struct DuoNudge: Decodable, Identifiable {
    let id: UUID
    let message: String
}

@MainActor
final class DuoService: ObservableObject {
    static let shared = DuoService()

    @Published var pair: DuoPairInfo?
    @Published var partner: DuoPartner?
    @Published var pendingNudges: [DuoNudge] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private init() {}

    var isActive: Bool {
        pair?.status == "active"
    }

    func loadStatus() async {
        struct StatusResponse: Decodable {
            let pair: DuoPairInfo?
            let partner: DuoPartner?
            let pendingNudges: [DuoNudge]?
        }

        guard let data = await callFunction(body: ["action": "status"]) else { return }
        if let response = try? JSONDecoder().decode(StatusResponse.self, from: data) {
            pair = response.pair
            partner = response.partner
            pendingNudges = response.pendingNudges ?? []
        }
    }

    func createPair() async {
        struct CreateResponse: Decodable {
            let pair: DuoPairInfo?
        }
        guard let data = await callFunction(body: ["action": "create"]) else { return }
        pair = (try? JSONDecoder().decode(CreateResponse.self, from: data))?.pair
        ModuleService.shared.trackEvent("duo_created")
    }

    func join(code: String) async {
        struct JoinResponse: Decodable {
            let success: Bool?
            let error: String?
        }
        guard let data = await callFunction(body: ["action": "join", "code": code]) else { return }
        let result = try? JSONDecoder().decode(JoinResponse.self, from: data)
        if result?.success == true {
            errorMessage = nil
            await loadStatus()
            ModuleService.shared.trackEvent("duo_joined")
        } else {
            errorMessage = result?.error ?? "No se pudo unir al dúo"
        }
    }

    func sendEncouragement(_ message: String) async -> Bool {
        struct NudgeResponse: Decodable {
            let success: Bool?
            let error: String?
        }
        guard let data = await callFunction(body: ["action": "nudge", "message": message]) else { return false }
        let result = try? JSONDecoder().decode(NudgeResponse.self, from: data)
        if result?.success != true {
            errorMessage = result?.error
        }
        return result?.success == true
    }

    func markNudgesSeen() async {
        guard !pendingNudges.isEmpty,
              let userId = AuthService.shared.currentProfile?.id else { return }

        struct SeenUpdate: Encodable {
            let seen_at: String
        }

        _ = try? await AuthService.shared.client
            .from("duo_nudges")
            .update(SeenUpdate(seen_at: ISO8601DateFormatter().string(from: Date())))
            .eq("to_user", value: userId.uuidString)
            .execute()
        pendingNudges = []
    }

    func leave() async {
        _ = await callFunction(body: ["action": "leave"])
        pair = nil
        partner = nil
    }

    private func callFunction(body: [String: String]) async -> Data? {
        guard let token = await AuthService.shared.accessToken else { return nil }
        isLoading = true
        defer { isLoading = false }

        var request = URLRequest(url: SupabaseConfig.functionsURL.appendingPathComponent("duo-pair"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        guard let (data, _) = try? await URLSession.shared.data(for: request) else { return nil }
        return data
    }
}
