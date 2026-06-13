import SwiftUI

struct ModuleDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var subscriptionService: SubscriptionService
    @ObservedObject private var moduleService = ModuleService.shared
    @ObservedObject private var contentService = ModuleContentService.shared

    let module: WellnessModule

    private var cardState: ModuleCardState {
        ModuleCardState.resolve(
            module: module,
            focusAreas: moduleService.focusAreas,
            activeModule: moduleService.activeModule,
            isPremium: subscriptionService.isPremium
        )
    }

    private var extraFocusCount: Int {
        moduleService.focusAreas.filter { $0 != .sugar }.count
    }

    private var canAddToFocus: Bool {
        module == .sugar || extraFocusCount < 3 || moduleService.focusAreas.contains(module)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    header
                    includesSection
                    tipSection
                    primaryCTA
                }
                .padding(AppTheme.padding)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle(module.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .task {
                await contentService.loadPlan(module: module)
            }
        }
    }

    private var header: some View {
        HStack(spacing: 16) {
            Image(systemName: module.icon)
                .font(.largeTitle)
                .foregroundStyle(module.color)
                .frame(width: 56, height: 56)
                .background(module.color.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 14))

            VStack(alignment: .leading, spacing: 4) {
                Text(module.title)
                    .font(.title2.bold())
                Text(module.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                if let badge = cardState.badgeLabel {
                    Text(badge)
                        .font(.caption2.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(badgeColor.opacity(0.15))
                        .foregroundStyle(badgeColor)
                        .clipShape(Capsule())
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var badgeColor: Color {
        switch cardState {
        case .locked: return AppTheme.accent
        case .discover: return AppTheme.primary
        default: return module.color
        }
    }

    private var includesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Qué incluye")
                .font(.headline)

            featureRow("Coach dedicado a \(module.title.lowercased())")
            featureRow("Modo SOS: \(module.sosLabel.capitalized)")
            featureRow("Progreso y rachas por área")
            featureRow(module.welcomeMessage)
        }
        .cardStyle()
    }

    private var tipSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Ejemplo de tip", systemImage: "lightbulb.fill")
                .font(.headline)
                .foregroundStyle(module.color)
            Text(module.dailyTip)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    @ViewBuilder
    private var primaryCTA: some View {
        switch cardState {
        case .active, .inPlan:
            VStack(spacing: 12) {
                Button {
                    dismiss()
                    appState.moduleHub = module
                } label: {
                    Text(contentService.plan(for: module) != nil ? "Continuar plan" : "Ver mi plan")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(module.color)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
                }

                Button {
                    Task {
                        await moduleService.setActiveModule(module)
                        dismiss()
                        appState.openCoach(module: module)
                    }
                } label: {
                    Text("Abrir coach")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(module.color.opacity(0.15))
                        .foregroundStyle(module.color)
                        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
                }
            }

        case .locked:
            Button {
                dismiss()
                appState.showModuleUpgrade = true
            } label: {
                Text("Desbloquear con Premium")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AppTheme.accent)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
            }

        case .discover:
            if canAddToFocus {
                Button {
                    Task { await addToFocusAreas() }
                } label: {
                    Text("Añadir a mis áreas")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(module.color)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
                }
            }

            if !subscriptionService.isPremium {
                Button {
                    dismiss()
                    appState.showModuleUpgrade = true
                } label: {
                    Text(canAddToFocus ? "O desbloquear todo con Premium" : "Premium para todas las áreas")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(AppTheme.accent.opacity(0.15))
                        .foregroundStyle(AppTheme.accent)
                        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
                }
            }
        }
    }

    private func featureRow(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(module.color)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
        }
    }

    private func addToFocusAreas() async {
        var areas = moduleService.focusAreas
        if !areas.contains(module) {
            areas.append(module)
        }
        await moduleService.saveFocusAreas(areas)
        dismiss()
    }
}
