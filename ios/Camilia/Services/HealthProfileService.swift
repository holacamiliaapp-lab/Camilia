import Foundation

@MainActor
final class HealthProfileService: ObservableObject {
    static let shared = HealthProfileService()

    @Published var healthProfile: HealthProfile?

    private init() {}

    func loadProfile() async {
        guard let userId = AuthService.shared.currentProfile?.id else { return }
        healthProfile = try? await AuthService.shared.client
            .from("health_profiles")
            .select()
            .eq("user_id", value: userId.uuidString)
            .single()
            .execute()
            .value
    }

    func saveLocally(_ profile: HealthProfile) {
        healthProfile = profile
    }

    func updateConditions(_ conditions: [HealthCondition], details: [String: String]? = nil) {
        let existing = healthProfile
        healthProfile = HealthProfile(
            conditions: conditions.map(\.rawValue),
            details: details ?? existing?.details,
            dietaryFlags: existing?.dietaryFlags,
            coachDossier: existing?.coachDossier
        )
    }
}
