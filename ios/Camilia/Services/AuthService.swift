import Foundation
import Supabase
import AuthenticationServices

@MainActor
final class AuthService: ObservableObject {
    static let shared = AuthService()

    @Published var isAuthenticated = false
    @Published var isLoading = true
    @Published var onboardingCompleted = false
    @Published var currentProfile: UserProfile?
    @Published var errorMessage: String?

    let client: SupabaseClient

    private init() {
        client = SupabaseClient(
            supabaseURL: SupabaseConfig.url,
            supabaseKey: SupabaseConfig.anonKey
        )
        Task { await checkSession() }
    }

    func checkSession() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let session = try await client.auth.session
            isAuthenticated = true
            await loadProfile(userId: session.user.id)
        } catch {
            isAuthenticated = false
            onboardingCompleted = false
        }
    }

    func signIn(email: String, password: String) async {
        errorMessage = nil
        do {
            try await client.auth.signIn(email: email, password: password)
            let session = try await client.auth.session
            isAuthenticated = true
            await loadProfile(userId: session.user.id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func signUp(email: String, password: String, displayName: String) async {
        errorMessage = nil
        do {
            try await client.auth.signUp(
                email: email,
                password: password,
                data: ["display_name": .string(displayName)]
            )
            try await client.auth.signIn(email: email, password: password)
            let session = try await client.auth.session
            isAuthenticated = true
            await loadProfile(userId: session.user.id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func signOut() async {
        try? await client.auth.signOut()
        isAuthenticated = false
        onboardingCompleted = false
        currentProfile = nil
    }

    func loadProfile(userId: UUID) async {
        do {
            let profile: UserProfile = try await client
                .from("profiles")
                .select()
                .eq("id", value: userId.uuidString)
                .single()
                .execute()
                .value

            currentProfile = profile
            onboardingCompleted = profile.onboardingCompleted
            SharedDataStore.save(profile: profile)
            WatchSyncService.shared.pushStateToWatch()
            await ModuleService.shared.loadModules(userId: userId)
            if let active = profile.activeModule, let module = WellnessModule(rawValue: active) {
                ModuleService.shared.activeModule = module
            }
            await syncLanguageIfNeeded(userId: userId, profileLanguage: profile.language)
        } catch {
            onboardingCompleted = false
        }
    }

    func refreshProfile() async {
        guard let session = try? await client.auth.session else { return }
        await loadProfile(userId: session.user.id)
    }

    /// Mantiene `profiles.language` alineado con el idioma del dispositivo
    /// (es/en) para que Claude responda en el idioma del usuario.
    private func syncLanguageIfNeeded(userId: UUID, profileLanguage: String?) async {
        let deviceLanguage = Locale.preferredLanguages.first?.hasPrefix("en") == true ? "en" : "es"
        guard profileLanguage != deviceLanguage else { return }

        struct LanguageUpdate: Encodable {
            let language: String
        }

        try? await client
            .from("profiles")
            .update(LanguageUpdate(language: deviceLanguage))
            .eq("id", value: userId.uuidString)
            .execute()
        currentProfile?.language = deviceLanguage
    }

    func completeOnboarding() async {
        guard let session = try? await client.auth.session else { return }
        let userId = session.user.id

        struct ProfileUpdate: Encodable {
            let onboarding_completed: Bool
            let sugar_free_since: String
        }

        let update = ProfileUpdate(
            onboarding_completed: true,
            sugar_free_since: ISO8601DateFormatter().string(from: Date())
        )

        do {
            try await client
                .from("profiles")
                .update(update)
                .eq("id", value: userId.uuidString)
                .execute()
        } catch {
            // Si falla el servidor, permitir continuar en local
        }

        onboardingCompleted = true
        await loadProfile(userId: userId)
    }

    var accessToken: String? {
        get async {
            try? await client.auth.session.accessToken
        }
    }
}
