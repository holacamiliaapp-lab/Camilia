import SwiftUI
import StoreKit

/// Paywall que abre con los datos del propio usuario (hora crítica, gatillo,
/// áreas de foco) para que la propuesta de valor sea personal, no genérica.
struct PersonalizedPaywallView: View {
    /// De dónde se abrió el paywall (para medir conversión por origen).
    let source: String

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var subscriptionService: SubscriptionService
    @ObservedObject private var protocolService = DailyProtocolService.shared
    @ObservedObject private var profileService = ModuleProfileService.shared
    @ObservedObject private var moduleService = ModuleService.shared

    private var criticalHour: String? {
        if let hour = protocolService.sugarProfile?.personalizedProtocol.criticalHours?.first {
            return hour
        }
        return profileService.criticalHours(for: moduleService.activeModule).first
    }

    private var primaryTrigger: String? {
        protocolService.sugarProfile?.primaryTriggers.first
    }

    private var showsTrialBadge: Bool {
        subscriptionService.products.contains { subscriptionService.hasIntroOffer(for: $0) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    personalizedHeader

                    VStack(alignment: .leading, spacing: 12) {
                        paywallFeature(personalizedSOSLine, icon: "exclamationmark.triangle.fill")
                        paywallFeature("Coach con memoria de tu historia, ilimitado", icon: "bubble.left.and.bubble.right.fill")
                        paywallFeature("Pronóstico de antojos cada mañana", icon: "cloud.sun.fill")
                        paywallFeature("Los 8 módulos: azúcar, glucosa, ansiedad, sueño, mental, hábitos, nutrición y gym", icon: "square.grid.2x2.fill")
                        paywallFeature("Apple Health, escáner de estantería y widget", icon: "heart.fill")
                    }
                    .padding()
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    if subscriptionService.isLoading {
                        ProgressView()
                    } else {
                        ForEach(purchasableSubscriptions, id: \.id) { product in
                            Button {
                                Task { try? await subscriptionService.purchase(product) }
                            } label: {
                                Text(subscriptionService.purchaseButtonTitle(for: product))
                                    .font(.subheadline.bold())
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(product.id == SubscriptionService.monthlyProductId ? AppTheme.primary : AppTheme.primary.opacity(0.85))
                                    .foregroundStyle(.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                    }

                    Text("La suscripción se renueva automáticamente. Cancela en Ajustes → Apple ID → Suscripciones al menos 24 h antes del fin del periodo de prueba o de facturación.")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)

                    Button("Restaurar compras") {
                        Task { await subscriptionService.restorePurchases() }
                    }
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.primary)
                }
                .padding()
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Ahora no") { dismiss() }
                }
            }
            .task {
                await subscriptionService.loadProducts()
                await protocolService.loadSugarProfile()
                ModuleService.shared.trackEvent(
                    "paywall_shown",
                    metadata: ["variant": "personalized", "source": source]
                )
            }
            .onChange(of: subscriptionService.purchasedProductIds) { _, ids in
                if !ids.isEmpty { dismiss() }
            }
        }
    }

    /// Solo suscripciones en el paywall principal (las compras únicas viven en sus propias vistas).
    private var purchasableSubscriptions: [Product] {
        subscriptionService.products.filter { $0.type == .autoRenewable }
    }

    private var personalizedSOSLine: String {
        if let hour = criticalHour {
            return "Intervención SOS con voz en tu hora crítica (\(hour))"
        }
        return "Intervención SOS con voz cuando más lo necesitas"
    }

    private var personalizedHeadline: String {
        if let hour = criticalHour {
            return "Tu hora crítica son las \(hour)"
        }
        if let trigger = primaryTrigger {
            return "Tu gatillo principal: \(trigger.lowercased())"
        }
        return "Tu plan está listo"
    }

    private var personalizedSubline: String {
        if criticalHour != nil {
            return "Camilia Premium te interceptará ahí cada día: pronóstico por la mañana, recordatorio antes de la hora y SOS si hace falta."
        }
        if primaryTrigger != nil {
            return "Camilia Premium construye tu día alrededor de tus gatillos: plan personalizado, coach con memoria y SOS ilimitado."
        }
        return "Hemos creado tu perfil personalizado. Premium lo convierte en un plan diario que se adapta a ti."
    }

    private var personalizedHeader: some View {
        VStack(spacing: 14) {
            if showsTrialBadge {
                Text("7 DÍAS GRATIS")
                    .font(.caption.bold())
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(AppTheme.accent.opacity(0.15))
                    .foregroundStyle(AppTheme.accent)
                    .clipShape(Capsule())
            }

            Image(systemName: criticalHour != nil ? "clock.badge.exclamationmark.fill" : "crown.fill")
                .font(.system(size: 44))
                .foregroundStyle(AppTheme.accent)

            Text(personalizedHeadline)
                .font(.title2.bold())
                .multilineTextAlignment(.center)

            Text(personalizedSubline)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)

            if !moduleService.focusAreas.isEmpty {
                HStack(spacing: 6) {
                    ForEach(moduleService.focusAreas.prefix(4)) { module in
                        Image(systemName: module.icon)
                            .font(.caption)
                            .padding(8)
                            .background(module.color.opacity(0.12))
                            .foregroundStyle(module.color)
                            .clipShape(Circle())
                    }
                    Text("Tus áreas, en un solo plan")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
    }

    private func paywallFeature(_ text: String, icon: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(AppTheme.primary)
                .frame(width: 24)
            Text(text)
                .font(.subheadline)
        }
    }
}
