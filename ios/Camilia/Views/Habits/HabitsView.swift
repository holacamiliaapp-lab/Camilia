import SwiftUI

struct HabitsView: View {
    @ObservedObject private var moduleService = ModuleService.shared
    @ObservedObject private var contentService = ModuleContentService.shared
    @ObservedObject private var protocolService = DailyProtocolService.shared
    @ObservedObject private var healthService = HealthProfileService.shared
    @ObservedObject private var moduleProfileService = ModuleProfileService.shared

    @State private var completedToday: Set<Int> = []
    @State private var didCheckInToday = false

    private var habitsStorageKey: String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        return "habits_completed_\(df.string(from: Date()))"
    }

    private var activeModule: WellnessModule { moduleService.activeModule }

    private var habits: [String] {
        let module = activeModule

        if let session = contentService.todaySession(for: module), !session.microHabits.isEmpty {
            return Array(session.microHabits.prefix(4))
        }

        let profileHabits = moduleProfileService.microHabits(for: module)
        if moduleProfileService.profile(for: module) != nil, !profileHabits.isEmpty {
            return Array(profileHabits.prefix(4))
        }

        if module == .sugar,
           let fingerprintHabits = protocolService.sugarProfile?.personalizedProtocol.microHabits,
           !fingerprintHabits.isEmpty {
            return Array(fingerprintHabits.prefix(4))
        }

        if healthService.healthProfile?.hasGlucoseCondition == true || module == .glucose {
            return Array(ModuleContentSeeds.microHabits(for: .glucose).prefix(4))
        }

        if !profileHabits.isEmpty {
            return Array(profileHabits.prefix(4))
        }

        if let today = protocolService.todayHabit(module: module) {
            return [today]
        }

        return Array(ModuleContentSeeds.microHabits(for: module).prefix(4))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Micro-hábitos de hoy")
                .font(.headline)

            Text(habitsSubtitle)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)

            ForEach(habits.indices, id: \.self) { index in
                Button {
                    toggleHabit(index)
                } label: {
                    HStack {
                        Image(systemName: completedToday.contains(index) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(completedToday.contains(index) ? habitColor : AppTheme.textSecondary)
                        Text(habits[index])
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textPrimary)
                            .strikethrough(completedToday.contains(index))
                        Spacer()
                    }
                    .padding()
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }

            if completedToday.count == habits.count, !habits.isEmpty {
                Label("¡Día perfecto de hábitos!", systemImage: "star.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(habitColor)
            }
        }
        .cardStyle()
        .task {
            await protocolService.loadSugarProfile()
            await contentService.loadPlan(module: activeModule)
            loadPersistedHabits()
        }
        .onAppear {
            ModuleService.shared.trackEvent("habits_viewed", module: moduleService.activeModule)
        }
    }

    private var habitsSubtitle: String {
        if protocolService.sugarProfile != nil {
            return "Hábitos de tu perfil personalizado."
        }
        if contentService.plan(for: .habits) != nil {
            return "Hábitos de tu plan personalizado de Camilia."
        }
        return "Marca los que completaste. Pequeños pasos, gran impacto."
    }

    private var habitColor: Color {
        moduleService.focusAreas.contains(.fitness) ? WellnessModule.fitness.color : WellnessModule.habits.color
    }

    private func loadPersistedHabits() {
        let stored = UserDefaults.standard.array(forKey: habitsStorageKey) as? [Int] ?? []
        completedToday = Set(stored)
    }

    private func savePersistedHabits() {
        UserDefaults.standard.set(Array(completedToday), forKey: habitsStorageKey)
    }

    private func toggleHabit(_ index: Int) {
        if completedToday.contains(index) {
            completedToday.remove(index)
        } else {
            completedToday.insert(index)
            let module: WellnessModule = moduleService.focusAreas.contains(.fitness) ? .fitness : .habits
            ModuleService.shared.trackEvent("habit_completed", module: module, metadata: ["index": "\(index)"])
        }
        savePersistedHabits()
        checkAllHabitsComplete()
    }

    private func checkAllHabitsComplete() {
        guard completedToday.count == habits.count, !habits.isEmpty, !didCheckInToday else { return }
        didCheckInToday = true
        protocolService.markHabitCompleted()
        Task {
            if let session = contentService.todaySession(for: .habits) {
                await ModuleContentService.shared.logSessionProgress(
                    sessionId: session.id,
                    module: .habits,
                    progress: ["habits_completed": "\(completedToday.count)"],
                    completed: true
                )
            } else {
                await ProgressService.shared.recordCheckIn(module: .habits, source: "habits")
            }
        }
    }
}
