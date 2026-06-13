import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        TabView(selection: $appState.selectedTab) {
            HomeView()
                .tabItem { Label(AppState.AppTab.home.title, systemImage: AppState.AppTab.home.icon) }
                .tag(AppState.AppTab.home)

            FoodLogView()
                .tabItem { Label(AppState.AppTab.log.title, systemImage: AppState.AppTab.log.icon) }
                .tag(AppState.AppTab.log)

            ProgressDashboardView()
                .tabItem { Label(AppState.AppTab.progress.title, systemImage: AppState.AppTab.progress.icon) }
                .tag(AppState.AppTab.progress)

            SettingsView()
                .tabItem { Label(AppState.AppTab.settings.title, systemImage: AppState.AppTab.settings.icon) }
                .tag(AppState.AppTab.settings)
        }
        .tint(AppTheme.primary)
        .sheet(isPresented: $appState.showCoach) {
            CoachChatView()
                .environmentObject(appState)
        }
        .onAppear {
            if SharedDataStore.shouldOpenSOS {
                appState.showSOS = true
            }
        }
    }
}
