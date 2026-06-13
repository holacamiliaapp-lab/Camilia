import SwiftUI

/// Certificado de 8 semanas: imagen compartible + código regalo
/// de 1 mes Premium para un amigo (graduados como canal de adquisición).
struct CertificateView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var authService: AuthService
    @ObservedObject private var giftService = GiftCodeService.shared
    @State private var shareImage: Image?

    private var displayName: String {
        authService.currentProfile?.displayName ?? "Tú"
    }

    private var startDate: Date {
        authService.currentProfile?.sugarFreeSince ?? Date()
    }

    private var daysCompleted: Int {
        Calendar.current.dateComponents([.day], from: startDate, to: Date()).day ?? 0
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    CertificateCardContent(
                        name: displayName,
                        startDate: startDate,
                        days: daysCompleted,
                        streak: authService.currentProfile?.longestStreak ?? 0
                    )

                    if let shareImage {
                        ShareLink(
                            item: shareImage,
                            preview: SharePreview("Mi certificado Camilia", image: shareImage)
                        ) {
                            Label("Compartir certificado", systemImage: "square.and.arrow.up")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(AppTheme.primary)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }

                    giftSection
                }
                .padding(AppTheme.padding)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Certificado")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .task {
                renderShareImage()
                await giftService.fetchOrCreateCode()
            }
        }
    }

    private var giftSection: some View {
        VStack(spacing: 12) {
            Label("Regala 1 mes Premium", systemImage: "gift.fill")
                .font(.headline)
                .foregroundStyle(AppTheme.accent)

            Text("Por completar 8 semanas, tienes un código para regalar 1 mes de Camilia Premium a quien tú quieras.")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)

            if let code = giftService.myGiftCode {
                Text(code)
                    .font(.system(size: 28, weight: .heavy, design: .monospaced))
                    .tracking(4)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity)
                    .background(AppTheme.accent.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                ShareLink(item: "Completé 8 semanas con Camilia 🌱 Te regalo 1 mes Premium con este código: \(code). Canjéalo en Ajustes → «Tengo un código regalo».") {
                    Label("Enviar a un amigo", systemImage: "paperplane.fill")
                        .font(.subheadline.bold())
                }
            } else if giftService.isLoading {
                ProgressView()
            }
        }
        .padding()
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func renderShareImage() {
        let renderer = ImageRenderer(content: CertificateCardContent(
            name: displayName,
            startDate: startDate,
            days: daysCompleted,
            streak: authService.currentProfile?.longestStreak ?? 0
        ).frame(width: 360))
        renderer.scale = 3
        if let uiImage = renderer.uiImage {
            shareImage = Image(uiImage: uiImage)
        }
    }
}

private struct CertificateCardContent: View {
    let name: String
    let startDate: Date
    let days: Int
    let streak: Int

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "rosette")
                .font(.system(size: 44))
                .foregroundStyle(.white)
                .padding(.top, 28)

            Text("CERTIFICADO DE 8 SEMANAS")
                .font(.caption.bold())
                .tracking(2)
                .foregroundStyle(.white.opacity(0.8))

            Text(name)
                .font(.system(size: 32, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)

            Text("completó 8 semanas cuidando su relación con el azúcar")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.9))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            HStack(spacing: 28) {
                VStack {
                    Text("\(days)")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                    Text("días")
                        .font(.caption2)
                }
                VStack {
                    Text("\(streak)")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                    Text("mejor racha")
                        .font(.caption2)
                }
                VStack {
                    Text(startDate.formatted(.dateTime.day().month(.abbreviated)))
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                    Text("desde")
                        .font(.caption2)
                }
            }
            .foregroundStyle(.white)

            Text("camilia.app")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.5))
                .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [AppTheme.accent, AppTheme.primary],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }
}
