import Foundation
import StoreKit

enum CamiliaSubscriptionStatus: String {
    case none
    case trial
    case active
    case expired
}

@MainActor
final class SubscriptionService: ObservableObject {
    static let shared = SubscriptionService()

    static let monthlyProductId = "com.camilia.app.premium.monthly"
    static let yearlyProductId = "com.camilia.app.premium.yearly"
    static let duoProductId = "com.camilia.app.premium.duo"
    static let program90ProductId = "com.camilia.app.program90"
    static let singleReportProductId = "com.camilia.app.report.single"

    @Published var products: [Product] = []
    @Published var productsEligibleForIntro: Set<String> = []
    @Published var purchasedProductIds: Set<String> = []
    @Published var subscriptionStatus: CamiliaSubscriptionStatus = .none
    @Published var premiumExpirationDate: Date?
    @Published var isLoading = false

    private var updateListenerTask: Task<Void, Error>?

    var trialDaysRemaining: Int? {
        guard subscriptionStatus == .trial, let expiration = premiumExpirationDate else { return nil }
        let days = Calendar.current.dateComponents([.day], from: Date(), to: expiration).day ?? 0
        return max(0, days + 1)
    }

    /// Productos que conceden acceso premium completo (suscripciones).
    private static let premiumProductIds: Set<String> = [
        monthlyProductId, yearlyProductId, duoProductId
    ]

    var isPremium: Bool {
        if !purchasedProductIds.isDisjoint(with: Self.premiumProductIds) { return true }
        guard let profile = AuthService.shared.currentProfile, profile.isPremium else { return false }
        if let expires = profile.premiumExpiresAt, expires < Date() { return false }
        return true
    }

    /// Compró el Programa 90 días (compra única, no caduca).
    var hasProgram90: Bool {
        purchasedProductIds.contains(Self.program90ProductId)
    }

    /// Compró el informe médico individual (para usuarios free).
    var hasSingleReport: Bool {
        purchasedProductIds.contains(Self.singleReportProductId)
    }

    /// Tiene la suscripción dúo activa.
    var hasDuoPlan: Bool {
        purchasedProductIds.contains(Self.duoProductId)
    }

    func product(withId id: String) -> Product? {
        products.first { $0.id == id }
    }

    var planLabel: String {
        switch subscriptionStatus {
        case .trial:
            if let days = trialDaysRemaining {
                return "Premium (prueba · \(days) d)"
            }
            return "Premium (prueba)"
        case .active:
            return "Premium"
        case .none, .expired:
            return isPremium ? "Premium" : "Gratis"
        }
    }

    private init() {
        updateListenerTask = listenForTransactions()
        Task { await loadProducts() }
    }

    deinit {
        updateListenerTask?.cancel()
    }

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }

        do {
            products = try await Product.products(for: [
                Self.monthlyProductId,
                Self.yearlyProductId,
                Self.duoProductId,
                Self.program90ProductId,
                Self.singleReportProductId
            ])
            productsEligibleForIntro = await introEligibleProductIds(from: products)
            await updatePurchasedProducts()
        } catch {
            products = []
            productsEligibleForIntro = []
        }
    }

    func hasIntroOffer(for product: Product) -> Bool {
        guard product.subscription?.introductoryOffer != nil else { return false }
        return productsEligibleForIntro.contains(product.id)
    }

    private func introEligibleProductIds(from products: [Product]) async -> Set<String> {
        var eligible: Set<String> = []
        for product in products {
            guard product.subscription?.introductoryOffer != nil else { continue }
            if await product.subscription?.isEligibleForIntroOffer == true {
                eligible.insert(product.id)
            }
        }
        return eligible
    }

    func purchaseButtonTitle(for product: Product) -> String {
        if hasIntroOffer(for: product) {
            let period = product.id == Self.monthlyProductId ? "mes" : "año"
            return "Prueba 7 días gratis · luego \(product.displayPrice)/\(period)"
        }
        return "\(product.displayName) — \(product.displayPrice)"
    }

    func purchase(_ product: Product) async throws {
        let result = try await product.purchase()
        AnalyticsService.shared.recordPurchase(result)

        switch result {
        case .success(let verification):
            let transaction = try checkVerified(verification)
            await updatePurchasedProducts()
            await syncSubscriptionToBackend(transaction: transaction)
            await transaction.finish()
        case .userCancelled:
            break
        case .pending:
            break
        @unknown default:
            break
        }
    }

    func restorePurchases() async {
        _ = try? await AppStore.sync()
        await updatePurchasedProducts()
    }

    private func listenForTransactions() -> Task<Void, Error> {
        Task {
            for await result in Transaction.updates {
                if let transaction = try? checkVerified(result) {
                    await updatePurchasedProducts()
                    if !purchasedProductIds.isEmpty {
                        await syncSubscriptionToBackend(transaction: transaction)
                    }
                    await transaction.finish()
                }
            }
        }
    }

    private func updatePurchasedProducts() async {
        var purchased: Set<String> = []
        var status: CamiliaSubscriptionStatus = .none
        var expiration: Date?
        var latestTransaction: Transaction?

        for await result in Transaction.currentEntitlements {
            if let transaction = try? checkVerified(result), transaction.revocationDate == nil {
                purchased.insert(transaction.productID)
                // Solo las suscripciones premium determinan el estado y la expiración;
                // las compras únicas (programa 90, informe) no convierten en suscriptor.
                guard Self.premiumProductIds.contains(transaction.productID) else { continue }
                expiration = transaction.expirationDate
                latestTransaction = transaction
                if transaction.offerType == .introductory {
                    status = .trial
                } else {
                    status = .active
                }
            }
        }

        purchasedProductIds = purchased
        premiumExpirationDate = expiration

        if purchased.isDisjoint(with: Self.premiumProductIds) {
            // El backend puede conceder premium sin StoreKit (código de empresa,
            // recompensa del programa 90 días, código regalo). Si la expiración
            // del perfil está en el futuro, respetarla y no revocar.
            let profile = AuthService.shared.currentProfile
            let backendStillActive = profile?.isPremium == true
                && (profile?.premiumExpiresAt.map { $0 > Date() } ?? false)

            if backendStillActive {
                subscriptionStatus = .active
            } else if profile?.isPremium == true {
                subscriptionStatus = .expired
                await revokePremiumOnBackend()
            } else {
                subscriptionStatus = .none
            }
        } else {
            subscriptionStatus = status
            if let transaction = latestTransaction {
                await syncSubscriptionToBackend(transaction: transaction)
            }
        }
    }

    nonisolated private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw StoreError.failedVerification
        case .verified(let safe):
            return safe
        }
    }

    private func syncSubscriptionToBackend(transaction: Transaction) async {
        guard let userId = try? await AuthService.shared.client.auth.session.user.id else { return }

        let formatter = ISO8601DateFormatter()
        let expiresAt = transaction.expirationDate.map { formatter.string(from: $0) }

        struct SubscriptionInsert: Encodable {
            let user_id: String
            let product_id: String
            let transaction_id: String
            let original_transaction_id: String
            let expires_at: String?
            let is_active: Bool
        }

        struct ProfilePremiumUpdate: Encodable {
            let is_premium: Bool
            let premium_expires_at: String?
        }

        let subRow = SubscriptionInsert(
            user_id: userId.uuidString,
            product_id: transaction.productID,
            transaction_id: String(transaction.id),
            original_transaction_id: String(transaction.originalID),
            expires_at: expiresAt,
            is_active: true
        )

        _ = try? await AuthService.shared.client
            .from("subscriptions")
            .upsert(subRow)
            .execute()

        let profileRow = ProfilePremiumUpdate(
            is_premium: true,
            premium_expires_at: expiresAt
        )

        _ = try? await AuthService.shared.client
            .from("profiles")
            .update(profileRow)
            .eq("id", value: userId.uuidString)
            .execute()

        await AuthService.shared.refreshProfile()
    }

    private func revokePremiumOnBackend() async {
        guard let userId = try? await AuthService.shared.client.auth.session.user.id else { return }

        struct ProfileRevoke: Encodable {
            let is_premium: Bool
            let premium_expires_at: String?
        }

        struct SubscriptionDeactivate: Encodable {
            let is_active: Bool
        }

        _ = try? await AuthService.shared.client
            .from("profiles")
            .update(ProfileRevoke(is_premium: false, premium_expires_at: nil))
            .eq("id", value: userId.uuidString)
            .execute()

        _ = try? await AuthService.shared.client
            .from("subscriptions")
            .update(SubscriptionDeactivate(is_active: false))
            .eq("user_id", value: userId.uuidString)
            .execute()

        subscriptionStatus = .expired
        await AuthService.shared.refreshProfile()
    }
}

enum StoreError: Error {
    case failedVerification
}
