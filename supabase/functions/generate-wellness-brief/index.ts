import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, handleCors } from "../_shared/cors.ts";
import { callClaude } from "../_shared/claude.ts";
import {
  createSupabaseClient,
  createServiceClient,
  getUserId,
  isUserPremium,
} from "../_shared/supabase.ts";

serve(async (req) => {
  const corsResponse = handleCors(req);
  if (corsResponse) return corsResponse;

  try {
    const authHeader = req.headers.get("Authorization");
    const supabase = createSupabaseClient(authHeader);
    const serviceClient = createServiceClient();
    const userId = await getUserId(supabase);

    const { regenerate = false } = await req.json().catch(() => ({}));

    const { data: profile } = await serviceClient
      .from("profiles")
      .select("is_premium, premium_expires_at, active_module, current_streak, clarity_level")
      .eq("id", userId)
      .single();

    const isPremium = isUserPremium(profile);
    const cacheHours = isPremium ? 24 : 168;
    const since = new Date(Date.now() - cacheHours * 60 * 60 * 1000).toISOString();

    if (!regenerate) {
      const { data: existing } = await serviceClient
        .from("health_insights")
        .select("*")
        .eq("user_id", userId)
        .eq("insight_type", "weekly_brief")
        .gte("created_at", since)
        .order("created_at", { ascending: false })
        .limit(1)
        .maybeSingle();

      if (existing) {
        return new Response(JSON.stringify({ insight: existing, cached: true }), {
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }
    }

    const weekAgo = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString();

    const [
      sessionLogsRes,
      cravingsRes,
      healthRes,
      devicesRes,
      healthProfileRes,
      foodRes,
      modulesRes,
      plansRes,
    ] = await Promise.all([
      serviceClient
        .from("session_logs")
        .select("completed_at, session_id")
        .eq("user_id", userId)
        .gte("created_at", weekAgo),
      serviceClient
        .from("craving_logs")
        .select("trigger_type, outcome, logged_at")
        .eq("user_id", userId)
        .gte("logged_at", weekAgo),
      serviceClient
        .from("health_snapshots")
        .select("sleep_hours, steps, hrv_avg, raw_data, snapshot_date")
        .eq("user_id", userId)
        .gte("snapshot_date", weekAgo.slice(0, 10))
        .order("snapshot_date", { ascending: false })
        .limit(7),
      serviceClient
        .from("health_device_sources")
        .select("source_key, display_name, last_seen_at, metrics_available")
        .eq("user_id", userId)
        .order("last_seen_at", { ascending: false })
        .limit(8),
      serviceClient
        .from("health_profiles")
        .select("conditions, dietary_flags")
        .eq("user_id", userId)
        .maybeSingle(),
      serviceClient
        .from("food_logs")
        .select("sugar_grams, carbs_grams, glycemic_note, logged_at")
        .eq("user_id", userId)
        .gte("logged_at", weekAgo),
      serviceClient.from("user_modules").select("module, current_streak").eq("user_id", userId),
      serviceClient.from("module_plans").select("module, title, module_sessions(id)").eq("user_id", userId),
    ]);

    const sessionLogs = sessionLogsRes.data ?? [];
    const cravings = cravingsRes.data ?? [];
    const healthSnapshots = healthRes.data ?? [];
    const connectedDevices = devicesRes.data ?? [];
    const healthProfile = healthProfileRes.data;
    const foodLogs = foodRes.data ?? [];
    const userModules = modulesRes.data ?? [];
    const plans = plansRes.data ?? [];

    const completedSessions = sessionLogs.filter((l) => l.completed_at).length;
    const sosCount = cravings.length;
    const avgSleep = healthSnapshots.length
      ? healthSnapshots.reduce((s, h) => s + (h.sleep_hours ?? 0), 0) / healthSnapshots.length
      : null;
    const avgSugar = foodLogs.length
      ? foodLogs.reduce((s, f) => s + (f.sugar_grams ?? 0), 0) / foodLogs.length
      : null;

    const correlationData = {
      completed_sessions: completedSessions,
      sos_count: sosCount,
      avg_sleep_hours: avgSleep,
      avg_sugar_grams: avgSugar,
      food_log_count: foodLogs.length,
      health_conditions: healthProfile?.conditions ?? [],
      dietary_flags: healthProfile?.dietary_flags ?? {},
      module_streaks: userModules,
      active_module: profile?.active_module,
      connected_devices: connectedDevices.map((d) => ({
        name: d.display_name,
        metrics: d.metrics_available,
        last_seen: d.last_seen_at,
      })),
      health_raw_summary: healthSnapshots.map((h) => {
        const raw = h.raw_data as Record<string, unknown> | undefined;
        return {
          date: h.snapshot_date,
          sleep: h.sleep_hours,
          steps: h.steps,
          hrv: h.hrv_avg,
          glucose_count: raw?.glucose_readings_count,
          resting_hr: raw?.resting_hr,
        };
      }),
      plans: plans.map((p) => ({
        module: p.module,
        title: p.title,
        total_sessions: p.module_sessions?.length ?? 0,
      })),
    };

    const prompt = `Genera un brief semanal de bienestar en español para Camilia.
Responde SOLO JSON válido:
{
  "title": "string corto",
  "body": "2-4 frases conectando patrones",
  "correlations": ["string", "string"]
}
Datos de la semana:
${JSON.stringify(correlationData, null, 2)}
Conecta sueño, SOS, sesiones completadas, comidas registradas y condiciones de salud si existen.
Si hay menos de 2 días de datos de comida y el usuario tiene condiciones glucémicas, sé honesto: "aún no hay suficientes registros para ver patrones".
Tono compasivo, sin culpa. Sin consejo médico ni insulina.`;

    const response = await callClaude(prompt, [{ role: "user", content: "Genera mi brief semanal." }], {
      maxTokens: 512,
    });

    let parsed: { title: string; body: string; correlations?: string[] };
    try {
      const cleaned = response.replace(/```json\n?|\n?```/g, "").trim();
      parsed = JSON.parse(cleaned);
    } catch {
      parsed = {
        title: "Tu semana Camilia",
        body: `Completaste ${completedSessions} sesiones y usaste SOS ${sosCount} veces esta semana. Sigue con pequeños pasos.`,
        correlations: [],
      };
    }

    const { data: insight, error } = await serviceClient
      .from("health_insights")
      .insert({
        user_id: userId,
        insight_type: "weekly_brief",
        title: parsed.title,
        body: parsed.body,
        correlation_data: { ...correlationData, correlations: parsed.correlations ?? [] },
      })
      .select("*")
      .single();

    if (error) throw error;

    return new Response(JSON.stringify({ insight, cached: false }), {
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
