import SwiftUI
import SwiftData

@main
struct CamiliaApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var appState = AppState()
    @ObservedObject private var authService = AuthService.shared
    @ObservedObject private var subscriptionService = SubscriptionService.shared
    @ObservedObject private var moduleService = ModuleService.shared

    init() {
        Task { @MainActor in
            AnalyticsService.shared.configure()
        }
        HealthBackgroundSyncService.shared.registerBackgroundTasks()
        #if !targetEnvironment(simulator)
        WatchSyncService.shared.activateIfNeeded()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
                .environmentObject(authService)
                .environmentObject(subscriptionService)
                .handleDeepLinks()
                .preferredColorScheme(.light)
                .task {
                    ModuleService.shared.trackEvent("app_open")
                    if authService.isAuthenticated, let id = authService.currentProfile?.id {
                        AnalyticsService.shared.identify(userId: id)
                        await moduleService.loadModules(userId: id)
                        await ProfileEvolutionService.shared.checkAndEvolveIfNeeded()
                        await CriticalHourLiveActivityService.shared.checkAndStartIfNeeded()
                    }
                }
                .onChange(of: authService.isAuthenticated) { _, isAuth in
                    if isAuth, let id = authService.currentProfile?.id {
                        AnalyticsService.shared.identify(userId: id)
                        Task { await moduleService.loadModules(userId: id) }
                    } else if !isAuth {
                        AnalyticsService.shared.logOut()
                    }
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        HealthBackgroundSyncService.shared.scheduleBackgroundRefresh()
                        guard authService.isAuthenticated else { return }
                        Task(priority: .utility) {
                            try? await Task.sleep(nanoseconds: 2_000_000_000)
                            await CriticalHourLiveActivityService.shared.checkAndStartIfNeeded()
                            await HealthBackgroundSyncService.shared.syncOnForegroundIfNeeded()
                        }
                    }
                }
        }
        .modelContainer(for: [
            LocalCravingLog.self,
            LocalFoodLog.self,
            LocalChatMessage.self
        ])
    }
}
