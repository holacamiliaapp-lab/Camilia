import Foundation

@MainActor
final class GiftCodeService: ObservableObject {
    static let shared = GiftCodeService()

    @Published var myGiftCode: String?
    @Published var isLoading = false
    @Published var redeemMessage: String?
    @Published var redeemSucceeded = false

    // Programa de referidos (código permanente, distinto del código regalo)
    @Published var referralCode: String?
    @Published var referralInvited = 0
    @Published var referralConverted = 0

    private init() {}

    /// Genera (o recupera) el código regalo ganado con la certificación.
    func fetchOrCreateCode() async {
        guard let token = await AuthService.shared.accessToken else { return }
        isLoading = true
        defer { isLoading = false }

        guard let data = await callFunction(body: ["action": "create"], token: token) else { return }

        struct CodeResponse: Decodable {
            let code: String?
        }
        myGiftCode = (try? JSONDecoder().decode(CodeResponse.self, from: data))?.code
    }

    func redeem(code: String) async {
        guard let token = await AuthService.shared.accessToken else { return }
        isLoading = true
        defer { isLoading = false }

        guard let data = await callFunction(body: ["action": "redeem", "code": code], token: token) else {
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
            ModuleService.shared.trackEvent("gift_code_redeemed")
        }
    }

    /// Código de referido permanente + estadísticas de invitaciones.
    func loadReferral() async {
        guard let token = await AuthService.shared.accessToken else { return }
        isLoading = true
        defer { isLoading = false }

        guard let data = await callFunction(body: ["action": "my_referral"], token: token) else { return }

        struct ReferralResponse: Decodable {
            let code: String?
            let invitedCount: Int?
            let convertedCount: Int?
        }
        if let result = try? JSONDecoder().decode(ReferralResponse.self, from: data) {
            referralCode = result.code
            referralInvited = result.invitedCount ?? 0
            referralConverted = result.convertedCount ?? 0
        }
    }

    /// Canjea un código de invitación de otro usuario (14 días premium).
    func redeemReferral(code: String) async {
        guard let token = await AuthService.shared.accessToken else { return }
        isLoading = true
        defer { isLoading = false }

        guard let data = await callFunction(body: ["action": "redeem_referral", "code": code], token: token) else {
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
            ModuleService.shared.trackEvent("referral_redeemed")
        }
    }

    private func callFunction(body: [String: String], token: String) async -> Data? {
        var request = URLRequest(url: SupabaseConfig.functionsURL.appendingPathComponent("gift-code"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        guard let (data, _) = try? await URLSession.shared.data(for: request) else { return nil }
        return data
    }
}
