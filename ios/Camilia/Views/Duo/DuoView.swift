import SwiftUI

/// Modo dúo: compañero/a de detox. Racha del otro, victorias de la semana
/// y ánimos cruzados. Requiere suscripción dúo o premium.
struct DuoView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var subscriptionService: SubscriptionService
    @ObservedObject private var duoService = DuoService.shared

    @State private var joinCode = ""
    @State private var encouragementText = ""
    @State private var showSentConfirmation = false
    @State private var showPaywall = false

    private var hasAccess: Bool {
        subscriptionService.hasDuoPlan || subscriptionService.isPremium
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    if !hasAccess {
                        gateSection
                    } else if duoService.isActive {
                        activePairSection
                    } else if let pair = duoService.pair {
                        waitingSection(inviteCode: pair.inviteCode)
                    } else {
                        emptySection
                    }
                }
                .padding(AppTheme.padding)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Modo dúo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .task { await duoService.loadStatus() }
            .sheet(isPresented: $showPaywall) {
                PersonalizedPaywallView(source: "duo_mode")
            }
            .alert("Ánimo enviado", isPresented: $showSentConfirmation) {
                Button("Genial") {}
            } message: {
                Text("Tu compañero/a lo verá en su próxima visita.")
            }
        }
    }

    private var gateSection: some View {
        VStack(spacing: 16) {
            header
            Text("El modo dúo está incluido en Premium y en la suscripción Dúo (premium para dos).")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
            Button("Ver planes") { showPaywall = true }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(AppTheme.primary)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private var header: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.2.fill")
                .font(.system(size: 48))
                .foregroundStyle(AppTheme.primary)
            Text("Mejor acompañado/a")
                .font(.title2.bold())
            Text("Las personas que hacen el detox con alguien lo mantienen mucho más. Invita a tu compañero/a y cuidaos mutuamente.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
    }

    private var emptySection: some View {
        VStack(spacing: 20) {
            header

            Button {
                Task { await duoService.createPair() }
            } label: {
                Label("Crear mi dúo e invitar", systemImage: "plus.circle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AppTheme.primary)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            VStack(spacing: 8) {
                Text("¿Te han invitado?")
                    .font(.subheadline.bold())
                HStack {
                    TextField("Código de 6 letras", text: $joinCode)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .textFieldStyle(.roundedBorder)
                    Button("Unirme") {
                        Task { await duoService.join(code: joinCode) }
                    }
                    .disabled(joinCode.trimmingCharacters(in: .whitespaces).count < 6)
                }
                if let error = duoService.errorMessage {
                    Text(error).font(.caption).foregroundStyle(.red)
                }
            }
            .padding()
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    private func waitingSection(inviteCode: String) -> some View {
        VStack(spacing: 16) {
            header

            Text("Tu código de invitación")
                .font(.subheadline.bold())

            Text(inviteCode)
                .font(.system(size: 34, weight: .heavy, design: .monospaced))
                .tracking(6)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(AppTheme.primary.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 12))

            ShareLink(item: "Hagamos el detox de azúcar juntos con Camilia 🌱 Únete a mi dúo con el código \(inviteCode) (en la app: Modo dúo → Unirme).") {
                Label("Invitar a alguien", systemImage: "paperplane.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AppTheme.primary)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            Text("En cuanto tu compañero/a use el código, veréis vuestras rachas mutuamente.")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
    }

    private var activePairSection: some View {
        VStack(spacing: 20) {
            if let partner = duoService.partner {
                VStack(spacing: 14) {
                    Text(partner.displayName)
                        .font(.title3.bold())

                    HStack(spacing: 24) {
                        duoStat(value: "\(partner.currentStreak)", label: "días de racha", icon: "flame.fill", color: .orange)
                        duoStat(value: "\(partner.cravingsOvercomeWeek)", label: "antojos superados", icon: "figure.surfing", color: AppTheme.primary)
                        duoStat(value: "\(partner.sessionsCompletedWeek)", label: "sesiones (7d)", icon: "checkmark.seal.fill", color: AppTheme.accent)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }

            VStack(spacing: 10) {
                Text("Enviar ánimo")
                    .font(.subheadline.bold())
                TextField("Escribe algo breve (opcional)", text: $encouragementText)
                    .textFieldStyle(.roundedBorder)
                Button {
                    Task {
                        let message = encouragementText.isEmpty
                            ? "¡Sigue así! Estoy contigo 💪"
                            : encouragementText
                        if await duoService.sendEncouragement(message) {
                            encouragementText = ""
                            showSentConfirmation = true
                        }
                    }
                } label: {
                    Label("Enviarle ánimo", systemImage: "heart.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(AppTheme.accent)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                if let error = duoService.errorMessage {
                    Text(error).font(.caption).foregroundStyle(.red)
                }
            }
            .padding()
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 16))

            Button("Salir del dúo", role: .destructive) {
                Task { await duoService.leave() }
            }
            .font(.caption)
        }
    }

    private func duoStat(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .foregroundStyle(color)
            Text(value)
                .font(.title3.bold())
            Text(label)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}
