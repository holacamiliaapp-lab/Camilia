import SwiftUI

struct HabitsSessionView: View {
    let session: ModuleSessionRecord
    let module: WellnessModule

    @State private var checkedItems: Set<Int> = []
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let tip = session.stackTip {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Stack de hábitos").font(.headline)
                        Text(tip).font(.subheadline).foregroundStyle(AppTheme.textSecondary)
                    }
                    .cardStyle()
                }

                if !session.microHabits.isEmpty {
                    ChecklistSessionView(
                        title: "Micro-hábitos",
                        items: session.microHabits,
                        color: module.color,
                        checkedItems: $checkedItems
                    )
                }

                completeButton
            }
            .padding(AppTheme.padding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle(session.title)
        .onAppear { restoreProgress() }
    }

    private var completeButton: some View {
        Button {
            Task {
                await ModuleContentService.shared.logSessionProgress(
                    sessionId: session.id,
                    module: module,
                    progress: SessionProgressPayload.habits(checklistCompleted: checkedItems.sorted()),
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
        if let raw = saved["checklist_completed"] {
            checkedItems = Set(raw.split(separator: ",").compactMap { Int($0) })
        }
    }
}
