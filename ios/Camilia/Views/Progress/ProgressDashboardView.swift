import SwiftUI

struct ProgressDashboardView: View {
    @EnvironmentObject var authService: AuthService
    @ObservedObject private var moduleService = ModuleService.shared
    @ObservedObject private var contentService = ModuleContentService.shared
    @ObservedObject private var briefService = WellnessBriefService.shared
    @ObservedObject private var progressService = ProgressService.shared
    @ObservedObject private var profileEvolution = ProfileEvolutionService.shared
    @ObservedObject private var glucoseService = GlucoseCorrelationService.shared
    @StateObject private var healthService = HealthKitService.shared
    @ObservedObject private var deviceService = DeviceSourceService.shared
    @StateObject private var claudeService = ClaudeService.shared

    @State private var healthInsight: String?
    @State private var milestones: [DetoxMilestone] = []
    @State private var isLoadingInsight = false
    @State private var showWrapped = false
    @State private var showProgram90 = false
    @State private var showCertificate = false
    @State private var showDuo = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    wrappedButton
                    program90Button
                    duoButton
                    if daysSinceStart >= 56 {
                        certificateButton
                    }
                    modulesProgressSection
                    glucoseStabilityCard
                    gymProgressSection
                    HabitsView()
                    JournalView()
                    wellnessBriefCard
                    healthSection
                    insightCard
                    detoxTimeline
                    statsGrid
                }
                .padding(AppTheme.padding)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Progreso")
            .task {
                if let id = authService.currentProfile?.id {
                    await moduleService.loadModules(userId: id)
                }
                for module in moduleService.focusAreas {
                    await contentService.loadPlan(module: module)
                }
                await healthService.requestAuthorization()
                await loadMilestones()
                await ProgressService.shared.syncDetoxMilestones(daysSinceStart: daysSinceStart)
                await loadMilestones()
                await briefService.loadBrief()
                await generateInsight()
                await glucoseService.refresh()
            }
            .alert("Perfil actualizado", isPresented: $profileEvolution.showProfileUpdatedBanner) {
                Button("Genial") { profileEvolution.showProfileUpdatedBanner = false }
            } message: {
                Text(profileEvolution.profileUpdateMessage ?? "Tu perfil evolucionó con tus datos recientes.")
            }
            .alert("¡Hito alcanzado!", isPresented: $progressService.showMilestoneCelebration) {
                Button("Genial") { progressService.pendingMilestone = nil }
            } message: {
                if let milestone = progressService.pendingMilestone {
                    Text("\(milestone.title): \(milestone.description)")
                }
            }
        }
    }

    private var wrappedButton: some View {
        Button { showWrapped = true } label: {
            HStack {
                Image(systemName: "sparkles.rectangle.stack.fill")
                    .font(.title3)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tu semana Camilia")
                        .font(.subheadline.bold())
                    Text("Tu resumen compartible de la semana")
                        .font(.caption2)
                        .opacity(0.85)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
            }
            .padding()
            .background(
                LinearGradient(
                    colors: [AppTheme.primary, Color(red: 0.45, green: 0.25, blue: 0.65)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .sheet(isPresented: $showWrapped) {
            CamiliaWrappedView()
        }
    }

    private var program90Button: some View {
        Button { showProgram90 = true } label: {
            HStack {
                Image(systemName: "flag.checkered.circle.fill")
                    .font(.title3)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Programa 90 días")
                        .font(.subheadline.bold())
                    Text(Program90Service.shared.enrollment != nil
                         ? "Día \(Program90Service.shared.daysElapsed) de 90"
                         : "Tu detox completo, con recompensa al final")
                        .font(.caption2)
                        .opacity(0.85)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
            }
            .padding()
            .background(AppTheme.primary)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .sheet(isPresented: $showProgram90) {
            Program90View()
        }
    }

    private var duoButton: some View {
        Button { showDuo = true } label: {
            HStack {
                Image(systemName: "person.2.fill")
                    .font(.title3)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Modo dúo")
                        .font(.subheadline.bold())
                    Text(DuoService.shared.isActive
                         ? "Tu compañero/a te espera"
                         : "Haz el detox acompañado/a")
                        .font(.caption2)
                        .opacity(0.85)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
            }
            .padding()
            .background(Color(red: 0.35, green: 0.55, blue: 0.85))
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .sheet(isPresented: $showDuo) {
            DuoView()
        }
    }

    private var certificateButton: some View {
        Button { showCertificate = true } label: {
            HStack {
                Image(systemName: "rosette")
                    .font(.title3)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tu certificado de 8 semanas")
                        .font(.subheadline.bold())
                    Text("Compártelo y regala 1 mes Premium a un amigo")
                        .font(.caption2)
                        .opacity(0.85)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
            }
            .padding()
            .background(AppTheme.accent)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .sheet(isPresented: $showCertificate) {
            CertificateView()
        }
    }

    private var modulesProgressSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Progreso por área")
                .font(.headline)

            ForEach(moduleService.focusAreas) { module in
                HStack {
                    Image(systemName: module.icon)
                        .foregroundStyle(module.color)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(module.title)
                            .font(.subheadline.bold())
                        ProgressView(value: progressValue(for: module))
                            .tint(module.color)
                    }
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(moduleService.streak(for: module))d")
                            .font(.caption.bold())
                            .foregroundStyle(module.color)
                        if contentService.plan(for: module) != nil {
                            Text("\(Int(contentService.progress(for: module).percent * 100))% plan")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .cardStyle()
    }

    @ViewBuilder
    private var glucoseStabilityCard: some View {
        if let score = glucoseService.stabilityScore {
            VStack(alignment: .leading, spacing: 8) {
                Label("Estabilidad glucémica Camilia", systemImage: "drop.fill")
                    .font(.headline)
                    .foregroundStyle(WellnessModule.glucose.color)
                Text("\(score)/100 esta semana")
                    .font(.title2.bold())
                if let insight = glucoseService.latestInsightLine {
                    Text(insight)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Text("Orientativo. No sustituye consejo médico.")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
        }
    }

    private func progressValue(for module: WellnessModule) -> Double {
        if contentService.plan(for: module) != nil {
            return contentService.progress(for: module).percent
        }
        let streak = Double(moduleService.streak(for: module))
        return min(streak / 30.0, 1.0)
    }

    private var wellnessBriefCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Tu semana Camilia", systemImage: "chart.line.uptrend.xyaxis")
                    .font(.headline)
                    .foregroundStyle(AppTheme.primary)
                Spacer()
                if briefService.isLoading {
                    ProgressView()
                } else {
                    Button("Actualizar") {
                        Task { await briefService.loadBrief(regenerate: true) }
                    }
                    .font(.caption.bold())
                    .foregroundStyle(AppTheme.primary)
                }
            }

            if let brief = briefService.brief {
                Text(brief.title)
                    .font(.subheadline.bold())
                Text(brief.body)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                if let correlations = brief.correlationData?.correlations, !correlations.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Patrones detectados")
                            .font(.caption.bold())
                            .foregroundStyle(AppTheme.primary)
                        ForEach(correlations, id: \.self) { item in
                            HStack(alignment: .top) {
                                Text("•")
                                Text(item)
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                        }
                    }
                    .padding(.top, 4)
                }
            } else {
                Text("Usa Camilia unos días (protocolo, SOS o sesiones) y aquí verás un resumen honesto de tu semana.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var gymProgressSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Tu entrenamiento", systemImage: "dumbbell.fill")
                .font(.headline)
                .foregroundStyle(WellnessModule.fitness.color)

            if healthService.isAuthorized {
                HStack(spacing: 16) {
                    healthStat("Ejercicio", value: healthService.exerciseMinutesToday.map { "\($0) min" } ?? "--", icon: "figure.strengthtraining.traditional")
                    healthStat("Calorías", value: healthService.activeEnergy.map { "\(Int($0))" } ?? "--", icon: "flame.fill")
                    healthStat("Entrenos", value: "\(healthService.recentWorkouts.count)", icon: "calendar")
                }

                if healthService.recentWorkouts.isEmpty {
                    Text("Registra entrenos en Apple Salud o tu app de gimnasio favorita para verlos aquí.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                } else {
                    ForEach(healthService.recentWorkouts.prefix(3)) { workout in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(workout.activityName)
                                    .font(.subheadline.bold())
                                Text(workout.startDate, style: .date)
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                            Spacer()
                            Text("\(workout.durationMinutes) min")
                                .font(.caption.bold())
                                .foregroundStyle(WellnessModule.fitness.color)
                        }
                    }
                }
            } else {
                Text("Conecta Apple Health para seguir entrenos, calorías y minutos de ejercicio.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .cardStyle()
    }

    private var healthSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Salud y dispositivos")
                    .font(.headline)
                Spacer()
                NavigationLink("Gestionar") {
                    ConnectedDevicesView()
                }
                .font(.caption.bold())
            }

            if healthService.isAuthorized {
                HStack(spacing: 16) {
                    healthStat("Sueño", value: healthService.sleepHours.map { String(format: "%.1fh", $0) } ?? "--", icon: "moon.fill")
                    healthStat("Pasos", value: healthService.stepCount.map { "\($0)" } ?? "--", icon: "figure.walk")
                    healthStat("HRV", value: healthService.hrvAverage.map { String(format: "%.0f", $0) } ?? "--", icon: "heart.fill")
                }
                HStack(spacing: 16) {
                    healthStat("FC reposo", value: healthService.restingHeartRate.map { String(format: "%.0f", $0) } ?? "--", icon: "heart.circle")
                    healthStat("Calma", value: healthService.mindfulMinutesToday.map { "\($0)m" } ?? "--", icon: "wind")
                    healthStat("Glucosa", value: healthService.glucoseReadings.isEmpty ? "--" : "\(healthService.glucoseReadings.count)d", icon: "drop.fill")
                }
                if !deviceService.detectedSources.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Fuentes detectadas")
                            .font(.caption.bold())
                            .foregroundStyle(AppTheme.textSecondary)
                        ForEach(deviceService.detectedSources.prefix(4)) { source in
                            HStack {
                                Text(source.displayName)
                                    .font(.caption)
                                Spacer()
                                Text(source.statusLabel)
                                    .font(.caption2)
                                    .foregroundStyle(source.isConnected ? .green : .orange)
                            }
                        }
                    }
                }
            } else {
                Text("Conecta Apple Health para correlacionar sueño, actividad, wearables y glucosa.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .cardStyle()
    }

    private func healthStat(_ label: String, value: String, icon: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .foregroundStyle(AppTheme.primary)
            Text(value)
                .font(.headline)
            Text(label)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var insightCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Insight de salud", systemImage: "sparkles")
                .font(.headline)
                .foregroundStyle(AppTheme.accent)

            if isLoadingInsight {
                ProgressView()
            } else {
                Text(healthInsight ?? "Conecta Apple Health para recibir insights personalizados.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var detoxTimeline: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Timeline de bienestar")
                .font(.headline)

            if milestones.isEmpty {
                defaultMilestones
            } else {
                ForEach(milestones, id: \.dayNumber) { milestone in
                    milestoneRow(milestone)
                }
            }
        }
        .cardStyle()
    }

    private var defaultMilestones: some View {
        Group {
            milestoneRow(DetoxMilestone(id: nil, dayNumber: 1, title: "Día 1-3", description: "Primeros ajustes. Sé amable contigo.", symptoms: nil, tips: ["Hidrátate"], isCompleted: nil))
            milestoneRow(DetoxMilestone(id: nil, dayNumber: 7, title: "Día 7", description: "Primera semana. Notarás pequeños cambios.", symptoms: nil, tips: ["Celebra"], isCompleted: nil))
            milestoneRow(DetoxMilestone(id: nil, dayNumber: 21, title: "Día 21", description: "Hábitos tomando forma.", symptoms: nil, tips: ["Sigue así"], isCompleted: nil))
            milestoneRow(DetoxMilestone(id: nil, dayNumber: 90, title: "Día 90", description: "Bienestar consolidado.", symptoms: nil, tips: ["Eres constante"], isCompleted: nil))
        }
    }

    private func milestoneRow(_ milestone: DetoxMilestone) -> some View {
        let currentDay = daysSinceStart
        let isReached = milestone.isCompleted == true || currentDay >= milestone.dayNumber

        return HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(isReached ? AppTheme.primary : AppTheme.clarityFog)
                .frame(width: 12, height: 12)
                .padding(.top, 4)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(milestone.title)
                        .font(.subheadline.bold())
                        .foregroundStyle(isReached ? AppTheme.textPrimary : AppTheme.textSecondary)
                    if milestone.isCompleted == true {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.caption)
                            .foregroundStyle(AppTheme.primary)
                    }
                }
                Text(milestone.description)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
    }

    private var statsGrid: some View {
        HStack(spacing: 16) {
            statBox("Protocolo", value: "\(DailyProtocolService.shared.protocolDaysCompleted)")
            statBox("Racha", value: "\(authService.currentProfile?.currentStreak ?? 0)")
            statBox("Áreas", value: "\(moduleService.focusAreas.count)")
        }
    }

    private func statBox(_ label: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title2.bold())
                .foregroundStyle(AppTheme.primary)
            Text(label)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .cardStyle()
    }

    private var daysSinceStart: Int {
        guard let since = authService.currentProfile?.sugarFreeSince else { return 0 }
        return Calendar.current.dateComponents([.day], from: since, to: Date()).day ?? 0
    }

    private func loadMilestones() async {
        do {
            let result: [DetoxMilestone] = try await AuthService.shared.client
                .from("detox_milestones")
                .select()
                .order("day_number")
                .execute()
                .value
            milestones = result
        } catch {
            milestones = []
        }
    }

    private func generateInsight() async {
        guard healthService.isAuthorized else { return }
        isLoadingInsight = true
        let cravingsCount = await ProgressService.shared.cravingsCountThisWeek()
        do {
            healthInsight = try await claudeService.generateHealthInsight(
                sleepHours: healthService.sleepHours,
                steps: healthService.stepCount,
                exerciseMinutes: healthService.exerciseMinutesToday,
                recentWorkout: healthService.todayWorkout?.activityName ?? healthService.recentWorkouts.first?.activityName,
                cravingsCount: cravingsCount
            )
            SharedDataStore.saveInsight(healthInsight ?? "")
        } catch {
            healthInsight = "Tu sueño y actividad influyen en tu bienestar general. Cuida ambos."
        }
        isLoadingInsight = false
        await healthService.syncToSupabase()
    }
}
