import Foundation

struct StaticSessionBlueprint {
    let key: String
    let title: String
    let dayNumber: Int?
    let minutes: Int
    let payload: [String: Any]
}

enum ModuleSessionCatalog {
    static func sessions(for module: WellnessModule) -> [StaticSessionBlueprint] {
        switch module {
        case .sugar: return sugarSessions()
        case .glucose: return glucoseSessions()
        case .anxiety: return anxietySessions()
        case .sleep: return sleepSessions()
        case .mental: return mentalSessions()
        case .habits: return habitsSessions()
        case .nutrition: return nutritionSessions()
        case .fitness: return fitnessSessions()
        }
    }

    static func planMeta(for module: WellnessModule) -> (title: String, goal: String) {
        switch module {
        case .sugar: return ("Plan sin azúcar — 7 días", "Reducir antojos con pasos pequeños y sin culpa")
        case .glucose: return ("Plan de glucosa — 7 días", "Comidas más estables y energía constante")
        case .anxiety: return ("Calma y grounding — 6 sesiones", "Herramientas para momentos de ansiedad")
        case .sleep: return ("Rutina de sueño — 7 noches", "Dormir mejor con hábitos nocturnos")
        case .mental: return ("Salud mental — 7 días CBT", "Pensamientos, emociones y acciones con calma")
        case .habits: return ("Constancia — 14 días", "Hábitos pequeños que perduran")
        case .nutrition: return ("Nutrición consciente — 7 días", "Comer mejor sin extremos")
        case .fitness: return ("Plan de fuerza — 4 días", "Constancia, fuerza y recuperación gradual")
        }
    }

    // MARK: - Sugar (7)

    private static func sugarSessions() -> [StaticSessionBlueprint] {
        [
            StaticSessionBlueprint(
                key: "day_1", title: "Identificar gatillos", dayNumber: 1, minutes: 15,
                payload: [
                    "challenges": [
                        "Anota 3 momentos hoy en los que quisiste algo dulce",
                        "Identifica si fue hambre, aburrimiento o estrés"
                    ],
                    "anti_craving_exercises": [[
                        "name": "Mapa del antojo",
                        "steps": [
                            "¿Dónde estás y qué hora es?",
                            "¿Qué emoción sientes ahora?",
                            "¿Qué comiste o bebiste en la última hora?",
                            "Elige una acción pequeña distinta al dulce"
                        ],
                        "duration_seconds": 90
                    ]],
                    "checklist": [
                        "Bebe agua antes de cada antojo",
                        "Anota un gatillo en el móvil",
                        "Camina 2 minutos cuando sientas ganas"
                    ]
                ]
            ),
            StaticSessionBlueprint(
                key: "day_2", title: "Swaps sin azúcar", dayNumber: 2, minutes: 15,
                payload: [
                    "challenges": [
                        "Elige un swap hoy: fruta, frutos secos o yogur natural",
                        "Compara etiquetas: azúcar en top 3 = alerta"
                    ],
                    "anti_craving_exercises": [[
                        "name": "Comparar etiquetas",
                        "steps": [
                            "Coge un producto que sueles comprar",
                            "Busca azúcar, jarabe o dextrosa en ingredientes",
                            "Busca una alternativa con menos azúcar añadida",
                            "Decide cuál llevarás la próxima vez"
                        ],
                        "duration_seconds": 120
                    ]],
                    "checklist": [
                        "Fruta fresca en lugar de dulce",
                        "Frutos secos en lugar de galletas",
                        "Yogur natural en lugar de postre"
                    ]
                ]
            ),
            StaticSessionBlueprint(
                key: "day_3", title: "Hora crítica", dayNumber: 3, minutes: 15,
                payload: [
                    "challenges": [
                        "Define tu hora crítica de hoy (tarde, noche, post-comida)",
                        "Prepara un snack saludable antes de esa hora"
                    ],
                    "anti_craving_exercises": [[
                        "name": "Pausa de 90 segundos",
                        "steps": [
                            "Para. No decidas aún.",
                            "Respira 4 segundos, exhala 6 — repite 5 veces",
                            "Pregunta: ¿tengo hambre real o es hábito?",
                            "Elige con calma: agua, paseo o snack planificado"
                        ],
                        "duration_seconds": 90
                    ]],
                    "checklist": [
                        "Ten snack saludable a mano",
                        "Lee etiquetas: azúcar en top 3 = alerta",
                        "Agua con limón en lugar de refresco"
                    ]
                ]
            ),
            StaticSessionBlueprint(
                key: "day_4", title: "Supermercado", dayNumber: 4, minutes: 15,
                payload: [
                    "challenges": [
                        "Haz la lista antes de entrar al super",
                        "Evita pasar por el pasillo de dulces si puedes"
                    ],
                    "anti_craving_exercises": [[
                        "name": "Regla de las 3 preguntas",
                        "steps": [
                            "¿Lo tenía en la lista?",
                            "¿Tiene azúcar añadida en los primeros ingredientes?",
                            "¿Hay una alternativa que me deje igual de satisfecho/a?",
                            "Si 2 respuestas son no, déjalo en el estante"
                        ],
                        "duration_seconds": 60
                    ]],
                    "checklist": [
                        "Lista de compra escrita",
                        "No ir con hambre al super",
                        "Elegir versión sin azúcar añadida"
                    ]
                ]
            ),
            StaticSessionBlueprint(
                key: "day_5", title: "Fiesta sin recaer", dayNumber: 5, minutes: 15,
                payload: [
                    "challenges": [
                        "Lleva agua o bebida sin azúcar a la reunión",
                        "Come proteína antes de salir para no llegar con hambre"
                    ],
                    "anti_craving_exercises": [[
                        "name": "Surf del antojo",
                        "steps": [
                            "Nombra el antojo en voz baja",
                            "Imagina la ola subiendo y bajando",
                            "Respira sin actuar durante 2 minutos",
                            "Elige una porción pequeña o un swap"
                        ],
                        "duration_seconds": 120
                    ]],
                    "checklist": [
                        "Comer algo con proteína antes de salir",
                        "Alternar cada copa con agua",
                        "Tener un plan B si ofrecen postre"
                    ]
                ]
            ),
            StaticSessionBlueprint(
                key: "day_6", title: "Estrés y antojo", dayNumber: 6, minutes: 15,
                payload: [
                    "challenges": [
                        "Cuando notes estrés, pausa antes de abrir la nevera",
                        "Prueba 5 minutos de movimiento suave antes del dulce"
                    ],
                    "anti_craving_exercises": [[
                        "name": "Respiración + agua",
                        "steps": [
                            "Bebe medio vaso de agua",
                            "Inhala 4 seg, exhala 6 — 6 ciclos",
                            "Nombra la emoción: ¿estrés, cansancio, aburrimiento?",
                            "Elige: paseo corto, estiramiento o snack planificado"
                        ],
                        "duration_seconds": 100
                    ]],
                    "checklist": [
                        "Pausa de 60 seg antes de picar",
                        "Caminar 5 min sin móvil",
                        "Anotar una preocupación y soltarla"
                    ]
                ]
            ),
            StaticSessionBlueprint(
                key: "day_7", title: "Recuperación", dayNumber: 7, minutes: 15,
                payload: [
                    "challenges": [
                        "Si hubo un tropiezo, escríbelo sin juicio",
                        "Define una acción para mañana (no perfección)"
                    ],
                    "anti_craving_exercises": [[
                        "name": "Carta al yo de mañana",
                        "steps": [
                            "¿Qué funcionó esta semana?",
                            "¿Qué fue difícil y por qué?",
                            "Escribe una frase de ánimo para tu yo de mañana",
                            "Cierra: mañana empiezo de nuevo"
                        ],
                        "duration_seconds": 180
                    ]],
                    "checklist": [
                        "Celebrar un logro de la semana",
                        "Sin culpa si hubo un tropiezo",
                        "Preparar un swap para la próxima hora crítica"
                    ]
                ]
            )
        ]
    }

    // MARK: - Glucose (7)

    private static func glucoseSessions() -> [StaticSessionBlueprint] {
        [
            StaticSessionBlueprint(
                key: "day_1", title: "Plato equilibrado", dayNumber: 1, minutes: 15,
                payload: [
                    "carb_awareness": ["Empieza por verdura o ensalada", "Elige carbohidrato de grano entero"],
                    "plate_method": ["½ verdura (ensalada o brócoli)", "¼ huevos o legumbres", "¼ avena o pan integral"],
                    "post_meal_walk": ["minutes": 10, "tip": "Camina 10 min después del desayuno si puedes"],
                    "checklist": ["Proteína en el desayuno", "Beber agua antes de cada comida", "Verdura en almuerzo y cena"]
                ]
            ),
            StaticSessionBlueprint(
                key: "day_2", title: "Leer etiquetas de carbs", dayNumber: 2, minutes: 15,
                payload: [
                    "carb_awareness": ["Fibra ≥ 3 g por ración es buena señal", "Azúcar añadida baja en ingredientes"],
                    "plate_method": ["½ verdura", "¼ atún o pollo", "¼ arroz integral o quinoa"],
                    "post_meal_walk": ["minutes": 5, "tip": "5 min de marcha ligera tras comer"],
                    "checklist": ["Leer etiquetas en el super", "Arroz integral en lugar de blanco", "Fruta entera en lugar de zumo"]
                ]
            ),
            StaticSessionBlueprint(
                key: "day_3", title: "Desayuno que estabiliza", dayNumber: 3, minutes: 15,
                payload: [
                    "carb_awareness": ["Combina proteína + grasa saludable + fibra", "Evita zumos y bollería sola"],
                    "plate_method": ["½ tomate o pepino", "¼ yogur griego o huevos", "¼ avena o tostada integral"],
                    "post_meal_walk": ["minutes": 10, "tip": "10 min después del desayuno"],
                    "checklist": ["Proteína en el desayuno", "Yogur griego sin azúcar", "Caminar 10 min después de comer"]
                ]
            ),
            StaticSessionBlueprint(
                key: "day_4", title: "Pausa antes de picar", dayNumber: 4, minutes: 12,
                payload: [
                    "carb_awareness": ["Antes de picar: ¿hambre o hábito?", "Snack con proteína o fibra, no solo carbs"],
                    "plate_method": ["½ zanahoria o apio", "¼ hummus o queso fresco", "¼ frutos secos (puñado)"],
                    "post_meal_walk": ["minutes": 5, "tip": "Si picas, camina 5 min después"],
                    "checklist": ["Pausa de 60 seg antes de picar", "Frutos secos en lugar de galletas", "Beber agua antes de cada comida"]
                ]
            ),
            StaticSessionBlueprint(
                key: "day_5", title: "Caminata post-comida", dayNumber: 5, minutes: 20,
                payload: [
                    "carb_awareness": ["La caminata suave ayuda a usar la glucosa de la comida", "Evita sentarte justo después de comer"],
                    "plate_method": ["½ ensalada mixta", "¼ salmón o tofu", "¼ patata al horno con piel"],
                    "post_meal_walk": ["minutes": 15, "tip": "Objetivo: 15 min a paso cómodo tras la comida principal"],
                    "checklist": ["Caminar 10 min después de comer", "Verdura en almuerzo y cena", "Legumbres en lugar de arroz blanco"]
                ]
            ),
            StaticSessionBlueprint(
                key: "day_6", title: "Snacks inteligentes", dayNumber: 6, minutes: 12,
                payload: [
                    "carb_awareness": ["Snack ideal: proteína + fibra", "Evita snacks solo de harina refinada"],
                    "plate_method": ["½ pepino o pera", "¼ queso fresco o yogur", "¼ nueces o almendras"],
                    "post_meal_walk": ["minutes": 5, "tip": "Tras el snack, 5 min de movimiento"],
                    "checklist": ["Fruta entera en lugar de zumo", "Yogur griego sin azúcar", "Frutos secos en lugar de galletas"]
                ]
            ),
            StaticSessionBlueprint(
                key: "day_7", title: "Plan para comer fuera", dayNumber: 7, minutes: 18,
                payload: [
                    "carb_awareness": ["Pide verdura o ensalada primero", "Elige proteína a la plancha o al horno"],
                    "plate_method": ["½ ensalada o verdura del menú", "¼ pescado o pollo", "¼ guarnición integral si hay"],
                    "post_meal_walk": ["minutes": 10, "tip": "Paseo de 10 min después de comer fuera"],
                    "checklist": ["Agua antes de pedir", "Evitar bebidas azucaradas", "Compartir postre o omitirlo"]
                ]
            )
        ]
    }

    // MARK: - Anxiety (6)

    private static func anxietySessions() -> [StaticSessionBlueprint] {
        [
            StaticSessionBlueprint(
                key: "session_1", title: "Respiración diafragmática", dayNumber: nil, minutes: 10,
                payload: [
                    "technique": "Respiración 4-6",
                    "steps": [
                        ["instruction": "Mano en el abdomen, hombros sueltos", "duration_seconds": 20],
                        ["instruction": "Inhala 4 seg por la nariz, abdomen sube", "duration_seconds": 60],
                        ["instruction": "Exhala 6 seg por la boca, abdomen baja", "duration_seconds": 90],
                        ["instruction": "Nota cómo baja la tensión", "duration_seconds": 30]
                    ]
                ]
            ),
            StaticSessionBlueprint(
                key: "session_2", title: "Grounding 5-4-3-2-1", dayNumber: nil, minutes: 12,
                payload: [
                    "technique": "Grounding 5-4-3-2-1",
                    "steps": [
                        ["instruction": "Nombra 5 cosas que ves a tu alrededor", "duration_seconds": 45],
                        ["instruction": "Nombra 4 cosas que puedes tocar", "duration_seconds": 40],
                        ["instruction": "Nombra 3 sonidos que oyes", "duration_seconds": 35],
                        ["instruction": "Nombra 2 olores", "duration_seconds": 30],
                        ["instruction": "Nombra 1 sabor (o imagina uno)", "duration_seconds": 25]
                    ]
                ]
            ),
            StaticSessionBlueprint(
                key: "session_3", title: "Exposición gradual", dayNumber: nil, minutes: 15,
                payload: [
                    "technique": "Exposición gradual",
                    "steps": [
                        ["instruction": "Elige una situación que evitas un poco (no la más difícil)", "duration_seconds": 60],
                        ["instruction": "Valora ansiedad 0-10 ahora", "duration_seconds": 30],
                        ["instruction": "Quédate 2 min en la situación o imagínala con detalle", "duration_seconds": 120],
                        ["instruction": "Valora de nuevo: ¿bajó la ansiedad?", "duration_seconds": 45]
                    ]
                ]
            ),
            StaticSessionBlueprint(
                key: "session_4", title: "Pensamiento alternativo", dayNumber: nil, minutes: 12,
                payload: [
                    "technique": "Reencuadre cognitivo",
                    "steps": [
                        ["instruction": "Escribe el pensamiento que te genera ansiedad", "duration_seconds": 60],
                        ["instruction": "¿Qué evidencia lo apoya y qué evidencia no?", "duration_seconds": 90],
                        ["instruction": "Escribe un pensamiento alternativo más equilibrado", "duration_seconds": 90],
                        ["instruction": "Lee el alternativo en voz baja", "duration_seconds": 30]
                    ]
                ]
            ),
            StaticSessionBlueprint(
                key: "session_5", title: "Pausa antes de reaccionar", dayNumber: nil, minutes: 8,
                payload: [
                    "technique": "STOP",
                    "steps": [
                        ["instruction": "Stop — para, no respondas aún", "duration_seconds": 15],
                        ["instruction": "Take a breath — una respiración lenta", "duration_seconds": 20],
                        ["instruction": "Observe — ¿qué sientes en cuerpo y mente?", "duration_seconds": 45],
                        ["instruction": "Proceed — elige la siguiente acción con calma", "duration_seconds": 40]
                    ]
                ]
            ),
            StaticSessionBlueprint(
                key: "session_6", title: "Tensión y relajación", dayNumber: nil, minutes: 14,
                payload: [
                    "technique": "PMR",
                    "steps": [
                        ["instruction": "Tensa hombros 5 seg, suelta 10 seg", "duration_seconds": 20],
                        ["instruction": "Tensa manos y antebrazos 5 seg, suelta 10 seg", "duration_seconds": 20],
                        ["instruction": "Tensa abdomen 5 seg, suelta 10 seg", "duration_seconds": 20],
                        ["instruction": "Tensa piernas 5 seg, suelta 10 seg", "duration_seconds": 20],
                        ["instruction": "Escanea el cuerpo: ¿dónde queda tensión?", "duration_seconds": 60]
                    ]
                ]
            )
        ]
    }

    // MARK: - Sleep (7)

    private static func sleepSessions() -> [StaticSessionBlueprint] {
        [
            StaticSessionBlueprint(
                key: "night_1", title: "Rutina wind-down", dayNumber: 1, minutes: 20,
                payload: ["wind_down_steps": [
                    ["instruction": "Apaga pantallas y baja luces", "duration_minutes": 3],
                    ["instruction": "Respiración 4-7-8 (4 inhala, 7 retén, 8 exhala)", "duration_minutes": 5],
                    ["instruction": "Relaja hombros, mandíbula y manos", "duration_minutes": 5],
                    ["instruction": "Lectura ligera o audio calmante", "duration_minutes": 7]
                ]]
            ),
            StaticSessionBlueprint(
                key: "night_2", title: "Higiene del sueño", dayNumber: 2, minutes: 18,
                payload: ["wind_down_steps": [
                    ["instruction": "Habitación fresca (18-20°C) y oscura", "duration_minutes": 2],
                    ["instruction": "Sin cafeína desde las 14h hoy", "duration_minutes": 1],
                    ["instruction": "Estiramientos suaves de cuello y espalda", "duration_minutes": 6],
                    ["instruction": "Misma hora de acostarte ±30 min", "duration_minutes": 2],
                    ["instruction": "Diario de 3 líneas: qué solté hoy", "duration_minutes": 7]
                ]]
            ),
            StaticSessionBlueprint(
                key: "night_3", title: "Jet lag y viajes", dayNumber: 3, minutes: 15,
                payload: ["wind_down_steps": [
                    ["instruction": "Luz natural por la mañana al despertar", "duration_minutes": 2],
                    ["instruction": "Evita siesta > 20 min", "duration_minutes": 2],
                    ["instruction": "Cena ligera 3 h antes de dormir", "duration_minutes": 3],
                    ["instruction": "Respiración lenta en la cama", "duration_minutes": 8]
                ]]
            ),
            StaticSessionBlueprint(
                key: "night_4", title: "Insomnio puntual", dayNumber: 4, minutes: 22,
                payload: ["wind_down_steps": [
                    ["instruction": "Si no duermes en 20 min, levántate a otra habitación", "duration_minutes": 2],
                    ["instruction": "Luz tenue, sin móvil", "duration_minutes": 2],
                    ["instruction": "Lectura aburrida o respiración", "duration_minutes": 10],
                    ["instruction": "Vuelve a la cama solo con sueño", "duration_minutes": 2],
                    ["instruction": "Grounding 5-4-3-2-1 en la cama", "duration_minutes": 6]
                ]]
            ),
            StaticSessionBlueprint(
                key: "night_5", title: "Despertar sin ansiedad", dayNumber: 5, minutes: 16,
                payload: ["wind_down_steps": [
                    ["instruction": "Prepara ropa y desayuno la noche anterior", "duration_minutes": 3],
                    ["instruction": "Evita revisar email lo primero al despertar", "duration_minutes": 2],
                    ["instruction": "Respiración 4-6 antes de levantarte", "duration_minutes": 5],
                    ["instruction": "Luz natural o paseo corto al amanecer", "duration_minutes": 6]
                ]]
            ),
            StaticSessionBlueprint(
                key: "night_6", title: "Siesta inteligente", dayNumber: 6, minutes: 12,
                payload: ["wind_down_steps": [
                    ["instruction": "Siesta solo antes de las 15h", "duration_minutes": 2],
                    ["instruction": "Máximo 20 min, alarma puesta", "duration_minutes": 2],
                    ["instruction": "Lugar oscuro y fresco", "duration_minutes": 3],
                    ["instruction": "Al despertar: agua y luz", "duration_minutes": 5]
                ]]
            ),
            StaticSessionBlueprint(
                key: "night_7", title: "Revisión semanal del sueño", dayNumber: 7, minutes: 18,
                payload: ["wind_down_steps": [
                    ["instruction": "¿Qué 2 cosas mejoraron tu sueño esta semana?", "duration_minutes": 5],
                    ["instruction": "¿Qué 1 cosa quitarás la próxima semana?", "duration_minutes": 4],
                    ["instruction": "Respiración 4-7-8", "duration_minutes": 5],
                    ["instruction": "Agradecer un momento del día", "duration_minutes": 4]
                ]]
            )
        ]
    }

    // MARK: - Mental (7)

    private static func mentalSessions() -> [StaticSessionBlueprint] {
        let topics: [(String, String, [String])] = [
            ("Registro de pensamientos", "Situación estresante reciente", [
                "¿Qué pasó exactamente?",
                "¿Qué pensamiento automático apareció?",
                "¿Qué emoción sentiste (0-10)?"
            ]),
            ("Activación conductual", "Algo que pospusiste", [
                "¿Qué tarea llevas posponiendo?",
                "¿Cuál es el paso más pequeño posible?",
                "¿Cuándo lo harás hoy?"
            ]),
            ("Autocompasión", "Algo que te criticaste hoy", [
                "¿Qué te dijiste a ti mismo/a?",
                "¿Qué dirías a un amigo en tu situación?",
                "¿Qué necesitas ahora?"
            ]),
            ("Reencuadre cognitivo", "Pensamiento recurrente", [
                "¿Cuál es el pensamiento que se repite?",
                "¿Hay otra forma de verlo?",
                "¿Qué harías si no tuvieras miedo?"
            ]),
            ("Valores y acción", "Lo que más te importa", [
                "¿Qué valor quieres honrar hoy?",
                "¿Qué acción pequeña lo refleja?",
                "¿Qué te lo impidió antes?"
            ]),
            ("Rueda del ánimo", "Cómo te sientes hoy", [
                "¿Cómo está tu energía (0-10)?",
                "¿Qué una cosa mejoraría tu día?",
                "¿A quién podrías escribir hoy?"
            ]),
            ("Gratitud y cierre", "Tres cosas pequeñas", [
                "Tres cosas pequeñas de hoy",
                "Una persona que te ayudó",
                "Una cosa que harás mañana"
            ])
        ]
        return topics.enumerated().map { i, item in
            StaticSessionBlueprint(
                key: "day_\(i + 1)",
                title: item.0,
                dayNumber: i + 1,
                minutes: 15,
                payload: [
                    "journal_prompts": item.2,
                    "cbt_exercise": [
                        "situation": item.1,
                        "prompt_thought": "¿Qué pensamiento aparece?",
                        "prompt_alternative": "¿Hay otra forma de verlo?"
                    ]
                ]
            )
        }
    }

    // MARK: - Habits (14)

    private static func habitsSessions() -> [StaticSessionBlueprint] {
        let week1: [(String, String, String, [String])] = [
            ("Hábito ancla — día 1", "anchor_1", "Después de cepillarte los dientes, haz tu hábito ancla", ["Después de X, hago Y"]),
            ("Diseño del entorno — día 2", "env_1", "Deja el entorno listo la noche anterior", ["Preparar el entorno la noche anterior"]),
            ("Streak de 7 días — día 3", "streak_1", "Celebra 3 días seguidos sin castigarte", ["Celebrar el streak de 3 días"]),
            ("Recuperar tras fallo — día 4", "recover_1", "Si fallas, reinicia al día siguiente sin culpa", ["Fallé el hábito — retomo mañana"]),
            ("Accountability — día 5", "account_1", "Comparte tu objetivo con alguien de confianza", ["Compromiso con alguien en lugar de solo"]),
            ("Revisión semanal — día 6", "review_1", "Revisa el domingo qué funcionó", ["Revisar objetivo semanal el domingo"]),
            ("Consolidación — día 7", "consolidate_1", "Reduce el hábito a 2 minutos si cuesta", ["2 minutos en lugar de posponer"])
        ]
        let week2: [(String, String, String, [String])] = [
            ("Hábito ancla — profundiza", "anchor_2", "Añade un segundo ancla después del café", ["Hábito ancla: después de X, hago Y"]),
            ("Entorno — profundiza", "env_2", "Quita fricción: deja materiales a la vista", ["Preparar el entorno la noche anterior"]),
            ("Streak — profundiza", "streak_2", "Lleva registro visible de tu racha", ["Celebrar el streak de 3 días"]),
            ("Recuperación — profundiza", "recover_2", "Escribe qué aprendiste del tropiezo", ["Fallé el hábito — retomo mañana"]),
            ("Accountability — profundiza", "account_2", "Envía check-in a tu persona de confianza", ["Compromiso con alguien en lugar de solo"]),
            ("Revisión — profundiza", "review_2", "Ajusta el hábito: ¿sigue siendo de 2 min?", ["Revisar objetivo semanal el domingo"]),
            ("Cierre 14 días", "close_14", "Define el hábito para las próximas 2 semanas", ["2 minutos en lugar de posponer"])
        ]
        return (week1 + week2).enumerated().map { i, item in
            StaticSessionBlueprint(
                key: "day_\(i + 1)",
                title: item.0,
                dayNumber: i + 1,
                minutes: 10,
                payload: [
                    "micro_habits": item.3,
                    "stack_tip": item.2
                ]
            )
        }
    }

    // MARK: - Nutrition (7)

    private static func nutritionSessions() -> [StaticSessionBlueprint] {
        [
            StaticSessionBlueprint(
                key: "day_1", title: "Meal prep básico", dayNumber: 1, minutes: 25,
                payload: [
                    "meals": [
                        ["type": "desayuno", "suggestion": "Overnight oats + plátano + chía", "protein_grams": 12, "notes": "Prepara 2 porciones"],
                        ["type": "almuerzo", "suggestion": "Arroz integral + garbanzos + verdura", "protein_grams": 22],
                        ["type": "cena", "suggestion": "Tortilla de verduras + ensalada", "protein_grams": 18]
                    ],
                    "hydration_tip": "Prepara botellas de agua al empezar el meal prep"
                ]
            ),
            StaticSessionBlueprint(
                key: "day_2", title: "Leer etiquetas", dayNumber: 2, minutes: 18,
                payload: [
                    "meals": [
                        ["type": "desayuno", "suggestion": "Tostada integral + aguacate + huevo", "protein_grams": 18],
                        ["type": "almuerzo", "suggestion": "Ensalada de lentejas con vinagreta", "protein_grams": 20],
                        ["type": "cena", "suggestion": "Pescado al horno + brócoli", "protein_grams": 28]
                    ],
                    "hydration_tip": "Evita bebidas azucaradas; agua o infusiones"
                ]
            ),
            StaticSessionBlueprint(
                key: "day_3", title: "Plato equilibrado", dayNumber: 3, minutes: 20,
                payload: [
                    "meals": [
                        ["type": "desayuno", "suggestion": "Yogur griego + frutos rojos + nueces", "protein_grams": 20],
                        ["type": "almuerzo", "suggestion": "Bowl: quinoa, pollo, pepino, tomate", "protein_grams": 32],
                        ["type": "cena", "suggestion": "Verdura salteada + tofu o pavo", "protein_grams": 25]
                    ],
                    "hydration_tip": "Un vaso de agua antes de cada comida"
                ]
            ),
            StaticSessionBlueprint(
                key: "day_4", title: "Comer fuera", dayNumber: 4, minutes: 18,
                payload: [
                    "meals": [
                        ["type": "desayuno", "suggestion": "Huevos revueltos + espinacas", "protein_grams": 22],
                        ["type": "almuerzo", "suggestion": "Restaurante: ensalada + proteína a la plancha", "protein_grams": 30, "notes": "Pide salsa aparte"],
                        ["type": "cena", "suggestion": "Sopa de verduras + pan integral", "protein_grams": 12]
                    ],
                    "hydration_tip": "Agua antes de pedir; evita refrescos"
                ]
            ),
            StaticSessionBlueprint(
                key: "day_5", title: "Hidratación", dayNumber: 5, minutes: 15,
                payload: [
                    "meals": [
                        ["type": "desayuno", "suggestion": "Batido: leche vegetal + proteína + espinaca", "protein_grams": 25],
                        ["type": "almuerzo", "suggestion": "Gazpacho + ensalada de garbanzos", "protein_grams": 18],
                        ["type": "cena", "suggestion": "Poke bowl ligero (pescado, arroz, edamame)", "protein_grams": 28]
                    ],
                    "hydration_tip": "Objetivo orientativo: 6-8 vasos de agua; más si entrenas"
                ]
            ),
            StaticSessionBlueprint(
                key: "day_6", title: "Snacks saludables", dayNumber: 6, minutes: 15,
                payload: [
                    "meals": [
                        ["type": "desayuno", "suggestion": "Requesón + melocotón + canela", "protein_grams": 18],
                        ["type": "almuerzo", "suggestion": "Wrap integral de pavo y verdura", "protein_grams": 26],
                        ["type": "cena", "suggestion": "Revuelto de setas y huevos", "protein_grams": 20]
                    ],
                    "hydration_tip": "Snack: fruta + puñado de frutos secos + agua"
                ]
            ),
            StaticSessionBlueprint(
                key: "day_7", title: "Plan semanal", dayNumber: 7, minutes: 22,
                payload: [
                    "meals": [
                        ["type": "desayuno", "suggestion": "Pan integral + tomate + aceite de oliva + huevo", "protein_grams": 16],
                        ["type": "almuerzo", "suggestion": "Cocido ligero: legumbre + verdura + huevo", "protein_grams": 24],
                        ["type": "cena", "suggestion": "Crema de calabaza + ensalada verde", "protein_grams": 8, "notes": "Orientativo de bienestar, no prescripción médica"]
                    ],
                    "hydration_tip": "Planifica el menú del lunes antes de dormir"
                ]
            )
        ]
    }

    // MARK: - Fitness (4)

    private static func fitnessSessions() -> [StaticSessionBlueprint] {
        [
            StaticSessionBlueprint(
                key: "day_a", title: "Fuerza A — Tren superior", dayNumber: 1, minutes: 45,
                payload: [
                    "warmup": ["Movilidad hombros 2 min", "5 flexiones inclinadas"],
                    "exercises": [
                        ["name": "Flexiones", "muscle": "Pecho", "sets": 3, "reps": "8-12", "rest_seconds": 90],
                        ["name": "Remo con banda", "muscle": "Espalda", "sets": 3, "reps": "10-12", "rest_seconds": 90],
                        ["name": "Press hombro", "muscle": "Hombros", "sets": 3, "reps": "10", "rest_seconds": 60]
                    ],
                    "cooldown": ["Estirar pecho y hombros 3 min"]
                ]
            ),
            StaticSessionBlueprint(
                key: "day_b", title: "Fuerza B — Tren inferior", dayNumber: 2, minutes: 45,
                payload: [
                    "warmup": ["Sentadillas sin peso x10", "Círculos de cadera"],
                    "exercises": [
                        ["name": "Sentadillas", "muscle": "Piernas", "sets": 3, "reps": "10-15", "rest_seconds": 90],
                        ["name": "Zancadas", "muscle": "Piernas", "sets": 3, "reps": "10/pierna", "rest_seconds": 90],
                        ["name": "Puente de glúteos", "muscle": "Glúteos", "sets": 3, "reps": "12", "rest_seconds": 60]
                    ],
                    "cooldown": ["Estirar cuádriceps e isquios"]
                ]
            ),
            StaticSessionBlueprint(
                key: "day_c", title: "Full body + core", dayNumber: 3, minutes: 40,
                payload: [
                    "warmup": ["Marcha en sitio 2 min", "Cat-cow x8"],
                    "exercises": [
                        ["name": "Plancha", "muscle": "Core", "sets": 3, "reps": "30-45s", "rest_seconds": 60],
                        ["name": "Abdominales", "muscle": "Core", "sets": 3, "reps": "12-15", "rest_seconds": 60],
                        ["name": "Burpees modificados", "muscle": "Full body", "sets": 3, "reps": "8", "rest_seconds": 90]
                    ],
                    "cooldown": ["Respiración y estiramientos 5 min"]
                ]
            ),
            StaticSessionBlueprint(
                key: "day_d", title: "Recuperación y movilidad", dayNumber: 4, minutes: 30,
                payload: [
                    "warmup": ["Caminata ligera 3 min", "Círculos de tobillos y muñecas"],
                    "exercises": [
                        ["name": "Estocadas caminando suaves", "muscle": "Movilidad", "sets": 2, "reps": "10/pierna", "rest_seconds": 45],
                        ["name": "Gato-vaca y rotaciones", "muscle": "Espalda", "sets": 2, "reps": "10", "rest_seconds": 30],
                        ["name": "Estiramiento isquios y cadera", "muscle": "Flexibilidad", "sets": 2, "reps": "30s/lado", "rest_seconds": 30]
                    ],
                    "cooldown": ["Respiración diafragmática 5 min", "Hidratación"]
                ]
            )
        ]
    }
}
