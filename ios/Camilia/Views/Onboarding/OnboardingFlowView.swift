import SwiftUI

enum OnboardingProfileResult {
    case sugar(FingerprintData)
    case module(ModuleProfileData, WellnessModule)

    var coachDossier: String {
        switch self {
        case .sugar(let fp): return fp.coachDossier
        case .module(let mp, _): return mp.coachDossier
        }
    }

    var microHabits: [String] {
        switch self {
        case .sugar(let fp): return fp.personalizedProtocol.microHabits ?? []
        case .module(let mp, _): return mp.personalizedProtocol.microHabits ?? []
        }
    }

    var primaryItems: [String] {
        switch self {
        case .sugar(let fp): return fp.primaryTriggers
        case .module(let mp, _): return mp.primaryFocus
        }
    }

    var subtitle: String {
        switch self {
        case .sugar(let fp): return fp.addictionType.capitalized
        case .module(let mp, _): return mp.profileType.replacingOccurrences(of: "_", with: " ").capitalized
        }
    }
}

struct OnboardingFlowView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var appState: AppState
    @StateObject private var claudeService = ClaudeService.shared
    @State private var step = 0
    @State private var answers = OnboardingAnswers()
    @State private var selectedFocusAreas: Set<WellnessModule> = []
    @State private var selectedConditions: Set<HealthCondition> = []
    @State private var conditionDetails: [String: String] = [:]
    @State private var profileResult: OnboardingProfileResult?
    @State private var isGenerating = false
    @State private var isCompleting = false
    @State private var preparingDay = false

    private var primaryFocus: WellnessModule? {
        selectedFocusAreas.first
    }

    private var followUpQuestions: [HealthConditionFollowUpQuestions.FollowUpQuestion] {
        HealthConditionFollowUpQuestions.questions(for: selectedConditions)
    }

    private var hasHealthFollowUps: Bool { !followUpQuestions.isEmpty }

    private var moduleQuestionsStartStep: Int {
        hasHealthFollowUps ? 2 + followUpQuestions.count : 2
    }

    private var questions: [ModuleOnboardingQuestions.Question] {
        let skipMonitoring = HealthConditionFollowUpQuestions.hasGlucoseMonitoringAnswer(in: conditionDetails)
        return ModuleOnboardingQuestions.questions(for: primaryFocus, skipGlucoseMonitoring: skipMonitoring)
    }

    private var totalSteps: Double {
        Double(questions.count + (hasHealthFollowUps ? followUpQuestions.count : 0) + 2)
    }

    var body: some View {
        VStack(spacing: 0) {
            if preparingDay {
                preparingDayView
            } else {
                ProgressView(value: Double(step), total: totalSteps)
                    .tint(AppTheme.primary)
                    .padding()

                if step == 0 {
                    focusAreasView
                } else if step == 1 {
                    healthProfileView
                } else if hasHealthFollowUps && step < moduleQuestionsStartStep {
                    healthFollowUpView
                } else if step < moduleQuestionsStartStep + questions.count {
                    questionView
                } else if let profileResult {
                    resultView(profileResult)
                } else {
                    generatingView
                }
            }
        }
        .background(AppTheme.background.ignoresSafeArea())
    }

    private var focusAreasView: some View {
        VStack(alignment: .leading, spacing: 24) {
            Spacer()
            FocusAreasPickerView(selectedAreas: $selectedFocusAreas)
            Button {
                withAnimation { step = 1 }
            } label: {
                Text("Continuar")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AppTheme.primary)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            Spacer()
        }
        .padding(AppTheme.padding)
    }

    private var healthProfileView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("¿Hay algo de tu salud que debamos tener en cuenta?")
                    .font(.title2.bold())

                Text("Opcional. Camilia no sustituye consejo médico ni calcula dosis de insulina.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)

                ForEach(HealthCondition.allCases) { condition in
                    Button {
                        if selectedConditions.contains(condition) {
                            selectedConditions.remove(condition)
                        } else {
                            selectedConditions.insert(condition)
                        }
                    } label: {
                        HStack {
                            Image(systemName: condition.icon)
                                .foregroundStyle(AppTheme.primary)
                            Text(condition.title)
                                .foregroundStyle(AppTheme.textPrimary)
                            Spacer()
                            Image(systemName: selectedConditions.contains(condition) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(selectedConditions.contains(condition) ? AppTheme.primary : AppTheme.textSecondary)
                        }
                        .padding()
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }

                Button {
                    selectedConditions.removeAll()
                    conditionDetails.removeAll()
                    withAnimation { step = 2 }
                } label: {
                    Text("Ninguna / Prefiero no decir")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                }

                Button {
                    withAnimation { step = 2 }
                } label: {
                    Text("Continuar")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(AppTheme.primary)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding(AppTheme.padding)
        }
    }

    private var healthFollowUpView: some View {
        let qIndex = step - 2
        let q = followUpQuestions[qIndex]

        return VStack(alignment: .leading, spacing: 24) {
            Spacer()

            Text("Salud · \(qIndex + 1) de \(followUpQuestions.count)")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)

            Text(q.question)
                .font(.title2.bold())
                .foregroundStyle(AppTheme.textPrimary)

            VStack(spacing: 12) {
                ForEach(q.options, id: \.self) { option in
                    Button {
                        conditionDetails[q.detailKey] = option
                        withAnimation { step += 1 }
                    } label: {
                        HStack {
                            Text(option)
                                .foregroundStyle(AppTheme.textPrimary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        .padding()
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
            }

            Spacer()
        }
        .padding(AppTheme.padding)
    }

    private var questionView: some View {
        let qIndex = step - moduleQuestionsStartStep
        let q = questions[qIndex]

        return VStack(alignment: .leading, spacing: 24) {
            Spacer()

            Text("Pregunta \(qIndex + 1) de \(questions.count)")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)

            Text(q.question)
                .font(.title2.bold())
                .foregroundStyle(AppTheme.textPrimary)

            VStack(spacing: 12) {
                ForEach(q.options, id: \.self) { option in
                    Button {
                        answers[keyPath: q.keyPath] = option
                        withAnimation { step += 1 }
                        if step >= moduleQuestionsStartStep + questions.count {
                            generateProfile()
                        }
                    } label: {
                        HStack {
                            Text(option)
                                .foregroundStyle(AppTheme.textPrimary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        .padding()
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
            }

            Spacer()
        }
        .padding(AppTheme.padding)
    }

    private var generatingView: some View {
        VStack(spacing: 20) {
            Spacer()
            ProgressView()
                .scaleEffect(1.5)
                .tint(AppTheme.primary)
            Text("Camilia está creando tu perfil personalizado...")
                .font(.headline)
                .multilineTextAlignment(.center)
            Text("Analizando tus respuestas para tu protocolo de hoy")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
            Spacer()
        }
        .padding()
    }

    private var preparingDayView: some View {
        VStack(spacing: 20) {
            Spacer()
            ProgressView()
                .scaleEffect(1.5)
                .tint(AppTheme.primary)
            Text("Preparando tu primer día...")
                .font(.headline)
            Text("Generando tu plan y hábitos personalizados")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
            Spacer()
        }
        .padding()
    }

    private func resultView(_ result: OnboardingProfileResult) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(ModuleOnboardingQuestions.profileTitle(for: primaryFocus))
                    .font(.title.bold())

                Label(result.subtitle, systemImage: "person.fill.viewfinder")
                    .font(.headline)
                    .foregroundStyle(AppTheme.primary)

                if !result.primaryItems.isEmpty {
                    section("Enfoques principales", items: result.primaryItems, icon: "bolt.fill")
                }

                if !result.microHabits.isEmpty {
                    section("Tus micro-hábitos", items: result.microHabits, icon: "leaf.fill")
                }

                Text(result.coachDossier)
                    .font(.body)
                    .foregroundStyle(AppTheme.textSecondary)
                    .padding()
                    .background(AppTheme.primaryLight.opacity(0.5))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                medicalDisclaimer

                Button {
                    Task { await finishOnboarding() }
                } label: {
                    Group {
                        if isCompleting {
                            ProgressView().tint(.white)
                        } else {
                            Text("Empezar mi primer día")
                        }
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AppTheme.primary)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(isCompleting)
            }
            .padding(AppTheme.padding)
        }
    }

    private var medicalDisclaimer: some View {
        Text("Camilia ofrece apoyo educativo. No sustituye a tu médico, endocrino o nutricionista. Sigue siempre su indicación.")
            .font(.caption2)
            .foregroundStyle(AppTheme.textSecondary)
            .padding(8)
    }

    private func section(_ title: String, items: [String], icon: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon)
                .font(.headline)
            ForEach(items, id: \.self) { item in
                HStack(alignment: .top) {
                    Text("•")
                    Text(item)
                }
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
            }
        }
    }

    private func finishOnboarding() async {
        isCompleting = true
        preparingDay = true

        let conditions = selectedConditions.map(\.rawValue)
        if let health = try? await claudeService.generateHealthProfile(
            conditions: conditions,
            details: conditionDetails
        ) {
            HealthProfileService.shared.saveLocally(health)
        }

        var areas = Array(selectedFocusAreas)
        areas.append(.sugar)
        if selectedConditions.contains(where: { $0.isGlucoseRelated }) || primaryFocus == .glucose {
            if !areas.contains(.glucose) { areas.append(.glucose) }
        }
        await ModuleService.shared.saveFocusAreas(areas)

        if case .sugar(let fp) = profileResult {
            await saveSugarProfileLocally(fp)
        }

        await authService.completeOnboarding()
        ModuleService.shared.trackEvent("onboarding_complete")

        let activeModule = ModuleService.shared.activeModule
        _ = try? await ModuleContentService.shared.generatePlan(module: activeModule, regenerate: false)
        _ = try? await ModuleContentService.shared.generatePlan(module: .habits, regenerate: false)

        if selectedConditions.contains(where: { $0.isGlucoseRelated }) || primaryFocus == .glucose {
            _ = try? await ModuleContentService.shared.generatePlan(module: .glucose, regenerate: false)
        }

        await DailyProtocolService.shared.loadSugarProfile()
        await HealthProfileService.shared.loadProfile()
        await ModuleProfileService.shared.loadAllActive()

        preparingDay = false
        isCompleting = false

        if !SubscriptionService.shared.isPremium {
            appState.showTrialOffer = true
        }
    }

    private func saveSugarProfileLocally(_ fp: FingerprintData) async {
        guard let session = try? await authService.client.auth.session else { return }

        struct SugarProfileInsert: Encodable {
            let user_id: String
            let addiction_type: String
            let primary_triggers: [String]
            let hidden_sugar_sources: [String]
            let personalized_protocol: PersonalizedProtocol
            let questionnaire_answers: OnboardingAnswers
            let coach_dossier: String
        }

        let row = SugarProfileInsert(
            user_id: session.user.id.uuidString,
            addiction_type: fp.addictionType,
            primary_triggers: fp.primaryTriggers,
            hidden_sugar_sources: fp.hiddenSugarSources,
            personalized_protocol: fp.personalizedProtocol,
            questionnaire_answers: answers,
            coach_dossier: fp.coachDossier
        )

        _ = try? await authService.client
            .from("sugar_profiles")
            .upsert(row)
            .execute()
    }

    private func generateProfile() {
        isGenerating = true
        let focus = primaryFocus ?? .sugar
        let conditions = selectedConditions.map(\.rawValue)

        Task {
            do {
                if ModuleOnboardingQuestions.usesSugarFingerprint(for: focus) {
                    let fp = try await claudeService.generateFingerprint(
                        answers: answers,
                        healthConditions: conditions
                    )
                    profileResult = .sugar(fp)
                } else {
                    let mp = try await claudeService.generateModuleProfile(
                        module: focus,
                        answers: answers,
                        healthConditions: conditions
                    )
                    profileResult = .module(mp, focus)
                    ModuleProfileService.shared.saveLocally(mp, module: focus)
                }

                if selectedConditions.contains(where: { $0.isGlucoseRelated }) && focus != .glucose {
                    let glucoseAnswers = answers
                    if let mp = try? await claudeService.generateModuleProfile(
                        module: .glucose,
                        answers: glucoseAnswers,
                        healthConditions: conditions
                    ) {
                        ModuleProfileService.shared.saveLocally(mp, module: .glucose)
                    }
                }
            } catch {
                profileResult = fallbackProfile(for: focus)
            }
            isGenerating = false
        }
    }

    private func fallbackProfile(for focus: WellnessModule) -> OnboardingProfileResult {
        if ModuleOnboardingQuestions.usesSugarFingerprint(for: focus) {
            return .sugar(FingerprintData(
                addictionType: "mixed",
                primaryTriggers: [answers.mainTrigger],
                hiddenSugarSources: ["Revisa etiquetas de yogures y salsas"],
                personalizedProtocol: PersonalizedProtocol(
                    microHabits: ModuleContentSeeds.microHabits(for: .sugar),
                    criticalHours: [answers.criticalTime],
                    swapSuggestions: ModuleContentSeeds.swapSuggestions(for: .sugar)
                ),
                coachDossier: "Tu perfil indica que los antojos están ligados a \(answers.mainTrigger.lowercased()). Trabajaremos juntos con paciencia."
            ))
        }
        let fallback = ModuleContentSeeds.fallbackProfile(for: focus)
        ModuleProfileService.shared.saveLocally(fallback, module: focus)
        return .module(fallback, focus)
    }
}
