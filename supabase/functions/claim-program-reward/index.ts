import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, handleCors } from "../_shared/cors.ts";
import {
  createSupabaseClient,
  createServiceClient,
  getUserId,
} from "../_shared/supabase.ts";

// Recompensa del Programa 90 días: si el usuario completó >= 80% de sesiones
// del programa al llegar al día 90, recibe 1 mes de premium. Validación en servidor.
serve(async (req) => {
  const corsResponse = handleCors(req);
  if (corsResponse) return corsResponse;

  try {
    const authHeader = req.headers.get("Authorization");
    const supabase = createSupabaseClient(authHeader);
    const serviceClient = createServiceClient();
    const userId = await getUserId(supabase);

    const { data: enrollment } = await serviceClient
      .from("program_enrollments")
      .select("*")
      .eq("user_id", userId)
      .maybeSingle();

    if (!enrollment) {
      return new Response(JSON.stringify({ error: "No estás inscrito en el Programa 90 días" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    if (enrollment.reward_claimed_at) {
      return new Response(JSON.stringify({ error: "Recompensa ya reclamada" }), {
        status: 409,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const startedAt = new Date(enrollment.started_at).getTime();
    const daysElapsed = Math.floor((Date.now() - startedAt) / (24 * 60 * 60 * 1000));

    if (daysElapsed < 90) {
      return new Response(
        JSON.stringify({ error: `Aún no llegas al día 90 (vas por el día ${daysElapsed})`, daysElapsed }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    // Sesiones reales completadas durante la ventana del programa (fuente de verdad: session_logs)
    const { count: completedCount } = await serviceClient
      .from("session_logs")
      .select("id", { count: "exact", head: true })
      .eq("user_id", userId)
      .not("completed_at", "is", null)
      .gte("created_at", enrollment.started_at);

    const targetSessions = 72; // ~80% de un objetivo de 90 sesiones (1/día)
    const completed = completedCount ?? 0;

    if (completed < targetSessions) {
      return new Response(
        JSON.stringify({
          error: `Completaste ${completed} sesiones; necesitas ${targetSessions} para la recompensa`,
          completed,
          target: targetSessions,
        }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    // Conceder 1 mes premium (extiende si ya tiene)
    const { data: profile } = await serviceClient
      .from("profiles")
      .select("premium_expires_at")
      .eq("id", userId)
      .single();

    const base = profile?.premium_expires_at && new Date(profile.premium_expires_at) > new Date()
      ? new Date(profile.premium_expires_at)
      : new Date();
    const newExpiry = new Date(base.getTime() + 30 * 24 * 60 * 60 * 1000);

    await serviceClient
      .from("profiles")
      .update({ is_premium: true, premium_expires_at: newExpiry.toISOString() })
      .eq("id", userId);

    await serviceClient
      .from("program_enrollments")
      .update({ reward_claimed_at: new Date().toISOString() })
      .eq("user_id", userId);

    return new Response(
      JSON.stringify({
        success: true,
        premiumUntil: newExpiry.toISOString(),
        completed,
        message: "¡90 días completados! Tienes 1 mes de Premium de regalo.",
      }),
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
