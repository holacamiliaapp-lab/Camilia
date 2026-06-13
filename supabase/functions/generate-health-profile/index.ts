import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, handleCors } from "../_shared/cors.ts";
import { callClaude } from "../_shared/claude.ts";
import {
  createSupabaseClient,
  createServiceClient,
  getUserId,
} from "../_shared/supabase.ts";

const HEALTH_PROMPT = `Genera un perfil de salud para personalizar nutrición, playbooks y coach.
IMPORTANTE: Camilia NO es médico. No prescribas insulina ni dosis. Contenido educativo y de apoyo.

Responde SOLO JSON válido:
{
  "conditions": ["diabetes_t1|diabetes_t2|prediabetes|hypertension|celiac|pcos"],
  "details": {"monitoreo_glucosa": "cgm|tiras|ninguno", "notas": "string opcional"},
  "dietary_flags": {"gluten_free": boolean, "low_sodium": boolean, "low_gi": boolean},
  "coach_dossier": "2 párrafos en español sobre cómo apoyar a esta persona sin dar consejo médico"
}`;

serve(async (req) => {
  const corsResponse = handleCors(req);
  if (corsResponse) return corsResponse;

  try {
    const authHeader = req.headers.get("Authorization");
    const supabase = createSupabaseClient(authHeader);
    const serviceClient = createServiceClient();
    const userId = await getUserId(supabase);

    const { conditions = [], details = {} } = await req.json();

    const conditionList = Array.isArray(conditions) ? conditions : [];

    let profile;
    if (conditionList.length === 0) {
      profile = {
        conditions: [],
        details: {},
        dietary_flags: { gluten_free: false, low_sodium: false, low_gi: false },
        coach_dossier: "Sin condiciones de salud registradas. Enfoque en bienestar general.",
      };
    } else {
      const response = await callClaude(
        HEALTH_PROMPT,
        [{
          role: "user",
          content: `Condiciones seleccionadas: ${JSON.stringify(conditionList)}\nDetalles: ${JSON.stringify(details)}`,
        }],
        { maxTokens: 1024 },
      );
      const cleaned = response.replace(/```json\n?|\n?```/g, "").trim();
      profile = JSON.parse(cleaned);
      profile.conditions = conditionList;
    }

    await serviceClient.from("health_profiles").upsert({
      user_id: userId,
      conditions: profile.conditions,
      details: profile.details ?? details,
      dietary_flags: profile.dietary_flags ?? {},
      coach_dossier: profile.coach_dossier,
    }, { onConflict: "user_id" });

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
