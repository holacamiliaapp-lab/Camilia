import SwiftUI

struct GlucoseSessionView: View {
    let session: ModuleSessionRecord
    let module: WellnessModule

    @State private var checkedItems: Set<Int> = []
    @State private var walkMinutes = 0
    @State private var walkTimer: Timer?
    @State private var isWalking = false
    @Environment(\.dismiss) private var dismiss

    private var walkTargetMinutes: Int {
        guard case .object(let walk)? = session.payload.object?["post_meal_walk"] else { return 10 }
        return walk.intValue("minutes") ?? 10
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let duration = session.durationMinutes {
                    Label("\(duration) min", systemImage: "clock")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                if !session.carbAwareness.isEmpty {
                    listSection("Conciencia de carbohidratos", items: session.carbAwareness)
                }

                if !session.plateMethod.isEmpty {
                    listSection("Método del plato", items: session.plateMethod)
                }

                walkSection

                if !session.microHabits.isEmpty {
                    ChecklistSessionView(
                        title: "Checklist",
                        items: session.microHabits,
                        color: module.color,
                        checkedItems: $checkedItems
                    )
                }

                Text("Camilia no sustituye a tu médico. Sigue tu plan de salud.")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary)

                completeButton
            }
            .padding(AppTheme.padding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle(session.title)
        .onAppear { restoreProgress() }
        .onDisappear { walkTimer?.invalidate() }
    }

    @ViewBuilder
    private var walkSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Caminata post-comida", systemImage: "figure.walk")
                .font(.headline)
            if let tip = session.postMealWalkTip {
                Text(tip).font(.subheadline).foregroundStyle(AppTheme.textSecondary)
            }
            Text("\(walkMinutes) / \(walkTargetMinutes) min")
                .font(.title2.bold())
                .foregroundStyle(module.color)
            Button(isWalking ? "Pausar" : "Iniciar caminata") {
                if isWalking {
                    walkTimer?.invalidate()
                    isWalking = false
                } else {
                    isWalking = true
                    walkTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { _ in
                        if walkMinutes < walkTargetMinutes {
                            walkMinutes += 1
                        } else {
                            walkTimer?.invalidate()
                            isWalking = false
                        }
                    }
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(module.color)
        }
        .cardStyle()
    }

    private func listSection(_ title: String, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            ForEach(items, id: \.self) { item in
                Text("• \(item)").font(.subheadline).foregroundStyle(AppTheme.textSecondary)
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
                    progress: SessionProgressPayload.glucose(
                        checklistCompleted: checkedItems.sorted(),
                        walkMinutes: walkMinutes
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
        if let raw = saved["checklist_completed"] {
            checkedItems = Set(raw.split(separator: ",").compactMap { Int($0) })
        }
        if let mins = saved["walk_minutes"], let value = Int(mins) {
            walkMinutes = value
        }
    }
}
