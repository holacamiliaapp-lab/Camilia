import SwiftUI

struct GuidedExerciseView: View {
    let title: String
    let technique: String?
    let steps: [GuidedStep]
    let module: WellnessModule
    let sessionId: UUID
    let onComplete: () -> Void

    @State private var currentStep = 0
    @State private var secondsLeft = 0
    @State private var isRunning = false
    @State private var timer: Timer?
    @State private var groundingChecked: Set<Int> = []
    @Environment(\.dismiss) private var dismiss

    private var isBreathingTechnique: Bool {
        let t = (technique ?? "").lowercased()
        return t.contains("4-7-8") || t.contains("respir")
    }

    private var isGroundingTechnique: Bool {
        let t = (technique ?? "").lowercased()
        return t.contains("5-4-3-2-1") || t.contains("grounding")
    }

    var body: some View {
        VStack(spacing: 24) {
            if let technique {
                Text(technique)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            if isBreathingTechnique {
                BreathingAnimationView(color: module.color)
            } else if isGroundingTechnique {
                GroundingChecklistView(color: module.color, checkedSteps: $groundingChecked)
            }

            if steps.isEmpty {
                Text("Sigue las instrucciones de tu coach.")
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
            } else {
                ProgressView(value: Double(currentStep + 1), total: Double(steps.count))
                    .tint(module.color)

                Text("Paso \(currentStep + 1) de \(steps.count)")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)

                Text(steps[currentStep].instruction)
                    .font(.title3.bold())
                    .multilineTextAlignment(.center)
                    .padding()

                if isRunning {
                    Text("\(secondsLeft)s")
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                        .foregroundStyle(module.color)
                }

                HStack(spacing: 16) {
                    if !isRunning {
                        Button("Iniciar paso") { startTimer() }
                            .buttonStyle(.borderedProminent)
                            .tint(module.color)
                    } else {
                        Button("Saltar") { advanceStep() }
                            .buttonStyle(.bordered)
                    }
                }
            }

            Spacer()

            Button("Completar sesión") {
                Task {
                    await ModuleContentService.shared.logSessionProgress(
                        sessionId: sessionId,
                        module: module,
                        progress: SessionProgressPayload.guided(
                            stepsCompleted: currentStep + 1,
                            technique: technique
                        ).merging(
                            groundingChecked.isEmpty ? [:] : [
                                "grounding_completed": groundingChecked.sorted().map(String.init).joined(separator: ",")
                            ],
                            uniquingKeysWith: { $1 }
                        ),
                        completed: true
                    )
                    DailyProtocolService.shared.markSessionCompleted()
                    onComplete()
                    dismiss()
                }
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding()
            .background(module.color)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(AppTheme.padding)
        .navigationTitle(title)
        .onDisappear { timer?.invalidate() }
    }

    private func startTimer() {
        guard currentStep < steps.count else { return }
        secondsLeft = steps[currentStep].durationSeconds
        isRunning = true
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if secondsLeft > 0 {
                secondsLeft -= 1
            } else {
                advanceStep()
            }
        }
    }

    private func advanceStep() {
        timer?.invalidate()
        isRunning = false
        if currentStep < steps.count - 1 {
            currentStep += 1
        }
    }
}
