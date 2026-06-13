import SwiftUI

// MARK: - Router

struct ModuleHubHeader: View {
    let module: WellnessModule

    var body: some View {
        switch module {
        case .sugar: SugarHubHeader()
        case .glucose: GlucoseHubHeader()
        case .anxiety: AnxietyHubHeader()
        case .sleep: SleepHubHeader()
        case .mental: MentalHubHeader()
        case .habits: HabitsHubHeader()
        case .nutrition: NutritionHubHeader()
        case .fitness: FitnessHubHeader()
        }
    }
}

// MARK: - Sugar

struct SugarHubHeader: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var profileService = ModuleProfileService.shared
    @ObservedObject private var contentService = ModuleContentService.shared
    @State private var showFutureSelf = false

    private var swaps: [String] { profileService.swapSuggestions(for: .sugar) }
    private var triggers: [String] { profileService.criticalHours(for: .sugar) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !triggers.isEmpty {
                Label("Horas críticas: \(triggers.prefix(2).joined(separator: ", "))", systemImage: "clock.badge.exclamationmark")
                    .font(.caption)
                    .foregroundStyle(WellnessModule.sugar.color)
            }
            if let swap = swaps.first {
                Text("Swap del día: \(swap)")
                    .font(.subheadline)
                if let affiliate = AffiliateService.shared.match(for: swap) {
                    AffiliateLinkButton(product: affiliate)
                }
            }
            HStack(spacing: 16) {
                Button {
                    appState.showRelapseFlow = true
                } label: {
                    Label("Registrar recaída", systemImage: "heart.fill")
                        .font(.caption.bold())
                }
                Button {
                    showFutureSelf = true
                } label: {
                    Label("Tu yo del futuro", systemImage: "person.and.background.dotted")
                        .font(.caption.bold())
                }
            }
            .foregroundStyle(WellnessModule.sugar.color)
            if contentService.isStaticFallback(.sugar) {
                staticBanner(module: .sugar)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
        .sheet(isPresented: $showFutureSelf) { FutureSelfChatView() }
        .task {
            await profileService.loadProfile(module: .sugar)
            await AffiliateService.shared.loadIfNeeded()
        }
    }
}

// MARK: - Glucose

struct GlucoseHubHeader: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var healthService = HealthProfileService.shared
    @ObservedObject private var contentService = ModuleContentService.shared
    @ObservedObject private var glucoseService = GlucoseCorrelationService.shared
    @ObservedObject private var deviceService = DeviceSourceService.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let cgm = deviceService.primaryCGMSource {
                Label("CGM: \(cgm.displayName) · \(cgm.statusLabel)", systemImage: cgm.deviceKey?.icon ?? "drop.fill")
                    .font(.caption.bold())
                    .foregroundStyle(cgm.isConnected ? WellnessModule.glucose.color : .orange)
            } else if deviceService.cgmDisconnectedOver48h {
                Label("CGM sin datos recientes — revisa la conexión en Ajustes", systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
            if let score = glucoseService.stabilityScore {
                Label("Estabilidad Camilia: \(score)/100", systemImage: "waveform.path.ecg")
                    .font(.subheadline.bold())
                    .foregroundStyle(WellnessModule.glucose.color)
            }
            if let insight = glucoseService.latestInsightLine {
                Text(insight)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            } else {
                Text("Tip: combina proteína + fibra en cada comida principal.")
                    .font(.subheadline)
            }
            if let conditions = healthService.healthProfile?.conditions, !conditions.isEmpty {
                Text("Condiciones: \(conditions.joined(separator: ", "))")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            Button {
                dismiss()
                appState.selectedTab = .log
            } label: {
                Label("Abrir Food log", systemImage: "barcode.viewfinder")
                    .font(.caption.bold())
            }
            .foregroundStyle(WellnessModule.glucose.color)
            Text("Camilia no sustituye a tu médico.")
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
            if contentService.isStaticFallback(.glucose) {
                staticBanner(module: .glucose)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
        .task {
            await healthService.loadProfile()
            await HealthKitService.shared.requestAuthorization()
            await glucoseService.refresh()
        }
    }
}

// MARK: - Anxiety

struct AnxietyHubHeader: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var contentService = ModuleContentService.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Técnica rápida (60s): respira 4 segundos in, 4 segundos out.")
                .font(.subheadline)
            HStack(spacing: 8) {
                ForEach(AppState.ContextMode.anxietyModes) { mode in
                    Button {
                        appState.contextMode = mode
                        appState.openCoach(module: .anxiety, initialMessage: mode.prompt)
                    } label: {
                        Text(mode.shortLabel)
                            .font(.caption2.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(WellnessModule.anxiety.color.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    .foregroundStyle(WellnessModule.anxiety.color)
                }
            }
            if contentService.isStaticFallback(.anxiety) {
                staticBanner(module: .anxiety)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

// MARK: - Sleep

struct SleepHubHeader: View {
    @AppStorage("sleep_target_hour") private var sleepTargetHour = 23
    @ObservedObject private var contentService = ModuleContentService.shared

    private var todayWindDown: String {
        contentService.todaySession(for: .sleep)?.guidedSteps.first?.instruction
            ?? "Apaga pantallas 30 min antes de dormir."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Stepper("Hora objetivo: \(sleepTargetHour):00", value: $sleepTargetHour, in: 20...24)
                .font(.subheadline)
            Text("Rutina de hoy: \(todayWindDown)")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
            if contentService.isStaticFallback(.sleep) {
                staticBanner(module: .sleep)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

// MARK: - Mental

struct MentalHubHeader: View {
    @AppStorage("mental_mood_score") private var moodScore = 3
    @ObservedObject private var contentService = ModuleContentService.shared

    private var journalPrompt: String {
        contentService.todaySession(for: .mental)?.journalPrompts.first
            ?? "¿Qué emoción predomina hoy?"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Ánimo hoy").font(.subheadline.bold())
            HStack {
                ForEach(1...5, id: \.self) { score in
                    Button {
                        moodScore = score
                    } label: {
                        Text("\(score)")
                            .font(.caption.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(moodScore == score ? WellnessModule.mental.color : WellnessModule.mental.color.opacity(0.12))
                            .foregroundStyle(moodScore == score ? .white : WellnessModule.mental.color)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
            Text("Prompt: \(journalPrompt)")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
            if contentService.isStaticFallback(.mental) {
                staticBanner(module: .mental)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

// MARK: - Habits

struct HabitsHubHeader: View {
    @ObservedObject private var moduleService = ModuleService.shared
    @ObservedObject private var profileService = ModuleProfileService.shared
    @ObservedObject private var contentService = ModuleContentService.shared

    private var weekPercent: Int {
        let p = contentService.progress(for: .habits)
        guard p.total > 0 else { return 0 }
        return Int(p.percent * 100)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Racha: \(moduleService.streak(for: .habits)) días")
                .font(.subheadline.bold())
                .foregroundStyle(WellnessModule.habits.color)
            if let anchor = profileService.microHabits(for: .habits).first {
                Text("Hábito ancla: \(anchor)")
                    .font(.caption)
            }
            Text("Semana: \(weekPercent)% completada")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
            if contentService.isStaticFallback(.habits) {
                staticBanner(module: .habits)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
        .task { await profileService.loadProfile(module: .habits) }
    }
}

// MARK: - Nutrition

struct NutritionHubHeader: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var contentService = ModuleContentService.shared

    private var mealLine: String {
        guard let meal = contentService.todaySession(for: .nutrition)?.meals.first else {
            return "Revisa el plan de comidas de hoy"
        }
        return "\(meal.type.capitalized): \(meal.suggestion)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(mealLine).font(.subheadline)
            Button {
                dismiss()
                appState.selectedTab = .log
            } label: {
                Label("Registrar en Food log", systemImage: "barcode.viewfinder")
                    .font(.caption.bold())
            }
            .foregroundStyle(WellnessModule.nutrition.color)
            if contentService.isStaticFallback(.nutrition) {
                staticBanner(module: .nutrition)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

// MARK: - Fitness

struct FitnessHubHeader: View {
    @ObservedObject private var healthService = HealthKitService.shared
    @ObservedObject private var contentService = ModuleContentService.shared

    private var summaryLine: String {
        if healthService.isAuthorized {
            let minutes = healthService.exerciseMinutesToday.map { "\($0) min" } ?? "--"
            let kcal = healthService.activeEnergy.map { "\(Int($0)) kcal" } ?? "--"
            return "Hoy: \(minutes) ejercicio · \(kcal) activas"
        }
        return "Conecta Salud para ver tu actividad"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(summaryLine, systemImage: "heart.fill")
                .font(.subheadline)
                .foregroundStyle(WellnessModule.fitness.color)
            if contentService.isStaticFallback(.fitness) {
                staticBanner(module: .fitness)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
        .task { await healthService.requestAuthorization() }
    }
}

// MARK: - Shared

private func staticBanner(module: WellnessModule) -> some View {
    Text("Plan base incluido. Premium personaliza con IA.")
        .font(.caption2)
        .foregroundStyle(AppTheme.textSecondary)
        .padding(.top, 4)
}
