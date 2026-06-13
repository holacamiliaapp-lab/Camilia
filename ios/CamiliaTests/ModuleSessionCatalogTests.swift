import XCTest
@testable import Camilia

final class ModuleSessionCatalogTests: XCTestCase {

    private let expectedCounts: [WellnessModule: Int] = [
        .sugar: 7, .glucose: 7, .anxiety: 6, .sleep: 7,
        .mental: 7, .habits: 14, .nutrition: 7, .fitness: 4
    ]

    func testSessionCountsPerModule() {
        for (module, expected) in expectedCounts {
            let count = ModuleSessionCatalog.sessions(for: module).count
            XCTAssertEqual(count, expected, "Módulo \(module.rawValue) debería tener \(expected) sesiones")
        }
    }

    func testStaticPlanUUIDsAreValid() {
        for module in WellnessModule.allCases {
            let plan = ModuleStaticPlans.plan(for: module)
            XCTAssertNotNil(UUID(uuidString: plan.id.uuidString))
            for session in plan.moduleSessions ?? [] {
                XCTAssertNotNil(UUID(uuidString: session.id.uuidString))
                XCTAssertEqual(session.planId, plan.id)
            }
        }
    }

    func testPayloadsAreUniqueWithinModule() {
        for module in WellnessModule.allCases {
            let sessions = ModuleStaticPlans.plan(for: module).moduleSessions ?? []
            let hashes = sessions.map { $0.payload }
            let unique = Set(hashes)
            XCTAssertEqual(unique.count, hashes.count, "Payloads duplicados en \(module.rawValue)")
        }
    }

    func testSmokeContentNotEmpty() {
        for module in WellnessModule.allCases {
            let sessions = ModuleStaticPlans.plan(for: module).moduleSessions ?? []
            for session in sessions {
                switch module {
                case .sugar, .glucose, .habits:
                    XCTAssertFalse(session.microHabits.isEmpty, "\(session.title) sin checklist")
                case .anxiety, .sleep:
                    XCTAssertFalse(session.guidedSteps.isEmpty, "\(session.title) sin pasos guiados")
                case .nutrition:
                    XCTAssertFalse(session.meals.isEmpty, "\(session.title) sin comidas")
                case .fitness:
                    XCTAssertFalse(session.fitnessExercises.isEmpty, "\(session.title) sin ejercicios")
                case .mental:
                    let hasJournal = !session.journalPrompts.isEmpty
                    let hasCBT = session.cbtExercise != nil
                    XCTAssertTrue(hasJournal || hasCBT, "\(session.title) sin contenido mental")
                }
            }
        }
    }

    func testGlucosePostMealWalkHasMinutes() {
        let sessions = ModuleSessionCatalog.sessions(for: .glucose)
        for blueprint in sessions {
            guard let walk = blueprint.payload["post_meal_walk"] as? [String: Any] else {
                XCTFail("Sesión \(blueprint.title) sin post_meal_walk")
                continue
            }
            XCTAssertNotNil(walk["minutes"], "\(blueprint.title) sin minutes")
            XCTAssertNotNil(walk["tip"], "\(blueprint.title) sin tip")
        }
    }
}
