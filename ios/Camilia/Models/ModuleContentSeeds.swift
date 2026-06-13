import Foundation

enum ModuleContentSeeds {
    // MARK: - Glucose

    private static let glucoseMicroHabits = [
        "Proteína en el desayuno",
        "Caminar 10 min después de comer",
        "Beber agua antes de cada comida",
        "Verdura en almuerzo y cena"
    ]

    private static let glucoseSwaps = [
        "Arroz integral en lugar de blanco",
        "Fruta entera en lugar de zumo",
        "Yogur griego sin azúcar",
        "Frutos secos en lugar de galletas"
    ]

    // MARK: - Anxiety

    private static let anxietyMicroHabits = [
        "3 respiraciones al despertar",
        "Pausa de 60 seg antes de responder",
        "Anotar una preocupación y soltarla",
        "Caminar 5 min sin móvil"
    ]

    private static let anxietySwaps = [
        "Grounding 5-4-3-2-1 en lugar de evitar",
        "Hablar con alguien en lugar de rumiar",
        "Música calmante en lugar de scroll",
        "Escribir en lugar de catastrofizar"
    ]

    // MARK: - Sleep

    private static let sleepMicroHabits = [
        "Apagar pantallas 30 min antes de dormir",
        "Misma hora de acostarte ±30 min",
        "Habitación oscura y fresca",
        "Sin cafeína después de las 14h"
    ]

    private static let sleepSwaps = [
        "Té de manzanilla en lugar de café tarde",
        "Lectura en papel en lugar de móvil",
        "Respiración 4-7-8 en lugar de revisar redes",
        "Estiramientos suaves en lugar de series"
    ]

    // MARK: - Mental

    private static let mentalMicroHabits = [
        "Escribir 3 cosas por las que agradecer",
        "Salir 10 min a luz natural",
        "Una acción pequeña que te guste",
        "Limitar noticias a 15 min al día"
    ]

    private static let mentalSwaps = [
        "Pensamiento alternativo en lugar de autocrítica",
        "Llamar a un amigo en lugar de aislarte",
        "Movimiento suave en lugar de quedarte en cama",
        "Journaling en lugar de rumiar"
    ]

    // MARK: - Habits

    private static let habitsMicroHabits = [
        "Hábito ancla: después de X, hago Y",
        "Preparar el entorno la noche anterior",
        "Celebrar el streak de 3 días",
        "Revisar objetivo semanal el domingo"
    ]

    private static let habitsSwaps = [
        "2 minutos en lugar de posponer",
        "Recordatorio visual en lugar de memoria",
        "Compromiso con alguien en lugar de solo",
        "Recompensa pequeña en lugar de castigo"
    ]

    // MARK: - Nutrition

    private static let nutritionMicroHabits = [
        "Verdura o fruta en cada comida",
        "Beber agua antes de comer",
        "Proteína en desayuno y almuerzo",
        "Leer etiquetas en el supermercado"
    ]

    private static let nutritionSwaps = [
        "Agua con limón en lugar de refresco",
        "Fruta entera en lugar de zumo",
        "Aceite de oliva en lugar de mantequilla",
        "Legumbres en lugar de arroz blanco"
    ]

    // MARK: - Fitness

    private static let fitnessMicroHabits = [
        "Calentar 5 min antes de entrenar",
        "Proteína en la hora post-entreno",
        "Dormir 7+ h en días de entreno",
        "Estirar 5 min después de entrenar"
    ]

    private static let fitnessSwaps = [
        "Caminata de 20 min en lugar de saltar día",
        "Entreno corto en lugar de ninguno",
        "Descanso activo en lugar de culpa",
        "Movilidad en lugar de forzar dolor"
    ]

    // MARK: - Sugar (fallback when no fingerprint)

    private static let sugarMicroHabits = [
        "Bebe agua antes de cada antojo",
        "Camina 2 minutos cuando sientas ganas",
        "Lee etiquetas: azúcar en top 3 = alerta",
        "Ten snack saludable a mano"
    ]

    private static let sugarSwaps = [
        "Fruta fresca en lugar de dulce",
        "Frutos secos en lugar de galletas",
        "Yogur natural en lugar de postre",
        "Agua con limón en lugar de refresco"
    ]

    // MARK: - Public API

    static func microHabits(for module: WellnessModule) -> [String] {
        switch module {
        case .glucose: return glucoseMicroHabits
        case .anxiety: return anxietyMicroHabits
        case .sleep: return sleepMicroHabits
        case .mental: return mentalMicroHabits
        case .habits: return habitsMicroHabits
        case .nutrition: return nutritionMicroHabits
        case .fitness: return fitnessMicroHabits
        case .sugar: return sugarMicroHabits
        }
    }

    static func swapSuggestions(for module: WellnessModule) -> [String] {
        switch module {
        case .glucose: return glucoseSwaps
        case .anxiety: return anxietySwaps
        case .sleep: return sleepSwaps
        case .mental: return mentalSwaps
        case .habits: return habitsSwaps
        case .nutrition: return nutritionSwaps
        case .fitness: return fitnessSwaps
        case .sugar: return sugarSwaps
        }
    }

    static func sessionTitles(for module: WellnessModule) -> [String] {
        switch module {
        case .glucose:
            return ["Plato equilibrado", "Leer etiquetas de carbs", "Desayuno que estabiliza",
                    "Pausa antes de picar", "Caminata post-comida", "Snacks inteligentes", "Plan para comer fuera"]
        case .anxiety:
            return ["Respiración diafragmática", "Grounding 5-4-3-2-1", "Exposición gradual",
                    "Pensamiento alternativo", "Pausa antes de reaccionar", "Tensión y relajación"]
        case .sleep:
            return ["Rutina wind-down", "Higiene del sueño", "Jet lag y viajes",
                    "Insomnio puntual", "Despertar sin ansiedad", "Siesta inteligente", "Revisión semanal del sueño"]
        case .mental:
            return ["Registro de pensamientos", "Activación conductual", "Autocompasión",
                    "Reencuadre cognitivo", "Valores y acción", "Rueda del ánimo"]
        case .habits:
            return ["Hábito ancla", "Diseño del entorno", "Streak de 7 días",
                    "Recuperar tras fallo", "Accountability", "Revisión semanal"]
        case .nutrition:
            return ["Meal prep básico", "Leer etiquetas", "Plato equilibrado",
                    "Comer fuera", "Hidratación", "Snacks saludables", "Plan semanal"]
        case .fitness:
            return ["Calentamiento", "Entreno de fuerza", "Recuperación post-gym",
                    "Día de descanso activo", "Movilidad", "Progresión gradual"]
        case .sugar:
            return ["Identificar gatillos", "Swaps sin azúcar", "Hora crítica",
                    "Supermercado", "Fiesta sin recaer", "Estrés y antojo", "Recuperación"]
        }
    }

    static func fallbackProfile(for module: WellnessModule) -> ModuleProfileData {
        let habits = microHabits(for: module)
        let swaps = swapSuggestions(for: module)
        let focus: [String]
        let profileType: String
        let dossier: String

        switch module {
        case .glucose:
            profileType = "glucose_balanced"
            focus = ["Comidas estables", "Movimiento post-comida"]
            dossier = "Trabajaremos en comidas que te den energía estable, sin culpa. Camilia no sustituye a tu médico."
        case .anxiety:
            profileType = "anxiety_grounded"
            focus = ["Calma en el cuerpo", "Pausas antes de reaccionar"]
            dossier = "Tu ansiedad tiene solución práctica. Empezaremos con técnicas breves que puedes usar en cualquier momento."
        case .sleep:
            profileType = "sleep_routine"
            focus = ["Rutina nocturna", "Menos pantallas"]
            dossier = "El sueño mejora con pequeños hábitos constantes. Sin presión, paso a paso."
        case .mental:
            profileType = "mental_cbt"
            focus = ["Pensamientos y acciones", "Autocompasión"]
            dossier = "Trabajaremos en cómo piensas y actúas, con herramientas de salud mental basadas en evidencia."
        case .habits:
            profileType = "habits_tiny"
            focus = ["Constancia", "Entorno a favor"]
            dossier = "Los hábitos duraderos son pequeños y repetibles. Te ayudamos a diseñarlos a tu medida."
        case .nutrition:
            profileType = "nutrition_balanced"
            focus = ["Comidas completas", "Elecciones conscientes"]
            dossier = "Nutrición sin extremos: más verdura, más agua, más conciencia en cada comida."
        case .fitness:
            profileType = "fitness_consistent"
            focus = ["Constancia", "Recuperación"]
            dossier = "El gimnasio es maratón, no sprint. Progresión gradual y descanso incluido."
        case .sugar:
            profileType = "sugar_mixed"
            focus = ["Antojos", "Swaps saludables"]
            dossier = "Juntos identificaremos tus gatillos y construiremos alternativas sin culpa."
        }

        return ModuleProfileData(
            profileType: profileType,
            primaryFocus: focus,
            personalizedProtocol: PersonalizedProtocol(
                microHabits: habits,
                criticalHours: defaultCriticalHours(for: module),
                swapSuggestions: swaps
            ),
            coachDossier: dossier
        )
    }

    private static func defaultCriticalHours(for module: WellnessModule) -> [String] {
        switch module {
        case .glucose, .sugar, .nutrition: return ["Después de comidas", "Tarde-noche"]
        case .anxiety: return ["Mañanas", "Situaciones sociales"]
        case .sleep: return ["22:00-23:00", "Antes de dormir"]
        case .mental: return ["Mañanas grises", "Domingos"]
        case .habits: return ["Al despertar", "Después del trabajo"]
        case .fitness: return ["Mañana temprano", "Post-trabajo"]
        }
    }
}
