import SwiftUI
import SwiftData

struct SOSModeView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var subscriptionService: SubscriptionService
    @ObservedObject private var moduleService = ModuleService.shared
    @StateObject private var claudeService = ClaudeService.shared
    @StateObject private var voiceService = VoiceService()
    @ObservedObject private var voiceVault = VoiceVaultService.shared

    @State private var messages: [(role: String, content: String)] = []
    @State private var inputText = ""
    @State private var conversationId: String?
    @State private var cravingLogId: UUID?
    @State private var phase: SOSPhaseKind = .breathing
    @State private var showUpgrade = false
    @State private var cravingOvercome = false
    @State private var showVoiceVaultConsent = false

    @State private var breathStepIndex = 0
    @State private var breathSecondsLeft = 0
    @State private var breathTimer: Timer?
    @State private var techniqueStepIndex = 0
    @State private var urgeSecondsLeft = 0
    @State private var urgeTimer: Timer?
    @State private var groundingInputs: [String] = Array(repeating: "", count: 5)

    private var activeModule: WellnessModule { moduleService.activeModule }
    private var intervention: SOSIntervention {
        SOSIntervention.forModule(activeModule, health: HealthProfileService.shared.healthProfile)
    }

    var body: some View {
        ZStack {
            AppTheme.sosRed.opacity(0.95).ignoresSafeArea()

            VStack(spacing: 20) {
                HStack {
                    Spacer()
                    Button { dismissSOS() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                .padding()

                switch phase {
                case .breathing:
                    breathingPhase
                case .technique:
                    techniquePhase
                case .decision:
                    decisionPhase
                case .conversation:
                    conversationPhase
                case .complete:
                    completePhase
                }
            }
        }
        .sheet(isPresented: $showUpgrade) { PremiumView() }
        .task { await voiceService.requestAuthorization() }
        .onAppear { SOSLiveActivityManager.shared.start(message: activeModule.sosLiveActivityMessage) }
        .onDisappear {
            breathTimer?.invalidate()
            urgeTimer?.invalidate()
            SOSLiveActivityManager.shared.end(success: cravingOvercome)
        }
    }

    private var breathingPhase: some View {
        VStack(spacing: 24) {
            if voiceVault.hasRecordings {
                voiceVaultPlayerBanner
            }

            Spacer()
            Text("Respira 4-7-8")
                .font(.title.bold())
                .foregroundStyle(.white)

            let step = Breathing478Step.cycle[breathStepIndex % Breathing478Step.cycle.count]
            Text(step.label)
                .font(.headline)
                .foregroundStyle(.white.opacity(0.9))

            ZStack {
                Circle()
                    .stroke(.white.opacity(0.3), lineWidth: 4)
                    .frame(width: 140, height: 140)
                Text("\(breathSecondsLeft)")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }

            Text("Ciclo \(breathStepIndex / Breathing478Step.cycle.count + 1) de 3")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.8))

            Spacer()

            if breathStepIndex >= Breathing478Step.cycle.count * 3 {
                Button("Continuar a la técnica") {
                    withAnimation { phase = .technique }
                }
                .font(.headline)
                .padding()
                .background(.white)
                .foregroundStyle(AppTheme.sosRed)
                .clipShape(Capsule())
            }
        }
        .onAppear { startBreathingTimer() }
        .onDisappear { breathTimer?.invalidate() }
    }

    private var techniquePhase: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(intervention.title)
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                Text(intervention.instruction)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.9))

                if intervention.technique == .grounding54321 {
                    groundingTechnique
                } else if intervention.technique == .urgeSurfing, let duration = intervention.durationSeconds {
                    urgeSurfingTechnique(duration: duration)
                } else {
                    stepsTechnique
                }

                Button("Listo, sigo") {
                    withAnimation { phase = .decision }
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(.white)
                .foregroundStyle(AppTheme.sosRed)
                .clipShape(Capsule())
            }
            .padding()
        }
    }

    private var stepsTechnique: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(intervention.steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .top, spacing: 10) {
                    Circle()
                        .fill(index <= techniqueStepIndex ? Color.white : Color.white.opacity(0.3))
                        .frame(width: 10, height: 10)
                        .padding(.top, 5)
                    Text(step)
                        .font(.subheadline)
                        .foregroundStyle(.white)
                }
            }
            if techniqueStepIndex < intervention.steps.count - 1 {
                Button("Siguiente paso") { techniqueStepIndex += 1 }
                    .foregroundStyle(.white)
            }
        }
    }

    private var groundingTechnique: some View {
        let labels = ["5 cosas que ves", "4 que tocas", "3 que oyes", "2 que hueles", "1 que saboreas"]
        return VStack(spacing: 12) {
            ForEach(0..<5, id: \.self) { index in
                TextField(labels[index], text: $groundingInputs[index])
                    .padding(10)
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
    }

    private func urgeSurfingTechnique(duration: Int) -> some View {
        VStack(spacing: 16) {
            Text("El antojo bajará solo. Quédate aquí.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.9))
            Text(formatTime(urgeSecondsLeft))
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            if urgeSecondsLeft == 0 {
                Button("Iniciar temporizador (15 min)") {
                    urgeSecondsLeft = duration
                    urgeTimer?.invalidate()
                    urgeTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
                        if urgeSecondsLeft > 0 {
                            urgeSecondsLeft -= 1
                        } else {
                            urgeTimer?.invalidate()
                        }
                    }
                }
                .foregroundStyle(.white)
            }
        }
        .onDisappear { urgeTimer?.invalidate() }
    }

    private var decisionPhase: some View {
        VStack(spacing: 20) {
            Spacer()
            Text("¿Cómo estás ahora?")
                .font(.title2.bold())
                .foregroundStyle(.white)

            Button("Lo superé ✓") {
                cravingOvercome = true
                Task {
                    if let logId = cravingLogId {
                        await ProgressService.shared.updateCravingOutcome(logId: logId, outcome: "overcome")
                    }
                    logCravingLocal(outcome: "overcome")
                }
                withAnimation { phase = .complete }
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding()
            .background(.white)
            .foregroundStyle(AppTheme.primary)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal)

            Button("Recaí") {
                Task {
                    if let logId = cravingLogId {
                        await ProgressService.shared.updateCravingOutcome(logId: logId, outcome: "relapsed")
                    }
                    logCravingLocal(outcome: "relapsed")
                }
                dismiss()
                appState.showRelapseFlow = true
            }
            .font(.subheadline.bold())
            .foregroundStyle(.white)
            .padding()

            Button("Necesito hablar más") {
                withAnimation { phase = .conversation }
                startSOSConversation()
            }
            .font(.subheadline)
            .foregroundStyle(.white.opacity(0.9))

            Spacer()
        }
    }

    private var conversationPhase: some View {
        VStack(spacing: 12) {
            Text("Modo SOS · \(activeModule.title)")
                .font(.headline)
                .foregroundStyle(.white)

            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(Array(messages.enumerated()), id: \.offset) { _, msg in
                        HStack {
                            if msg.role == "user" { Spacer() }
                            Text(msg.content)
                                .padding(10)
                                .background(msg.role == "user" ? Color.white : Color.white.opacity(0.2))
                                .foregroundStyle(msg.role == "user" ? AppTheme.sosRed : .white)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .font(.subheadline)
                            if msg.role == "assistant" { Spacer() }
                        }
                    }
                }
                .padding(.horizontal)
            }

            HStack(spacing: 8) {
                TextField("¿Qué sientes?", text: $inputText)
                    .padding(10)
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 20))

                Button { sendSOSMessage() } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.white)
                }
                .disabled(inputText.isEmpty || claudeService.isLoading)
            }
            .padding()

            Button("Cerrar") { dismissSOS() }
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.8))
                .padding(.bottom)
        }
    }

    private var completePhase: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 64))
                .foregroundStyle(.white)

            Text("¡Lo lograste!")
                .font(.title.bold())
                .foregroundStyle(.white)

            Text(activeModule.sosSuccessCopy)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.9))
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            voiceVaultRecordSection

            Button("Cerrar") { dismissSOS() }
                .font(.headline)
                .padding()
                .background(.white)
                .foregroundStyle(AppTheme.primary)
                .clipShape(Capsule())

            Spacer()
        }
    }

    // MARK: - Bóveda de voz

    private var voiceVaultPlayerBanner: some View {
        Button {
            if voiceVault.isPlaying {
                voiceVault.stopPlayback()
            } else {
                voiceVault.playLatest()
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: voiceVault.isPlaying ? "stop.circle.fill" : "play.circle.fill")
                    .font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Mensaje de tu yo que venció")
                        .font(.subheadline.bold())
                    Text(voiceVault.isPlaying ? "Reproduciendo..." : "Escucha tu propia voz antes de seguir")
                        .font(.caption2)
                        .opacity(0.85)
                }
                Spacer()
            }
            .padding(12)
            .background(.white.opacity(0.18))
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(.horizontal)
    }

    private var voiceVaultRecordSection: some View {
        VStack(spacing: 10) {
            if voiceVault.isRecording {
                VStack(spacing: 8) {
                    Text("Grabando... \(voiceVault.recordingSecondsLeft)s")
                        .font(.headline)
                        .foregroundStyle(.white)
                    HStack(spacing: 16) {
                        Button("Guardar") { voiceVault.stopRecording() }
                            .font(.subheadline.bold())
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                            .background(.white)
                            .foregroundStyle(AppTheme.primary)
                            .clipShape(Capsule())
                        Button("Descartar") { voiceVault.discardLastRecording() }
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.85))
                    }
                }
            } else {
                Button {
                    if voiceVault.hasConsented {
                        Task { await voiceVault.startRecording() }
                    } else {
                        showVoiceVaultConsent = true
                    }
                } label: {
                    Label("Dile algo a tu próximo tú en crisis (20s)", systemImage: "mic.fill")
                        .font(.subheadline.bold())
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .background(.white.opacity(0.18))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                Text("Tu voz se guarda solo en este dispositivo. Puedes borrarla en Ajustes.")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .padding(.horizontal)
        .alert("Bóveda de voz", isPresented: $showVoiceVaultConsent) {
            Button("Acepto y grabo") {
                voiceVault.hasConsented = true
                Task { await voiceVault.startRecording() }
            }
            Button("Ahora no", role: .cancel) {}
        } message: {
            Text("Grabarás un mensaje de 20 segundos para tu próximo momento difícil. El audio se guarda únicamente en tu dispositivo y puedes borrarlo cuando quieras desde Ajustes.")
        }
    }

    private func startBreathingTimer() {
        guard breathTimer == nil else { return }
        let step = Breathing478Step.cycle[breathStepIndex % Breathing478Step.cycle.count]
        breathSecondsLeft = Int(step.duration)
        breathTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if breathSecondsLeft > 0 {
                breathSecondsLeft -= 1
            } else {
                breathStepIndex += 1
                if breathStepIndex < Breathing478Step.cycle.count * 3 {
                    let next = Breathing478Step.cycle[breathStepIndex % Breathing478Step.cycle.count]
                    breathSecondsLeft = Int(next.duration)
                } else {
                    breathTimer?.invalidate()
                }
            }
        }
    }

    private func startSOSConversation() {
        let technique = intervention.title
        let opener = """
        Acabo de hacer respiración 4-7-8 y la técnica «\(technique)». \
        \(activeModule.sosOpener)
        """
        messages.append(("user", opener))
        sendToClaude(opener)
    }

    private func sendSOSMessage() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        inputText = ""
        messages.append(("user", text))
        sendToClaude(text)
    }

    private func sendToClaude(_ text: String) {
        Task {
            do {
                let response = try await claudeService.sendMessage(
                    text,
                    conversationId: conversationId,
                    sessionType: "sos",
                    module: activeModule
                )
                conversationId = response.conversationId
                if let logId = response.cravingLogId, cravingLogId == nil {
                    cravingLogId = UUID(uuidString: logId)
                }
                messages.append(("assistant", response.reply))
                if subscriptionService.isPremium {
                    voiceService.speak(response.reply)
                }
            } catch let error as ClaudeError {
                if case .limitReached = error { showUpgrade = true }
                messages.append(("assistant", error.localizedDescription))
            } catch {
                messages.append(("assistant", "Respira hondo. Este momento pasará en unos minutos."))
            }
        }
    }

    private func logCravingLocal(outcome: String) {
        let log = LocalCravingLog(triggerType: activeModule.rawValue, outcome: outcome)
        modelContext.insert(log)
    }

    private func dismissSOS() {
        breathTimer?.invalidate()
        urgeTimer?.invalidate()
        voiceVault.stopPlayback()
        voiceVault.stopRecording()
        dismiss()
    }

    private func formatTime(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%d:%02d", m, s)
    }
}
