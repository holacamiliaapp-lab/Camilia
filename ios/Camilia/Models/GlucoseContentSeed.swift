import Foundation

enum GlucoseContentSeed {
    static var microHabits: [String] { ModuleContentSeeds.microHabits(for: .glucose) }
    static var swapSuggestions: [String] { ModuleContentSeeds.swapSuggestions(for: .glucose) }
    static var fallbackProfile: ModuleProfileData { ModuleContentSeeds.fallbackProfile(for: .glucose) }
    static var sessionTitles: [String] { ModuleContentSeeds.sessionTitles(for: .glucose) }
}
