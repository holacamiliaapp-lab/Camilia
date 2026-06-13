import SwiftUI
import StoreKit

/// Programa 90 días: compra única con recompensa de 1 mes premium
/// si completas el 80% de las sesiones. Un programa con principio y final.
struct Program90View: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var subscriptionService: SubscriptionService
    @ObservedObject private var programService = Program90Service.shared

    @State private var showRewardAlert = false

    private var hasAccess: Bool {
        subscriptionService.hasProgram90
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    header

                    if hasAccess, programService.enrollment != nil {
                        progressSection
                    } else if hasAccess {
                        enrollSection
                    } else {
                        purchaseSection
                    }
                }
                .padding(AppTheme.padding)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Programa 90 días")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .task {
                await subscriptionService.loadProducts()
                await programService.load()
            }
            .alert("Programa 90 días", isPresented: $showRewardAlert) {
                Button("Genial") { programService.rewardMessage = nil }
            } message: {
                Text(programService.rewardMessage ?? "")
            }
        }
    }

    private var header: some View {
        VStack(spacing: 12) {
            Image(systemName: "flag.checkered.circle.fill")
                .font(.system(size: 52))
                .foregroundStyle(AppTheme.primary)

            Text("90 días que lo cambian todo")
                .font(.title2.bold())
                .multilineTextAlignment(.center)

            Text("Un programa con principio y final: tu detox completo guiado día a día. Si completas el 80% de las sesiones, te regalamos 1 mes de Premium.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
    }

    private var progressSection: some View {
        VStack(spacing: 16) {
            // Cuadrícula de 12 semanas + 6 días extra
            VStack(alignment: .leading, spacing: 8) {
                Text("Día \(programService.daysElapsed) de 90")
                    .font(.headline)

                ProgressView(value: Double(programService.daysElapsed), total: 90)
                    .tint(AppTheme.primary)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 15), spacing: 4) {
                    ForEach(1...90, id: \.self) { day in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(day <= programService.daysElapsed ? AppTheme.primary : AppTheme.primary.opacity(0.12))
                            .frame(height: 10)
                    }
                }
            }
            .cardStyle()

            VStack(alignment: .leading, spacing: 8) {
                Label("Sesiones completadas", systemImage: "checkmark.seal.fill")
                    .font(.subheadline.bold())
                Text("\(programService.sessionsCompleted) de \(Program90Service.targetSessions) para la recompensa")
                    .font(.title3.bold())
                    .foregroundStyle(AppTheme.primary)
                ProgressView(
                    value: Double(min(programService.sessionsCompleted, Program90Service.targetSessions)),
                    total: Double(Program90Service.targetSessions)
                )
                .tint(AppTheme.accent)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()

            if programService.enrollment?.rewardClaimedAt != nil {
                Label("Recompensa reclamada: 1 mes Premium", systemImage: "gift.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(AppTheme.accent)
            } else if programService.canClaimReward {
                Button {
                    Task {
                        await programService.claimReward()
                        showRewardAlert = true
                    }
                } label: {
                    Label("Reclamar 1 mes Premium", systemImage: "gift.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(AppTheme.accent)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            } else {
                Text("La recompensa se desbloquea en el día 90 con \(Program90Service.targetSessions)+ sesiones completadas.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var enrollSection: some View {
        Button {
            Task { await programService.enroll() }
        } label: {
            Text("Empezar mis 90 días hoy")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(AppTheme.primary)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private var purchaseSection: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                programFeature("90 sesiones guiadas, una al día")
                programFeature("Hitos del detox semana a semana")
                programFeature("Certificado compartible al completarlo")
                programFeature("Recompensa: 1 mes Premium si completas el 80%")
            }
            .padding()
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 16))

            if let product = subscriptionService.product(withId: SubscriptionService.program90ProductId) {
                Button {
                    Task {
                        try? await subscriptionService.purchase(product)
                        if subscriptionService.hasProgram90 {
                            await programService.enroll()
                        }
                    }
                } label: {
                    Text("Comprar el programa — \(product.displayPrice)")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(AppTheme.primary)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            } else {
                ProgressView()
            }

            Text("Pago único. No es una suscripción.")
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
        }
    }

    private func programFeature(_ text: String) -> some View {
        HStack {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(AppTheme.primary)
            Text(text)
                .font(.subheadline)
        }
    }
}
