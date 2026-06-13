import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, handleCors } from "../_shared/cors.ts";
import { callClaude } from "../_shared/claude.ts";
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

    const since = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000).toISOString();

    const [profileRes, healthRes, foodRes, cravingsRes, relapsesRes, sessionsRes, modulesRes] =
      await Promise.all([
        serviceClient.from("profiles").select("*").eq("id", userId).single(),
        serviceClient.from("health_profiles").select("*").eq("user_id", userId).maybeSingle(),
        serviceClient.from("food_logs").select("*").eq("user_id", userId).gte("logged_at", since).order("logged_at", { ascending: false }),
        serviceClient.from("craving_logs").select("*").eq("user_id", userId).gte("logged_at", since),
        serviceClient.from("relapse_events").select("*").eq("user_id", userId).gte("logged_at", since),
        serviceClient.from("session_logs").select("*").eq("user_id", userId).gte("created_at", since),
        serviceClient.from("user_modules").select("*").eq("user_id", userId),
      ]);

    const stats = {
      period_days: 30,
      current_streak: profileRes.data?.current_streak ?? 0,
      conditions: healthRes.data?.conditions ?? [],
      food_logs_count: foodRes.data?.length ?? 0,
      cravings_count: cravingsRes.data?.length ?? 0,
      cravings_overcome: (cravingsRes.data ?? []).filter((c) => c.outcome === "overcome").length,
      relapses_count: relapsesRes.data?.length ?? 0,
      sessions_completed: (sessionsRes.data ?? []).filter((s) => s.completed_at).length,
      module_streaks: (modulesRes.data ?? []).map((m) => ({ module: m.module, streak: m.current_streak })),
    };

    const prompt = `Genera un resumen clínico-educativo en español para que el usuario lo comparta con su médico.
NO diagnostiques ni prescribas. Máximo 3 párrafos. Tono profesional y claro.
Datos: ${JSON.stringify(stats)}
Comidas recientes: ${JSON.stringify((foodRes.data ?? []).slice(0, 15))}`;

    const summary = await callClaude(
      prompt,
      [{ role: "user", content: "Escribe el resumen para el informe." }],
      { maxTokens: 1024 },
    );

    return new Response(JSON.stringify({
      summary: summary.trim(),
      stats,
      generated_at: new Date().toISOString(),
      disclaimer: "Camilia no sustituye consejo médico. Este informe es orientativo.",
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
