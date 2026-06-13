const BASE = `Genera contenido personalizado en español. Responde SOLO JSON válido sin markdown.
No diagnostiques. Contenido realista, accionable y seguro.
Incluye "program_overview" (1 párrafo) y "week_theme" (tema de la semana) en la raíz del JSON.
Si el contexto del usuario incluye micro_hábitos o swaps, úsalos en checklist/meals/challenges.`;

export const MODULE_CONTENT_PROMPTS: Record<string, string> = {
  fitness: `${BASE}
MÓDULO: Gimnasio
Schema:
{
  "program_title": "string",
  "goal": "string",
  "sessions": [
    {
      "id": "day_a",
      "title": "string",
      "duration_minutes": 45,
      "warmup": ["string"],
      "exercises": [
        {"name": "string", "muscle": "string", "sets": 3, "reps": "8-10", "rest_seconds": 90, "notes": "string"}
      ],
      "cooldown": ["string"]
    }
  ]
}
Genera 3-4 sesiones de entrenamiento (split semanal). Incluye ejercicios con series y repeticiones.`,

  sugar: `${BASE}
MÓDULO: Azúcar
Schema:
{
  "program_title": "string",
  "goal": "string",
  "sessions": [
    {
      "id": "day_1",
      "title": "string",
      "day_number": 1,
      "duration_minutes": 15,
      "challenges": ["string"],
      "anti_craving_exercises": [{"name": "string", "steps": ["string"], "duration_seconds": 120}],
      "checklist": ["string"]
    }
  ]
}
Genera 7 sesiones diarias (día 1-7) con retos y ejercicios anti-antojo.`,

  anxiety: `${BASE}
MÓDULO: Ansiedad
Schema:
{
  "program_title": "string",
  "goal": "string",
  "sessions": [
    {
      "id": "session_1",
      "title": "string",
      "duration_minutes": 10,
      "technique": "string",
      "steps": [{"instruction": "string", "duration_seconds": 30}]
    }
  ]
}
Genera 5 sesiones con técnicas (5-4-3-2-1, respiración 4-7-8, etc.) y pasos temporizados.`,

  sleep: `${BASE}
MÓDULO: Sueño
Schema:
{
  "program_title": "string",
  "goal": "string",
  "sessions": [
    {
      "id": "night_1",
      "title": "string",
      "day_number": 1,
      "duration_minutes": 20,
      "wind_down_steps": [{"instruction": "string", "duration_minutes": 5}]
    }
  ]
}
Genera 7 rutinas nocturnas wind-down.`,

  mental: `${BASE}
MÓDULO: Salud mental
Schema:
{
  "program_title": "string",
  "goal": "string",
  "sessions": [
    {
      "id": "day_1",
      "title": "string",
      "day_number": 1,
      "journal_prompts": ["string"],
      "cbt_exercise": {"situation": "string", "prompt_thought": "string", "prompt_alternative": "string"}
    }
  ]
}
Genera 7 sesiones con prompts de journal y ejercicios CBT.`,

  habits: `${BASE}
MÓDULO: Hábitos
Schema:
{
  "program_title": "string",
  "goal": "string",
  "sessions": [
    {
      "id": "week_1_day_1",
      "title": "string",
      "day_number": 1,
      "micro_habits": ["string"],
      "stack_tip": "string"
    }
  ]
}
Genera 14 sesiones (2 semanas) con micro-hábitos progresivos.`,

  nutrition: `${BASE}
MÓDULO: Nutrición
Schema:
{
  "program_title": "string",
  "goal": "string",
  "sessions": [
    {
      "id": "day_1",
      "title": "string",
      "day_number": 1,
      "meals": [
        {"type": "desayuno|almuerzo|cena|snack", "suggestion": "string", "protein_grams": 20, "notes": "string"}
      ],
      "hydration_tip": "string"
    }
  ]
}
Genera 7 días de plan de comidas con proteína orientativa.`,

  glucose: `${BASE}
MÓDULO: Glucosa (diabetes/prediabetes/SOP)
NO prescribas insulina ni dosis. Contenido educativo y accionable.
Schema:
{
  "program_title": "string",
  "goal": "string",
  "sessions": [
    {
      "id": "day_1",
      "title": "string",
      "day_number": 1,
      "duration_minutes": 15,
      "carb_awareness": ["string"],
      "plate_method": ["verdura", "proteína", "carbohidrato de calidad"],
      "post_meal_walk": {"minutes": 10, "tip": "string"},
      "checklist": ["string"]
    }
  ]
}
Genera 7 sesiones diarias sobre comidas estables, método del plato, caminata post-comida y swaps de bajo impacto glucémico.`,
};

export function getModuleContentPrompt(module: string): string {
  return MODULE_CONTENT_PROMPTS[module] ?? MODULE_CONTENT_PROMPTS.sugar;
}
