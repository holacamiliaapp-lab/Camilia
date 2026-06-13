import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var subscriptionService: SubscriptionService
    @StateObject private var healthService = HealthKitService.shared
    @State private var showPremium = false
    @State private var showFocusAreas = false
    @State private var showHealthProfile = false
    @State private var reportURL: URL?
    @State private var showReportShare = false
    @State private var giftCodeInput = ""
    @State private var orgCodeInput = ""
    @State private var referralCodeInput = ""
    @State private var showRedeemResult = false
    @ObservedObject private var giftService = GiftCodeService.shared
    @ObservedObject private var orgService = OrgCodeService.shared
    @ObservedObject private var reportService = ClinicalReportService.shared
    @ObservedObject private var notificationService = NotificationService.shared

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Cuenta") {
                    if let name = authService.currentProfile?.displayName {
                        LabeledContent("Nombre", value: name)
                    }
                    LabeledContent("Plan", value: subscriptionService.planLabel)
                    if subscriptionService.subscriptionStatus == .trial,
                       let expires = subscriptionService.premiumExpirationDate {
                        LabeledContent("Prueba hasta", value: expires.formatted(date: .abbreviated, time: .omitted))
                    }
                    Button("Mis áreas de foco") { showFocusAreas = true }
                }

                Section("Salud") {
                    Button("Mi perfil de salud") { showHealthProfile = true }
                    NavigationLink("Dispositivos conectados") {
                        ConnectedDevicesView()
                    }
                    if healthService.isAvailable, !healthService.isAuthorized {
                        Button("Autorizar Apple Health") {
                            Task { await healthService.requestAuthorization() }
                        }
                    }
                    Button {
                        Task {
                            reportURL = await reportService.generatePDF()
                            showReportShare = reportURL != nil
                        }
                    } label: {
                        if reportService.isGenerating {
                            HStack {
                                Text("Generando informe...")
                                Spacer()
                                ProgressView()
                            }
                        } else {
                            Text("Informe para tu médico (30 días)")
                        }
                    }
                    .disabled(reportService.isGenerating)
                    if let error = reportService.lastError {
                        Text(error).font(.caption).foregroundStyle(.red)
                    }
                    Button("Recordatorios en horas críticas") {
                        Task { await notificationService.requestAuthorizationIfNeeded() }
                    }
                    if notificationService.isAuthorized {
                        Text("Activos según tu perfil").font(.caption).foregroundStyle(AppTheme.textSecondary)
                    }
                }

                Section("Bóveda de voz") {
                    if VoiceVaultService.shared.hasRecordings {
                        Text("Tus mensajes de voz se guardan solo en este dispositivo.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                        Button("Borrar todos mis mensajes de voz", role: .destructive) {
                            VoiceVaultService.shared.deleteAll()
                        }
                    } else {
                        Text("Graba un mensaje para tu próximo tú al superar un antojo en SOS.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                Section("Premium") {
                    Button("Ver planes Premium") { showPremium = true }
                    NavigationLink {
                        CoachPlusView()
                    } label: {
                        Label("Camilia+ con nutricionista", systemImage: "crown")
                    }
                    if subscriptionService.isPremium {
                        LabeledContent(
                            "Seguro de racha",
                            value: ProgressService.shared.streakProtectorAvailable ? "Disponible este mes" : "Usado este mes"
                        )
                    }
                    Button("Restaurar compras") {
                        Task { await subscriptionService.restorePurchases() }
                    }
                }

                Section("Invita y gana") {
                    NavigationLink {
                        ReferralView()
                    } label: {
                        Label("Invita a una amiga: 14 días para ella, 1 mes para ti", systemImage: "gift")
                    }
                    HStack {
                        TextField("Tengo un código de invitación", text: $referralCodeInput)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                        Button("Canjear") {
                            Task {
                                await giftService.redeemReferral(code: referralCodeInput)
                                showRedeemResult = true
                                referralCodeInput = ""
                            }
                        }
                        .disabled(referralCodeInput.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }

                Section("Códigos") {
                    HStack {
                        TextField("Tengo un código regalo", text: $giftCodeInput)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                        Button("Canjear") {
                            Task {
                                await giftService.redeem(code: giftCodeInput)
                                showRedeemResult = true
                                giftCodeInput = ""
                            }
                        }
                        .disabled(giftCodeInput.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                    HStack {
                        TextField("Tengo un código de empresa", text: $orgCodeInput)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                        Button("Canjear") {
                            Task {
                                await orgService.redeem(code: orgCodeInput)
                                showRedeemResult = true
                                orgCodeInput = ""
                            }
                        }
                        .disabled(orgCodeInput.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }

                Section("Uso diario") {
                    if !subscriptionService.isPremium {
                        LabeledContent("Mensajes Camilia", value: "\(authService.currentProfile?.dailyClaudeMessages ?? 0)/3")
                        LabeledContent("SOS", value: "\(authService.currentProfile?.dailySosCount ?? 0)/3")
                    }
                }

                Section("Legal") {
                    Link("Política de privacidad", destination: AppLinks.privacyPolicy)
                    Link("Términos de uso", destination: AppLinks.termsOfUse)
                    Link("Contactar soporte", destination: AppLinks.supportEmail)
                }

                Section {
                    Button("Cerrar sesión", role: .destructive) {
                        Task { await authService.signOut() }
                    }
                }

                Section {
                    ValidationChecklistView()
                }

                Section {
                    Text("Camilia no sustituye consejo médico o nutricional profesional. Consulta a un profesional de salud para decisiones sobre tu alimentación.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)

                    LabeledContent("Versión", value: appVersion)
                }
            }
            .navigationTitle("Ajustes")
            .sheet(isPresented: $showPremium) { PremiumView() }
            .sheet(isPresented: $showReportShare) {
                if let reportURL {
                    ShareSheet(items: [reportURL])
                }
            }
            .sheet(isPresented: $showFocusAreas) { FocusAreasSettingsView() }
            .sheet(isPresented: $showHealthProfile) { HealthProfileSettingsView() }
            .alert("Canje de código", isPresented: $showRedeemResult) {
                Button("OK") {
                    giftService.redeemMessage = nil
                    orgService.redeemMessage = nil
                }
            } message: {
                Text(giftService.redeemMessage ?? orgService.redeemMessage ?? "")
            }
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct PremiumView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var subscriptionService: SubscriptionService

    private var showsTrialBadge: Bool {
        subscriptionService.products.contains { subscriptionService.hasIntroOffer(for: $0) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    if showsTrialBadge {
                        Text("7 DÍAS GRATIS")
                            .font(.caption.bold())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(AppTheme.accent.opacity(0.15))
                            .foregroundStyle(AppTheme.accent)
                            .clipShape(Capsule())
                    }

                    Image(systemName: "crown.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(AppTheme.accent)

                    Text("Camilia Premium")
                        .font(.title.bold())

                    if let monthly = subscriptionService.products.first(where: { $0.id == SubscriptionService.monthlyProductId }) {
                        Text(showsTrialBadge
                             ? "Prueba 7 días gratis · luego \(monthly.displayPrice)/mes"
                             : "\(monthly.displayPrice)/mes")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                            .multilineTextAlignment(.center)
                    } else if subscriptionService.isLoading {
                        Text("Cargando precios…")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    Text("Una suscripción. Todo tu bienestar.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)

                    VStack(alignment: .leading, spacing: 12) {
                        premiumFeature("Todos los módulos: azúcar, glucosa, gimnasio, ansiedad, sueño, mental, hábitos, nutrición")
                        premiumFeature("Personalización por condiciones de salud")
                        premiumFeature("Coach ilimitado en todas las áreas")
                        premiumFeature("Modo SOS con voz")
                        premiumFeature("Apple Health, OCR y widget")
                    }
                    .padding()

                    if subscriptionService.isLoading {
                        ProgressView()
                    } else {
                        ForEach(subscriptionService.products, id: \.id) { product in
                            Button {
                                Task { try? await subscriptionService.purchase(product) }
                            } label: {
                                Text(subscriptionService.purchaseButtonTitle(for: product))
                                    .font(.subheadline.bold())
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(AppTheme.primary)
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
            .navigationTitle("Premium")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .task {
                await subscriptionService.loadProducts()
            }
        }
    }

    private func premiumFeature(_ text: String) -> some View {
        HStack {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(AppTheme.primary)
            Text(text)
        }
    }
}

struct TrialOfferView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var appState: AppState
    @State private var showPremium = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()

                Image(systemName: "crown.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(AppTheme.accent)

                Text("Prueba Camilia Premium")
                    .font(.title.bold())
                    .multilineTextAlignment(.center)

                Text("7 días gratis con todos los módulos (incl. glucosa), personalización por salud, coach ilimitado y modo SOS con voz.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                Button {
                    showPremium = true
                } label: {
                    Text("Empezar prueba gratis")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(AppTheme.primary)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .padding(.horizontal)

                Button("Ahora no") {
                    dismiss()
                    appState.showTrialOffer = false
                }
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)

                Spacer()
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") {
                        dismiss()
                        appState.showTrialOffer = false
                    }
                }
            }
            .sheet(isPresented: $showPremium) {
                PremiumView()
            }
        }
    }
}
