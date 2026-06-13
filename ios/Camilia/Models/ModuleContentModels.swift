import Foundation

struct ModulePlanRecord: Codable, Identifiable {
    let id: UUID
    let userId: UUID
    let module: String
    let title: String
    let goal: String?
    let payload: JSONValue?
    let generatedAt: Date?
    var moduleSessions: [ModuleSessionRecord]?

    enum CodingKeys: String, CodingKey {
        case id, module, title, goal, payload
        case userId = "user_id"
        case generatedAt = "generated_at"
        case moduleSessions = "module_sessions"
    }

    var wellnessModule: WellnessModule? {
        WellnessModule(rawValue: module)
    }
}

struct ModuleSessionRecord: Codable, Identifiable, Hashable {
    let id: UUID
    let planId: UUID
    let sessionKey: String
    let title: String
    let dayNumber: Int?
    let durationMinutes: Int?
    let payload: JSONValue
    let sortOrder: Int

    enum CodingKeys: String, CodingKey {
        case id, title, payload
        case planId = "plan_id"
        case sessionKey = "session_key"
        case dayNumber = "day_number"
        case durationMinutes = "duration_minutes"
        case sortOrder = "sort_order"
    }
}

struct SessionLogRecord: Codable, Identifiable {
    let id: UUID
    let userId: UUID
    let sessionId: UUID
    let progress: JSONValue
    let completedAt: Date?
    let createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, progress
        case userId = "user_id"
        case sessionId = "session_id"
        case completedAt = "completed_at"
        case createdAt = "created_at"
    }
}

struct ModulePlanResponse: Codable {
    let plan: ModulePlanRecord
    let cached: Bool?
}

struct GenerateModuleContentRequest: Encodable {
    let module: String
    let regenerate: Bool
    let preferences: [String: String]
}

enum SessionProgressPayload {
    static func sugar(checklistCompleted: [Int], exerciseIndex: Int) -> [String: String] {
        [
            "checklist_completed": checklistCompleted.map(String.init).joined(separator: ","),
            "exercise_index": "\(exerciseIndex)",
            "items_checked": "\(checklistCompleted.count)"
        ]
    }

    static func glucose(checklistCompleted: [Int], walkMinutes: Int) -> [String: String] {
        [
            "checklist_completed": checklistCompleted.map(String.init).joined(separator: ","),
            "walk_minutes": "\(walkMinutes)",
            "items_checked": "\(checklistCompleted.count)"
        ]
    }

    static func mental(
        journalEntries: [String],
        thought: String,
        alternative: String,
        moodScore: Int
    ) -> [String: String] {
        var progress: [String: String] = [
            "mood_score": "\(moodScore)",
            "journal_entries": journalEntries.joined(separator: "|")
        ]
        if !thought.isEmpty { progress["thought"] = thought }
        if !alternative.isEmpty { progress["alternative"] = alternative }
        return progress
    }

    static func habits(checklistCompleted: [Int]) -> [String: String] {
        [
            "checklist_completed": checklistCompleted.map(String.init).joined(separator: ","),
            "items_checked": "\(checklistCompleted.count)"
        ]
    }

    static func nutrition(mealsReviewed: Int) -> [String: String] {
        ["meals_reviewed": "\(mealsReviewed)"]
    }

    static func guided(stepsCompleted: Int, technique: String?) -> [String: String] {
        var progress = ["steps_completed": "\(stepsCompleted)"]
        if let technique { progress["technique"] = technique }
        return progress
    }
}

struct ModulePlanProgress {
    let completed: Int
    let total: Int

    var percent: Double {
        guard total > 0 else { return 0 }
        return Double(completed) / Double(total)
    }

    var currentDayNumber: Int {
        guard total > 0 else { return 0 }
        return allCompleted ? total : min(completed + 1, total)
    }

    var allCompleted: Bool {
        total > 0 && completed >= total
    }
}

// MARK: - Payload helpers

struct FitnessExercise: Identifiable {
    let id = UUID()
    let name: String
    let muscle: String
    let sets: Int
    let reps: String
    let restSeconds: Int
    let notes: String?

    init?(dict: [String: JSONValue]) {
        guard case .string(let name) = dict["name"] ?? .null else { return nil }
        self.name = name
        self.muscle = dict.stringValue("muscle") ?? ""
        self.sets = dict.intValue("sets") ?? 3
        self.reps = dict.stringValue("reps") ?? "10"
        self.restSeconds = dict.intValue("rest_seconds") ?? 60
        self.notes = dict.stringValue("notes")
    }
}

struct GuidedStep: Identifiable {
    let id = UUID()
    let instruction: String
    let durationSeconds: Int

    init?(value: JSONValue) {
        guard case .object(let dict) = value,
              case .string(let instruction) = dict["instruction"] ?? .null else { return nil }
        self.instruction = instruction
        self.durationSeconds = dict.intValue("duration_seconds") ?? dict.intValue("duration_minutes").map { $0 * 60 } ?? 30
    }
}

struct MealSuggestion: Identifiable {
    let id = UUID()
    let type: String
    let suggestion: String
    let proteinGrams: Int?
    let notes: String?

    init?(value: JSONValue) {
        guard case .object(let dict) = value,
              case .string(let suggestion) = dict["suggestion"] ?? .null else { return nil }
        self.type = dict.stringValue("type") ?? "comida"
        self.suggestion = suggestion
        self.proteinGrams = dict.intValue("protein_grams")
        self.notes = dict.stringValue("notes")
    }
}

extension ModuleSessionRecord {
    var stringArray: (String) -> [String] {
        { key in payload.object?[key]?.stringArray ?? [] }
    }

    var fitnessExercises: [FitnessExercise] {
        guard case .array(let items)? = payload.object?["exercises"] else { return [] }
        return items.compactMap { item in
            guard case .object(let dict) = item else { return nil }
            return FitnessExercise(dict: dict)
        }
    }

    var guidedSteps: [GuidedStep] {
        let keys = ["steps", "wind_down_steps"]
        for key in keys {
            if case .array(let items)? = payload.object?[key] {
                return items.compactMap { GuidedStep(value: $0) }
            }
        }
        return []
    }

    var microHabits: [String] {
        payload.object?["micro_habits"]?.stringArray ?? payload.object?["checklist"]?.stringArray ?? []
    }

    var meals: [MealSuggestion] {
        guard case .array(let items)? = payload.object?["meals"] else { return [] }
        return items.compactMap { MealSuggestion(value: $0) }
    }

    var journalPrompts: [String] {
        payload.object?["journal_prompts"]?.stringArray ?? []
    }

    var cbtExercise: (situation: String, thought: String, alternative: String)? {
        guard case .object(let cbt)? = payload.object?["cbt_exercise"] else { return nil }
        return (
            cbt.stringValue("situation") ?? "",
            cbt.stringValue("prompt_thought") ?? "¿Qué pensamiento aparece?",
            cbt.stringValue("prompt_alternative") ?? "¿Hay otra forma de verlo?"
        )
    }

    var technique: String? { payload.stringValue("technique") }

    var stackTip: String? { payload.stringValue("stack_tip") }

    var hydrationTip: String? { payload.stringValue("hydration_tip") }

    var warmup: [String] { stringArray("warmup") }
    var cooldown: [String] { stringArray("cooldown") }
    var challenges: [String] { stringArray("challenges") }
    var carbAwareness: [String] { stringArray("carb_awareness") }
    var plateMethod: [String] { stringArray("plate_method") }

    var postMealWalkTip: String? {
        guard case .object(let walk)? = payload.object?["post_meal_walk"] else { return nil }
        return walk.stringValue("tip")
    }

    var antiCravingExercises: [(name: String, steps: [String])] {
        guard case .array(let items)? = payload.object?["anti_craving_exercises"] else { return [] }
        return items.compactMap { item in
            guard case .object(let dict) = item,
                  case .string(let name) = dict["name"] ?? .null else { return nil }
            let steps = dict["steps"]?.stringArray ?? []
            return (name, steps)
        }
    }
}

// MARK: - Flexible JSON

enum JSONValue: Codable, Hashable {
    case string(String)
    case int(Int)
    case double(Double)
    case bool(Bool)
    case object([String: JSONValue])
    case array([JSONValue])
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() { self = .null; return }
        if let v = try? container.decode(Bool.self) { self = .bool(v); return }
        if let v = try? container.decode(Int.self) { self = .int(v); return }
        if let v = try? container.decode(Double.self) { self = .double(v); return }
        if let v = try? container.decode(String.self) { self = .string(v); return }
        if let v = try? container.decode([String: JSONValue].self) { self = .object(v); return }
        if let v = try? container.decode([JSONValue].self) { self = .array(v); return }
        self = .null
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let v): try container.encode(v)
        case .int(let v): try container.encode(v)
        case .double(let v): try container.encode(v)
        case .bool(let v): try container.encode(v)
        case .object(let v): try container.encode(v)
        case .array(let v): try container.encode(v)
        case .null: try container.encodeNil()
        }
    }

    var object: [String: JSONValue]? {
        if case .object(let o) = self { return o }
        return nil
    }

    var stringArray: [String] {
        guard case .array(let items) = self else { return [] }
        return items.compactMap { if case .string(let s) = $0 { return s }; return nil }
    }

    func stringValue(_ key: String) -> String? {
        object?.stringValue(key)
    }

    func intValue(_ key: String) -> Int? {
        object?.intValue(key)
    }

    func string(_ key: String) -> String? {
        stringValue(key)
    }

    func int(_ key: String) -> Int? {
        intValue(key)
    }
}

extension Dictionary where Key == String, Value == JSONValue {
    func stringValue(_ key: String) -> String? {
        guard case .string(let s) = self[key] ?? .null else { return nil }
        return s
    }

    func intValue(_ key: String) -> Int? {
        guard let v = self[key] else { return nil }
        if case .int(let i) = v { return i }
        if case .double(let d) = v { return Int(d) }
        return nil
    }
}

extension JSONValue {
    static func encodeDict(_ dict: [String: Any]) -> JSONValue {
        var result: [String: JSONValue] = [:]
        for (k, v) in dict {
            if let s = v as? String { result[k] = .string(s) }
            else if let i = v as? Int { result[k] = .int(i) }
            else if let b = v as? Bool { result[k] = .bool(b) }
            else if let d = v as? Double { result[k] = .double(d) }
            else if let a = v as? [String] { result[k] = .array(a.map { .string($0) }) }
            else if let a = v as? [[String: Any]] { result[k] = .array(a.map { encodeDict($0) }) }
            else if let o = v as? [String: Any] { result[k] = encodeDict(o) }
        }
        return .object(result)
    }
}
