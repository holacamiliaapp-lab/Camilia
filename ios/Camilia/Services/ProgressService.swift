import Foundation
import SwiftUI

@MainActor
final class ProgressService: ObservableObject {
    static let shared = ProgressService()

    @Published var pendingMilestone: DetoxMilestone?
    @Published var showMilestoneCelebration = false
    @Published var streakProtectedModule: WellnessModule?
    @Published var showStreakProtectedCelebration = false

    private init() {}

    /// Mes actual en formato YYYY-MM para el seguro de racha.
    private var currentMonthKey: String {
        let comps = Calendar.current.dateComponents([.year, .month], from: Date())
        return String(format: "%04d-%02d", comps.year ?? 0, comps.month ?? 0)
    }

    /// El protector mensual está disponible si es premium y no se gastó este mes.
    var streakProtectorAvailable: Bool {
        guard SubscriptionService.shared.isPremium else { return false }
        return AuthService.shared.currentProfile?.streakProtectorUsedMonth != currentMonthKey
    }

    func recordCheckIn(module: WellnessModule, source: String) async {
        guard let userId = AuthService.shared.currentProfile?.id else { return }

        let today = Calendar.current.startOfDay(for: Date())
        let formatter = ISO8601DateFormatter()

        struct UserModuleRow: Decodable {
            let currentStreak: Int
            let longestStreak: Int
            let lastCheckIn: Date?

            enum CodingKeys: String, CodingKey {
                case currentStreak = "current_streak"
                case longestStreak = "longest_streak"
                case lastCheckIn = "last_check_in"
            }
        }

        var existingStreak = 0
        var existingLongest = 0
        var lastCheckIn: Date?

        if let row: UserModuleRow = try? await AuthService.shared.client
            .from("user_modules")
            .select("current_streak, longest_streak, last_check_in")
            .eq("user_id", value: userId.uuidString)
            .eq("module", value: module.rawValue)
            .single()
            .execute()
            .value {
            existingStreak = row.currentStreak
            existingLongest = row.longestStreak
            lastCheckIn = row.lastCheckIn
        }

        if let lastCheckIn, Calendar.current.isDate(lastCheckIn, inSameDayAs: Date()) {
            return
        }

        let newStreak: Int
        var protectorUsedNow = false
        if let lastCheckIn {
            let lastDay = Calendar.current.startOfDay(for: lastCheckIn)
            let daysBetween = Calendar.current.dateComponents([.day], from: lastDay, to: today).day ?? 0
            if daysBetween == 1 {
                newStreak = existingStreak + 1
            } else if daysBetween == 2, streakProtectorAvailable, existingStreak > 0 {
                // Seguro de racha: falló exactamente 1 día → la racha se mantiene
                newStreak = existingStreak + 1
                protectorUsedNow = true
            } else {
                newStreak = 1
            }
        } else {
            newStreak = 1
        }

        let newLongest = max(existingLongest, newStreak)

        struct ModuleUpsert: Encodable {
            let user_id: String
            let module: String
            let is_active: Bool
            let current_streak: Int
            let longest_streak: Int
            let last_check_in: String
        }

        _ = try? await AuthService.shared.client
            .from("user_modules")
            .upsert(ModuleUpsert(
                user_id: userId.uuidString,
                module: module.rawValue,
                is_active: true,
                current_streak: newStreak,
                longest_streak: newLongest,
                last_check_in: formatter.string(from: Date())
            ))
            .execute()

        if protectorUsedNow {
            await consumeStreakProtector(userId: userId, module: module)
        }

        await updateProfileStreakAndClarity(userId: userId)
        await ModuleService.shared.loadModules(userId: userId)
        await AuthService.shared.refreshProfile()

        ModuleService.shared.trackEvent("check_in", module: module, metadata: ["source": source])
    }

    private func consumeStreakProtector(userId: UUID, module: WellnessModule) async {
        let formatter = ISO8601DateFormatter()

        struct ProtectorUpdate: Encodable {
            let streak_protector_used_month: String
        }
        struct ModuleProtectedUpdate: Encodable {
            let protected_at: String
        }

        _ = try? await AuthService.shared.client
            .from("profiles")
            .update(ProtectorUpdate(streak_protector_used_month: currentMonthKey))
            .eq("id", value: userId.uuidString)
            .execute()

        _ = try? await AuthService.shared.client
            .from("user_modules")
            .update(ModuleProtectedUpdate(protected_at: formatter.string(from: Date())))
            .eq("user_id", value: userId.uuidString)
            .eq("module", value: module.rawValue)
            .execute()

        streakProtectedModule = module
        showStreakProtectedCelebration = true
        ModuleService.shared.trackEvent("streak_protected", module: module)
    }

    private func updateProfileStreakAndClarity(userId: UUID) async {
        struct ModuleStreak: Decodable {
            let currentStreak: Int
            enum CodingKeys: String, CodingKey {
                case currentStreak = "current_streak"
            }
        }

        let modules: [ModuleStreak] = (try? await AuthService.shared.client
            .from("user_modules")
            .select("current_streak")
            .eq("user_id", value: userId.uuidString)
            .execute()
            .value) ?? []

        let maxStreak = modules.map(\.currentStreak).max() ?? 0
        let currentClarity = AuthService.shared.currentProfile?.clarityLevel ?? 0
        let newClarity = min(1.0, currentClarity + 0.02)

        struct ProfileUpdate: Encodable {
            let current_streak: Int
            let clarity_level: Double
            let longest_streak: Int
        }

        let longestProfile = AuthService.shared.currentProfile?.longestStreak ?? 0

        _ = try? await AuthService.shared.client
            .from("profiles")
            .update(ProfileUpdate(
                current_streak: maxStreak,
                clarity_level: newClarity,
                longest_streak: max(longestProfile, maxStreak)
            ))
            .eq("id", value: userId.uuidString)
            .execute()
    }

    func syncDetoxMilestones(daysSinceStart: Int) async {
        guard let userId = AuthService.shared.currentProfile?.id else { return }

        let milestones: [DetoxMilestone] = (try? await AuthService.shared.client
            .from("detox_milestones")
            .select()
            .eq("user_id", value: userId.uuidString)
            .order("day_number")
            .execute()
            .value) ?? []

        let formatter = ISO8601DateFormatter()

        for milestone in milestones {
            guard daysSinceStart >= milestone.dayNumber, milestone.isCompleted != true else { continue }

            struct MilestoneUpdate: Encodable {
                let is_completed: Bool
                let completed_at: String
            }

            _ = try? await AuthService.shared.client
                .from("detox_milestones")
                .update(MilestoneUpdate(is_completed: true, completed_at: formatter.string(from: Date())))
                .eq("user_id", value: userId.uuidString)
                .eq("day_number", value: milestone.dayNumber)
                .execute()

            pendingMilestone = milestone
            showMilestoneCelebration = true
            break
        }
    }

    func cravingsCountThisWeek() async -> Int {
        guard let userId = AuthService.shared.currentProfile?.id else { return 0 }
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        let formatter = ISO8601DateFormatter()

        struct CravingRow: Decodable {
            let id: UUID
        }

        let rows: [CravingRow] = (try? await AuthService.shared.client
            .from("craving_logs")
            .select("id")
            .eq("user_id", value: userId.uuidString)
            .gte("logged_at", value: formatter.string(from: weekAgo))
            .execute()
            .value) ?? []

        return rows.count
    }

    func updateCravingOutcome(logId: UUID, outcome: String) async {
        struct OutcomeUpdate: Encodable {
            let outcome: String
        }

        _ = try? await AuthService.shared.client
            .from("craving_logs")
            .update(OutcomeUpdate(outcome: outcome))
            .eq("id", value: logId.uuidString)
            .execute()

        if outcome == "overcome" {
            await recordCheckIn(module: ModuleService.shared.activeModule, source: "sos")
        }
    }

    func logRelapse(whatHappened: String, emotionalState: String) async {
        guard let userId = AuthService.shared.currentProfile?.id else { return }

        struct RelapseInsert: Encodable {
            let user_id: String
            let what_happened: String
            let emotional_state: String
        }

        _ = try? await AuthService.shared.client
            .from("relapse_events")
            .insert(RelapseInsert(
                user_id: userId.uuidString,
                what_happened: whatHappened,
                emotional_state: emotionalState
            ))
            .execute()

        ModuleService.shared.trackEvent("relapse_logged", module: .sugar)
        ProfileEvolutionService.shared.recordRelapseForEvolution()
    }
}
