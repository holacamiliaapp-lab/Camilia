import SwiftUI
import SwiftData

struct CoachChatView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var subscriptionService: SubscriptionService
    @StateObject private var claudeService = ClaudeService.shared
    @ObservedObject private var moduleService = ModuleService.shared
    @Query(sort: \LocalChatMessage.createdAt) private var localMessages: [LocalChatMessage]
    @Environment(\.modelContext) private var modelContext

    @State private var messageText = ""
    @State private var conversationId: String?
    @State private var showUpgrade = false

    private var currentModule: WellnessModule { appState.coachModule }

    private var moduleMessages: [LocalChatMessage] {
        localMessages.filter { $0.sessionType == currentModule.sessionType }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                modulePicker

                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            if moduleMessages.isEmpty {
                                welcomeMessage
                            }

                            ForEach(moduleMessages, id: \.id) { msg in
                                ChatBubble(message: msg)
                                    .id(msg.id)
                            }

                            if claudeService.isLoading {
                                HStack {
                                    ProgressView()
                                    Text("Camilia está pensando...")
                                        .font(.caption)
                                        .foregroundStyle(AppTheme.textSecondary)
                                }
                                .padding()
                            }
                        }
                        .padding()
                    }
                    .onChange(of: moduleMessages.count) { _, _ in
                        if let last = moduleMessages.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                }

                usageBar

                HStack(spacing: 12) {
                    TextField("Escribe a Camilia...", text: $messageText, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(1...4)

                    Button { sendMessage() } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.title2)
                            .foregroundStyle(messageText.isEmpty ? AppTheme.textSecondary : currentModule.color)
                    }
                    .disabled(messageText.isEmpty || claudeService.isLoading)
                }
                .padding()
                .background(Color.white)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Camilia — \(currentModule.title)")
            .sheet(isPresented: $showUpgrade) { PremiumView() }
            .onAppear {
                Task { await syncRemoteHistory() }
                sendInitialMessageIfNeeded()
            }
            .onChange(of: appState.coachModule) { _, _ in
                conversationId = nil
                Task { await syncRemoteHistory() }
            }
            .onChange(of: appState.coachInitialMessage) { _, _ in
                sendInitialMessageIfNeeded()
            }
        }
    }

    private func syncRemoteHistory() async {
        let sessionType = currentModule.sessionType
        let (remote, remoteConvId) = await CoachHistoryService.shared.loadMessages(sessionType: sessionType)

        guard !remote.isEmpty else { return }

        let existing = moduleMessages
        let shouldReplace = existing.isEmpty || remote.count > existing.count
        guard shouldReplace else {
            if conversationId == nil { conversationId = remoteConvId?.uuidString }
            return
        }

        for msg in existing {
            modelContext.delete(msg)
        }

        for msg in remote where msg.role == "user" || msg.role == "assistant" {
            let local = LocalChatMessage(role: msg.role, content: msg.content, sessionType: sessionType)
            local.createdAt = msg.createdAt
            modelContext.insert(local)
        }

        conversationId = remoteConvId?.uuidString
    }

    private func sendInitialMessageIfNeeded() {
        guard let initial = appState.coachInitialMessage,
              !initial.isEmpty else { return }
        appState.coachInitialMessage = nil
        messageText = initial
        sendMessage()
    }

    private var modulePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(moduleService.focusAreas) { module in
                    let locked = !moduleService.canAccess(module, isPremium: subscriptionService.isPremium)
                    Button {
                        if locked {
                            showUpgrade = true
                        } else {
                            appState.coachModule = module
                            Task { await moduleService.setActiveModule(module) }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: module.icon)
                            Text(module.title)
                                .font(.caption.bold())
                            if locked {
                                Image(systemName: "lock.fill")
                                    .font(.caption2)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(appState.coachModule == module ? module.color.opacity(0.2) : Color.white)
                        .foregroundStyle(appState.coachModule == module ? module.color : AppTheme.textSecondary)
                        .clipShape(Capsule())
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
        .background(Color.white.opacity(0.8))
    }

    private var welcomeMessage: some View {
        VStack(spacing: 12) {
            Image(systemName: currentModule.icon)
                .font(.largeTitle)
                .foregroundStyle(currentModule.color)
            Text("Hola, soy Camilia")
                .font(.headline)
            Text(currentModule.welcomeMessage)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
    }

    private var usageBar: some View {
        Group {
            if !subscriptionService.isPremium {
                let used = authService.currentProfile?.dailyClaudeMessages ?? 0
                HStack {
                    Text("Mensajes hoy: \(used)/3 (todos los módulos)")
                        .font(.caption)
                    Spacer()
                    Button("Premium") { showUpgrade = true }
                        .font(.caption.bold())
                }
                .padding(.horizontal)
                .foregroundStyle(AppTheme.textSecondary)
            }
        }
    }

    private func sendMessage() {
        let text = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        if !moduleService.canAccess(currentModule, isPremium: subscriptionService.isPremium) {
            showUpgrade = true
            return
        }

        messageText = ""
        let sessionType = currentModule.sessionType
        let userMsg = LocalChatMessage(role: "user", content: text, sessionType: sessionType)
        modelContext.insert(userMsg)

        ModuleService.shared.trackEvent("coach_message", module: currentModule)

        Task {
            do {
                let response = try await claudeService.sendMessage(
                    text,
                    conversationId: conversationId,
                    sessionType: sessionType
                )
                conversationId = response.conversationId
                let assistantMsg = LocalChatMessage(role: "assistant", content: response.reply, sessionType: sessionType)
                modelContext.insert(assistantMsg)
                await authService.refreshProfile()
            } catch let error as ClaudeError {
                if case .limitReached = error { showUpgrade = true }
                let errorMsg = LocalChatMessage(role: "assistant", content: error.localizedDescription, sessionType: sessionType)
                modelContext.insert(errorMsg)
            } catch {
                let errorMsg = LocalChatMessage(role: "assistant", content: error.localizedDescription, sessionType: sessionType)
                modelContext.insert(errorMsg)
            }
        }
    }
}

struct ChatBubble: View {
    let message: LocalChatMessage

    var isUser: Bool { message.role == "user" }

    var body: some View {
        HStack {
            if isUser { Spacer(minLength: 60) }

            Text(message.content)
                .padding(12)
                .background(isUser ? AppTheme.primary : Color.white)
                .foregroundStyle(isUser ? .white : AppTheme.textPrimary)
                .clipShape(RoundedRectangle(cornerRadius: 16))

            if !isUser { Spacer(minLength: 60) }
        }
    }
}
