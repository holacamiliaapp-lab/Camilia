import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, handleCors } from "../_shared/cors.ts";
import { callClaude, withLanguage } from "../_shared/claude.ts";
import { getModuleContentPrompt } from "../_shared/module-content-prompts.ts";
import {
  createSupabaseClient,
  createServiceClient,
  getUserId,
  buildUserContext,
  isUserPremium,
} from "../_shared/supabase.ts";

const VALID_MODULES = new Set([
  "sugar", "glucose", "anxiety", "sleep", "mental", "habits", "nutrition", "fitness",
]);

serve(async (req) => {
  const corsResponse = handleCors(req);
  if (corsResponse) return corsResponse;

  try {
    const authHeader = req.headers.get("Authorization");
    const supabase = createSupabaseClient(authHeader);
    const serviceClient = createServiceClient();
    const userId = await getUserId(supabase);

    const { module, regenerate = false, preferences = {} } = await req.json();

    if (!module || !VALID_MODULES.has(module)) {
      return new Response(JSON.stringify({ error: "Módulo inválido" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const { data: profile } = await serviceClient
      .from("profiles")
      .select("is_premium, premium_expires_at, active_module, language")
      .eq("id", userId)
      .single();

    const isPremium = isUserPremium(profile);

    if (!regenerate) {
      const { data: existing } = await serviceClient
        .from("module_plans")
        .select("*, module_sessions(*)")
        .eq("user_id", userId)
        .eq("module", module)
        .maybeSingle();

      if (existing) {
        return new Response(JSON.stringify({ plan: existing, cached: true }), {
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }
    }

    if (!isPremium && module !== (profile?.active_module ?? "sugar")) {
      return new Response(
        JSON.stringify({ error: "Premium requerido para este módulo", upgradeRequired: true }),
        { status: 403, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    if (regenerate && !isPremium) {
      const { data: existingPlan } = await serviceClient
        .from("module_plans")
        .select("generated_at")
        .eq("user_id", userId)
        .eq("module", module)
        .maybeSingle();

      if (existingPlan?.generated_at) {
        const lastGen = new Date(existingPlan.generated_at).getTime();
        const weekMs = 7 * 24 * 60 * 60 * 1000;
        if (Date.now() - lastGen < weekMs) {
          return new Response(
            JSON.stringify({ error: "Solo puedes regenerar 1 vez por semana en plan gratis" }),
            { status: 429, headers: { ...corsHeaders, "Content-Type": "application/json" } },
          );
        }
      }
    }

    const userContext = await buildUserContext(serviceClient, userId, module);
    const prompt = getModuleContentPrompt(module);
    const prefsText = Object.keys(preferences).length
      ? `\nPreferencias del usuario: ${JSON.stringify(preferences)}`
      : "";

    // Temporada editorial del mes: colorea el plan generado
    const currentMonth = new Date().getMonth() + 1;
    const { data: season } = await serviceClient
      .from("content_seasons")
      .select("theme, prompt_hint")
      .eq("month", currentMonth)
      .eq("is_active", true)
      .limit(1)
      .maybeSingle();
    const seasonText = season?.prompt_hint
      ? `\nTEMPORADA DEL MES («${season.theme}»): ${season.prompt_hint} Integra este tema en los títulos y el enfoque de las sesiones cuando encaje de forma natural.`
      : "";

    const localizedPrompt = withLanguage(
      prompt + userContext + prefsText + seasonText,
      profile?.language,
    );

    const response = await callClaude(
      localizedPrompt,
      [{ role: "user", content: `Genera el plan completo para el módulo ${module}.` }],
      { maxTokens: 4096 },
    );

    let parsed: {
      program_title: string;
      goal?: string;
      sessions: Array<Record<string, unknown>>;
    };

    try {
      const cleaned = response.replace(/```json\n?|\n?```/g, "").trim();
      parsed = JSON.parse(cleaned);
    } catch {
      return new Response(JSON.stringify({ error: "Error parseando plan IA" }), {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    parsed = validateAndFillPlan(module, parsed);

    await serviceClient.from("module_plans").delete().eq("user_id", userId).eq("module", module);

    const { data: plan, error: planError } = await serviceClient
      .from("module_plans")
      .insert({
        user_id: userId,
        module,
        title: parsed.program_title ?? `Plan ${module}`,
        goal: parsed.goal ?? null,
        payload: parsed,
      })
      .select("id")
      .single();

    if (planError || !plan) throw new Error(planError?.message ?? "Error guardando plan");

    const sessions = parsed.sessions ?? [];
    const sessionRows = sessions.map((s, i) => ({
      plan_id: plan.id,
      session_key: String(s.id ?? `session_${i + 1}`),
      title: String(s.title ?? `Sesión ${i + 1}`),
      day_number: typeof s.day_number === "number" ? s.day_number : i + 1,
      duration_minutes: typeof s.duration_minutes === "number" ? s.duration_minutes : null,
      payload: s,
      sort_order: i,
    }));

    if (sessionRows.length > 0) {
      await serviceClient.from("module_sessions").insert(sessionRows);
    }

    const { data: fullPlan } = await serviceClient
      .from("module_plans")
      .select("*, module_sessions(*)")
      .eq("id", plan.id)
      .single();

    return new Response(JSON.stringify({ plan: fullPlan, cached: false }), {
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

function validateAndFillPlan(
  module: string,
  parsed: { program_title: string; goal?: string; sessions: Array<Record<string, unknown>> },
) {
  const sessions = (parsed.sessions ?? []).map((s, i) => {
    const session = { ...s };
    session.title ??= `Sesión ${i + 1}`;
    session.id ??= `session_${i + 1}`;
    if (module === "sugar" || module === "glucose" || module === "habits") {
      session.checklist ??= session.micro_habits ?? ["Revisa tu progreso de hoy"];
    }
    if (module === "anxiety" || module === "sleep") {
      session.steps ??= session.wind_down_steps ?? [
        { instruction: "Respira profundo 3 veces", duration_seconds: 30 },
      ];
    }
    if (module === "mental") {
      session.journal_prompts ??= ["¿Qué emoción predomina hoy?"];
    }
    if (module === "nutrition") {
      session.meals ??= [
        { type: "desayuno", suggestion: "Proteína + fibra", protein_grams: 20 },
      ];
    }
    if (module === "fitness") {
      session.exercises ??= [
        { name: "Sentadilla", muscle: "piernas", sets: 3, reps: "10", rest_seconds: 60 },
      ];
    }
    return session;
  });

  return {
    program_title: parsed.program_title ?? `Plan ${module}`,
    goal: parsed.goal ?? "Mejorar hábitos de forma sostenible",
    program_overview: (parsed as Record<string, unknown>).program_overview,
    week_theme: (parsed as Record<string, unknown>).week_theme,
    sessions,
  };
}
