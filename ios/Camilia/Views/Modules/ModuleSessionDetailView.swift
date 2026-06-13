import SwiftUI

struct ModuleSessionDetailView: View {
    let session: ModuleSessionRecord
    let module: WellnessModule

    var body: some View {
        Group {
            switch module {
            case .fitness:
                WorkoutSessionView(session: session, module: module)
            case .anxiety, .sleep:
                GuidedExerciseView(
                    title: session.title,
                    technique: session.technique,
                    steps: session.guidedSteps,
                    module: module,
                    sessionId: session.id,
                    onComplete: {}
                )
            case .sugar:
                SugarSessionView(session: session, module: module)
            case .glucose:
                GlucoseSessionView(session: session, module: module)
            case .mental:
                MentalSessionView(session: session, module: module)
            case .habits:
                HabitsSessionView(session: session, module: module)
            case .nutrition:
                NutritionSessionView(session: session, module: module)
            }
        }
    }
}

/// Fallback mínimo si un módulo no tiene vista dedicada.
struct GenericSessionView: View {
    let session: ModuleSessionRecord
    let module: WellnessModule

    @State private var checkedItems: Set<Int> = []
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(session.title).font(.headline)
                if !session.microHabits.isEmpty {
                    ChecklistSessionView(
                        title: "Checklist",
                        items: session.microHabits,
                        color: module.color,
                        checkedItems: $checkedItems
                    )
                }
                Button {
                    Task {
                        await ModuleContentService.shared.logSessionProgress(
                            sessionId: session.id,
                            module: module,
                            progress: ["items_checked": "\(checkedItems.count)"],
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
            .padding(AppTheme.padding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle(session.title)
    }
}
