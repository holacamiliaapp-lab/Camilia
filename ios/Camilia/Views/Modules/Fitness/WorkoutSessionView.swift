import SwiftUI

struct WorkoutSessionView: View {
    let session: ModuleSessionRecord
    let module: WellnessModule

    @State private var completedSets: Set<String> = []
    @State private var currentExerciseIndex = 0
    @State private var restSecondsLeft = 0
    @State private var isResting = false
    @State private var restTimer: Timer?
    @Environment(\.dismiss) private var dismiss

    private var exercises: [FitnessExercise] { session.fitnessExercises }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if !session.warmup.isEmpty {
                    section("Calentamiento", items: session.warmup)
                }

                if exercises.isEmpty {
                    Text("No hay ejercicios en esta sesión.")
                        .foregroundStyle(AppTheme.textSecondary)
                } else {
                    ForEach(Array(exercises.enumerated()), id: \.element.id) { index, exercise in
                        exerciseCard(exercise, index: index)
                    }
                }

                if !session.cooldown.isEmpty {
                    section("Enfriamiento", items: session.cooldown)
                }

                finishButton
            }
            .padding(AppTheme.padding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle(session.title)
        .overlay(alignment: .bottom) {
            if isResting {
                restOverlay
            }
        }
        .onDisappear { restTimer?.invalidate() }
    }

    private func section(_ title: String, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            ForEach(items, id: \.self) { item in
                Label(item, systemImage: "checkmark.circle")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .cardStyle()
    }

    private func exerciseCard(_ exercise: FitnessExercise, index: Int) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading) {
                    Text(exercise.name).font(.headline)
                    Text(exercise.muscle).font(.caption).foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                Text("\(exercise.sets) x \(exercise.reps)")
                    .font(.subheadline.bold())
                    .foregroundStyle(module.color)
            }

            if let notes = exercise.notes {
                Text(notes).font(.caption).foregroundStyle(AppTheme.textSecondary)
            }

            ForEach(1...exercise.sets, id: \.self) { setNum in
                let key = "\(index)-\(setNum)"
                Button {
                    toggleSet(key: key, rest: exercise.restSeconds)
                } label: {
                    HStack {
                        Image(systemName: completedSets.contains(key) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(completedSets.contains(key) ? module.color : AppTheme.textSecondary)
                        Text("Serie \(setNum)")
                        Spacer()
                        Text("\(exercise.reps) reps")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .padding(.vertical, 6)
                }
                .foregroundStyle(AppTheme.textPrimary)
            }
        }
        .cardStyle()
    }

    private var restOverlay: some View {
        VStack(spacing: 8) {
            Text("Descanso")
                .font(.headline)
            Text("\(restSecondsLeft)s")
                .font(.largeTitle.bold())
                .foregroundStyle(module.color)
            Button("Saltar") {
                restTimer?.invalidate()
                isResting = false
            }
            .font(.caption)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.ultraThinMaterial)
    }

    private var finishButton: some View {
        Button {
            Task {
                await ModuleContentService.shared.logSessionProgress(
                    sessionId: session.id,
                    module: module,
                    progress: ["sets_completed": "\(completedSets.count)"],
                    completed: true
                )
                DailyProtocolService.shared.markSessionCompleted()
                dismiss()
            }
        } label: {
            Text("Finalizar entrenamiento")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(module.color)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private func toggleSet(key: String, rest: Int) {
        if completedSets.contains(key) {
            completedSets.remove(key)
        } else {
            completedSets.insert(key)
            startRest(seconds: rest)
        }
    }

    private func startRest(seconds: Int) {
        restSecondsLeft = seconds
        isResting = true
        restTimer?.invalidate()
        restTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if restSecondsLeft > 0 {
                restSecondsLeft -= 1
            } else {
                restTimer?.invalidate()
                isResting = false
            }
        }
    }
}
