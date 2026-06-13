import Foundation

struct RemoteFoodLog: Codable, Identifiable {
    let id: UUID
    let name: String
    let sugarGrams: Double?
    let carbsGrams: Double?
    let fiberGrams: Double?
    let sodiumMg: Double?
    let glycemicNote: String?
    let allergenFlags: [String]?
    let scanType: String?
    let loggedAt: Date

    enum CodingKeys: String, CodingKey {
        case id, name
        case sugarGrams = "sugar_grams"
        case carbsGrams = "carbs_grams"
        case fiberGrams = "fiber_grams"
        case sodiumMg = "sodium_mg"
        case glycemicNote = "glycemic_note"
        case allergenFlags = "allergen_flags"
        case scanType = "scan_type"
        case loggedAt = "logged_at"
    }
}

@MainActor
final class FoodLogService: ObservableObject {
    static let shared = FoodLogService()

    @Published var remoteLogs: [RemoteFoodLog] = []

    private init() {}

    func loadLogs() async {
        guard let userId = AuthService.shared.currentProfile?.id else { return }
        remoteLogs = (try? await AuthService.shared.client
            .from("food_logs")
            .select()
            .eq("user_id", value: userId.uuidString)
            .order("logged_at", ascending: false)
            .limit(50)
            .execute()
            .value) ?? []
    }

    func saveLog(
        name: String,
        sugarGrams: Double,
        scanType: String,
        analysis: String? = nil,
        carbsGrams: Double? = nil,
        fiberGrams: Double? = nil,
        sodiumMg: Double? = nil,
        glycemicNote: String? = nil,
        allergenFlags: [String]? = nil
    ) async {
        guard let userId = AuthService.shared.currentProfile?.id else { return }

        struct FoodInsert: Encodable {
            let user_id: String
            let name: String
            let sugar_grams: Double
            let scan_type: String
            let ai_analysis: String?
            let carbs_grams: Double?
            let fiber_grams: Double?
            let sodium_mg: Double?
            let glycemic_note: String?
            let allergen_flags: [String]?
        }

        let row = FoodInsert(
            user_id: userId.uuidString,
            name: name,
            sugar_grams: sugarGrams,
            scan_type: scanType,
            ai_analysis: analysis,
            carbs_grams: carbsGrams,
            fiber_grams: fiberGrams,
            sodium_mg: sodiumMg,
            glycemic_note: glycemicNote,
            allergen_flags: allergenFlags
        )

        _ = try? await AuthService.shared.client
            .from("food_logs")
            .insert(row)
            .execute()

        await loadLogs()
    }
}
