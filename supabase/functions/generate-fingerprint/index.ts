import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, handleCors } from "../_shared/cors.ts";
import { callClaude } from "../_shared/claude.ts";
import {
  createSupabaseClient,
  createServiceClient,
  getUserId,
} from "../_shared/supabase.ts";

const FINGERPRINT_PROMPT = `Analiza las respuestas del cuestionario y genera un Sugar Fingerprint personalizado.
Responde SOLO con JSON válido (sin markdown) con esta estructura:
{
  "addiction_type": "emotional|boredom|social|hormonal|night|mixed",
  "primary_triggers": ["gatillo1", "gatillo2"],
  "hidden_sugar_sources": ["fuente1", "fuente2"],
  "personalized_protocol": {
    "micro_habits": ["hábito1", "hábito2", "hábito3"],
    "critical_hours": ["hora crítica"],
    "swap_suggestions": ["alternativa1", "alternativa2"]
  },
  "coach_dossier": "Resumen de 2-3 párrafos sobre el perfil emocional y estrategias clave",
  "detox_timeline": [
    {"day": 1, "title": "...", "description": "...", "symptoms": [], "tips": []},
    {"day": 3, "title": "...", "description": "...", "symptoms": [], "tips": []},
    {"day": 7, "title": "...", "description": "...", "symptoms": [], "tips": []},
    {"day": 14, "title": "...", "description": "...", "symptoms": [], "tips": []},
    {"day": 21, "title": "...", "description": "...", "symptoms": [], "tips": []},
    {"day": 30, "title": "...", "description": "...", "symptoms": [], "tips": []},
    {"day": 90, "title": "...", "description": "...", "symptoms": [], "tips": []}
  ]
}`;

serve(async (req) => {
  const corsResponse = handleCors(req);
  if (corsResponse) return corsResponse;

  try {
    const authHeader = req.headers.get("Authorization");
    const supabase = createSupabaseClient(authHeader);
    const serviceClient = createServiceClient();
    const userId = await getUserId(supabase);

    const { answers, preferredTone = "compassionate", healthConditions = [] } = await req.json();

    if (!answers || typeof answers !== "object") {
      return new Response(JSON.stringify({ error: "Respuestas requeridas" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const answersText = JSON.stringify(answers, null, 2);
    const healthNote = healthConditions.length > 0
      ? `\nCondiciones de salud del usuario (adapta swaps y hábitos, sin consejo médico): ${JSON.stringify(healthConditions)}`
      : "";
    const response = await callClaude(
      FINGERPRINT_PROMPT,
      [{ role: "user", content: `Respuestas del cuestionario:\n${answersText}${healthNote}\nTono preferido: ${preferredTone}` }],
      { model: "claude-sonnet-4-20250514", maxTokens: 2048 },
    );

    let fingerprint;
    try {
      const cleaned = response.replace(/```json\n?|\n?```/g, "").trim();
      fingerprint = JSON.parse(cleaned);
    } catch {
      throw new Error("Error al parsear perfil generado");
    }

    await serviceClient.from("sugar_profiles").upsert({
      user_id: userId,
      addiction_type: fingerprint.addiction_type,
      primary_triggers: fingerprint.primary_triggers,
      hidden_sugar_sources: fingerprint.hidden_sugar_sources,
      personalized_protocol: fingerprint.personalized_protocol,
      questionnaire_answers: answers,
      coach_dossier: fingerprint.coach_dossier,
    }, { onConflict: "user_id" });

    if (fingerprint.detox_timeline) {
      for (const milestone of fingerprint.detox_timeline) {
        await serviceClient.from("detox_milestones").upsert({
          user_id: userId,
          day_number: milestone.day,
          title: milestone.title,
          description: milestone.description,
          symptoms: milestone.symptoms ?? [],
          tips: milestone.tips ?? [],
        }, { onConflict: "user_id,day_number" });
      }
    }

    await serviceClient
      .from("profiles")
      .update({
        onboarding_completed: true,
        preferred_tone: preferredTone,
        sugar_free_since: new Date().toISOString(),
      })
      .eq("id", userId);

    return new Response(JSON.stringify({ fingerprint }), {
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
