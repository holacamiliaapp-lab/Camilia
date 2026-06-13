import SwiftUI

struct MentalSessionView: View {
    let session: ModuleSessionRecord
    let module: WellnessModule

    @State private var journalEntries: [String] = []
    @State private var thoughtText = ""
    @State private var alternativeText = ""
    @State private var moodScore = 3
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                moodPicker

                if !session.journalPrompts.isEmpty {
                    JournalPromptsView(
                        prompts: session.journalPrompts,
                        color: module.color,
                        entries: $journalEntries
                    )
                }

                if let cbt = session.cbtExercise {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Ejercicio CBT").font(.headline)
                        Text("Situación: \(cbt.situation)").font(.subheadline)
                        TextField(cbt.thought, text: $thoughtText, axis: .vertical)
                            .textFieldStyle(.roundedBorder)
                        TextField(cbt.alternative, text: $alternativeText, axis: .vertical)
                            .textFieldStyle(.roundedBorder)
                    }
                    .cardStyle()
                }

                completeButton
            }
            .padding(AppTheme.padding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle(session.title)
        .onAppear { restoreProgress() }
    }

    private var moodPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("¿Cómo está tu ánimo?").font(.headline)
            HStack {
                ForEach(1...5, id: \.self) { score in
                    Button {
                        moodScore = score
                    } label: {
                        Text("\(score)")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(moodScore == score ? module.color : module.color.opacity(0.12))
                            .foregroundStyle(moodScore == score ? .white : module.color)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
        }
        .cardStyle()
    }

    private var completeButton: some View {
        Button {
            Task {
                await ModuleContentService.shared.logSessionProgress(
                    sessionId: session.id,
                    module: module,
                    progress: SessionProgressPayload.mental(
                        journalEntries: journalEntries,
                        thought: thoughtText,
                        alternative: alternativeText,
                        moodScore: moodScore
                    ),
                    completed: true
                )
                DailyProtocolService.shared.markSessionCompleted()
                dismiss()
            }
        } label: {
            Text("Marcar como completada")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(module.color)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private func restoreProgress() {
        let saved = ModuleContentService.shared.savedProgress(for: session.id)
        if let mood = saved["mood_score"], let value = Int(mood) { moodScore = value }
        if let journal = saved["journal_entries"] {
            journalEntries = journal.split(separator: "|").map(String.init)
        }
        thoughtText = saved["thought"] ?? ""
        alternativeText = saved["alternative"] ?? ""
    }
}
