import SwiftUI
import SwiftData

struct ContextModeView: View {
    let mode: AppState.ContextMode
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @StateObject private var claudeService = ClaudeService.shared

    @State private var messages: [(role: String, content: String)] = []
    @State private var inputText = ""
    @State private var conversationId: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        contextHeader

                        ForEach(Array(messages.enumerated()), id: \.offset) { _, msg in
                            HStack {
                                if msg.role == "user" { Spacer() }
                                Text(msg.content)
                                    .padding(12)
                                    .background(msg.role == "user" ? AppTheme.primary : Color.white)
                                    .foregroundStyle(msg.role == "user" ? .white : AppTheme.textPrimary)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    .font(.subheadline)
                                if msg.role == "assistant" { Spacer() }
                            }
                        }
                    }
                    .padding()
                }

                HStack {
                    TextField("Escribe aquí...", text: $inputText)
                        .textFieldStyle(.roundedBorder)
                    Button { send() } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.title2)
                            .foregroundStyle(AppTheme.primary)
                    }
                    .disabled(inputText.isEmpty)
                }
                .padding()
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle(mode.rawValue)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .onAppear { startContext() }
        }
    }

    private var contextHeader: some View {
        VStack(spacing: 8) {
            Image(systemName: mode.icon)
                .font(.largeTitle)
                .foregroundStyle(AppTheme.primary)
            Text(mode.prompt)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }

    private func startContext() {
        messages.append(("user", mode.prompt))
        Task {
            do {
                let response = try await claudeService.sendMessage(mode.prompt, conversationId: conversationId, sessionType: mode.sessionType)
                conversationId = response.conversationId
                messages.append(("assistant", response.reply))
            } catch {
                messages.append(("assistant", "Estoy aquí para ayudarte. Cuéntame más sobre tu situación."))
            }
        }
    }

    private func send() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        inputText = ""
        messages.append(("user", text))

        if mode == .relapse {
            let log = LocalCravingLog(triggerType: "relapse", outcome: "relapsed")
            modelContext.insert(log)
        }

        Task {
            do {
                let response = try await claudeService.sendMessage(text, conversationId: conversationId, sessionType: mode.sessionType)
                conversationId = response.conversationId
                messages.append(("assistant", response.reply))
            } catch {
                messages.append(("assistant", error.localizedDescription))
            }
        }
    }
}
