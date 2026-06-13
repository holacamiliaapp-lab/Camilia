import SwiftUI

enum AppFeature: String, CaseIterable, Identifiable {
    case coach
    case sos
    case nutrition
    case progress
    case habits
    case health
    case fitness

    var id: String { rawValue }

    var title: String {
        switch self {
        case .coach: return "Coach IA"
        case .sos: return "Modo SOS"
        case .nutrition: return "Nutrición"
        case .progress: return "Progreso"
        case .habits: return "Hábitos"
        case .health: return "Apple Health"
        case .fitness: return "Gimnasio"
        }
    }

    var subtitle: String {
        switch self {
        case .coach: return "Chat personalizado por área"
        case .sos: return "Ayuda inmediata en crisis"
        case .nutrition: return "Escaneo OCR y registro"
        case .progress: return "Rachas y claridad"
        case .habits: return "Micro-hábitos diarios"
        case .health: return "Sincroniza tu actividad"
        case .fitness: return "Coach y entrenos del día"
        }
    }

    var icon: String {
        switch self {
        case .coach: return "bubble.left.and.bubble.right.fill"
        case .sos: return "exclamationmark.triangle.fill"
        case .nutrition: return "barcode.viewfinder"
        case .progress: return "chart.line.uptrend.xyaxis"
        case .habits: return "checkmark.circle.fill"
        case .health: return "heart.fill"
        case .fitness: return "dumbbell.fill"
        }
    }

    var color: Color {
        switch self {
        case .coach: return AppTheme.primary
        case .sos: return AppTheme.sosRed
        case .nutrition: return WellnessModule.nutrition.color
        case .progress: return AppTheme.accent
        case .habits: return WellnessModule.habits.color
        case .health: return Color.red.opacity(0.85)
        case .fitness: return WellnessModule.fitness.color
        }
    }

    @MainActor
    func perform(in appState: AppState) {
        switch self {
        case .coach:
            appState.openCoach(module: ModuleService.shared.activeModule)
        case .sos:
            appState.showSOS = true
        case .nutrition:
            appState.selectedTab = .log
        case .progress, .habits, .health:
            appState.selectedTab = .progress
        case .fitness:
            appState.openCoach(module: .fitness)
        }
    }
}

enum ModuleCardState {
    case active
    case inPlan
    case locked
    case discover

    var badgeLabel: String? {
        switch self {
        case .active: return nil
        case .inPlan: return nil
        case .locked: return "Premium"
        case .discover: return "Explorar"
        }
    }

    static func resolve(
        module: WellnessModule,
        focusAreas: [WellnessModule],
        activeModule: WellnessModule,
        isPremium: Bool
    ) -> ModuleCardState {
        if activeModule == module { return .active }
        if !focusAreas.contains(module) { return .discover }
        let accessible = isPremium || module == activeModule || module == .sugar
        if !accessible { return .locked }
        return .inPlan
    }
}
