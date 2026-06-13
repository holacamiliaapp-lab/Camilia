import Foundation

@MainActor
final class ModuleContentService: ObservableObject {
    static let shared = ModuleContentService()

    @Published var plans: [String: ModulePlanRecord] = [:]
    @Published var sessionLogsByModule: [String: [SessionLogRecord]] = [:]
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published private(set) var staticFallbackModules: Set<String> = []

    private var localCompletedSessionIds: Set<UUID> = []
    private var localProgressBySession: [UUID: [String: String]] = [:]

    private init() {
        loadLocalCompletions()
        loadLocalProgress()
        for module in WellnessModule.allCases {
            applyStaticPlan(module)
        }
    }

    func savedProgress(for sessionId: UUID) -> [String: String] {
        if let local = localProgressBySession[sessionId] { return local }
        for logs in sessionLogsByModule.values {
            if let log = logs.first(where: { $0.sessionId == sessionId }),
               case .object(let dict) = log.progress {
                return dict.compactMapValues { value in
                    if case .string(let s) = value { return s }
                    return nil
                }
            }
        }
        return [:]
    }

    func isStaticFallback(_ module: WellnessModule) -> Bool {
        staticFallbackModules.contains(module.rawValue)
    }

    func staticPlan(for module: WellnessModule) -> ModulePlanRecord {
        ModuleStaticPlans.plan(for: module)
    }

    func ensurePlanLoaded(module: WellnessModule) async {
        if plan(for: module) != nil { return }
        await loadPlan(module: module)
    }

    private func loadLocalCompletions() {
        guard let data = UserDefaults.standard.data(forKey: "static_session_completions"),
              let ids = try? JSONDecoder().decode([String].self, from: data) else { return }
        localCompletedSessionIds = Set(ids.compactMap { UUID(uuidString: $0) })
    }

    private func saveLocalCompletions() {
        let ids = localCompletedSessionIds.map(\.uuidString)
        if let data = try? JSONEncoder().encode(ids) {
            UserDefaults.standard.set(data, forKey: "static_session_completions")
        }
    }

    private func loadLocalProgress() {
        guard let data = UserDefaults.standard.data(forKey: "static_session_progress"),
              let raw = try? JSONDecoder().decode([String: [String: String]].self, from: data) else { return }
        localProgressBySession = Dictionary(uniqueKeysWithValues: raw.compactMap { key, value in
            guard let id = UUID(uuidString: key) else { return nil }
            return (id, value)
        })
    }

    private func saveLocalProgress() {
        let raw = Dictionary(uniqueKeysWithValues: localProgressBySession.map { ($0.key.uuidString, $0.value) })
        if let data = try? JSONEncoder().encode(raw) {
            UserDefaults.standard.set(data, forKey: "static_session_progress")
        }
    }

    private func applyStaticPlan(_ module: WellnessModule) {
        let staticPlan = ModuleStaticPlans.plan(for: module)
        plans[module.rawValue] = staticPlan
        staticFallbackModules.insert(module.rawValue)
    }

    func plan(for module: WellnessModule) -> ModulePlanRecord? {
        plans[module.rawValue]
    }

    func sessions(for module: WellnessModule) -> [ModuleSessionRecord] {
        plan(for: module)?.moduleSessions?.sorted { $0.sortOrder < $1.sortOrder } ?? []
    }

    func completedSessionIds(for module: WellnessModule) -> Set<UUID> {
        let logs = sessionLogsByModule[module.rawValue] ?? []
        var ids = Set(logs.compactMap { log in
            log.completedAt != nil ? log.sessionId : nil
        })
        if isStaticFallback(module) {
            let sessionIds = Set(sessions(for: module).map(\.id))
            ids.formUnion(localCompletedSessionIds.intersection(sessionIds))
        }
        return ids
    }

    func isSessionCompleted(_ sessionId: UUID, module: WellnessModule) -> Bool {
        completedSessionIds(for: module).contains(sessionId)
    }

    func progress(for module: WellnessModule) -> ModulePlanProgress {
        let total = sessions(for: module).count
        let completed = completedSessionIds(for: module).count
        return ModulePlanProgress(completed: completed, total: total)
    }

    func todaySession(for module: WellnessModule) -> ModuleSessionRecord? {
        let all = sessions(for: module)
        guard !all.isEmpty else { return nil }
        let completed = completedSessionIds(for: module)
        return all.first { !completed.contains($0.id) }
    }

    func allSessionsCompleted(for module: WellnessModule) -> Bool {
        progress(for: module).allCompleted
    }

    func loadPlan(module: WellnessModule) async {
        if plans[module.rawValue] == nil {
            applyStaticPlan(module)
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        guard AuthService.shared.currentProfile?.id != nil else {
            return
        }

        do {
            let rows: [ModulePlanRecord] = try await AuthService.shared.client
                .from("module_plans")
                .select("*, module_sessions(*)")
                .eq("user_id", value: AuthService.shared.currentProfile!.id.uuidString)
                .eq("module", value: module.rawValue)
                .execute()
                .value

            if let plan = rows.first {
                plans[module.rawValue] = plan
                staticFallbackModules.remove(module.rawValue)
            } else {
                applyStaticPlan(module)
            }
            await loadSessionLogs(module: module)
        } catch {
            errorMessage = error.localizedDescription
            applyStaticPlan(module)
        }
    }

    func loadSessionLogs(module: WellnessModule) async {
        guard let userId = AuthService.shared.currentProfile?.id else { return }
        let sessionIds = Set(sessions(for: module).map(\.id))
        guard !sessionIds.isEmpty else {
            sessionLogsByModule[module.rawValue] = []
            return
        }

        do {
            let logs: [SessionLogRecord] = try await AuthService.shared.client
                .from("session_logs")
                .select()
                .eq("user_id", value: userId.uuidString)
                .order("created_at", ascending: false)
                .execute()
                .value

            sessionLogsByModule[module.rawValue] = logs.filter { sessionIds.contains($0.sessionId) }
        } catch {
            sessionLogsByModule[module.rawValue] = []
        }
    }

    func generatePlan(
        module: WellnessModule,
        regenerate: Bool = false,
        preferences: [String: String] = [:]
    ) async throws -> ModulePlanRecord {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        guard let token = await AuthService.shared.accessToken else {
            throw ModuleContentError.notAuthenticated
        }

        var request = URLRequest(url: SupabaseConfig.functionsURL.appendingPathComponent("generate-module-content"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body = GenerateModuleContentRequest(
            module: module.rawValue,
            regenerate: regenerate,
            preferences: preferences
        )
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw ModuleContentError.invalidResponse
        }

        if http.statusCode == 403 { throw ModuleContentError.premiumRequired }
        if http.statusCode == 429 { throw ModuleContentError.regenerateLimit }

        if http.statusCode != 200 {
            if let err = try? JSONDecoder().decode([String: String].self, from: data),
               let msg = err["error"] {
                throw ModuleContentError.apiError(msg)
            }
            throw ModuleContentError.apiError("Error generando plan")
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let result = try decoder.decode(ModulePlanResponse.self, from: data)
        plans[module.rawValue] = result.plan
        staticFallbackModules.remove(module.rawValue)
        sessionLogsByModule[module.rawValue] = []
        return result.plan
    }

    func logSessionProgress(
        sessionId: UUID,
        module: WellnessModule,
        progress: [String: String],
        completed: Bool
    ) async {
        guard let userId = AuthService.shared.currentProfile?.id else { return }

        struct LogInsert: Encodable {
            let user_id: String
            let session_id: String
            let progress: [String: String]
            let completed_at: String?
        }

        let row = LogInsert(
            user_id: userId.uuidString,
            session_id: sessionId.uuidString,
            progress: progress,
            completed_at: completed ? ISO8601DateFormatter().string(from: Date()) : nil
        )

        if isStaticFallback(module) {
            localProgressBySession[sessionId] = progress
            saveLocalProgress()
            if completed {
                localCompletedSessionIds.insert(sessionId)
                saveLocalCompletions()
            }
        } else {
            _ = try? await AuthService.shared.client
                .from("session_logs")
                .insert(row)
                .execute()
            await loadSessionLogs(module: module)
        }

        if completed {
            await ProgressService.shared.recordCheckIn(module: module, source: "session")
            objectWillChange.send()
        }
    }
}

enum ModuleContentError: LocalizedError {
    case notAuthenticated
    case invalidResponse
    case premiumRequired
    case regenerateLimit
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .notAuthenticated: return "Debes iniciar sesión"
        case .invalidResponse: return "Respuesta inválida"
        case .premiumRequired: return "Premium requerido para este módulo"
        case .regenerateLimit: return "Solo puedes regenerar 1 vez por semana"
        case .apiError(let msg): return msg
        }
    }
}
