import Foundation

@MainActor
final class ModuleService: ObservableObject {
    static let shared = ModuleService()

    @Published var userModules: [UserModule] = []
    @Published var activeModule: WellnessModule = .sugar
    @Published var focusAreas: [WellnessModule] = [.sugar]

    private init() {}

    func loadModules(userId: UUID) async {
        do {
            let modules: [UserModule] = try await AuthService.shared.client
                .from("user_modules")
                .select()
                .eq("user_id", value: userId.uuidString)
                .execute()
                .value

            userModules = modules

            if let profile = AuthService.shared.currentProfile {
                if let active = WellnessModule(rawValue: profile.activeModule ?? "sugar") {
                    activeModule = active
                }
                focusAreas = (profile.focusAreas ?? ["sugar"]).compactMap { WellnessModule(rawValue: $0) }
                if focusAreas.isEmpty { focusAreas = [.sugar] }
            }
        } catch {
            userModules = []
            focusAreas = [.sugar]
        }
    }

    func canAccess(_ module: WellnessModule, isPremium: Bool) -> Bool {
        if isPremium { return true }
        return module == activeModule || module == .sugar
    }

    func setActiveModule(_ module: WellnessModule) async {
        guard let userId = try? await AuthService.shared.client.auth.session.user.id else { return }

        activeModule = module

        struct ProfileUpdate: Encodable {
            let active_module: String
        }

        _ = try? await AuthService.shared.client
            .from("profiles")
            .update(ProfileUpdate(active_module: module.rawValue))
            .eq("id", value: userId.uuidString)
            .execute()

        await AuthService.shared.refreshProfile()
        trackEvent("module_activated", module: module)
    }

    func saveFocusAreas(_ areas: [WellnessModule]) async {
        guard let userId = try? await AuthService.shared.client.auth.session.user.id else { return }

        var selected = Set(areas)
        selected.insert(.sugar)
        focusAreas = Array(selected)

        struct ProfileUpdate: Encodable {
            let focus_areas: [String]
            let active_module: String
        }

        let areaStrings = focusAreas.map(\.rawValue)

        _ = try? await AuthService.shared.client
            .from("profiles")
            .update(ProfileUpdate(focus_areas: areaStrings, active_module: focusAreas.first?.rawValue ?? "sugar"))
            .eq("id", value: userId.uuidString)
            .execute()

        for module in focusAreas {
            struct ModuleRow: Encodable {
                let user_id: String
                let module: String
                let is_active: Bool
            }

            _ = try? await AuthService.shared.client
                .from("user_modules")
                .upsert(ModuleRow(user_id: userId.uuidString, module: module.rawValue, is_active: true))
                .execute()
        }

        await loadModules(userId: userId)
        await AuthService.shared.refreshProfile()
    }

    func streak(for module: WellnessModule) -> Int {
        userModules.first { $0.module == module.rawValue }?.currentStreak ?? 0
    }

    func trackEvent(_ eventType: String, module: WellnessModule? = nil, metadata: [String: String] = [:]) {
        Task {
            guard let userId = try? await AuthService.shared.client.auth.session.user.id else { return }

            struct EventInsert: Encodable {
                let user_id: String
                let event_type: String
                let module: String?
                let metadata: [String: String]
            }

            _ = try? await AuthService.shared.client
                .from("usage_events")
                .insert(EventInsert(
                    user_id: userId.uuidString,
                    event_type: eventType,
                    module: module?.rawValue,
                    metadata: metadata
                ))
                .execute()
        }
    }
}
