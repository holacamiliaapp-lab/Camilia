import SwiftUI

struct SugarSessionView: View {
    let session: ModuleSessionRecord
    let module: WellnessModule

    @State private var checkedItems: Set<Int> = []
    @State private var activeExerciseIndex = 0
    @State private var timerSeconds = 0
    @State private var isTimerRunning = false
    @State private var timer: Timer?
    @Environment(\.dismiss) private var dismiss

    private var exercises: [(name: String, steps: [String], duration: Int)] {
        session.antiCravingExercises.map { ($0.name, $0.steps, 120) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let duration = session.durationMinutes {
                    Label("\(duration) min", systemImage: "clock")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                if !session.challenges.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Retos de hoy").font(.headline)
                        ForEach(session.challenges, id: \.self) { item in
                            Text("• \(item)").font(.subheadline).foregroundStyle(AppTheme.textSecondary)
                        }
                    }
                    .cardStyle()
                }

                if !exercises.isEmpty {
                    antiCravingSection
                }

                if !session.microHabits.isEmpty {
                    ChecklistSessionView(
                        title: "Checklist",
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
        .onDisappear { timer?.invalidate() }
    }

    @ViewBuilder
    private var antiCravingSection: some View {
        let exercise = exercises[min(activeExerciseIndex, exercises.count - 1)]
        VStack(alignment: .leading, spacing: 12) {
            Text(exercise.name).font(.headline)
            ForEach(exercise.steps, id: \.self) { step in
                Text("• \(step)").font(.subheadline).foregroundStyle(AppTheme.textSecondary)
            }
            if isTimerRunning {
                Text("\(timerSeconds)s")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(module.color)
                    .frame(maxWidth: .infinity)
            }
            Button(isTimerRunning ? "Detener" : "Iniciar temporizador") {
                if isTimerRunning {
                    timer?.invalidate()
                    isTimerRunning = false
                } else {
                    timerSeconds = exercise.duration
                    isTimerRunning = true
                    timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
                        if timerSeconds > 0 {
                            timerSeconds -= 1
                        } else {
                            timer?.invalidate()
                            isTimerRunning = false
                        }
                    }
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(module.color)
        }
        .cardStyle()
    }

    private var completeButton: some View {
        Button {
            Task {
                await ModuleContentService.shared.logSessionProgress(
                    sessionId: session.id,
                    module: module,
                    progress: SessionProgressPayload.sugar(
                        checklistCompleted: checkedItems.sorted(),
                        exerciseIndex: activeExerciseIndex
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
        if let idx = saved["exercise_index"], let value = Int(idx) {
            activeExerciseIndex = value
        }
    }
}
