import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, handleCors } from "../_shared/cors.ts";
import { callClaude } from "../_shared/claude.ts";
import {
  createSupabaseClient,
  createServiceClient,
  getUserId,
} from "../_shared/supabase.ts";

const MODULE_SCHEMA = `Schema JSON:
{
  "profile_type": "tipo_perfil",
  "primary_focus": ["foco1", "foco2"],
  "personalized_protocol": {
    "micro_habits": ["hábito1", "hábito2", "hábito3", "hábito4"],
    "critical_hours": ["hora crítica"],
    "swap_suggestions": ["swap1", "swap2", "swap3"]
  },
  "coach_dossier": "2-3 párrafos en español, compasivo y práctico"
}`;

const MODULE_PROMPTS: Record<string, string> = {
  glucose: `MÓDULO GLUCOSA. Sin consejo médico ni dosis de insulina.
profile_type: glucose_balanced|glucose_low_carb|glucose_emotional
${MODULE_SCHEMA}`,
  anxiety: `MÓDULO ANSIEDAD. Técnicas de grounding, respiración y exposición gradual. Sin diagnóstico clínico.
profile_type: anxiety_social|anxiety_generalized|anxiety_performance|anxiety_health
${MODULE_SCHEMA}`,
  sleep: `MÓDULO SUEÑO. Higiene del sueño, rutinas wind-down, manejo de insomnio puntual.
profile_type: sleep_onset|sleep_maintenance|sleep_schedule|sleep_anxiety
${MODULE_SCHEMA}`,
  mental: `MÓDULO SALUD MENTAL. CBT ligero, activación conductual, autocompasión. Sin sustituir terapia.
profile_type: mental_mood|mental_self_esteem|mental_stress|mental_rumination
${MODULE_SCHEMA}`,
  habits: `MÓDULO HÁBITOS. Tiny habits, diseño de entorno, accountability, recuperación tras fallos.
profile_type: habits_morning|habits_fitness|habits_nutrition|habits_digital
${MODULE_SCHEMA}`,
  nutrition: `MÓDULO NUTRICIÓN. Comidas equilibradas, meal prep, elecciones conscientes. Sin dietas extremas.
profile_type: nutrition_balanced|nutrition_weight|nutrition_intuitive|nutrition_restrictive_recovery
${MODULE_SCHEMA}`,
  fitness: `MÓDULO GIMNASIO. Constancia, progresión, recuperación. Sin prescripción médica de ejercicio.
profile_type: fitness_beginner|fitness_strength|fitness_cardio|fitness_returning
${MODULE_SCHEMA}`,
};

const BASE = `Analiza respuestas del cuestionario y genera perfil personalizado en español.
Responde SOLO JSON válido sin markdown.`;

serve(async (req) => {
  const corsResponse = handleCors(req);
  if (corsResponse) return corsResponse;

  try {
    const authHeader = req.headers.get("Authorization");
    const supabase = createSupabaseClient(authHeader);
    const serviceClient = createServiceClient();
    const userId = await getUserId(supabase);

    const { module, answers, healthConditions = [] } = await req.json();

    if (!module || !answers) {
      return new Response(JSON.stringify({ error: "module y answers requeridos" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const modulePrompt = MODULE_PROMPTS[module] ?? MODULE_PROMPTS.glucose;
    const response = await callClaude(
      `${BASE}\n\n${modulePrompt}`,
      [{
        role: "user",
        content: `Módulo: ${module}\nCondiciones de salud: ${JSON.stringify(healthConditions)}\nRespuestas:\n${JSON.stringify(answers, null, 2)}`,
      }],
      { maxTokens: 1536 },
    );

    const cleaned = response.replace(/```json\n?|\n?```/g, "").trim();
    const profile = JSON.parse(cleaned);

    await serviceClient.from("module_profiles").upsert({
      user_id: userId,
      module,
      payload: profile,
      questionnaire_answers: answers,
      coach_dossier: profile.coach_dossier,
    }, { onConflict: "user_id,module" });

    return new Response(JSON.stringify({ profile }), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (error) {
    const msg = error instanceof Error ? error.message : "Error interno";
    return new Response(JSON.stringify({ error: msg }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
