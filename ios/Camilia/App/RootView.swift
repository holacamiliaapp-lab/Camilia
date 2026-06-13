import SwiftUI

struct RootView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var subscriptionService: SubscriptionService

    var body: some View {
        Group {
            if authService.isLoading {
                LaunchView()
            } else if !authService.isAuthenticated {
                AuthView()
            } else if !authService.onboardingCompleted {
                OnboardingFlowView()
            } else {
                MainTabView()
            }
        }
        .fullScreenCover(isPresented: $appState.showSOS) {
            SOSModeView()
                .environmentObject(appState)
                .environmentObject(subscriptionService)
        }
        .sheet(isPresented: $appState.showRelapseFlow) {
            RelapseFlowView()
        }
        .sheet(isPresented: $appState.showTrialOffer) {
            PersonalizedPaywallView(source: "onboarding")
        }
        .sheet(item: $appState.contextMode) { mode in
            PlaybookView(mode: mode)
        }
        .onAppear {
            if SharedDataStore.shouldOpenSOS {
                appState.showSOS = true
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .camiliaWatchSOS)) { _ in
            appState.showSOS = true
        }
    }
}

struct LaunchView: View {
    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(AppTheme.primary)
                Text("Camilia")
                    .font(.largeTitle.bold())
                    .foregroundStyle(AppTheme.textPrimary)
                ProgressView()
                    .tint(AppTheme.primary)
            }
        }
    }
}
