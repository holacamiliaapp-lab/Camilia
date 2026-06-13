import SwiftUI

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var subscriptionService: SubscriptionService
    @ObservedObject private var moduleService = ModuleService.shared
    @ObservedObject private var progressService = ProgressService.shared
    @ObservedObject private var contentService = ModuleContentService.shared
    @ObservedObject private var protocolService = DailyProtocolService.shared

    @ObservedObject private var nightCheckIn = NightCheckInService.shared

    @State private var selectedModule: WellnessModule?
    @State private var activeSessionNavigation: SessionNavigation?
    @State private var showNightCheckIn = false

    private var profile: UserProfile? { authService.currentProfile }
    private var activeModule: WellnessModule { moduleService.activeModule }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    headerCard
                    SeasonBanner()
                    HealthSyncCard()
                    CravingForecastCard()
                    CamiliaSuggestsCard { session, module in
                        activeSessionNavigation = SessionNavigation(session: session, module: module)
                    }
                    DailyProtocolView { session, module in
                        activeSessionNavigation = SessionNavigation(session: session, module: module)
                    }
                    if nightCheckIn.isEveningWindow && !nightCheckIn.hasCheckedInToday {
                        nightCheckInCard
                    }
                    talkWithCamiliaButton
                    allModulesGrid
                    toolsSection
                    FitnessHubCard()
                    sosButton
                    if !contextualModes.isEmpty, activeModule != .fitness {
                        contextModesGrid
                    }
                    dailyTipCard
                }
                .padding(AppTheme.padding)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Camilia")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if subscriptionService.subscriptionStatus == .trial, let days = subscriptionService.trialDaysRemaining {
                        TrialBadge(days: days)
                    } else if !subscriptionService.isPremium {
                        Button {
                            appState.showModuleUpgrade = true
                        } label: {
                            PremiumBadge()
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .sheet(isPresented: $appState.showModuleUpgrade) {
                PersonalizedPaywallView(source: "feature_gate")
            }
            .sheet(item: $selectedModule) { module in
                ModuleDetailSheet(module: module)
            }
            .fullScreenCover(item: $appState.moduleHub) { module in
                ModuleHubView(module: module)
            }
            .fullScreenCover(item: $activeSessionNavigation) { navigation in
                NavigationStack {
                    ModuleSessionDetailView(session: navigation.session, module: navigation.module)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Cerrar") { activeSessionNavigation = nil }
                            }
                        }
                        .onDisappear {
                            if contentService.isSessionCompleted(navigation.session.id, module: navigation.module) {
                                DailyProtocolService.shared.markSessionCompleted()
                            }
                        }
                }
            }
            .task(priority: .utility) {
                guard let id = authService.currentProfile?.id else { return }
                await moduleService.loadModules(userId: id)
                await loadPlansForFocusAreas()
            }
            .alert("¡Hito alcanzado!", isPresented: $progressService.showMilestoneCelebration) {
                Button("Genial") { progressService.pendingMilestone = nil }
            } message: {
                if let milestone = progressService.pendingMilestone {
                    Text("\(milestone.title): \(milestone.description)")
                }
            }
            .alert("Racha protegida", isPresented: $progressService.showStreakProtectedCelebration) {
                Button("Seguimos") { progressService.streakProtectedModule = nil }
            } message: {
                Text("Fallaste un día, pero tu seguro de racha Premium la mantuvo intacta. Tienes uno al mes — sin culpa, seguimos.")
            }
        }
    }

    private var nightCheckInCard: some View {
        Button {
            showNightCheckIn = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "moon.stars.fill")
                    .font(.title3)
                    .foregroundStyle(WellnessModule.sleep.color)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Cuéntame tu día (30s)")
                        .font(.subheadline.bold())
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Tu voz alimenta el pronóstico de mañana")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                Image(systemName: "mic.fill")
                    .foregroundStyle(WellnessModule.sleep.color)
            }
            .padding()
            .background(WellnessModule.sleep.color.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .sheet(isPresented: $showNightCheckIn) {
            NightCheckInView()
        }
    }

    private var talkWithCamiliaButton: some View {
        Button {
            appState.openCoach(module: activeModule)
        } label: {
            HStack {
                Image(systemName: "bubble.left.and.bubble.right.fill")
                Text("Hablar con Camilia")
                    .font(.subheadline.bold())
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
            }
            .padding()
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .foregroundStyle(AppTheme.primary)
        }
        .buttonStyle(.plain)
    }

    private func loadPlansForFocusAreas() async {
        var modules = Set(moduleService.focusAreas)
        modules.insert(moduleService.activeModule)
        for module in modules {
            await contentService.loadPlan(module: module)
        }
    }

    private var headerCard: some View {
        VStack(spacing: 12) {
            Text("Tu bienestar")
                .font(.headline)
                .foregroundStyle(AppTheme.textSecondary)

            HStack(spacing: 24) {
                statPill("Protocolo", value: "\(protocolService.protocolDaysCompleted)d", color: AppTheme.primary)
                statPill("Racha", value: "\(moduleService.streak(for: activeModule))d", color: activeModule.color)
                statPill("Áreas", value: "\(moduleService.focusAreas.count)", color: AppTheme.accent)
            }
        }
        .frame(maxWidth: .infinity)
        .cardStyle()
        .task { await protocolService.loadSugarProfile() }
    }

    private func statPill(_ label: String, value: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.headline)
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
        }
    }

    private var allModulesGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Todas las áreas")
                    .font(.headline)
                Spacer()
                if !subscriptionService.isPremium {
                    Text("Gratis: 1 módulo activo")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(WellnessModule.catalogOrder) { module in
                    let state = ModuleCardState.resolve(
                        module: module,
                        focusAreas: moduleService.focusAreas,
                        activeModule: moduleService.activeModule,
                        isPremium: subscriptionService.isPremium
                    )

                    ModuleCard(
                        module: module,
                        state: state,
                        streak: moduleService.streak(for: module)
                    ) {
                        selectedModule = module
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var toolsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Herramientas")
                .font(.headline)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(AppFeature.allCases) { feature in
                        Button {
                            feature.perform(in: appState)
                            if feature == .sos {
                                ModuleService.shared.trackEvent("sos_started", module: activeModule)
                            }
                        } label: {
                            FeatureCard(feature: feature)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var sosButton: some View {
        Button {
            appState.showSOS = true
            ModuleService.shared.trackEvent("sos_started", module: activeModule)
        } label: {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                Text(activeModule.sosLabel)
                    .font(.headline)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(AppTheme.sosRed)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
            .shadow(color: AppTheme.sosRed.opacity(0.3), radius: 8, y: 4)
        }
        .buttonStyle(.plain)
    }

    private var contextualModes: [AppState.ContextMode] {
        AppState.ContextMode.modes(for: activeModule)
    }

    private var contextModesGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Modos contextuales")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(contextualModes) { mode in
                    Button {
                        if mode == .relapse {
                            appState.showRelapseFlow = true
                        } else {
                            appState.contextMode = mode
                        }
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: mode.icon)
                                .font(.title2)
                            Text(mode.rawValue)
                                .font(.caption)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .foregroundStyle(AppTheme.textPrimary)
                }
            }
        }
    }

    private var dailyTipCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Tip del día — \(activeModule.title)", systemImage: "lightbulb.fill")
                .font(.headline)
                .foregroundStyle(activeModule.color)

            Text(protocolService.dynamicTip(module: activeModule))
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

struct ModuleCard: View {
    let module: WellnessModule
    let state: ModuleCardState
    let streak: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: module.icon)
                        .foregroundStyle(module.color)
                    Spacer()
                    statusIcon
                }

                Text(module.title)
                    .font(.subheadline.bold())
                    .foregroundStyle(AppTheme.textPrimary)

                Text(module.subtitle)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(2)

                if let badge = state.badgeLabel {
                    Text(badge)
                        .font(.caption2.bold())
                        .foregroundStyle(badgeColor)
                }

                if streak > 0 {
                    Text("\(streak)d racha")
                        .font(.caption2.bold())
                        .foregroundStyle(module.color)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(backgroundColor)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(borderColor, lineWidth: state == .active ? 2 : 1)
            )
            .opacity(state == .discover ? 0.85 : 1)
        }
    }

    @ViewBuilder
    private var statusIcon: some View {
        switch state {
        case .active:
            Image(systemName: "checkmark.circle.fill")
                .font(.caption)
                .foregroundStyle(module.color)
        case .locked:
            Image(systemName: "lock.fill")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        case .discover:
            Image(systemName: "plus.circle")
                .font(.caption)
                .foregroundStyle(AppTheme.primary)
        case .inPlan:
            EmptyView()
        }
    }

    private var backgroundColor: Color {
        switch state {
        case .active: return module.color.opacity(0.12)
        case .discover: return Color.white.opacity(0.7)
        default: return Color.white
        }
    }

    private var borderColor: Color {
        switch state {
        case .active: return module.color
        case .discover: return AppTheme.primary.opacity(0.25)
        default: return Color.clear
        }
    }

    private var badgeColor: Color {
        switch state {
        case .locked: return AppTheme.accent
        case .discover: return AppTheme.primary
        default: return module.color
        }
    }
}

struct FeatureCard: View {
    let feature: AppFeature

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: feature.icon)
                .font(.title3)
                .foregroundStyle(feature.color)

            Text(feature.title)
                .font(.caption.bold())
                .foregroundStyle(AppTheme.textPrimary)

            Text(feature.subtitle)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
        }
        .frame(width: 108, alignment: .leading)
        .padding(12)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(feature.color.opacity(0.2), lineWidth: 1)
        )
    }
}

struct PremiumBadge: View {
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "crown.fill")
                .font(.caption2)
            Text("Hazte Premium")
                .font(.caption2.bold())
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(AppTheme.accent.opacity(0.15))
        .foregroundStyle(AppTheme.accent)
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .stroke(AppTheme.accent.opacity(0.4), lineWidth: 1)
        )
    }
}

private struct SessionNavigation: Identifiable {
    let session: ModuleSessionRecord
    let module: WellnessModule

    var id: UUID { session.id }
}

struct TrialBadge: View {
    let days: Int

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "crown.fill")
                .font(.caption2)
            Text("Prueba · \(days)d")
                .font(.caption2.bold())
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(AppTheme.primary.opacity(0.12))
        .foregroundStyle(AppTheme.primary)
        .clipShape(Capsule())
    }
}
