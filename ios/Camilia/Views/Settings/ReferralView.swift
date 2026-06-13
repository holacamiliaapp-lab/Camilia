import SwiftUI

/// «Invita y gana»: código de referido permanente con incentivo doble.
/// El invitado recibe 14 días premium; tú, 1 mes cuando se suscribe.
struct ReferralView: View {
    @ObservedObject private var giftService = GiftCodeService.shared

    private var shareText: String {
        guard let code = giftService.referralCode else { return "" }
        return "Te regalo 14 días de Camilia Premium para dejar el azúcar conmigo 🌱 Descarga la app y canjea mi código en Ajustes: \(code)"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 10) {
                    Image(systemName: "gift.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(AppTheme.primary)
                    Text("Invita y gana")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                    Text("Tu amiga recibe 14 días de Premium gratis. Cuando se suscribe, tú ganas 1 mes.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 20)

                if let code = giftService.referralCode {
                    VStack(spacing: 14) {
                        Text(code)
                            .font(.system(size: 30, weight: .bold, design: .monospaced))
                            .tracking(2)
                            .padding(.vertical, 18)
                            .frame(maxWidth: .infinity)
                            .background(AppTheme.primary.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 16))

                        ShareLink(item: shareText) {
                            Label("Compartir mi código", systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(AppTheme.primary)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }
                } else if giftService.isLoading {
                    ProgressView()
                        .padding(.vertical, 30)
                }

                HStack(spacing: 12) {
                    statBox(value: giftService.referralInvited, label: "amigas invitadas")
                    statBox(value: giftService.referralConverted, label: "meses ganados")
                }

                Text("El mes de regalo se activa automáticamente cuando tu amiga empieza su suscripción.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .padding()
        }
        .background(AppTheme.background)
        .navigationTitle("Invita y gana")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await giftService.loadReferral()
        }
    }

    private func statBox(value: Int, label: String) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(AppTheme.primary)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

#Preview {
    NavigationStack {
        ReferralView()
    }
}
