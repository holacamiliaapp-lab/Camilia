import Foundation

struct PlaybookItem: Identifiable {
    let id: String
    let text: String
    var isChecked: Bool = false

    init(text: String) {
        self.id = text
        self.text = text
    }
}

struct SituationalPlaybook {
    let title: String
    let intro: String
    let checklist: [String]
    let swaps: [String]
    let anchorPhrase: String
    let techniqueTitle: String
    let techniqueSteps: [String]

    static func forMode(
        _ mode: AppState.ContextMode,
        fingerprint: SugarProfile?,
        healthProfile: HealthProfile? = nil,
        moduleProfile: ModuleProfileData? = nil,
        activeModule: WellnessModule? = nil
    ) -> SituationalPlaybook {
        let module = activeModule ?? .sugar
        let profileSwaps = moduleProfile?.personalizedProtocol.swapSuggestions
        let swaps = fingerprint?.personalizedProtocol.swapSuggestions
            ?? profileSwaps
            ?? ModuleContentSeeds.swapSuggestions(for: module)
        let anchor = fingerprint?.primaryTriggers.first.map { "Mi gatillo es \($0.lowercased()), pero yo elijo cuidarme." }
            ?? moduleProfile?.primaryFocus.first.map { "Hoy me enfoco en \($0.lowercased())." }
            ?? defaultAnchor(for: healthProfile)

        var base: SituationalPlaybook
        switch mode {
        case .party:
            base = SituationalPlaybook(
                title: "Plan para fiesta",
                intro: "Antes de entrar, decide cómo quieres sentirte al salir.",
                checklist: [
                    "Come algo con proteína antes de salir",
                    "Lleva agua o bebida sin azúcar",
                    "Decide tu límite antes de empezar",
                    "Identifica un aliado en la fiesta",
                    "Planifica la salida (hora o señal)"
                ],
                swaps: swaps + ["Bebida sin azúcar con hielo y limón"],
                anchorPhrase: anchor,
                techniqueTitle: "Pausa de 60 segundos",
                techniqueSteps: ["Sal al baño o terraza", "3 respiraciones lentas", "Recuerda tu plan", "Vuelve cuando estés listo/a"]
            )
        case .supermarket:
            base = SituationalPlaybook(
                title: "Supermercado sin trampas",
                intro: "Compra con lista. Lee etiquetas con calma.",
                checklist: [
                    "Nunca vayas con hambre",
                    "Compra primero verdura y proteína",
                    "Lee etiquetas: azúcar en los 3 primeros ingredientes = no",
                    "Evita pasillo de galletas y bollería",
                    "Solo lo de tu lista"
                ],
                swaps: swaps,
                anchorPhrase: "Si no está en mi lista, no lo necesito hoy.",
                techniqueTitle: "Regla de las 5 etiquetas",
                techniqueSteps: ["Coge el producto", "Lee ingredientes", "¿Azúcar en top 3?", "Busca alternativa", "Elige y sigue"]
            )
        case .travel:
            base = SituationalPlaybook(
                title: "Viaje sin recaer",
                intro: "Viajar cambia rutinas. Planifica, no improvises en el aeropuerto.",
                checklist: [
                    "Lleva snacks saludables",
                    "Bebe agua en cada parada",
                    "Pide comidas sin salsa dulce",
                    "Duerme lo suficiente",
                    "Mueve el cuerpo 10 min al día"
                ],
                swaps: swaps + ["Yogur natural sin azúcar", "Fruta del mercado local"],
                anchorPhrase: anchor,
                techniqueTitle: "Antes de comprar en el viaje",
                techniqueSteps: ["Pausa 10 segundos", "¿Es hambre o aburrimiento?", "Bebe agua primero", "Elige la opción más saludable"]
            )
        case .relapse:
            base = SituationalPlaybook(
                title: "Recuperación sin culpa",
                intro: "Una recaída no borra tu progreso. Lo importante es el siguiente paso.",
                checklist: [
                    "Respira. No te castigues",
                    "Bebe un vaso de agua",
                    "Anota qué pasó (sin juicio)",
                    "Come algo equilibrado en la siguiente comida",
                    "Vuelve a tu rutina hoy, no mañana"
                ],
                swaps: ["La recaída ya pasó. Ahora eliges cuidarte."],
                anchorPhrase: "Esto no me define. Sigo adelante.",
                techniqueTitle: "Reinicio en 5 minutos",
                techniqueSteps: ["Nombra qué pasó", "Di: \"Está bien, sigo\"", "Una acción pequeña ahora", "Abre tu protocolo de hoy"]
            )
        case .preGym:
            base = SituationalPlaybook(
                title: "Antes del gym",
                intro: "No necesitas sentirte con ganas. Solo empezar.",
                checklist: [
                    "Ropa lista la noche anterior",
                    "Bebe agua (500ml en la última hora)",
                    "Snack ligero si hace >3h que comiste",
                    "Playlist o podcast listo",
                    "Objetivo mínimo: 20 minutos"
                ],
                swaps: ["Plátano + café", "Yogur griego", "Tostada con aguacate"],
                anchorPhrase: "Solo tengo que empezar. El resto llega solo.",
                techniqueTitle: "Regla de los 2 minutos",
                techniqueSteps: ["Ponte las zapatillas", "Ve a la zona de pesas", "Haz 1 serie o 5 min cardio", "Decide si continuar"]
            )
        case .postGym:
            base = SituationalPlaybook(
                title: "Después del gym",
                intro: "La ventana post-entreno es clave para recuperación.",
                checklist: [
                    "Proteína en 60 min (20-30g)",
                    "Hidrátate bien",
                    "Estira 5 minutos",
                    "Evita recompensarte con azúcar",
                    "Registra el entreno"
                ],
                swaps: ["Batido de proteína", "Pollo/pescado + arroz integral", "Huevos + verdura"],
                anchorPhrase: "Mi cuerpo trabajó. Lo alimento bien.",
                techniqueTitle: "Comida post-entreno",
                techniqueSteps: ["Proteína primero", "Carbohidrato de calidad", "Verdura si puedes", "Agua, no refresco"]
            )
        case .restDay:
            base = SituationalPlaybook(
                title: "Día de descanso",
                intro: "Descansar es parte del entrenamiento. No es pereza.",
                checklist: [
                    "Camina 20-30 min suave",
                    "Estira o movilidad 10 min",
                    "Duerme 7-8 horas",
                    "Come bien",
                    "Planifica el próximo entreno"
                ],
                swaps: ["Paseo al aire libre", "Yoga suave", "Natación ligera"],
                anchorPhrase: "Descansar me hace más fuerte.",
                techniqueTitle: "Si te sientes culpable",
                techniqueSteps: ["Di: \"Hoy descanso a propósito\"", "Haz una cosa activa suave", "Celebra la recuperación"]
            )
        case .socialAnxiety:
            base = SituationalPlaybook(
                title: "Ansiedad social",
                intro: "Tu cuerpo está en alerta. Vamos a bajar la intensidad paso a paso.",
                checklist: [
                    "Sal al baño o a un rincón tranquilo",
                    "Suelta la mandíbula y los hombros",
                    "3 respiraciones lentas por la nariz",
                    "Nombra 3 cosas que ves",
                    "Vuelve cuando tu cuerpo esté un poco más calmado"
                ],
                swaps: swaps + ["Agua fría en muñecas", "Música calmante con auriculares"],
                anchorPhrase: anchor,
                techniqueTitle: "Grounding 5-4-3-2-1",
                techniqueSteps: ["5 cosas que ves", "4 que tocas", "3 que oyes", "2 que hueles", "1 que saboreas"]
            )
        case .panicMoment:
            base = SituationalPlaybook(
                title: "Momento de pánico",
                intro: "Esto es intenso pero pasará. Tu cuerpo está seguro.",
                checklist: [
                    "Siéntate o apóyate",
                    "Pon una mano en el pecho, otra en el abdomen",
                    "Inhala 4 seg, exhala 6 seg",
                    "Di en voz baja: \"Esto pasará\"",
                    "Bebe un poco de agua"
                ],
                swaps: swaps,
                anchorPhrase: "Estoy a salvo. Esto es ansiedad, no peligro.",
                techniqueTitle: "Respiración 4-6",
                techniqueSteps: ["Inhala 4 segundos", "Exhala 6 segundos", "Repite 5 veces", "Nota cómo baja la tensión"]
            )
        case .cantSleep:
            base = SituationalPlaybook(
                title: "No puedo dormir",
                intro: "Si no duermes en 20 min, levántate y haz algo aburrido con poca luz.",
                checklist: [
                    "Apaga pantallas ahora",
                    "Habitación fresca y oscura",
                    "Evita mirar el reloj",
                    "Respiración lenta 4-7-8",
                    "Si no duermes: leer papel 10 min"
                ],
                swaps: ["Té de manzanilla", "Audio relajante", "Estiramientos suaves"],
                anchorPhrase: "Mi cuerpo sabe dormir. Solo necesita calma.",
                techniqueTitle: "Respiración 4-7-8",
                techniqueSteps: ["Inhala 4 seg", "Retén 7 seg", "Exhala 8 seg", "Repite 4 ciclos"]
            )
        case .jetLag:
            base = SituationalPlaybook(
                title: "Jet lag",
                intro: "Tu reloj interno necesita señales claras de luz y horario.",
                checklist: [
                    "Luz natural por la mañana",
                    "Evita cafeína después de mediodía",
                    "Comidas a horario local",
                    "Movimiento ligero en el día",
                    "Rutina corta antes de dormir"
                ],
                swaps: swaps + ["Siesta máx 20 min antes de 15h"],
                anchorPhrase: "Mi cuerpo se adaptará en unos días.",
                techniqueTitle: "Anclar horario local",
                techniqueSteps: ["Come a hora local", "Luz mañana", "Pantallas off 1h antes", "Misma hora de cama"]
            )
        case .lowMood:
            base = SituationalPlaybook(
                title: "Ánimo bajo",
                intro: "Un paso pequeño cuenta más que la perfección hoy.",
                checklist: [
                    "Bebe agua",
                    "Sal 10 min a luz natural",
                    "Una acción mínima que te guste",
                    "Escribe una cosa que salió bien",
                    "Contacta a alguien si puedes"
                ],
                swaps: swaps,
                anchorPhrase: "Hoy es difícil, y eso no me define.",
                techniqueTitle: "Activación en 5 min",
                techniqueSteps: ["Elige 1 acción de 5 min", "Hazla sin juzgarte", "Registra que lo hiciste", "Descansa"]
            )
        case .overwhelm:
            base = SituationalPlaybook(
                title: "Abrumado/a",
                intro: "Cuando todo pesa, reduce a una sola cosa.",
                checklist: [
                    "Escribe todo lo que tienes en la cabeza",
                    "Elige solo 1 prioridad",
                    "Divide en paso de 2 minutos",
                    "Respira 3 veces",
                    "Empieza el paso más pequeño"
                ],
                swaps: swaps,
                anchorPhrase: "No tengo que resolver todo hoy.",
                techniqueTitle: "Brain dump + 1 cosa",
                techniqueSteps: ["Lista en papel 5 min", "Marca 1 urgente", "Haz 2 min de eso", "Para y evalúa"]
            )
        case .mealPrep:
            base = SituationalPlaybook(
                title: "Meal prep",
                intro: "Preparar con antelación te ahorra decisiones difíciles.",
                checklist: [
                    "Elige 2 proteínas y 2 verduras",
                    "Cocina arroz o legumbres en lote",
                    "Usa tuppers del mismo tamaño",
                    "Etiqueta días de la semana",
                    "Deja snacks saludables visibles"
                ],
                swaps: swaps,
                anchorPhrase: "Futuro yo me lo agradecerá.",
                techniqueTitle: "Prep en 45 min",
                techniqueSteps: ["Proteína al horno/sartén", "Verdura al vapor", "Porciona en tuppers", "Lava utensilios"]
            )
        case .eatingOut:
            base = SituationalPlaybook(
                title: "Comer fuera",
                intro: "Puedes disfrutar y cuidarte a la vez.",
                checklist: [
                    "Mira la carta antes de llegar",
                    "Pide agua al sentarte",
                    "Proteína + verdura primero",
                    "Pausa a mitad del plato",
                    "Sin culpa si eliges postre"
                ],
                swaps: swaps + ["Ensalada de entrada", "Pescado a la plancha", "Agua con gas y limón"],
                anchorPhrase: anchor,
                techniqueTitle: "Pausa consciente",
                techniqueSteps: ["Respira antes de pedir", "Elige con calma", "Come despacio", "Evalúa saciedad"]
            )
        case .motivationDrop:
            base = SituationalPlaybook(
                title: "Sin motivación",
                intro: "La motivación vuelve después de la acción, no antes.",
                checklist: [
                    "Reduce el hábito a 2 minutos",
                    "Prepara el entorno hoy",
                    "Recuerda tu porqué en 1 frase",
                    "Haz solo la versión mínima",
                    "Celebra haber empezado"
                ],
                swaps: swaps,
                anchorPhrase: "Solo tengo que empezar, no terminar.",
                techniqueTitle: "Regla de 2 minutos",
                techniqueSteps: ["Versión mínima del hábito", "Hazla ahora", "Marca completado", "Decide si continuar"]
            )
        case .habitLapse:
            base = SituationalPlaybook(
                title: "Fallé el hábito",
                intro: "Un fallo no borra tu progreso. Lo importante es el siguiente paso.",
                checklist: [
                    "Sin autocrítica destructiva",
                    "Nombra qué pasó sin juicio",
                    "Una acción de recuperación hoy",
                    "Ajusta el entorno si hace falta",
                    "Vuelve mañana sin castigo"
                ],
                swaps: ["La recaída ya pasó. Ahora eliges retomar."],
                anchorPhrase: "Esto no me define. Sigo adelante.",
                techniqueTitle: "Reinicio en 5 min",
                techniqueSteps: ["Qué pasó", "Qué haré ahora", "Un paso pequeño", "Cerrar el día con calma"]
            )
        }

        return applyHealthOverlays(base, mode: mode, health: healthProfile)
    }

    private static func defaultSwaps(for health: HealthProfile?) -> [String] {
        guard let health else {
            return ["Fruta fresca", "Frutos secos sin azúcar", "Agua con limón"]
        }
        if health.needsGlutenFree {
            return ["Fruta fresca", "Frutos secos sin gluten", "Yogur sin gluten"]
        }
        if health.needsLowGI {
            return ["Fruta entera (no zumo)", "Nueces o almendras", "Verdura con hummus"]
        }
        if health.needsLowSodium {
            return ["Verdura cruda", "Aguacate", "Huevo cocido"]
        }
        return ["Fruta fresca", "Frutos secos sin azúcar", "Agua con limón"]
    }

    private static func defaultAnchor(for health: HealthProfile?) -> String {
        if health?.hasGlucoseCondition == true {
            return "Elijo comidas que me den energía estable."
        }
        if health?.needsGlutenFree == true {
            return "Mi cuerpo merece comida segura para mí."
        }
        return "Puedo disfrutar sin azúcar. Estoy a salvo."
    }

    private static func applyHealthOverlays(
        _ base: SituationalPlaybook,
        mode: AppState.ContextMode,
        health: HealthProfile?
    ) -> SituationalPlaybook {
        guard let health, !health.activeConditions.isEmpty else { return base }

        var checklist = base.checklist
        var swaps = base.swaps
        var intro = base.intro

        if health.hasGlucoseCondition {
            switch mode {
            case .supermarket:
                intro = "Compra con lista. Prioriza bajo impacto glucémico."
                checklist.insert("Elige carbohidratos integrales o legumbres", at: 2)
                checklist.insert("Evita zumos y bebidas azucaradas", at: 3)
                swaps += ["Arroz integral", "Pan integral", "Legumbres en bote sin azúcar"]
            case .party:
                checklist.insert("Evita cocteles y refrescos azucarados", at: 2)
                swaps += ["Vino seco o agua con gas y limón"]
            case .travel:
                checklist.insert("Lleva snacks con proteína y fibra", at: 0)
            default:
                break
            }
        }

        if health.needsLowSodium {
            if mode == .party {
                checklist.insert("Limita alcohol y snacks salados", at: 1)
                intro = "Cuida el sodio. Hidrátate bien."
            }
            if mode == .supermarket {
                checklist.insert("Compara sodio en etiquetas (<400mg/porción)", at: 3)
            }
        }

        if health.needsGlutenFree {
            if mode == .supermarket {
                checklist.insert("Busca sello sin gluten certificado", at: 2)
            }
            if mode == .travel {
                checklist.insert("Lleva tarjeta o frase: \"Sin gluten, por favor\"", at: 1)
                swaps += ["Fruta, frutos secos, huevos cocidos"]
            }
        }

        if health.activeConditions.contains(.pcos) {
            swaps += ["Proteína en cada comida", "Canela en el desayuno"]
            if mode == .supermarket {
                checklist.insert("Prioriza proteína y fibra en cada comida", at: 1)
            }
        }

        return SituationalPlaybook(
            title: base.title,
            intro: intro,
            checklist: checklist,
            swaps: Array(Set(swaps)),
            anchorPhrase: base.anchorPhrase,
            techniqueTitle: base.techniqueTitle,
            techniqueSteps: base.techniqueSteps
        )
    }
}
