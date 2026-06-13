import Foundation
import SwiftUI

@MainActor
final class AppState: ObservableObject {
    @Published var selectedTab: AppTab = .home
    @Published var showSOS = false
    @Published var showRelapseFlow = false
    @Published var contextMode: ContextMode?
    @Published var coachModule: WellnessModule = .sugar
    @Published var showModuleUpgrade = false
    @Published var showTrialOffer = false
    @Published var moduleHub: WellnessModule?
    @Published var showCoach = false
    @Published var coachInitialMessage: String?

    enum AppTab: Int, CaseIterable {
        case home, log, progress, settings

        var title: String {
            switch self {
            case .home: return "Inicio"
            case .log: return "Nutrición"
            case .progress: return "Progreso"
            case .settings: return "Ajustes"
            }
        }

        var icon: String {
            switch self {
            case .home: return "house.fill"
            case .log: return "barcode.viewfinder"
            case .progress: return "chart.line.uptrend.xyaxis"
            case .settings: return "gearshape.fill"
            }
        }
    }

    enum ContextMode: String, CaseIterable, Identifiable {
        case party = "Fiesta"
        case supermarket = "Supermercado"
        case travel = "Viaje"
        case relapse = "Recaída"
        case preGym = "Antes del gym"
        case postGym = "Después del gym"
        case restDay = "Descanso"
        case socialAnxiety = "Ansiedad social"
        case panicMoment = "Momento de pánico"
        case cantSleep = "No puedo dormir"
        case jetLag = "Jet lag"
        case lowMood = "Ánimo bajo"
        case overwhelm = "Abrumado/a"
        case mealPrep = "Meal prep"
        case eatingOut = "Comer fuera"
        case motivationDrop = "Sin motivación"
        case habitLapse = "Fallé el hábito"

        var id: String { rawValue }

        static var sugarModes: [ContextMode] { [.party, .supermarket, .travel, .relapse] }
        static var gymModes: [ContextMode] { [.preGym, .postGym, .restDay] }
        static var glucoseModes: [ContextMode] { [.supermarket, .party, .travel] }
        static var anxietyModes: [ContextMode] { [.socialAnxiety, .panicMoment] }
        static var sleepModes: [ContextMode] { [.cantSleep, .jetLag] }
        static var mentalModes: [ContextMode] { [.lowMood, .overwhelm] }
        static var nutritionModes: [ContextMode] { [.mealPrep, .eatingOut, .supermarket] }
        static var habitsModes: [ContextMode] { [.motivationDrop, .habitLapse] }

        static func modes(for module: WellnessModule) -> [ContextMode] {
            switch module {
            case .sugar: return sugarModes
            case .glucose: return glucoseModes
            case .fitness: return gymModes
            case .anxiety: return anxietyModes
            case .sleep: return sleepModes
            case .mental: return mentalModes
            case .nutrition: return nutritionModes
            case .habits: return habitsModes
            }
        }

        var icon: String {
            switch self {
            case .party: return "party.popper.fill"
            case .supermarket: return "cart.fill"
            case .travel: return "airplane"
            case .relapse: return "heart.fill"
            case .preGym: return "figure.strengthtraining.traditional"
            case .postGym: return "fork.knife"
            case .restDay: return "bed.double.fill"
            case .socialAnxiety: return "person.3.fill"
            case .panicMoment: return "waveform.path.ecg"
            case .cantSleep: return "moon.zzz.fill"
            case .jetLag: return "globe.europe.africa.fill"
            case .lowMood: return "cloud.rain.fill"
            case .overwhelm: return "brain.head.profile"
            case .mealPrep: return "takeoutbag.and.cup.and.straw.fill"
            case .eatingOut: return "fork.knife.circle.fill"
            case .motivationDrop: return "battery.25"
            case .habitLapse: return "arrow.uturn.backward.circle.fill"
            }
        }

        var sessionType: String {
            switch self {
            case .preGym, .postGym, .restDay: return "fitness"
            default: return "coach"
            }
        }

        var prompt: String {
            switch self {
            case .party: return "Estoy en una fiesta o restaurante y me tienta el azúcar."
            case .supermarket: return "Estoy en el supermercado y necesito ayuda para elegir sin azúcar."
            case .travel: return "Estoy de viaje y me cuesta mantenerme sin azúcar."
            case .relapse: return "Tuve una recaída y quiero hablar sin sentir culpa."
            case .preGym: return "Voy al gimnasio y me cuesta motivarme o no sé por dónde empezar hoy."
            case .postGym: return "Acabo de entrenar y quiero optimizar recuperación y comida post-entreno."
            case .restDay: return "Es mi día de descanso del gimnasio y me siento culpable o inquieto por no entrenar."
            case .socialAnxiety: return "Tengo ansiedad en una situación social y necesito calmar el cuerpo ahora."
            case .panicMoment: return "Siento un pico de ansiedad o pánico y necesito una técnica guiada."
            case .cantSleep: return "No puedo dormir y mi mente no para."
            case .jetLag: return "Estoy con jet lag o cambio de horario y no duermo bien."
            case .lowMood: return "Hoy mi ánimo está bajo y necesito un paso pequeño."
            case .overwhelm: return "Me siento abrumado/a y no sé por dónde empezar."
            case .mealPrep: return "Quiero preparar comidas para la semana sin complicarme."
            case .eatingOut: return "Voy a comer fuera y quiero elegir con calma."
            case .motivationDrop: return "Perdí la motivación con mis hábitos y necesito retomar."
            case .habitLapse: return "Fallé un hábito y quiero recuperarme sin culpa."
            }
        }
    }

    func openCoach(module: WellnessModule, initialMessage: String? = nil) {
        coachModule = module
        coachInitialMessage = initialMessage
        showCoach = true
    }
}
