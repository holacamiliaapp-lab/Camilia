import SwiftUI
import Supabase

/// Camilia+ con nutricionista humana (49,99€/mes): lista de espera
/// para validar demanda antes de contratar al equipo. Sin SKU todavía.
struct CoachPlusView: View {
    @State private var isOnWaitlist = false
    @State private var isLoading = false
    @State private var errorMessage: String?

    private let benefits: [(icon: String, title: String, detail: String)] = [
        ("person.fill.checkmark", "Nutricionista asignada", "Una profesional colegiada revisa tu progreso cada semana"),
        ("video.fill", "Videollamada mensual", "30 minutos al mes para ajustar tu plan en persona"),
        ("fork.knife", "Plan de comidas a medida", "Menús semanales adaptados a tus gatillos y horarios"),
        ("message.badge.filled.fill", "Mensajes prioritarios", "Respuesta de tu nutricionista en menos de 24 h"),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 10) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(.orange)
                    Text("Camilia+")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                    Text("Tu coach IA + una nutricionista humana real")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 20)

                VStack(spacing: 14) {
                    ForEach(benefits, id: \.title) { benefit in
                        HStack(alignment: .top, spacing: 14) {
                            Image(systemName: benefit.icon)
                                .font(.title3)
                                .foregroundStyle(AppTheme.primary)
                                .frame(width: 32)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(benefit.title)
                                    .font(.subheadline.weight(.semibold))
                                Text(benefit.detail)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .padding(14)
                        .background(Color(.systemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }

                VStack(spacing: 6) {
                    Text("49,99 € / mes")
                        .font(.title2.bold())
                    Text("Plazas limitadas: abrimos por orden de lista")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if isOnWaitlist {
                    Label("Estás en la lista de espera", systemImage: "checkmark.circle.fill")
                        .font(.headline)
                        .foregroundStyle(AppTheme.primary)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(AppTheme.primary.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    Text("Te avisaremos en la app cuando se abra tu plaza.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Button {
                        Task { await joinWaitlist() }
                    } label: {
                        if isLoading {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                                .padding()
                        } else {
                            Text("Unirme a la lista de espera")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding()
                        }
                    }
                    .background(AppTheme.primary)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .disabled(isLoading)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(.red)
                }

                Text("Camilia+ complementa (no sustituye) la atención de tu médico o endocrino.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .padding()
        }
        .background(AppTheme.background)
        .navigationTitle("Camilia+")
        .navigationBarTitleDisplayMode(.inline)
        .task { await checkWaitlistStatus() }
    }

    private func checkWaitlistStatus() async {
        guard let userId = AuthService.shared.currentProfile?.id else { return }

        struct WaitlistRow: Decodable {
            let id: UUID
        }

        let rows: [WaitlistRow]? = try? await AuthService.shared.client
            .from("waitlist")
            .select("id")
            .eq("user_id", value: userId.uuidString)
            .eq("product", value: "coach_plus")
            .execute()
            .value
        isOnWaitlist = !(rows?.isEmpty ?? true)
    }

    private func joinWaitlist() async {
        guard let userId = AuthService.shared.currentProfile?.id else { return }
        isLoading = true
        defer { isLoading = false }
        errorMessage = nil

        struct WaitlistInsert: Encodable {
            let user_id: String
            let product: String
        }

        do {
            try await AuthService.shared.client
                .from("waitlist")
                .insert(WaitlistInsert(user_id: userId.uuidString, product: "coach_plus"))
                .execute()
            isOnWaitlist = true
            ModuleService.shared.trackEvent("coach_plus_waitlist_joined")
        } catch {
            // UNIQUE (user_id, product): ya estaba apuntado
            isOnWaitlist = true
        }
    }
}

#Preview {
    NavigationStack {
        CoachPlusView()
    }
}
