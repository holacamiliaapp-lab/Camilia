import Foundation

enum SOSPhaseKind: Int, CaseIterable {
    case breathing
    case technique
    case decision
    case conversation
    case complete
}

enum SOSTechniqueKind {
    case urgeSurfing
    case grounding54321
    case bodyScan
    case habitAnchor
    case mealPause
    case motivationBoost
    case genericBreathing
}

struct SOSIntervention {
    let technique: SOSTechniqueKind
    let title: String
    let instruction: String
    let durationSeconds: Int?
    let steps: [String]

    static func forModule(_ module: WellnessModule, health: HealthProfile? = nil) -> SOSIntervention {
        let base: SOSIntervention
        switch module {
        case .glucose:
            base = SOSIntervention(
                technique: .mealPause,
                title: "Pausa antes de comer",
                instruction: "10 minutos. Elige con calma, no con impulso.",
                durationSeconds: 600,
                steps: [
                    "Bebe un vaso de agua",
                    "Pregunta: ¿hambre real o impulso?",
                    "Imagina el plato: verdura + proteína + carb de calidad",
                    "Si sigues con hambre, come con calma y sin culpa"
                ]
            )
        case .sugar:
            base = SOSIntervention(
                technique: .urgeSurfing,
                title: "Surf del antojo",
                instruction: "El antojo sube como una ola y baja en 15-20 minutos. Quédate aquí.",
                durationSeconds: 900,
                steps: [
                    "Nombra el antojo en voz alta: \"Siento ganas de azúcar\"",
                    "Respira lento. No luches contra la ola.",
                    "Observa dónde lo sientes en el cuerpo",
                    "Recuerda: pasará. Tú eliges qué hacer"
                ]
            )
        case .anxiety:
            base = SOSIntervention(
                technique: .grounding54321,
                title: "Técnica 5-4-3-2-1",
                instruction: "Trae tu mente al presente con tus sentidos.",
                durationSeconds: nil,
                steps: [
                    "5 cosas que VES",
                    "4 cosas que TOCAS",
                    "3 cosas que OYES",
                    "2 cosas que HUELES",
                    "1 cosa que SABOREAS"
                ]
            )
        case .sleep:
            base = SOSIntervention(
                technique: .bodyScan,
                title: "Escaneo corporal",
                instruction: "Relaja cada parte del cuerpo, de pies a cabeza.",
                durationSeconds: 300,
                steps: [
                    "Cierra los ojos. Inspira 4s, exhala 8s",
                    "Relaja pies y piernas",
                    "Relaja abdomen y espalda",
                    "Relaja hombros, brazos y manos",
                    "Relaja rostro y mandíbula"
                ]
            )
        case .mental:
            base = SOSIntervention(
                technique: .habitAnchor,
                title: "Ancla emocional",
                instruction: "Nombra lo que sientes sin juzgarte.",
                durationSeconds: 120,
                steps: [
                    "Di en voz alta: \"Ahora me siento ___\"",
                    "Coloca la mano en el pecho",
                    "Respira 3 veces lento",
                    "Recuerda: esto es temporal"
                ]
            )
        case .habits:
            base = SOSIntervention(
                technique: .habitAnchor,
                title: "Pausa antes de romper",
                instruction: "Solo 2 minutos. Luego decides.",
                durationSeconds: 120,
                steps: [
                    "Para. No hagas nada 30 segundos",
                    "Pregúntate: ¿qué ganaría mi yo de mañana?",
                    "Haz UNA cosa mínima del hábito (aunque sea 1 min)",
                    "Celebra haber pausado"
                ]
            )
        case .nutrition:
            base = SOSIntervention(
                technique: .mealPause,
                title: "Pausa consciente",
                instruction: "Antes de comer, conecta con tu hambre real.",
                durationSeconds: 180,
                steps: [
                    "Bebe un vaso de agua",
                    "Pregunta: ¿hambre física o emocional?",
                    "Espera 5 minutos antes de decidir",
                    "Si sigues con hambre, elige con calma"
                ]
            )
        case .fitness:
            base = SOSIntervention(
                technique: .motivationBoost,
                title: "Activación mínima",
                instruction: "No necesitas motivación perfecta. Solo empezar.",
                durationSeconds: 300,
                steps: [
                    "Ponte la ropa de entrenar (solo eso)",
                    "Haz 10 sentadillas o 2 min de caminar",
                    "Si quieres parar después, está bien",
                    "Lo importante es no romper la cadena"
                ]
            )
        }

        if health?.hasGlucoseCondition == true {
            let glucoseStep = "Si usas monitor de glucosa, revisa cómo te sientes (sin cambiar medicación por tu cuenta)"
            return SOSIntervention(
                technique: base.technique,
                title: base.title,
                instruction: base.instruction,
                durationSeconds: base.durationSeconds,
                steps: [glucoseStep] + base.steps
            )
        }

        return base
    }
}

struct Breathing478Step: Identifiable {
    let id = UUID()
    let label: String
    let duration: TimeInterval
}

extension Breathing478Step {
    static let cycle: [Breathing478Step] = [
        Breathing478Step(label: "Inhala", duration: 4),
        Breathing478Step(label: "Aguanta", duration: 7),
        Breathing478Step(label: "Exhala", duration: 8)
    ]
}
