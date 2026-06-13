import SwiftUI

struct ModuleHubView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var subscriptionService: SubscriptionService
    @ObservedObject private var contentService = ModuleContentService.shared
    @ObservedObject private var moduleService = ModuleService.shared

    let module: WellnessModule

    @State private var selectedTab = 0
    @State private var showPreferences = false
    @State private var generateError: String?
    @State private var fitnessLevel = "Principiante"
    @State private var fitnessDays = "3"
    @State private var fitnessGoal = "Hipertrofia"

    private var plan: ModulePlanRecord? { contentService.plan(for: module) }
    private var sessions: [ModuleSessionRecord] { contentService.sessions(for: module) }
    private var todaySession: ModuleSessionRecord? { contentService.todaySession(for: module) }
    private var planProgress: ModulePlanProgress { contentService.progress(for: module) }
    private var allDone: Bool { contentService.allSessionsCompleted(for: module) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if contentService.isLoading && plan == nil {
                    Spacer()
                    ProgressView("Generando tu plan...")
                    Spacer()
                } else if plan == nil {
                    emptyState
                } else {
                    Picker("", selection: $selectedTab) {
                        Text("Plan").tag(0)
                        Text("Hoy").tag(1)
                        Text("Coach").tag(2)
                    }
                    .pickerStyle(.segmented)
                    .padding()

                    TabView(selection: $selectedTab) {
                        planTab.tag(0)
                        todayTab.tag(1)
                        coachTab.tag(2)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                }
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle(module.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if plan != nil {
                        Button("Regenerar") { showPreferences = true }
                            .font(.caption)
                    }
                }
            }
            .sheet(isPresented: $showPreferences) {
                preferencesSheet
            }
            .alert("Error", isPresented: .constant(generateError != nil)) {
                Button("OK") { generateError = nil }
            } message: {
                Text(generateError ?? "")
            }
            .task {
                await contentService.loadPlan(module: module)
            }
            .onAppear {
                Task { await contentService.loadSessionLogs(module: module) }
            }
            .onChange(of: selectedTab) { _, _ in
                Task { await contentService.loadSessionLogs(module: module) }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            ProgressView("Cargando plan...")
        }
        .padding(AppTheme.padding)
        .task {
            await contentService.loadPlan(module: module)
        }
    }

    private var planTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if SeasonService.shared.currentSeason?.module == module {
                    SeasonBanner()
                }
                ModuleHubHeader(module: module)
                progressHeader

                if let plan {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(plan.title).font(.title2.bold())
                        if let goal = plan.goal {
                            Text(goal).font(.subheadline).foregroundStyle(AppTheme.textSecondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                Text("Sesiones (\(sessions.count))")
                    .font(.headline)

                ForEach(sessions) { session in
                    NavigationLink {
                        ModuleSessionDetailView(session: session, module: module)
                    } label: {
                        sessionRow(session)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(AppTheme.padding)
        }
    }

    private var progressHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            if planProgress.total > 0 {
                Text("Día \(planProgress.currentDayNumber) de \(planProgress.total)")
                    .font(.subheadline.bold())
                    .foregroundStyle(module.color)
                ProgressView(value: planProgress.percent)
                    .tint(module.color)
                Text("\(planProgress.completed) sesiones completadas")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var todayTab: some View {
        ScrollView {
            VStack(spacing: 20) {
                ModuleHubHeader(module: module)
                progressHeader

                if allDone {
                    VStack(spacing: 12) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.largeTitle)
                            .foregroundStyle(module.color)
                        Text("¡Plan completado!")
                            .font(.headline)
                        Text("Has terminado todas las sesiones. Regenera tu plan para continuar.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                            .multilineTextAlignment(.center)
                        Button("Regenerar plan") { showPreferences = true }
                            .font(.headline)
                            .padding()
                            .background(module.color)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .cardStyle()
                } else if let session = todaySession {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Tu sesión de hoy")
                            .font(.headline)
                        Text(session.title)
                            .font(.title2.bold())
                            .foregroundStyle(module.color)
                        if let min = session.durationMinutes {
                            Label("\(min) minutos", systemImage: "clock")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardStyle()

                    NavigationLink {
                        ModuleSessionDetailView(session: session, module: module)
                    } label: {
                        Text(module == .fitness ? "Empezar entrenamiento" : "Empezar sesión")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(module.color)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                } else {
                    Text("No hay sesión para hoy.")
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .padding(AppTheme.padding)
        }
    }

    private var coachTab: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "bubble.left.and.bubble.right.fill")
                .font(.largeTitle)
                .foregroundStyle(module.color)
            Text("Habla con tu coach de \(module.title.lowercased())")
                .font(.headline)
            Text(module.welcomeMessage)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            Button {
                dismiss()
                appState.openCoach(module: module)
            } label: {
                Text("Abrir coach")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(module.color)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .padding(.horizontal, AppTheme.padding)
            Spacer()
        }
    }

    private func sessionRow(_ session: ModuleSessionRecord) -> some View {
        let done = contentService.isSessionCompleted(session.id, module: module)
        return HStack {
            Image(systemName: done ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(done ? module.color : AppTheme.textSecondary)
            VStack(alignment: .leading, spacing: 4) {
                Text(session.title).font(.subheadline.bold())
                    .strikethrough(done)
                if let day = session.dayNumber {
                    Text("Día \(day)").font(.caption2).foregroundStyle(AppTheme.textSecondary)
                }
            }
            Spacer()
            if let min = session.durationMinutes {
                Text("\(min) min").font(.caption.bold()).foregroundStyle(module.color)
            }
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .padding()
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var preferencesSheet: some View {
        NavigationStack {
            Form {
                if module == .fitness {
                    Section("Tu perfil de gym") {
                        Picker("Nivel", selection: $fitnessLevel) {
                            Text("Principiante").tag("Principiante")
                            Text("Intermedio").tag("Intermedio")
                            Text("Avanzado").tag("Avanzado")
                        }
                        Picker("Días/semana", selection: $fitnessDays) {
                            Text("2").tag("2")
                            Text("3").tag("3")
                            Text("4").tag("4")
                            Text("5").tag("5")
                        }
                        Picker("Objetivo", selection: $fitnessGoal) {
                            Text("Fuerza").tag("Fuerza")
                            Text("Hipertrofia").tag("Hipertrofia")
                            Text("Definición").tag("Definición")
                        }
                    }
                } else {
                    Section("Personalización") {
                        Text("Camilia usará tu perfil y áreas de foco para crear el plan.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
            }
            .navigationTitle("Generar plan")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { showPreferences = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Generar") {
                        Task { await generatePlan(regenerate: plan != nil) }
                    }
                    .disabled(contentService.isLoading)
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func generatePlan(regenerate: Bool) async {
        showPreferences = false

        if !moduleService.canAccess(module, isPremium: subscriptionService.isPremium) {
            generateError = ModuleContentError.premiumRequired.localizedDescription
            return
        }

        var prefs: [String: String] = [:]
        if module == .fitness {
            prefs = ["level": fitnessLevel, "days_per_week": fitnessDays, "goal": fitnessGoal]
        }
        do {
            _ = try await contentService.generatePlan(module: module, regenerate: regenerate, preferences: prefs)
            await contentService.loadSessionLogs(module: module)
        } catch {
            generateError = error.localizedDescription
        }
    }
}
