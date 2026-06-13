import Foundation

enum HealthCondition: String, CaseIterable, Codable, Identifiable {
    case diabetesT1 = "diabetes_t1"
    case diabetesT2 = "diabetes_t2"
    case prediabetes
    case hypertension
    case celiac
    case pcos

    var id: String { rawValue }

    var title: String {
        switch self {
        case .diabetesT1: return "Diabetes tipo 1"
        case .diabetesT2: return "Diabetes tipo 2"
        case .prediabetes: return "Prediabetes"
        case .hypertension: return "Hipertensión"
        case .celiac: return "Celiaquía / sin gluten"
        case .pcos: return "SOP"
        }
    }

    var icon: String {
        switch self {
        case .diabetesT1, .diabetesT2, .prediabetes: return "drop.fill"
        case .hypertension: return "heart.fill"
        case .celiac: return "leaf.fill"
        case .pcos: return "circle.hexagongrid.fill"
        }
    }

    var isGlucoseRelated: Bool {
        switch self {
        case .diabetesT1, .diabetesT2, .prediabetes, .pcos: return true
        default: return false
        }
    }
}

struct HealthProfile: Codable {
    let conditions: [String]
    let details: [String: String]?
    let dietaryFlags: DietaryFlags?
    let coachDossier: String?

    enum CodingKeys: String, CodingKey {
        case conditions, details
        case dietaryFlags = "dietary_flags"
        case coachDossier = "coach_dossier"
    }

    var activeConditions: [HealthCondition] {
        conditions.compactMap { HealthCondition(rawValue: $0) }
    }

    var hasGlucoseCondition: Bool {
        activeConditions.contains { $0.isGlucoseRelated }
    }

    var needsLowSodium: Bool {
        activeConditions.contains(.hypertension) || dietaryFlags?.lowSodium == true
    }

    var needsGlutenFree: Bool {
        activeConditions.contains(.celiac) || dietaryFlags?.glutenFree == true
    }

    var needsLowGI: Bool {
        hasGlucoseCondition || dietaryFlags?.lowGi == true
    }
}

struct DietaryFlags: Codable {
    let glutenFree: Bool?
    let lowSodium: Bool?
    let lowGi: Bool?

    enum CodingKeys: String, CodingKey {
        case glutenFree = "gluten_free"
        case lowSodium = "low_sodium"
        case lowGi = "low_gi"
    }
}

struct ModuleProfileData: Codable {
    let profileType: String
    let primaryFocus: [String]
    let personalizedProtocol: PersonalizedProtocol
    let coachDossier: String

    enum CodingKeys: String, CodingKey {
        case profileType = "profile_type"
        case primaryFocus = "primary_focus"
        case personalizedProtocol = "personalized_protocol"
        case coachDossier = "coach_dossier"
    }
}

struct ModuleProfileResponse: Codable {
    let profile: ModuleProfileData
}

struct HealthProfileResponse: Codable {
    let profile: HealthProfilePayload
}

struct HealthProfilePayload: Codable {
    let conditions: [String]
    let details: [String: String]?
    let dietaryFlags: DietaryFlags
    let coachDossier: String

    enum CodingKeys: String, CodingKey {
        case conditions, details
        case dietaryFlags = "dietary_flags"
        case coachDossier = "coach_dossier"
    }
}
