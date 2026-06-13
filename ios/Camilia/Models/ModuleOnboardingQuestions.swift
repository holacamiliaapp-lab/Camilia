import Foundation

enum ModuleOnboardingQuestions {
    struct Question {
        let keyPath: WritableKeyPath<OnboardingAnswers, String>
        let question: String
        let options: [String]
    }

    static let sugarQuestions: [Question] = [
        Question(keyPath: \.dailySugarEstimate, question: "¿Cuánta azúcar crees que consumes al día?", options: ["Poca (1-2 cucharaditas)", "Moderada (3-5)", "Mucha (6+)", "No lo sé"]),
        Question(keyPath: \.mainTrigger, question: "¿Cuándo te entran más ganas de azúcar?", options: ["Estrés o ansiedad", "Aburrimiento", "Después de comer", "Por la noche", "En situaciones sociales"]),
        Question(keyPath: \.previousAttempts, question: "¿Has intentado dejar el azúcar antes?", options: ["Nunca", "1-2 veces", "Varias veces", "Muchas veces sin éxito"]),
        Question(keyPath: \.emotionalEating, question: "¿Comes azúcar para sentirte mejor emocionalmente?", options: ["Nunca", "A veces", "Frecuentemente", "Casi siempre"]),
        Question(keyPath: \.criticalTime, question: "¿A qué hora te cuesta más resistir?", options: ["Mañana", "Tarde (3-6pm)", "Noche", "Todo el día"]),
        Question(keyPath: \.hiddenSugarAwareness, question: "¿Sabes identificar azúcar oculta en productos?", options: ["Sí, bastante bien", "Algo", "Poco", "Para nada"]),
        Question(keyPath: \.motivation, question: "¿Por qué quieres dejar el azúcar?", options: ["Más energía", "Perder peso", "Salud general", "Controlar antojos", "Todo lo anterior"]),
        Question(keyPath: \.supportStyle, question: "¿Cómo prefieres que te hable tu coach?", options: ["Compasivo y cálido", "Directo y práctico", "Con humor ligero"])
    ]

    static let glucoseQuestions: [Question] = [
        Question(keyPath: \.mainTrigger, question: "¿Qué te cuesta más con la glucosa?", options: ["Picos después de comer", "Antojos de azúcar", "Saber qué comer", "Constancia con el plan", "Estrés y comida emocional"]),
        Question(keyPath: \.dailySugarEstimate, question: "¿Cómo monitoreas tu glucosa?", options: ["Sensor continuo (CGM)", "Tiras reactivas", "Análisis médicos periódicos", "No lo monitoreo aún"]),
        Question(keyPath: \.criticalTime, question: "¿Cuándo notas más variación?", options: ["Mañana en ayunas", "Después de comidas", "Por la noche", "Varía mucho"]),
        Question(keyPath: \.motivation, question: "¿Qué quieres lograr?", options: ["Más energía estable", "Menos antojos", "Comer con más confianza", "Mejor relación con la comida"]),
        Question(keyPath: \.supportStyle, question: "¿Cómo prefieres que te hable Camilia?", options: ["Compasivo y cálido", "Directo y práctico", "Con humor ligero"])
    ]

    static let anxietyQuestions: [Question] = [
        Question(keyPath: \.mainTrigger, question: "¿Cuándo sientes más ansiedad?", options: ["Por la mañana", "En el trabajo", "Por la noche", "En situaciones sociales", "Sin motivo claro"]),
        Question(keyPath: \.emotionalEating, question: "¿Qué suele ayudarte (aunque sea poco)?", options: ["Hablar con alguien", "Caminar", "Respirar", "Distraerme", "Nada por ahora"]),
        Question(keyPath: \.criticalTime, question: "¿Cuánto dura tu ansiedad típica?", options: ["Minutos", "1-2 horas", "Todo el día", "Varía mucho"]),
        Question(keyPath: \.motivation, question: "¿Qué quieres lograr?", options: ["Calmarme más rápido", "Menos ataques de ansiedad", "Dormir mejor", "Más control"]),
        Question(keyPath: \.supportStyle, question: "¿Cómo prefieres que te hable Camilia?", options: ["Compasivo y cálido", "Directo y práctico", "Con humor ligero"])
    ]

    static let sleepQuestions: [Question] = [
        Question(keyPath: \.mainTrigger, question: "¿Qué te cuesta más para dormir?", options: ["Conciliar el sueño", "Despertarme a mitad de noche", "Madrugar sin descansar", "Pantallas antes de dormir", "Pensamientos rumiantes"]),
        Question(keyPath: \.criticalTime, question: "¿A qué hora sueles acostarte?", options: ["Antes de 22h", "22h-00h", "Después de medianoche", "Muy irregular"]),
        Question(keyPath: \.emotionalEating, question: "¿Cuántas horas duermes en promedio?", options: ["Menos de 6h", "6-7h", "7-8h", "Más de 8h"]),
        Question(keyPath: \.motivation, question: "¿Qué mejoraría tu vida si durmieras mejor?", options: ["Más energía", "Menos ansiedad", "Mejor ánimo", "Más productividad"]),
        Question(keyPath: \.supportStyle, question: "¿Cómo prefieres que te hable Camilia?", options: ["Compasivo y cálido", "Directo y práctico", "Con humor ligero"])
    ]

    static let mentalQuestions: [Question] = [
        Question(keyPath: \.mainTrigger, question: "¿Cómo describirías tu ánimo últimamente?", options: ["Bastante bien", "Altibajos", "Bajo con frecuencia", "Muy difícil"]),
        Question(keyPath: \.emotionalEating, question: "¿Tienes con quién hablar cuando lo necesitas?", options: ["Sí, varias personas", "Una persona de confianza", "A veces", "Me cuesta pedir ayuda"]),
        Question(keyPath: \.criticalTime, question: "¿Cuándo te sientes peor?", options: ["Mañanas", "Tardes", "Noches", "Sin patrón claro"]),
        Question(keyPath: \.motivation, question: "¿Qué te gustaría trabajar?", options: ["Autoestima", "Manejar emociones", "Menos autocrítica", "Más calma interior"]),
        Question(keyPath: \.supportStyle, question: "¿Cómo prefieres que te hable Camilia?", options: ["Compasivo y cálido", "Directo y práctico", "Con humor ligero"])
    ]

    static let habitsQuestions: [Question] = [
        Question(keyPath: \.motivation, question: "¿Qué hábito quieres construir primero?", options: ["Moverme más", "Dormir mejor", "Comer mejor", "Menos pantallas", "Rutina matutina"]),
        Question(keyPath: \.criticalTime, question: "¿Cuándo te cuesta más mantener hábitos?", options: ["Mañana", "Tarde", "Noche", "Fines de semana"]),
        Question(keyPath: \.mainTrigger, question: "¿Qué suele romper tu constancia?", options: ["Falta de tiempo", "Cansancio", "Estrés", "Olvido", "Falta de motivación"]),
        Question(keyPath: \.previousAttempts, question: "¿Has intentado crear este hábito antes?", options: ["Primera vez", "1-2 veces", "Varias veces", "Muchas sin éxito"]),
        Question(keyPath: \.supportStyle, question: "¿Cómo prefieres que te hable Camilia?", options: ["Compasivo y cálido", "Directo y práctico", "Con humor ligero"])
    ]

    static let nutritionQuestions: [Question] = [
        Question(keyPath: \.motivation, question: "¿Cuál es tu objetivo principal?", options: ["Más energía", "Perder peso", "Salud general", "Controlar antojos", "Comer más variado"]),
        Question(keyPath: \.mainTrigger, question: "¿Dónde comes más a menudo?", options: ["Cocino en casa", "Mezcla casa/fuera", "Mayormente fuera", "Mucho delivery"]),
        Question(keyPath: \.emotionalEating, question: "¿Tienes restricciones alimentarias?", options: ["Ninguna", "Sin gluten", "Bajo en sodio", "Bajo en azúcar", "Varias"]),
        Question(keyPath: \.hiddenSugarAwareness, question: "¿Lees etiquetas al comprar?", options: ["Siempre", "A veces", "Rara vez", "Nunca"]),
        Question(keyPath: \.supportStyle, question: "¿Cómo prefieres que te hable Camilia?", options: ["Compasivo y cálido", "Directo y práctico", "Con humor ligero"])
    ]

    static let fitnessQuestions: [Question] = [
        Question(keyPath: \.previousAttempts, question: "¿Cuál es tu experiencia entrenando?", options: ["Principiante", "Intermedio", "Avanzado", "Retomando después de pausa"]),
        Question(keyPath: \.criticalTime, question: "¿Con qué frecuencia quieres entrenar?", options: ["2 días/semana", "3 días/semana", "4-5 días/semana", "Aún no lo sé"]),
        Question(keyPath: \.mainTrigger, question: "¿Qué te frena más?", options: ["Falta de tiempo", "Cansancio", "No sé qué hacer", "Lesión o molestia", "Motivación"]),
        Question(keyPath: \.dailySugarEstimate, question: "¿Dónde entrenas?", options: ["Gimnasio", "Casa", "Aire libre", "Mezcla"]),
        Question(keyPath: \.supportStyle, question: "¿Cómo prefieres que te hable Camilia?", options: ["Compasivo y cálido", "Directo y práctico", "Con humor ligero"])
    ]

    static func questions(for primaryFocus: WellnessModule?, skipGlucoseMonitoring: Bool = false) -> [Question] {
        switch primaryFocus {
        case .glucose:
            if skipGlucoseMonitoring {
                return glucoseQuestions.filter { $0.question != "¿Cómo monitoreas tu glucosa?" }
            }
            return glucoseQuestions
        case .anxiety: return anxietyQuestions
        case .sleep: return sleepQuestions
        case .mental: return mentalQuestions
        case .habits: return habitsQuestions
        case .nutrition: return nutritionQuestions
        case .fitness: return fitnessQuestions
        case .sugar, .none: return sugarQuestions
        }
    }

    static func profileTitle(for primaryFocus: WellnessModule?) -> String {
        switch primaryFocus {
        case .glucose: return "Tu perfil de Glucosa"
        case .anxiety: return "Tu perfil de Ansiedad"
        case .sleep: return "Tu perfil de Sueño"
        case .mental: return "Tu perfil de Salud mental"
        case .habits: return "Tu perfil de Hábitos"
        case .nutrition: return "Tu perfil de Nutrición"
        case .fitness: return "Tu perfil de Gimnasio"
        default: return "Tu Sugar Fingerprint"
        }
    }

    static func usesSugarFingerprint(for primaryFocus: WellnessModule?) -> Bool {
        primaryFocus == .sugar || primaryFocus == nil
    }
}
