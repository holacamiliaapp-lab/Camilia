import Foundation

/// Canje de códigos de empresa (Camilia for Teams).
@MainActor
final class OrgCodeService: ObservableObject {
    static let shared = OrgCodeService()

    @Published var isLoading = false
    @Published var redeemMessage: String?
    @Published var redeemSucceeded = false

    private init() {}

    func redeem(code: String) async {
        guard let token = await AuthService.shared.accessToken else { return }
        isLoading = true
        defer { isLoading = false }

        var request = URLRequest(url: SupabaseConfig.functionsURL.appendingPathComponent("redeem-org-code"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["code": code.trimmingCharacters(in: .whitespaces)])

        guard let (data, _) = try? await URLSession.shared.data(for: request) else {
            redeemMessage = "No se pudo conectar. Inténtalo de nuevo."
            redeemSucceeded = false
            return
        }

        struct RedeemResponse: Decodable {
            let success: Bool?
            let message: String?
            let error: String?
        }

        let result = try? JSONDecoder().decode(RedeemResponse.self, from: data)
        redeemSucceeded = result?.success == true
        redeemMessage = result?.message ?? result?.error ?? "Código no válido"

        if redeemSucceeded {
            await AuthService.shared.refreshProfile()
            ModuleService.shared.trackEvent("org_code_redeemed")
        }
    }
}
