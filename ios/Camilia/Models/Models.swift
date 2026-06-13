import Foundation
import SwiftData

// MARK: - API Models

struct UserProfile: Codable, Identifiable {
    let id: UUID
    var displayName: String?
    var onboardingCompleted: Bool
    var isPremium: Bool
    var premiumExpiresAt: Date?
    var currentStreak: Int
    var longestStreak: Int
    var clarityLevel: Double
    var preferredTone: String
    var sugarFreeSince: Date?
    var dailyClaudeMessages: Int
    var dailySosCount: Int
    var focusAreas: [String]?
    var activeModule: String?
    var streakProtectorUsedMonth: String?
    var language: String?

    enum CodingKeys: String, CodingKey {
        case id
        case displayName = "display_name"
        case onboardingCompleted = "onboarding_completed"
        case isPremium = "is_premium"
        case premiumExpiresAt = "premium_expires_at"
        case currentStreak = "current_streak"
        case longestStreak = "longest_streak"
        case clarityLevel = "clarity_level"
        case preferredTone = "preferred_tone"
        case sugarFreeSince = "sugar_free_since"
        case dailyClaudeMessages = "daily_claude_messages"
        case dailySosCount = "daily_sos_count"
        case focusAreas = "focus_areas"
        case activeModule = "active_module"
        case streakProtectorUsedMonth = "streak_protector_used_month"
        case language
    }
}

struct SugarProfile: Codable {
    let addictionType: String
    let primaryTriggers: [String]
    let hiddenSugarSources: [String]
    let personalizedProtocol: PersonalizedProtocol
    let coachDossier: String?

    enum CodingKeys: String, CodingKey {
        case addictionType = "addiction_type"
        case primaryTriggers = "primary_triggers"
        case hiddenSugarSources = "hidden_sugar_sources"
        case personalizedProtocol = "personalized_protocol"
        case coachDossier = "coach_dossier"
    }
}

struct PersonalizedProtocol: Codable {
    let microHabits: [String]?
    let criticalHours: [String]?
    let swapSuggestions: [String]?

    enum CodingKeys: String, CodingKey {
        case microHabits = "micro_habits"
        case criticalHours = "critical_hours"
        case swapSuggestions = "swap_suggestions"
    }
}

struct SugarFingerprintResponse: Codable {
    let fingerprint: FingerprintData
}

struct FingerprintData: Codable {
    let addictionType: String
    let primaryTriggers: [String]
    let hiddenSugarSources: [String]
    let personalizedProtocol: PersonalizedProtocol
    let coachDossier: String

    enum CodingKeys: String, CodingKey {
        case addictionType = "addiction_type"
        case primaryTriggers = "primary_triggers"
        case hiddenSugarSources = "hidden_sugar_sources"
        case personalizedProtocol = "personalized_protocol"
        case coachDossier = "coach_dossier"
    }
}

struct ChatResponse: Codable {
    let reply: String
    let conversationId: String
    let isPremium: Bool?
    let cravingLogId: String?

    enum CodingKeys: String, CodingKey {
        case reply
        case conversationId = "conversationId"
        case isPremium
        case cravingLogId
    }
}

struct FoodAnalysisResponse: Codable {
    let analysis: FoodAnalysis
}

struct FoodAnalysis: Codable {
    let name: String
    let sugarGrams: Double?
    let teaspoonsEquivalent: Double?
    let hiddenSugars: [String]?
    let analysis: String?
    let swapSuggestion: String?
    let healthRating: String?
    let carbsGrams: Double?
    let fiberGrams: Double?
    let sodiumMg: Double?
    let glycemicNote: String?
    let allergenFlags: [String]?

    enum CodingKeys: String, CodingKey {
        case name
        case sugarGrams = "sugar_grams"
        case teaspoonsEquivalent = "teaspoons_equivalent"
        case hiddenSugars = "hidden_sugars"
        case analysis
        case swapSuggestion = "swap_suggestion"
        case healthRating = "health_rating"
        case carbsGrams = "carbs_grams"
        case fiberGrams = "fiber_grams"
        case sodiumMg = "sodium_mg"
        case glycemicNote = "glycemic_note"
        case allergenFlags = "allergen_flags"
    }
}

struct ShelfAnalysisResponse: Codable {
    let shelf: ShelfAnalysis
}

struct ShelfAnalysis: Codable {
    let products: [ShelfProduct]
    let bestPick: String?
    let summary: String?

    enum CodingKeys: String, CodingKey {
        case products
        case bestPick = "best_pick"
        case summary
    }
}

struct ShelfProduct: Codable, Identifiable {
    let rank: Int
    let name: String
    let sugarGramsPer100: Double?
    let why: String?
    let flags: [String]?
    let rating: String?

    var id: Int { rank }

    enum CodingKeys: String, CodingKey {
        case rank, name, why, flags, rating
        case sugarGramsPer100 = "sugar_grams_per_100"
    }
}

struct DetoxMilestone: Codable, Identifiable {
    let id: UUID?
    let dayNumber: Int
    let title: String
    let description: String
    let symptoms: [String]?
    let tips: [String]?
    let isCompleted: Bool?

    enum CodingKeys: String, CodingKey {
        case id
        case dayNumber = "day_number"
        case title, description, symptoms, tips
        case isCompleted = "is_completed"
    }
}

struct HealthInsight: Codable, Identifiable {
    let id: UUID?
    let insightType: String
    let title: String
    let body: String
    let correlationData: CorrelationData?

    enum CodingKeys: String, CodingKey {
        case id
        case insightType = "insight_type"
        case title, body
        case correlationData = "correlation_data"
    }
}

struct CorrelationData: Codable {
    let correlations: [String]?
    let completedSessions: Int?
    let sosCount: Int?

    enum CodingKeys: String, CodingKey {
        case correlations
        case completedSessions = "completed_sessions"
        case sosCount = "sos_count"
    }
}

struct OnboardingAnswers: Codable {
    var dailySugarEstimate: String = ""
    var mainTrigger: String = ""
    var previousAttempts: String = ""
    var emotionalEating: String = ""
    var criticalTime: String = ""
    var hiddenSugarAwareness: String = ""
    var motivation: String = ""
    var supportStyle: String = "compassionate"
}

// MARK: - SwiftData Local Models

@Model
final class LocalCravingLog {
    var id: UUID
    var triggerType: String
    var outcome: String
    var loggedAt: Date

    init(triggerType: String, outcome: String) {
        self.id = UUID()
        self.triggerType = triggerType
        self.outcome = outcome
        self.loggedAt = Date()
    }
}

@Model
final class LocalFoodLog {
    var id: UUID
    var name: String
    var sugarGrams: Double
    var scanType: String
    var loggedAt: Date

    init(name: String, sugarGrams: Double, scanType: String) {
        self.id = UUID()
        self.name = name
        self.sugarGrams = sugarGrams
        self.scanType = scanType
        self.loggedAt = Date()
    }
}

@Model
final class LocalChatMessage {
    var id: UUID
    var role: String
    var content: String
    var sessionType: String
    var createdAt: Date

    init(role: String, content: String, sessionType: String = "coach") {
        self.id = UUID()
        self.role = role
        self.content = content
        self.sessionType = sessionType
        self.createdAt = Date()
    }
}
