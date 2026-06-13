import SwiftUI

/// Chat con «tu yo del futuro»: una versión del usuario a 90 días,
/// generada por IA desde su fingerprint e historial. Coaching motivacional.
struct FutureSelfChatView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var claudeService = ClaudeService.shared

    /// Mensaje inicial opcional (ej. desde el flujo de recaída).
    var initialMessage: String?

    @State private var messages: [(role: String, content: String)] = []
    @State private var inputText = ""
    @State private var conversationId: String?
    @State private var showUpgrade = false

    private let gradient = LinearGradient(
        colors: [Color(red: 0.15, green: 0.15, blue: 0.35), Color(red: 0.35, green: 0.2, blue: 0.5)],
        startPoint: .top,
        endPoint: .bottom
    )

    var body: some View {
        NavigationStack {
            ZStack {
                gradient.ignoresSafeArea()

                VStack(spacing: 12) {
                    header

                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(spacing: 10) {
                                ForEach(Array(messages.enumerated()), id: \.offset) { index, msg in
                                    messageBubble(msg)
                                        .id(index)
                                }
                                if claudeService.isLoading {
                                    HStack {
                                        ProgressView()
                                            .tint(.white)
                                        Text("Tu yo del futuro está escribiendo...")
                                            .font(.caption)
                                            .foregroundStyle(.white.opacity(0.7))
                                        Spacer()
                                    }
                                    .padding(.horizontal)
                                }
                            }
                            .padding(.horizontal)
                        }
                        .onChange(of: messages.count) { _, count in
                            withAnimation { proxy.scrollTo(count - 1, anchor: .bottom) }
                        }
                    }

                    HStack(spacing: 8) {
                        TextField("Pregúntale lo que quieras...", text: $inputText)
                            .padding(10)
                            .background(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 20))

                        Button { send() } label: {
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.white)
                        }
                        .disabled(inputText.trimmingCharacters(in: .whitespaces).isEmpty || claudeService.isLoading)
                    }
                    .padding()
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                        .foregroundStyle(.white)
                }
            }
            .sheet(isPresented: $showUpgrade) { PremiumView() }
            .task { startConversation() }
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            Image(systemName: "person.and.background.dotted")
                .font(.system(size: 36))
                .foregroundStyle(.white)
            Text("Tu yo del futuro")
                .font(.title3.bold())
                .foregroundStyle(.white)
            Text("Tu versión a 90 días, recreada por IA desde tu propia historia. No es una predicción real.")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .padding(.top, 8)
    }

    private func messageBubble(_ msg: (role: String, content: String)) -> some View {
        HStack {
            if msg.role == "user" { Spacer(minLength: 40) }
            Text(msg.content)
                .padding(12)
                .background(msg.role == "user" ? Color.white : Color.white.opacity(0.15))
                .foregroundStyle(msg.role == "user" ? Color(red: 0.25, green: 0.15, blue: 0.45) : .white)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .font(.subheadline)
            if msg.role == "assistant" { Spacer(minLength: 40) }
        }
    }

    private func startConversation() {
        guard messages.isEmpty else { return }
        let opener = initialMessage ?? "Hola... ¿de verdad eres yo dentro de 90 días? ¿Cómo estamos?"
        messages.append(("user", opener))
        sendToFutureSelf(opener)
    }

    private func send() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        inputText = ""
        messages.append(("user", text))
        sendToFutureSelf(text)
    }

    private func sendToFutureSelf(_ text: String) {
        Task {
            do {
                let response = try await claudeService.sendMessage(
                    text,
                    conversationId: conversationId,
                    sessionType: "future_self",
                    module: ModuleService.shared.activeModule
                )
                conversationId = response.conversationId
                messages.append(("assistant", response.reply))
            } catch let error as ClaudeError {
                if case .limitReached = error { showUpgrade = true }
                messages.append(("assistant", error.localizedDescription))
            } catch {
                messages.append(("assistant", "No he podido conectar ahora. Vuelve a intentarlo en un momento."))
            }
        }
    }
}
