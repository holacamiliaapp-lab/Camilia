import SwiftUI

struct HealthProfileSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var healthService = HealthProfileService.shared
    @StateObject private var claudeService = ClaudeService.shared

    @State private var selectedConditions: Set<HealthCondition> = []
    @State private var isRegenerating = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Camilia personaliza nutrición, protocolo y coach según tus condiciones. No sustituye consejo médico ni calcula dosis de insulina.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Section("Condiciones") {
                    ForEach(HealthCondition.allCases) { condition in
                        Button {
                            toggle(condition)
                        } label: {
                            HStack {
                                Image(systemName: condition.icon)
                                    .foregroundStyle(AppTheme.primary)
                                Text(condition.title)
                                    .foregroundStyle(AppTheme.textPrimary)
                                Spacer()
                                Image(systemName: selectedConditions.contains(condition) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(selectedConditions.contains(condition) ? AppTheme.primary : AppTheme.textSecondary)
                            }
                        }
                    }
                }

                if let details = healthService.healthProfile?.details, !details.isEmpty {
                    Section("Detalles") {
                        ForEach(details.sorted(by: { $0.key < $1.key }), id: \.key) { key, value in
                            LabeledContent(key.replacingOccurrences(of: "_", with: " ").capitalized, value: value)
                        }
                    }
                }

                if let dossier = healthService.healthProfile?.coachDossier, !dossier.isEmpty {
                    Section("Resumen del coach") {
                        Text(dossier)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                Section {
                    Button {
                        Task { await regenerateProfile() }
                    } label: {
                        HStack {
                            if isRegenerating {
                                ProgressView()
                            }
                            Text("Regenerar perfil de salud")
                        }
                    }
                    .disabled(isRegenerating)
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Perfil de salud")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .task {
                await healthService.loadProfile()
                selectedConditions = Set(healthService.healthProfile?.activeConditions ?? [])
            }
        }
    }

    private func toggle(_ condition: HealthCondition) {
        if selectedConditions.contains(condition) {
            selectedConditions.remove(condition)
        } else {
            selectedConditions.insert(condition)
        }
    }

    private func regenerateProfile() async {
        isRegenerating = true
        errorMessage = nil
        defer { isRegenerating = false }

        let conditions = selectedConditions.map(\.rawValue)
        let details = healthService.healthProfile?.details ?? [:]

        do {
            let profile = try await claudeService.generateHealthProfile(
                conditions: conditions,
                details: details
            )
            healthService.saveLocally(profile)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
