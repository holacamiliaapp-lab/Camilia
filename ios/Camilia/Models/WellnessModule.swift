import Foundation
import SwiftUI

enum WellnessModule: String, CaseIterable, Codable, Identifiable {
    case sugar
    case glucose
    case anxiety
    case sleep
    case mental
    case habits
    case nutrition
    case fitness

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sugar: return "Azúcar"
        case .glucose: return "Glucosa"
        case .anxiety: return "Ansiedad"
        case .sleep: return "Sueño"
        case .mental: return "Salud mental"
        case .habits: return "Hábitos"
        case .nutrition: return "Nutrición"
        case .fitness: return "Gimnasio"
        }
    }

    var subtitle: String {
        switch self {
        case .sugar: return "Antojos y detox"
        case .glucose: return "Glucosa y energía"
        case .anxiety: return "Calma y grounding"
        case .sleep: return "Descanso reparador"
        case .mental: return "Autoestima y ánimo"
        case .habits: return "Rutinas y constancia"
        case .nutrition: return "Comer mejor"
        case .fitness: return "Fuerza y constancia"
        }
    }

    var icon: String {
        switch self {
        case .sugar: return "leaf.fill"
        case .glucose: return "drop.fill"
        case .anxiety: return "wind"
        case .sleep: return "moon.zzz.fill"
        case .mental: return "heart.text.square.fill"
        case .habits: return "checkmark.circle.fill"
        case .nutrition: return "carrot.fill"
        case .fitness: return "dumbbell.fill"
        }
    }

    var color: Color {
        switch self {
        case .sugar: return AppTheme.primary
        case .glucose: return Color(red: 0.55, green: 0.35, blue: 0.85)
        case .anxiety: return Color(red: 0.45, green: 0.55, blue: 0.95)
        case .sleep: return Color(red: 0.35, green: 0.35, blue: 0.65)
        case .mental: return Color(red: 0.85, green: 0.45, blue: 0.55)
        case .habits: return Color(red: 0.30, green: 0.65, blue: 0.45)
        case .nutrition: return Color(red: 0.90, green: 0.55, blue: 0.25)
        case .fitness: return Color(red: 0.95, green: 0.35, blue: 0.20)
        }
    }

    var sessionType: String {
        switch self {
        case .sugar: return "coach"
        case .glucose: return "glucose"
        case .anxiety: return "anxiety"
        case .sleep: return "sleep"
        case .mental: return "mental"
        case .habits: return "habits"
        case .nutrition: return "nutrition"
        case .fitness: return "fitness"
        }
    }

    var welcomeMessage: String {
        switch self {
        case .sugar:
            return "Cuéntame cómo te sientes, qué antojos tienes, o cómo fue tu día con el azúcar."
        case .glucose:
            return "Hablemos de tus comidas, energía y cómo te sientes con la glucosa. Sin juicios."
        case .anxiety:
            return "Estoy aquí para ayudarte cuando sientas ansiedad o estrés. Respiremos juntos."
        case .sleep:
            return "Hablemos de tu sueño: qué te cuesta dormir, tu rutina nocturna o cómo descansaste."
        case .mental:
            return "Este es un espacio seguro para hablar de cómo te sientes emocionalmente, sin juicios."
        case .habits:
            return "Trabajemos en pequeños hábitos que puedas mantener. Un paso a la vez."
        case .nutrition:
            return "Pregúntame sobre alimentación, etiquetas, o cómo comer mejor en tu día a día."
        case .fitness:
            return "Hablemos de tu entrenamiento: rutina, motivación, recuperación o nutrición alrededor del gimnasio."
        }
    }

    var dailyTip: String {
        switch self {
        case .sugar: return "El antojo de azúcar suele durar 15-20 minutos. Si esperas, casi siempre pasa."
        case .glucose: return "Proteína + fibra en cada comida ayuda a estabilizar la glucosa."
        case .anxiety: return "La técnica 5-4-3-2-1 (sentidos) puede reducir ansiedad en menos de 2 minutos."
        case .sleep: return "Evita pantallas 30 min antes de dormir. Tu melatonina te lo agradecerá."
        case .mental: return "Nombrar la emoción en voz alta reduce su intensidad. Pruébalo ahora."
        case .habits: return "Un hábito nuevo debe ser tan fácil que sea casi imposible fallar."
        case .nutrition: return "La mitad del plato en verduras es la regla más simple para comer mejor."
        case .fitness: return "La proteína post-entreno acelera recuperación. Apunta a 20-30g en la hora siguiente."
        }
    }

    var sosLabel: String {
        switch self {
        case .sugar: return "TENGO ANTOJO AHORA"
        case .glucose: return "VOY A COMER MAL"
        case .anxiety: return "ME SIENTO ANSIOSO/A"
        case .sleep: return "NO PUEDO DORMIR"
        case .mental: return "ME SIENTO MAL AHORA"
        case .habits: return "VOY A ROMPER MI HÁBITO"
        case .nutrition: return "VOY A COMER MAL"
        case .fitness: return "NO QUIERO ENTRENAR"
        }
    }

    var sosOpener: String {
        switch self {
        case .sugar: return "Tengo un antojo fuerte de azúcar ahora mismo."
        case .glucose: return "Estoy a punto de comer algo que me hará sentir mal con la glucosa."
        case .anxiety: return "Me siento muy ansioso/a y necesito ayuda ahora mismo."
        case .sleep: return "No puedo dormir y mi mente no para."
        case .mental: return "Me siento muy mal emocionalmente y necesito apoyo ahora."
        case .habits: return "Estoy a punto de romper un hábito que me importa."
        case .nutrition: return "Estoy a punto de comer algo que no va con mis objetivos."
        case .fitness: return "No tengo ganas de entrenar y estoy a punto de saltármelo."
        }
    }

    var sosSuccessCopy: String {
        switch self {
        case .sugar: return "Superaste este antojo. Tu cerebro está reaprendiendo."
        case .glucose: return "Elegiste con calma. Cada decisión consciente suma."
        case .anxiety: return "Superaste este momento de ansiedad. Respiraste y elegiste cuidarte."
        case .sleep: return "Diste un paso hacia el descanso. Tu cuerpo agradece la calma."
        case .mental: return "Superaste este momento difícil. Nombrar lo que sientes ayuda."
        case .habits: return "Mantuviste tu compromiso. Los pequeños momentos construyen grandes cambios."
        case .nutrition: return "Elegiste conscientemente. Eso es progreso real."
        case .fitness: return "Superaste la resistencia. La constancia gana a la motivación."
        }
    }

    var sosLiveActivityMessage: String {
        switch self {
        case .sugar: return "Respira... el antojo pasará"
        case .glucose: return "Respira... elige con calma"
        case .anxiety: return "Respira... estás a salvo"
        case .sleep: return "Respira... tu cuerpo puede descansar"
        case .mental: return "Respira... esto también pasará"
        case .habits: return "Respira... un paso a la vez"
        case .nutrition: return "Respira... elige con calma"
        case .fitness: return "Respira... el movimiento puede esperar"
        }
    }

    static var onboardingSelectable: [WellnessModule] {
        [.glucose, .fitness, .anxiety, .sleep, .mental, .habits, .nutrition]
    }

    static var catalogOrder: [WellnessModule] {
        [.sugar, .glucose, .fitness, .anxiety, .sleep, .mental, .habits, .nutrition]
    }

    static var gymHabits: [String] {
        [
            "Entrenar o moverte al menos 20 minutos",
            "Proteína en la comida post-entreno",
            "Beber 500 ml extra de agua en día de gimnasio",
            "Estirar 5 minutos después de entrenar"
        ]
    }

    var usesSugarFingerprint: Bool {
        self == .sugar
    }
}

struct UserModule: Codable, Identifiable {
    let userId: UUID
    let module: String
    var isActive: Bool
    var currentStreak: Int
    var longestStreak: Int
    var lastCheckIn: Date?

    var id: String { module }

    var wellnessModule: WellnessModule? {
        WellnessModule(rawValue: module)
    }

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case module
        case isActive = "is_active"
        case currentStreak = "current_streak"
        case longestStreak = "longest_streak"
        case lastCheckIn = "last_check_in"
    }
}
