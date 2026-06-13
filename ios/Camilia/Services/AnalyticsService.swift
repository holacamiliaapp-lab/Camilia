import Foundation
import RevenueCat
import StoreKit

/// RevenueCat en modo observer: mide cohortes, LTV y conversión de las
/// compras sin tocar la lógica de StoreKit 2 de `SubscriptionService`.
@MainActor
final class AnalyticsService {
    static let shared = AnalyticsService()

    private(set) var isEnabled = false

    private init() {}

    private var apiKey: String? {
        guard let key = Bundle.main.object(forInfoDictionaryKey: "REVENUECAT_API_KEY") as? String,
              !key.isEmpty, key != "placeholder", !key.hasPrefix("$(") else {
            return nil
        }
        return key
    }

    /// Configurar al arrancar la app. Sin API key real, no hace nada.
    func configure() {
        guard let apiKey else { return }
        Purchases.configure(
            with: .builder(withAPIKey: apiKey)
                .with(purchasesAreCompletedBy: .myApp, storeKitVersion: .storeKit2)
                .build()
        )
        isEnabled = true
    }

    /// Vincular el usuario de Supabase para cohortes consistentes entre plataformas.
    func identify(userId: UUID) {
        guard isEnabled else { return }
        Task {
            _ = try? await Purchases.shared.logIn(userId.uuidString)
        }
    }

    func logOut() {
        guard isEnabled else { return }
        Task {
            _ = try? await Purchases.shared.logOut()
        }
    }

    /// En modo observer con StoreKit 2 hay que informar cada compra a RevenueCat.
    func recordPurchase(_ result: Product.PurchaseResult) {
        guard isEnabled else { return }
        Task {
            _ = try? await Purchases.shared.recordPurchase(result)
        }
    }

    /// Atribución: asociar UTM capturada (p. ej. desde el funnel web o deep link).
    func setAttribution(source: String?, campaign: String?) {
        guard isEnabled else { return }
        if let source { Purchases.shared.attribution.setMediaSource(source) }
        if let campaign { Purchases.shared.attribution.setCampaign(campaign) }
    }
}
