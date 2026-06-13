import Foundation

enum ModuleStaticPlans {
    private static let placeholderUserId = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!

    private static let moduleCodes: [WellnessModule: Int] = [
        .sugar: 1, .glucose: 2, .anxiety: 3, .sleep: 4,
        .mental: 5, .habits: 6, .nutrition: 7, .fitness: 8
    ]

    static func plan(for module: WellnessModule) -> ModulePlanRecord {
        let code = moduleCodes[module] ?? 1
        let pid = planId(code)
        let meta = ModuleSessionCatalog.planMeta(for: module)
        let blueprints = ModuleSessionCatalog.sessions(for: module)
        let sessions = blueprints.enumerated().map { i, blueprint in
            session(
                moduleCode: code,
                index: i + 1,
                planId: pid,
                key: blueprint.key,
                title: blueprint.title,
                day: blueprint.dayNumber,
                minutes: blueprint.minutes,
                payload: blueprint.payload,
                sort: i
            )
        }
        return ModulePlanRecord(
            id: pid,
            userId: placeholderUserId,
            module: module.rawValue,
            title: meta.title,
            goal: meta.goal,
            payload: nil,
            generatedAt: nil,
            moduleSessions: sessions
        )
    }

    // MARK: - Helpers

    private static func uuid(module: Int, session: Int) -> UUID {
        let string = String(
            format: "%08x-0000-4001-8001-%04x%08x",
            0xA1000000 | UInt32(module & 0xFF),
            UInt32(module & 0xFFFF),
            UInt32(session & 0xFFFFFFFF)
        )
        guard let id = UUID(uuidString: string) else {
            preconditionFailure("UUID estático inválido (módulo \(module), sesión \(session))")
        }
        return id
    }

    private static func planId(_ module: Int) -> UUID { uuid(module: module, session: 0) }

    private static func session(
        moduleCode: Int,
        index: Int,
        planId: UUID,
        key: String,
        title: String,
        day: Int?,
        minutes: Int,
        payload: [String: Any],
        sort: Int
    ) -> ModuleSessionRecord {
        ModuleSessionRecord(
            id: uuid(module: moduleCode, session: index),
            planId: planId,
            sessionKey: key,
            title: title,
            dayNumber: day,
            durationMinutes: minutes,
            payload: JSONValue.encodeDict(payload),
            sortOrder: sort
        )
    }
}
