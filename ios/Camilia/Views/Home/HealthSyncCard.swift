import SwiftUI
import Supabase

struct HealthSyncCard: View {
    @ObservedObject private var healthService = HealthKitService.shared
    @ObservedObject private var deviceService = DeviceSourceService.shared
    @ObservedObject private var glucoseService = GlucoseCorrelationService.shared

    @ObservedObject private var whoopWaitlist = WhoopWaitlistService.shared

    @State private var showDevices = false

    private var hasWhoopViaHealth: Bool {
        deviceService.detectedSources.contains { $0.sourceKey == HealthDeviceKey.whoop.rawValue && $0.isConnected }
    }

    private var summaryLine: String {
        guard healthService.isAuthorized else {
            return "Conecta tus dispositivos para que Camilia lea tu día automáticamente"
        }

        var parts: [String] = []
        let connected = deviceService.detectedSources.filter(\.isConnected)
        if !connected.isEmpty {
            parts.append(connected.map(\.displayName).joined(separator: " + "))
        } else {
            parts.append("Apple Health")
        }

        if let sleep = healthService.sleepHours {
            parts.append("Dormiste \(String(format: "%.1f", sleep))h")
        }

        if let stability = healthService.glucoseStabilityLabel ?? glucoseService.stabilityScore.map({ "Estabilidad \($0)/100" }) {
            parts.append(stability)
        }

        return parts.joined(separator: " · ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Tu día en datos", systemImage: "heart.text.square.fill")
                    .font(.caption.bold())
                    .foregroundStyle(AppTheme.primary)
                Spacer()
                if healthService.isAuthorized {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
            }

            Text(summaryLine)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textPrimary)
                .lineLimit(3)

            if healthService.isAuthorized {
                HStack(spacing: 12) {
                    if let hrv = healthService.hrvAverage {
                        metricPill("HRV \(Int(hrv))ms")
                    }
                    if let steps = healthService.stepCount {
                        metricPill("\(steps) pasos")
                    }
                    if let rhr = healthService.restingHeartRate {
                        metricPill("FC \(Int(rhr))")
                    }
                }
            }

            Button {
                showDevices = true
            } label: {
                Text(healthService.isAuthorized ? "Gestionar dispositivos" : "Conectar dispositivos")
                    .font(.caption.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(AppTheme.primary.opacity(0.12))
                    .foregroundStyle(AppTheme.primary)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)

            if hasWhoopViaHealth, whoopWaitlist.shouldPromoteWaitlist {
                WhoopRecoveryWaitlistBanner()
            }
        }
        .cardStyle()
        .sheet(isPresented: $showDevices) {
            NavigationStack {
                ConnectedDevicesView()
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Cerrar") { showDevices = false }
                        }
                    }
            }
        }
        .task(priority: .utility) {
            if healthService.isAuthorized {
                await healthService.fetchTodayData()
            }
            await whoopWaitlist.refreshStatus()
        }
    }

    private func metricPill(_ text: String) -> some View {
        Text(text)
            .font(.caption2.bold())
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(AppTheme.accent.opacity(0.1))
            .foregroundStyle(AppTheme.accent)
            .clipShape(Capsule())
    }
}

// MARK: - Whoop waitlist (mismo módulo que HealthSyncCard para target Camilia)

@MainActor
final class WhoopWaitlistService: ObservableObject {
    static let shared = WhoopWaitlistService()

    static let productKey = "whoop_api"

    @Published private(set) var isOnWaitlist = false
    @Published private(set) var isLoading = false
    @Published var lastError: String?

    private init() {}

    var shouldPromoteWaitlist: Bool {
        let whoopStatus = DeviceSourceService.shared.connectionStatus(for: .whoop)
        return whoopStatus == .connected || whoopStatus == .stale
    }

    func refreshStatus() async {
        guard let userId = AuthService.shared.currentProfile?.id else { return }

        struct WaitlistRow: Decodable {
            let id: UUID
        }

        let rows: [WaitlistRow]? = try? await AuthService.shared.client
            .from("waitlist")
            .select("id")
            .eq("user_id", value: userId.uuidString)
            .eq("product", value: Self.productKey)
            .execute()
            .value

        isOnWaitlist = !(rows?.isEmpty ?? true)
    }

    func joinWaitlist() async {
        guard let userId = AuthService.shared.currentProfile?.id else { return }
        isLoading = true
        lastError = nil
        defer { isLoading = false }

        struct WaitlistInsert: Encodable {
            let user_id: String
            let product: String
            let note: String?
        }

        let note = DeviceSourceService.shared.detectedSources
            .first { $0.sourceKey == HealthDeviceKey.whoop.rawValue }?
            .metricsAvailable
            .joined(separator: ", ")
        let notePayload = (note?.isEmpty == false) ? note : nil

        do {
            try await AuthService.shared.client
                .from("waitlist")
                .insert(WaitlistInsert(
                    user_id: userId.uuidString,
                    product: Self.productKey,
                    note: notePayload
                ))
                .execute()
            isOnWaitlist = true
            ModuleService.shared.trackEvent("whoop_api_waitlist_joined")
        } catch {
            isOnWaitlist = true
        }
    }
}

struct WhoopRecoveryWaitlistBanner: View {
    @ObservedObject private var waitlistService = WhoopWaitlistService.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Whoop: recovery y strain", systemImage: "bolt.heart.fill")
                .font(.subheadline.bold())
                .foregroundStyle(AppTheme.primary)

            Text("Ya leemos sueño y HRV desde Salud, pero Whoop no comparte recovery ni strain ahí. Estamos preparando conexión directa.")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)

            if waitlistService.isOnWaitlist {
                Label("En lista — te avisamos cuando esté listo", systemImage: "checkmark.circle.fill")
                    .font(.caption.bold())
                    .foregroundStyle(.green)
            } else {
                Button {
                    Task { await waitlistService.joinWaitlist() }
                } label: {
                    HStack {
                        Spacer()
                        if waitlistService.isLoading {
                            ProgressView()
                        } else {
                            Text("Quiero recovery y strain")
                                .font(.caption.bold())
                        }
                        Spacer()
                    }
                    .padding(.vertical, 10)
                }
                .background(AppTheme.primary.opacity(0.12))
                .foregroundStyle(AppTheme.primary)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .disabled(waitlistService.isLoading)
            }

            if let error = waitlistService.lastError {
                Text(error)
                    .font(.caption2)
                    .foregroundStyle(.red)
            }

            Text("Orientativo de bienestar. No sustituye consejo médico.")
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .padding(12)
        .background(AppTheme.primary.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .task { await waitlistService.refreshStatus() }
    }
}
