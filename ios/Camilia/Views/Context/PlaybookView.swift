import SwiftUI

struct PlaybookView: View {
    let mode: AppState.ContextMode
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var appState: AppState
    @ObservedObject private var protocolService = DailyProtocolService.shared
    @ObservedObject private var moduleProfileService = ModuleProfileService.shared

    @State private var checklist: [PlaybookItem] = []
    @State private var currentTechniqueStep = 0
    @State private var showTechnique = false

    private var activeModule: WellnessModule { ModuleService.shared.activeModule }

    private var playbook: SituationalPlaybook {
        SituationalPlaybook.forMode(
            mode,
            fingerprint: protocolService.sugarProfile,
            healthProfile: HealthProfileService.shared.healthProfile,
            moduleProfile: moduleProfileService.profile(for: activeModule),
            activeModule: activeModule
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    headerSection
                    checklistSection
                    swapsSection
                    anchorSection
                    techniqueSection
                    talkButton
                }
                .padding(AppTheme.padding)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle(mode.rawValue)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .task { await protocolService.loadSugarProfile() }
            .onAppear { loadChecklist() }
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: mode.icon)
                .font(.largeTitle)
                .foregroundStyle(AppTheme.primary)
            Text(playbook.intro)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var checklistSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tu checklist")
                .font(.headline)
            ForEach($checklist) { $item in
                Button {
                    item.isChecked.toggle()
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: item.isChecked ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(item.isChecked ? AppTheme.primary : AppTheme.textSecondary)
                        Text(item.text)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textPrimary)
                            .strikethrough(item.isChecked)
                            .multilineTextAlignment(.leading)
                        Spacer()
                    }
                }
            }
        }
        .cardStyle()
    }

    private var swapsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Alternativas", systemImage: "arrow.triangle.swap")
                .font(.headline)
            ForEach(playbook.swaps, id: \.self) { swap in
                HStack(alignment: .top) {
                    Text("•")
                    Text(swap)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var anchorSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Tu frase ancla", systemImage: "quote.opening")
                .font(.headline)
            Text("\"\(playbook.anchorPhrase)\"")
                .font(.subheadline.italic())
                .foregroundStyle(AppTheme.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var techniqueSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(playbook.techniqueTitle)
                .font(.headline)
            if showTechnique {
                ForEach(Array(playbook.techniqueSteps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 10) {
                        Circle()
                            .fill(index <= currentTechniqueStep ? AppTheme.primary : AppTheme.clarityFog)
                            .frame(width: 10, height: 10)
                            .padding(.top, 4)
                        Text(step)
                            .font(.subheadline)
                            .foregroundStyle(index <= currentTechniqueStep ? AppTheme.textPrimary : AppTheme.textSecondary)
                    }
                }
                if currentTechniqueStep < playbook.techniqueSteps.count - 1 {
                    Button("Siguiente paso") {
                        currentTechniqueStep += 1
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(AppTheme.primary)
                }
            } else {
                Button("Empezar técnica") {
                    showTechnique = true
                }
                .font(.subheadline.bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(AppTheme.primary)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .cardStyle()
    }

    private var talkButton: some View {
        Button {
            dismiss()
            appState.openCoach(
                module: ModuleService.shared.activeModule,
                initialMessage: playbook.intro
            )
        } label: {
            HStack {
                Image(systemName: "bubble.left.and.bubble.right.fill")
                Text("Necesito hablar más con Camilia")
            }
            .font(.subheadline)
            .frame(maxWidth: .infinity)
            .padding()
            .foregroundStyle(AppTheme.primary)
        }
    }

    private func loadChecklist() {
        checklist = playbook.checklist.map { PlaybookItem(text: $0) }
    }
}
