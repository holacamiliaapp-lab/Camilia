import Foundation

struct ModuleProfileRow: Codable {
    let module: String
    let payload: ModuleProfileData

    enum CodingKeys: String, CodingKey {
        case module, payload
    }
}

@MainActor
final class ModuleProfileService: ObservableObject {
    static let shared = ModuleProfileService()

    @Published private(set) var profiles: [WellnessModule: ModuleProfileData] = [:]

    private init() {}

    func profile(for module: WellnessModule) -> ModuleProfileData? {
        profiles[module]
    }

    func microHabits(for module: WellnessModule) -> [String] {
        if let habits = profiles[module]?.personalizedProtocol.microHabits, !habits.isEmpty {
            return habits
        }
        return ModuleContentSeeds.microHabits(for: module)
    }

    func swapSuggestions(for module: WellnessModule) -> [String] {
        if let swaps = profiles[module]?.personalizedProtocol.swapSuggestions, !swaps.isEmpty {
            return swaps
        }
        return ModuleContentSeeds.swapSuggestions(for: module)
    }

    func coachDossier(for module: WellnessModule) -> String? {
        profiles[module]?.coachDossier
    }

    func criticalHours(for module: WellnessModule) -> [String] {
        profiles[module]?.personalizedProtocol.criticalHours
            ?? ModuleContentSeeds.fallbackProfile(for: module).personalizedProtocol.criticalHours
            ?? []
    }

    func loadProfile(module: WellnessModule) async {
        guard let userId = AuthService.shared.currentProfile?.id else { return }
        guard let row: ModuleProfileRow = try? await AuthService.shared.client
            .from("module_profiles")
            .select("module, payload")
            .eq("user_id", value: userId.uuidString)
            .eq("module", value: module.rawValue)
            .single()
            .execute()
            .value
        else { return }
        profiles[module] = row.payload
    }

    func loadAllActive() async {
        guard let userId = AuthService.shared.currentProfile?.id else { return }
        let rows: [ModuleProfileRow] = (try? await AuthService.shared.client
            .from("module_profiles")
            .select("module, payload")
            .eq("user_id", value: userId.uuidString)
            .execute()
            .value) ?? []

        var loaded: [WellnessModule: ModuleProfileData] = [:]
        for row in rows {
            if let module = WellnessModule(rawValue: row.module) {
                loaded[module] = row.payload
            }
        }
        profiles = loaded
    }

    func saveLocally(_ data: ModuleProfileData, module: WellnessModule) {
        profiles[module] = data
    }
}
