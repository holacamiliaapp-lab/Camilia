import SwiftUI

struct ConnectedDevicesView: View {
    @ObservedObject private var healthService = HealthKitService.shared
    @ObservedObject private var deviceService = DeviceSourceService.shared

    @State private var selectedDevice: HealthDeviceKey?
    @State private var isVerifying = false
    @State private var verifyMessage: String?

    private let wizardDevices: [HealthDeviceKey] = [.whoop, .oura, .garmin, .dexcom, .libre, .appleWatch, .fitbit]

    var body: some View {
        List {
            Section {
                if healthService.isAvailable {
                    if healthService.isAuthorized {
                        Label("Apple Health conectado", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    } else {
                        Button("Autorizar Apple Health") {
                            Task { await healthService.requestAuthorization() }
                        }
                    }
                } else {
                    Text("Apple Health no está disponible en este dispositivo.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            } header: {
                Text("Centro de datos")
            } footer: {
                Text("Camilia lee datos de bienestar desde Apple Health. Conecta Whoop, Oura, Garmin o tu CGM en sus apps y activa la sincronización con Salud.")
            }

            Section("Dispositivos detectados") {
                if deviceService.detectedSources.isEmpty {
                    Text("Aún no detectamos wearables. Sigue los pasos de conexión abajo.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                } else {
                    ForEach(deviceService.detectedSources) { source in
                        HStack {
                            if let key = source.deviceKey {
                                Image(systemName: key.icon)
                                    .foregroundStyle(source.isConnected ? .green : .orange)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(source.displayName)
                                    .font(.subheadline.bold())
                                Text(source.statusLabel)
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                                if !source.metricsAvailable.isEmpty {
                                    Text(source.metricsAvailable.joined(separator: " · "))
                                        .font(.caption2)
                                        .foregroundStyle(AppTheme.textSecondary)
                                }
                            }
                        }
                    }
                }
            }

            if WhoopWaitlistService.shared.shouldPromoteWaitlist {
                Section("Próximamente") {
                    WhoopRecoveryWaitlistBanner()
                }
            }

            Section("Conectar dispositivo") {
                ForEach(wizardDevices) { device in
                    Button {
                        selectedDevice = device
                    } label: {
                        HStack {
                            Image(systemName: device.icon)
                            Text(device.displayName)
                            Spacer()
                            statusBadge(for: device)
                        }
                    }
                    .foregroundStyle(AppTheme.textPrimary)
                }
            }

            Section {
                Button {
                    Task { await verifyConnection() }
                } label: {
                    HStack {
                        Text("Verificar conexión")
                        Spacer()
                        if isVerifying {
                            ProgressView()
                        }
                    }
                }
                .disabled(isVerifying)

                if let verifyMessage {
                    Text(verifyMessage)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            #if DEBUG
            Section("QA Simulador") {
                Button("Simular Whoop conectado") {
                    deviceService.injectWhoopForQA()
                    verifyMessage = "Whoop simulado. Deberías ver el banner de recovery/strain."
                }
                .font(.caption)
            }
            #endif
        }
        .navigationTitle("Dispositivos")
        .sheet(item: $selectedDevice) { device in
            DeviceSetupSheet(device: device)
        }
        .task {
            deviceService.restoreLocal()
            if healthService.isAuthorized {
                await healthService.fetchTodayData()
            }
            await deviceService.loadFromSupabase()
        }
    }

    @ViewBuilder
    private func statusBadge(for device: HealthDeviceKey) -> some View {
        let status = deviceService.connectionStatus(for: device)
        Text(status.label)
            .font(.caption2.bold())
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(statusColor(status).opacity(0.15))
            .foregroundStyle(statusColor(status))
            .clipShape(Capsule())
    }

    private func statusColor(_ status: DeviceSourceService.ConnectionStatus) -> Color {
        switch status {
        case .connected: return .green
        case .stale: return .orange
        case .pending: return AppTheme.textSecondary
        }
    }

    private func verifyConnection() async {
        isVerifying = true
        verifyMessage = nil
        defer { isVerifying = false }

        await healthService.requestAuthorization()
        await healthService.performFullSync()
        await deviceService.loadFromSupabase()

        let connected = deviceService.detectedSources.filter(\.isConnected).count
        if connected > 0 {
            verifyMessage = "Detectados \(connected) dispositivo(s) activos. Última sync: ahora."
        } else if healthService.isAuthorized {
            verifyMessage = "Salud autorizado. Conecta tu wearable en su app y activa Apple Health."
        } else {
            verifyMessage = "Autoriza Apple Health para empezar."
        }
    }
}

private struct DeviceSetupSheet: View {
    let device: HealthDeviceKey
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Label(device.displayName, systemImage: device.icon)
                        .font(.title2.bold())
                        .foregroundStyle(AppTheme.primary)

                    Text("Pasos para conectar")
                        .font(.headline)

                    ForEach(Array(device.setupSteps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(index + 1)")
                                .font(.caption.bold())
                                .frame(width: 24, height: 24)
                                .background(AppTheme.primary.opacity(0.15))
                                .clipShape(Circle())
                            Text(step)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }

                    Text("Camilia usa estos datos para personalizar tu coach y correlacionar hábitos. No sustituye consejo médico.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                        .padding(.top, 8)

                    if device == .whoop {
                        WhoopRecoveryWaitlistBanner()
                            .padding(.top, 8)
                    }
                }
                .padding(AppTheme.padding)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Listo") { dismiss() }
                }
            }
        }
    }
}
