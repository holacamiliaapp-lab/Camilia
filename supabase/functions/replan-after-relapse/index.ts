import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, handleCors } from "../_shared/cors.ts";
import { callClaude } from "../_shared/claude.ts";
import {
  createSupabaseClient,
  createServiceClient,
  getUserId,
  buildUserContext,
} from "../_shared/supabase.ts";

serve(async (req) => {
  const corsResponse = handleCors(req);
  if (corsResponse) return corsResponse;

  try {
    const authHeader = req.headers.get("Authorization");
    const supabase = createSupabaseClient(authHeader);
    const serviceClient = createServiceClient();
    const userId = await getUserId(supabase);

    const { module = "sugar", what_happened = "", emotional_state = "" } = await req.json();

    const userContext = await buildUserContext(serviceClient, userId, module);

    const prompt = `Eres Camilia, coach compasivo de bienestar en español.
El usuario tuvo una recaída. NO culpes. Ofrece un micro-hábito MÁS FÁCIL para mañana/hoy y un mensaje breve de apoyo.
Responde SOLO JSON:
{
  "micro_habit": "string (acción de 2 min)",
  "message": "string (1-2 frases empáticas)",
  "coach_prompt": "string (mensaje inicial sugerido para el chat)"
}
${userContext}
Recaída: ${what_happened}
Estado emocional: ${emotional_state}`;

    const response = await callClaude(
      prompt,
      [{ role: "user", content: "Genera el replan sin culpa." }],
      { maxTokens: 512 },
    );

    let parsed: { micro_habit?: string; message?: string; coach_prompt?: string };
    try {
      const cleaned = response.replace(/```json\n?|\n?```/g, "").trim();
      parsed = JSON.parse(cleaned);
    } catch {
      parsed = {
        micro_habit: "Bebe un vaso de agua y respira 3 veces",
        message: "Las recaídas son parte del camino. Hoy un paso más pequeño.",
        coach_prompt: "Tuve una recaída y quiero retomar sin culpa.",
      };
    }

    return new Response(JSON.stringify({
      micro_habit: parsed.micro_habit ?? "Un paso pequeño hoy",
      message: parsed.message ?? "Sin culpa. Retomamos con calma.",
      coach_prompt: parsed.coach_prompt,
    }), {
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
