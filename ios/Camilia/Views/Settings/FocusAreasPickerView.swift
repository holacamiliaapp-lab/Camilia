import SwiftUI

struct FocusAreasPickerView: View {
    @Binding var selectedAreas: Set<WellnessModule>
    var title: String = "¿En qué quieres trabajar?"
    var subtitle: String = "Elige hasta 3 áreas además del azúcar. Podrás cambiarlas después."
    var showsSugarNote: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(.title2.bold())
                .foregroundStyle(AppTheme.textPrimary)

            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)

            if showsSugarNote {
                HStack(spacing: 10) {
                    Image(systemName: WellnessModule.sugar.icon)
                        .foregroundStyle(WellnessModule.sugar.color)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Azúcar")
                            .font(.subheadline.bold())
                        Text("Siempre incluido")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(WellnessModule.sugar.color)
                }
                .padding()
                .background(WellnessModule.sugar.color.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            VStack(spacing: 12) {
                ForEach(WellnessModule.onboardingSelectable) { module in
                    let isSelected = selectedAreas.contains(module)
                    Button {
                        toggle(module, isSelected: isSelected)
                    } label: {
                        HStack {
                            Image(systemName: module.icon)
                                .foregroundStyle(module.color)
                            VStack(alignment: .leading) {
                                Text(module.title)
                                    .foregroundStyle(AppTheme.textPrimary)
                                Text(module.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                            Spacer()
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isSelected ? module.color : AppTheme.textSecondary)
                        }
                        .padding()
                        .background(isSelected ? module.color.opacity(0.1) : Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
        }
    }

    private func toggle(_ module: WellnessModule, isSelected: Bool) {
        if isSelected {
            selectedAreas.remove(module)
        } else if selectedAreas.count < 3 {
            selectedAreas.insert(module)
        }
    }
}

struct FocusAreasSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var moduleService = ModuleService.shared

    @State private var selectedAreas: Set<WellnessModule> = []
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            ScrollView {
                FocusAreasPickerView(
                    selectedAreas: $selectedAreas,
                    title: "Mis áreas de foco",
                    subtitle: "Elige hasta 3 áreas además del azúcar. En el plan gratis solo puedes usar 1 módulo activo a la vez."
                )
                .padding(AppTheme.padding)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Áreas de foco")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        Task { await save() }
                    }
                    .disabled(isSaving)
                }
            }
            .onAppear {
                selectedAreas = Set(moduleService.focusAreas.filter { $0 != .sugar })
            }
        }
    }

    private func save() async {
        isSaving = true
        defer { isSaving = false }

        var areas = Array(selectedAreas)
        areas.append(.sugar)
        await moduleService.saveFocusAreas(areas)
        dismiss()
    }
}
