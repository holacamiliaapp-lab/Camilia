import SwiftUI

/// Check-in nocturno por voz: 30 segundos contando el día.
/// La transcripción alimenta el pronóstico de antojos del día siguiente.
struct NightCheckInView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var voiceService = VoiceService()
    @ObservedObject private var checkInService = NightCheckInService.shared

    @State private var secondsLeft = 30
    @State private var timer: Timer?
    @State private var finished = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()

                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(WellnessModule.sleep.color)

                Text("Cuéntame tu día")
                    .font(.title2.bold())

                Text("30 segundos en voz alta: cómo te fue, qué te costó, qué lograste. Mañana tu pronóstico lo tendrá en cuenta.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                if let reply = checkInService.lastReply, finished {
                    Text(reply)
                        .font(.subheadline)
                        .padding()
                        .background(WellnessModule.sleep.color.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding(.horizontal)
                } else if voiceService.isListening {
                    VStack(spacing: 12) {
                        Text("\(secondsLeft)s")
                            .font(.system(size: 44, weight: .bold, design: .rounded))
                            .foregroundStyle(WellnessModule.sleep.color)
                        Text(voiceService.transcribedText.isEmpty ? "Te escucho..." : voiceService.transcribedText)
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                            .lineLimit(4)
                            .padding(.horizontal)
                    }
                }

                Spacer()

                if finished {
                    Button("Buenas noches") { dismiss() }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(WellnessModule.sleep.color)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding(.horizontal)
                } else if voiceService.isListening {
                    Button("Terminar y enviar") { finishRecording() }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(WellnessModule.sleep.color)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding(.horizontal)
                } else if checkInService.isSubmitting {
                    ProgressView("Guardando tu día...")
                } else {
                    Button {
                        startRecording()
                    } label: {
                        Label("Empezar a hablar", systemImage: "mic.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(WellnessModule.sleep.color)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.bottom)
            .background(AppTheme.background.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") {
                        cleanup()
                        dismiss()
                    }
                }
            }
            .task { await voiceService.requestAuthorization() }
            .onDisappear { cleanup() }
        }
    }

    private func startRecording() {
        try? voiceService.startListening()
        secondsLeft = 30
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            Task { @MainActor in
                secondsLeft -= 1
                if secondsLeft <= 0 {
                    finishRecording()
                }
            }
        }
    }

    private func finishRecording() {
        timer?.invalidate()
        voiceService.stopListening()
        let transcript = voiceService.transcribedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !transcript.isEmpty else { return }
        Task {
            await checkInService.submit(transcript: transcript)
            finished = true
        }
    }

    private func cleanup() {
        timer?.invalidate()
        if voiceService.isListening {
            voiceService.stopListening()
        }
    }
}
