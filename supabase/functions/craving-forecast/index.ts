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

    const { regenerate = false } = await req.json().catch(() => ({}));

    // Cache 12h en health_insights
    const since = new Date(Date.now() - 12 * 60 * 60 * 1000).toISOString();
    if (!regenerate) {
      const { data: existing } = await serviceClient
        .from("health_insights")
        .select("*")
        .eq("user_id", userId)
        .eq("insight_type", "craving_forecast")
        .gte("created_at", since)
        .order("created_at", { ascending: false })
        .limit(1)
        .maybeSingle();

      if (existing) {
        return new Response(JSON.stringify({ forecast: existing.correlation_data, cached: true }), {
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }
    }

    const monthAgo = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000).toISOString();
    const [cravingsRes, sugarRes, snapshotRes, checkinRes, devicesRes] = await Promise.all([
      serviceClient
        .from("craving_logs")
        .select("logged_at, trigger_type, outcome, intensity")
        .eq("user_id", userId)
        .gte("logged_at", monthAgo)
        .order("logged_at", { ascending: false }),
      serviceClient
        .from("sugar_profiles")
        .select("personalized_protocol, primary_triggers")
        .eq("user_id", userId)
        .maybeSingle(),
      serviceClient
        .from("health_snapshots")
        .select("sleep_hours, snapshot_date, raw_data, hrv_avg")
        .eq("user_id", userId)
        .order("snapshot_date", { ascending: false })
        .limit(1),
      serviceClient
        .from("health_device_sources")
        .select("source_key, display_name, last_seen_at, metrics_available")
        .eq("user_id", userId)
        .order("last_seen_at", { ascending: false })
        .limit(6),
      serviceClient
        .from("night_checkins")
        .select("mood_score, cravings_mentioned, summary, checkin_date")
        .eq("user_id", userId)
        .order("checkin_date", { ascending: false })
        .limit(1),
    ]);

    const cravings = cravingsRes.data ?? [];
    const protocol = sugarRes.data?.personalized_protocol as Record<string, unknown> | undefined;
    const lastSnapshot = snapshotRes.data?.[0] ?? null;
    const lastSleep = lastSnapshot?.sleep_hours ?? null;
    const lastHrv = lastSnapshot?.hrv_avg ?? null;
    const connectedSources = devicesRes.data ?? [];
    const rawData = lastSnapshot?.raw_data as Record<string, unknown> | undefined;
    const lastCheckin = checkinRes.data?.[0] ?? null;

    // Histograma por hora y día de la semana
    const hourCounts: Record<number, number> = {};
    const todayWeekday = new Date().getDay();
    let sameWeekdayCount = 0;
    for (const c of cravings) {
      const d = new Date(c.logged_at);
      hourCounts[d.getHours()] = (hourCounts[d.getHours()] ?? 0) + 1;
      if (d.getDay() === todayWeekday) sameWeekdayCount++;
    }
    const peakHour = Object.entries(hourCounts).sort((a, b) => b[1] - a[1])[0]?.[0] ?? null;

    const dataSummary = {
      total_cravings_30d: cravings.length,
      peak_hour: peakHour,
      same_weekday_cravings: sameWeekdayCount,
      critical_hours_profile: protocol?.critical_hours ?? [],
      primary_triggers: sugarRes.data?.primary_triggers ?? [],
      last_sleep_hours: lastSleep,
      last_hrv: lastHrv,
      connected_devices: connectedSources.map((d) => d.display_name),
      glucose_readings_today: rawData?.glucose_readings_count ?? null,
      resting_hr: rawData?.resting_hr ?? null,
      today_weekday: ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"][todayWeekday],
      last_night_checkin: lastCheckin
        ? {
          mood_score: lastCheckin.mood_score,
          cravings_mentioned: lastCheckin.cravings_mentioned,
          summary: lastCheckin.summary,
          date: lastCheckin.checkin_date,
        }
        : null,
    };

    const prompt = `Eres Camilia. Genera el pronóstico de antojos de HOY para este usuario, como un parte meteorológico breve.
Es una predicción CONDUCTUAL basada en sus patrones, NO médica.
Responde ÚNICAMENTE JSON válido:
{
  "risk_level": "low|medium|high",
  "risk_percent": número 0-100,
  "peak_window": "ej. 17:00-18:00 o null",
  "headline": "1 frase tipo parte del tiempo, en español, max 90 caracteres",
  "reason": "1 frase con la causa probable (sueño, día de la semana, hora crítica)",
  "suggested_action": "1 acción concreta de 2 minutos"
}
Datos: ${JSON.stringify(dataSummary)}`;

    const { data: profileLang } = await serviceClient
      .from("profiles")
      .select("language")
      .eq("id", userId)
      .single();
    const localizedPrompt = prompt + languageInstruction(profileLang?.language);

    let forecast: Record<string, unknown>;
    try {
      const response = await callClaude(
        localizedPrompt,
        [{ role: "user", content: "Genera el pronóstico de hoy. Solo JSON." }],
        { maxTokens: 400 },
      );
      forecast = parseClaudeJson(response);
    } catch {
      forecast = {
        risk_level: cravings.length > 5 ? "medium" : "low",
        risk_percent: cravings.length > 5 ? 50 : 25,
        peak_window: peakHour ? `${peakHour}:00-${Number(peakHour) + 1}:00` : null,
        headline: "Día estable a la vista. Mantén tus básicos.",
        reason: "Pocos datos aún para afinar la predicción.",
        suggested_action: "Bebe agua en tu hora habitual de bajón.",
      };
    }

    await serviceClient.from("health_insights").insert({
      user_id: userId,
      insight_type: "craving_forecast",
      title: String(forecast.headline ?? "Pronóstico de hoy"),
      body: String(forecast.reason ?? ""),
      correlation_data: forecast,
    });

    return new Response(JSON.stringify({ forecast, cached: false }), {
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
