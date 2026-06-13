import Foundation

enum CamiliaNudgeAction {
    case startSession(ModuleSessionRecord, WellnessModule)
    case openCoach(WellnessModule, String?)
    case openModule(WellnessModule)
}

struct CamiliaNudge: Identifiable {
    let id: String
    let message: String
    let actionLabel: String
    let module: WellnessModule
    let action: CamiliaNudgeAction
}

@MainActor
final class CamiliaNudgeService: ObservableObject {
    static let shared = CamiliaNudgeService()

    @Published private(set) var currentNudge: CamiliaNudge?

    private init() {}

    func refresh() async {
        await DailyProtocolService.shared.loadSugarProfile()
        await HealthKitService.shared.fetchTodayData()
        await ModuleContentService.shared.ensurePlanLoaded(module: ModuleService.shared.activeModule)
        await DuoService.shared.loadStatus()

        let module = ModuleService.shared.activeModule
        let candidates = buildCandidates(for: module)
        currentNudge = candidates.first
    }

    private func buildCandidates(for module: WellnessModule) -> [CamiliaNudge] {
        var results: [CamiliaNudge] = []

        // Ánimo del compañero de dúo: siempre primero, es de una persona real
        if let duoNudge = DuoService.shared.pendingNudges.first {
            let partnerName = DuoService.shared.partner?.displayName ?? "Tu compañero/a de dúo"
            results.append(CamiliaNudge(
                id: "duo_\(duoNudge.id.uuidString)",
                message: "\(partnerName) te envía ánimo: «\(duoNudge.message)»",
                actionLabel: "Ver mi dúo",
                module: module,
                action: .openModule(module)
            ))
            Task { await DuoService.shared.markNudgesSeen() }
        }

        if isCriticalHour(for: module) {
            results.append(CamiliaNudge(
                id: "critical_hour",
                message: "Es tu hora crítica. Un paso pequeño ahora puede marcar la diferencia.",
                actionLabel: "Técnica rápida",
                module: module == .sugar ? .anxiety : module,
                action: .openCoach(module, "Necesito ayuda en mi hora crítica de hoy.")
            ))
        }

        if DeviceSourceService.shared.cgmDisconnectedOver48h {
            results.append(CamiliaNudge(
                id: "cgm_stale",
                message: "Tu CGM no ha enviado datos en 48h. Revisa la conexión con Apple Health.",
                actionLabel: "Conectar CGM",
                module: .glucose,
                action: .openModule(.glucose)
            ))
        }

        if let sleep = HealthKitService.shared.sleepHours, sleep < 6 {
            let wearable = DeviceSourceService.shared.detectedSources
                .first { $0.isConnected && ($0.sourceKey == HealthDeviceKey.whoop.rawValue || $0.sourceKey == HealthDeviceKey.oura.rawValue) }?
                .displayName ?? "tu wearable"
            results.append(CamiliaNudge(
                id: "poor_sleep",
                message: "Dormiste \(String(format: "%.1f", sleep))h (\(wearable)). Una rutina corta de sueño puede ayudarte hoy.",
                actionLabel: "Rutina de sueño",
                module: .sleep,
                action: sessionAction(for: .sleep) ?? .openModule(.sleep)
            ))
        }

        if !DailyProtocolService.shared.sessionCompletedToday,
           let session = ModuleContentService.shared.todaySession(for: module) {
            results.append(CamiliaNudge(
                id: "pending_session",
                message: "Tu sesión de hoy te espera: \(session.title)",
                actionLabel: module == .fitness ? "Empezar entreno" : "Empezar sesión",
                module: module,
                action: .startSession(session, module)
            ))
        }

        if let hrv = HealthKitService.shared.hrvAverage, hrv < 35 {
            results.append(CamiliaNudge(
                id: "low_hrv",
                message: "Tu cuerpo podría estar bajo estrés. 5 minutos de calma pueden ayudar.",
                actionLabel: "Ejercicio de ansiedad",
                module: .anxiety,
                action: sessionAction(for: .anxiety) ?? .openCoach(.anxiety, "Me siento tenso/a y necesito calmarme.")
            ))
        }

        if let replan = RelapseReplanService.shared.todayMessage {
            results.append(CamiliaNudge(
                id: "relapse_replan",
                message: replan,
                actionLabel: "Ver mi plan de hoy",
                module: .sugar,
                action: .openModule(.sugar)
            ))
        }

        return results
    }

    private func sessionAction(for module: WellnessModule) -> CamiliaNudgeAction? {
        guard let session = ModuleContentService.shared.todaySession(for: module) else { return nil }
        return .startSession(session, module)
    }

    private func isCriticalHour(for module: WellnessModule) -> Bool {
        let hours = ModuleProfileService.shared.criticalHours(for: module)
        let sugarHours = DailyProtocolService.shared.sugarProfile?.personalizedProtocol.criticalHours ?? []
        let all = hours + sugarHours
        guard !all.isEmpty else { return false }

        let currentHour = Calendar.current.component(.hour, from: Date())
        return all.contains { parseHour(from: $0) == currentHour }
    }

    private func parseHour(from text: String) -> Int? {
        let lower = text.lowercased()
        if let match = lower.range(of: #"\d{1,2}"#, options: .regularExpression) {
            let num = Int(lower[match]) ?? 0
            if lower.contains("pm") || lower.contains("tarde"), num < 12 { return num + 12 }
            if lower.contains("am") || lower.contains("mañana"), num == 12 { return 0 }
            return num
        }
        switch lower {
        case let s where s.contains("mañana"): return 9
        case let s where s.contains("mediodía") || s.contains("mediodia"): return 13
        case let s where s.contains("tarde"): return 17
        case let s where s.contains("noche"): return 21
        default: return nil
        }
    }
}
