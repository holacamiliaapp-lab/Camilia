import SwiftUI

struct RelapseFlowView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var appState: AppState

    @State private var whatHappened = ""
    @State private var emotionalState = ""
    @State private var isSaving = false
    @State private var showFutureSelf = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Las recaídas son parte del proceso. Aquí no hay culpa, solo aprendizaje.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Section("¿Qué pasó?") {
                    TextField("Cuéntame brevemente...", text: $whatHappened, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("¿Cómo te sientes?") {
                    TextField("Ej: frustrado/a, triste, aliviado/a...", text: $emotionalState)
                }

                Section {
                    Button {
                        showFutureSelf = true
                    } label: {
                        Label("Hablar con tu yo del futuro", systemImage: "person.and.background.dotted")
                            .font(.subheadline.bold())
                    }
                } footer: {
                    Text("Tu versión a 90 días, que ya pasó por esto, te espera al otro lado.")
                }
            }
            .sheet(isPresented: $showFutureSelf) {
                FutureSelfChatView(initialMessage: futureSelfOpener)
            }
            .navigationTitle("Recaída sin culpa")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Hablar con Camilia") {
                        Task { await saveAndOpenCoach() }
                    }
                    .disabled(whatHappened.trimmingCharacters(in: .whitespaces).isEmpty || isSaving)
                }
            }
        }
    }

    private var futureSelfOpener: String {
        let what = whatHappened.trimmingCharacters(in: .whitespaces)
        if what.isEmpty {
            return "Acabo de recaer y me siento fatal. ¿Tú cómo superaste esto?"
        }
        return "Acabo de recaer: \(what). ¿Tú cómo superaste momentos así?"
    }

    private func saveAndOpenCoach() async {
        isSaving = true
        let emotion = emotionalState.isEmpty ? "no especificado" : emotionalState
        await ProgressService.shared.logRelapse(
            whatHappened: whatHappened,
            emotionalState: emotion
        )
        await RelapseReplanService.shared.requestReplan(
            module: .sugar,
            whatHappened: whatHappened,
            emotionalState: emotion
        )
        // Completar el replan cuenta como check-in: si fallaste solo ayer,
        // el seguro de racha (premium) mantiene la racha intacta.
        await ProgressService.shared.recordCheckIn(module: .sugar, source: "relapse_replan")
        await CamiliaNudgeService.shared.refresh()
        isSaving = false
        dismiss()
        let replanPrompt = RelapseReplanService.shared.coachPrompt
        let message = replanPrompt ?? """
        Tuve una recaída y quiero hablar sin culpa.
        Qué pasó: \(whatHappened)
        Cómo me siento: \(emotion)
        """
        appState.openCoach(module: .sugar, initialMessage: message)
    }
}
