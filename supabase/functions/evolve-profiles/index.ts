import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, handleCors } from "../_shared/cors.ts";
import { callClaude, parseClaudeJson } from "../_shared/claude.ts";
import {
  createSupabaseClient,
  createServiceClient,
  getUserId,
  buildUserContext,
} from "../_shared/supabase.ts";

const MODULE_SCHEMA = `Responde ÚNICAMENTE un objeto JSON válido (sin markdown, sin texto extra):
{
  "profile_type": "string",
  "primary_focus": ["string"],
  "personalized_protocol": {
    "micro_habits": ["string"],
    "critical_hours": ["string"],
    "swap_suggestions": ["string"]
  },
  "coach_dossier": "string"
}`;

const FINGERPRINT_SCHEMA = `Responde ÚNICAMENTE JSON válido (sin markdown):
{
  "addiction_type": "emotional|boredom|social|hormonal|night|mixed",
  "primary_triggers": ["string"],
  "hidden_sugar_sources": ["string"],
  "personalized_protocol": {
    "micro_habits": ["string"],
    "critical_hours": ["string"],
    "swap_suggestions": ["string"]
  },
  "coach_dossier": "string"
}`;

serve(async (req) => {
  const corsResponse = handleCors(req);
  if (corsResponse) return corsResponse;

  try {
    const authHeader = req.headers.get("Authorization");
    const supabase = createSupabaseClient(authHeader);
    const serviceClient = createServiceClient();
    const userId = await getUserId(supabase);

    const { modules = [] } = await req.json().catch(() => ({ modules: [] }));
    const targetModules: string[] = Array.isArray(modules) && modules.length > 0
      ? modules
      : ["sugar"];

    const updated: string[] = [];
    const errors: string[] = [];

    for (const module of targetModules) {
      if (module === "sugar") continue;
      try {
        const userContext = await buildUserContext(serviceClient, userId, module);
        const response = await callClaude(
          `Eres Camilia. Evoluciona el perfil del módulo ${module} según uso reciente. Sin diagnóstico médico.\n${MODULE_SCHEMA}${userContext}`,
          [{ role: "user", content: `Actualiza perfil de ${module}. Solo JSON.` }],
          { maxTokens: 1536 },
        );

        const profile = parseClaudeJson<Record<string, unknown>>(response);

        await serviceClient.from("module_profiles").upsert({
          user_id: userId,
          module,
          payload: profile,
          coach_dossier: profile.coach_dossier,
        }, { onConflict: "user_id,module" });

        updated.push(module);
      } catch (e) {
        errors.push(`${module}: ${e instanceof Error ? e.message : "error"}`);
      }
    }

    if (targetModules.includes("sugar")) {
      try {
        const { data: existingSugar } = await serviceClient
          .from("sugar_profiles")
          .select("*")
          .eq("user_id", userId)
          .maybeSingle();

        if (existingSugar) {
          const userContext = await buildUserContext(serviceClient, userId, "sugar");
          const fpResponse = await callClaude(
            `Actualiza Sugar Fingerprint según uso reciente del usuario.\n${FINGERPRINT_SCHEMA}${userContext}`,
            [{ role: "user", content: "Evoluciona fingerprint de azúcar. Solo JSON." }],
            { maxTokens: 2048 },
          );
          const fingerprint = parseClaudeJson<Record<string, unknown>>(fpResponse);

          const protocol = fingerprint.personalized_protocol as Record<string, unknown> | undefined;

          await serviceClient.from("sugar_profiles").update({
            addiction_type: fingerprint.addiction_type ?? existingSugar.addiction_type,
            primary_triggers: fingerprint.primary_triggers ?? existingSugar.primary_triggers,
            hidden_sugar_sources: fingerprint.hidden_sugar_sources ?? existingSugar.hidden_sugar_sources,
            personalized_protocol: protocol ?? existingSugar.personalized_protocol,
            coach_dossier: fingerprint.coach_dossier ?? existingSugar.coach_dossier,
          }).eq("user_id", userId);
          updated.push("sugar_fingerprint");
        }
      } catch (e) {
        errors.push(`sugar_fingerprint: ${e instanceof Error ? e.message : "error"}`);
      }
    }

    return new Response(JSON.stringify({ updated, errors }), {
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
