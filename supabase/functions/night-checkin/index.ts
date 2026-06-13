import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, handleCors } from "../_shared/cors.ts";
import { callClaude, parseClaudeJson, languageInstruction } from "../_shared/claude.ts";
import {
  createSupabaseClient,
  createServiceClient,
  getUserId,
} from "../_shared/supabase.ts";

serve(async (req) => {
  const corsResponse = handleCors(req);
  if (corsResponse) return corsResponse;

  try {
    const authHeader = req.headers.get("Authorization");
    const supabase = createSupabaseClient(authHeader);
    const serviceClient = createServiceClient();
    const userId = await getUserId(supabase);

    const { transcript } = await req.json();
    if (!transcript?.trim()) {
      return new Response(JSON.stringify({ error: "Transcripción requerida" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const { data: profileLang } = await serviceClient
      .from("profiles")
      .select("language")
      .eq("id", userId)
      .single();

    const prompt = `Eres Camilia. El usuario acaba de contarte su día en voz alta (check-in nocturno de bienestar).
Extrae datos y responde con calidez. Responde ÚNICAMENTE JSON válido:
{
  "mood_score": número 1-5 (1 muy mal, 5 muy bien),
  "cravings_mentioned": true/false (menciona antojos, tentaciones o recaídas),
  "wins": ["victoria 1", "victoria 2"] (máximo 3, en sus palabras),
  "summary": "1 frase resumen del día",
  "reply": "2 frases cálidas de Camilia: valida cómo se siente y celebra una victoria. Termina deseando buenas noches."
}
NO des consejo médico ni diagnostiques.${languageInstruction(profileLang?.language)}`;

    let extracted: Record<string, unknown>;
    try {
      const response = await callClaude(
        prompt,
        [{ role: "user", content: transcript }],
        { maxTokens: 400 },
      );
      extracted = parseClaudeJson(response);
    } catch {
      extracted = {
        mood_score: null,
        cravings_mentioned: false,
        wins: [],
        summary: transcript.slice(0, 140),
        reply: "Gracias por contarme tu día. Descansa, mañana seguimos juntas.",
      };
    }

    const { data: row } = await serviceClient
      .from("night_checkins")
      .upsert({
        user_id: userId,
        transcript,
        mood_score: extracted.mood_score ?? null,
        cravings_mentioned: extracted.cravings_mentioned ?? false,
        wins: extracted.wins ?? [],
        summary: extracted.summary ?? null,
        checkin_date: new Date().toISOString().slice(0, 10),
      }, { onConflict: "user_id,checkin_date" })
      .select()
      .single();

    return new Response(
      JSON.stringify({ checkin: row, reply: extracted.reply ?? "Buenas noches." }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  } catch (error) {
    const msg = error instanceof Error ? error.message : "Error interno";
    return new Response(JSON.stringify({ error: msg }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
