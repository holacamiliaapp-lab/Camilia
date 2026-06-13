import Foundation

enum DailyCheckIn: String, CaseIterable, Identifiable {
    case good = "bien"
    case regular = "regular"
    case hard = "difícil"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .good: return "Bien"
        case .regular: return "Regular"
        case .hard: return "Difícil"
        }
    }

    var icon: String {
        switch self {
        case .good: return "face.smiling"
        case .regular: return "face.smiling.inverse"
        case .hard: return "cloud.rain"
        }
    }
}

@MainActor
final class DailyProtocolService: ObservableObject {
    static let shared = DailyProtocolService()

    @Published var sugarProfile: SugarProfile?
    @Published var protocolDaysCompleted: Int = 0

    private init() {}

    private var dateKey: String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        return df.string(from: Date())
    }

    private func storageKey(_ suffix: String) -> String {
        "protocol_\(suffix)_\(dateKey)"
    }

    var sessionCompletedToday: Bool {
        UserDefaults.standard.bool(forKey: storageKey("session"))
    }

    var habitCompletedToday: Bool {
        UserDefaults.standard.bool(forKey: storageKey("habit"))
    }

    var checkInToday: DailyCheckIn? {
        guard let raw = UserDefaults.standard.string(forKey: storageKey("checkin")) else { return nil }
        return DailyCheckIn(rawValue: raw)
    }

    var allCompletedToday: Bool {
        sessionCompletedToday && habitCompletedToday && checkInToday != nil
    }

    func markSessionCompleted() {
        guard !sessionCompletedToday else { return }
        UserDefaults.standard.set(true, forKey: storageKey("session"))
        incrementProtocolDayIfNeeded()
        objectWillChange.send()
    }

    func markHabitCompleted() {
        guard !habitCompletedToday else { return }
        UserDefaults.standard.set(true, forKey: storageKey("habit"))
        incrementProtocolDayIfNeeded()
        objectWillChange.send()
    }

    func saveCheckIn(_ checkIn: DailyCheckIn) {
        UserDefaults.standard.set(checkIn.rawValue, forKey: storageKey("checkin"))
        incrementProtocolDayIfNeeded()
        objectWillChange.send()
        Task {
            await ProgressService.shared.recordCheckIn(
                module: ModuleService.shared.activeModule,
                source: "daily_protocol_\(checkIn.rawValue)"
            )
        }
    }

    func todayHabit(module: WellnessModule) -> String? {
        if let replan = RelapseReplanService.shared.todayHabitOverride {
            return replan
        }

        let content = ModuleContentService.shared
        if let session = content.todaySession(for: module) {
            let habits = session.microHabits
            if !habits.isEmpty {
                let completed = Self.completedChecklistIndices(
                    from: content.savedProgress(for: session.id)["checklist_completed"]
                )
                if let next = habits.enumerated().first(where: { !completed.contains($0.offset) }) {
                    return next.element
                }
                return habits.first
            }
        }

        let health = HealthProfileService.shared.healthProfile
        let moduleProfiles = ModuleProfileService.shared
        let dayIndex = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 0

        let effectiveModule: WellnessModule = {
            if module == .glucose || health?.hasGlucoseCondition == true { return .glucose }
            return module
        }()

        let moduleHabits = moduleProfiles.microHabits(for: effectiveModule)
        if !moduleHabits.isEmpty, moduleProfiles.profile(for: effectiveModule) != nil {
            return moduleHabits[dayIndex % moduleHabits.count]
        }

        if module == .sugar,
           let habits = sugarProfile?.personalizedProtocol.microHabits,
           !habits.isEmpty {
            return habits[dayIndex % habits.count]
        }

        if !moduleHabits.isEmpty {
            return moduleHabits[dayIndex % moduleHabits.count]
        }

        return fallbackHabit(for: module, health: health)
    }

    func todaySessionTitle(module: WellnessModule) -> String {
        if let session = ModuleContentService.shared.todaySession(for: module) {
            return session.title
        }
        let blueprints = ModuleSessionCatalog.sessions(for: module)
        guard !blueprints.isEmpty else { return "Sesión de hoy" }
        let dayIndex = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 0
        return blueprints[dayIndex % blueprints.count].title
    }

    private static func completedChecklistIndices(from raw: String?) -> Set<Int> {
        guard let raw, !raw.isEmpty else { return [] }
        return Set(raw.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) })
    }

    func dynamicTip(module: WellnessModule) -> String {
        let health = HealthProfileService.shared.healthProfile
        let moduleProfiles = ModuleProfileService.shared

        if health?.hasGlucoseCondition == true || module == .glucose {
            if health?.needsLowGI == true {
                return "Combina proteína y fibra en cada comida. Camina 10 min después si puedes."
            }
            return "Elige carbohidratos de calidad y evita zumos. Tu energía puede ser más estable."
        }

        if health?.needsLowSodium == true {
            return "Revisa el sodio en etiquetas. Menos de 400mg por porción suele ser una buena guía."
        }

        if health?.needsGlutenFree == true {
            return "Si dudas, elige alimentos naturalmente sin gluten: fruta, huevos, arroz, legumbres."
        }

        if let critical = moduleProfiles.criticalHours(for: module).first, !critical.isEmpty {
            return "Tu hora crítica suele ser \(critical.lowercased()). Ten un plan a mano."
        }

        if module == .sugar {
            if let critical = sugarProfile?.personalizedProtocol.criticalHours?.first, !critical.isEmpty {
                return "Tu hora crítica suele ser \(critical.lowercased()). Ten agua o un snack saludable a mano."
            }
            if let trigger = sugarProfile?.primaryTriggers.first {
                return "Cuando sientas \(trigger.lowercased()), pausa 2 minutos antes de actuar."
            }
        }

        if let focus = moduleProfiles.profile(for: module)?.primaryFocus.first {
            return "Hoy enfócate en: \(focus.lowercased()). Un paso pequeño cuenta."
        }

        return module.dailyTip
    }

    func loadSugarProfile() async {
        guard let userId = AuthService.shared.currentProfile?.id else { return }
        sugarProfile = try? await AuthService.shared.client
            .from("sugar_profiles")
            .select()
            .eq("user_id", value: userId.uuidString)
            .single()
            .execute()
            .value
        await HealthProfileService.shared.loadProfile()
        await ModuleProfileService.shared.loadAllActive()
        loadProtocolDaysCount()
    }

    func loadProtocolDaysCount() {
        protocolDaysCompleted = UserDefaults.standard.integer(forKey: "protocol_days_completed")
    }

    private func incrementProtocolDayIfNeeded() {
        guard allCompletedToday else { return }
        let lastKey = "protocol_last_completed_day"
        if UserDefaults.standard.string(forKey: lastKey) == dateKey { return }
        UserDefaults.standard.set(dateKey, forKey: lastKey)
        let count = UserDefaults.standard.integer(forKey: "protocol_days_completed") + 1
        UserDefaults.standard.set(count, forKey: "protocol_days_completed")
        protocolDaysCompleted = count
    }

    private func fallbackHabit(for module: WellnessModule, health: HealthProfile?) -> String {
        if health?.needsGlutenFree == true {
            return "Lee ingredientes buscando gluten antes de comprar"
        }
        switch module {
        case .glucose: return "Proteína en el desayuno"
        case .fitness: return WellnessModule.gymHabits.first ?? "Moverte 20 minutos"
        case .sleep: return "Apagar pantallas 30 min antes de dormir"
        case .nutrition: return "Comer una porción de verdura o fruta"
        default: return "Beber un vaso de agua al despertar"
        }
    }
}
