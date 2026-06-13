import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, handleCors } from "../_shared/cors.ts";
import { createSupabaseClient, createServiceClient } from "../_shared/supabase.ts";

// Dashboard interno de crecimiento. Solo para emails en ADMIN_EMAILS
// (secret de Supabase, lista separada por comas).

// Precios para estimar MRR (mensualizado)
const MONTHLY_VALUE: Record<string, number> = {
  "com.camilia.app.premium.monthly": 12.99,
  "com.camilia.app.premium.yearly": 109.99 / 12,
  "com.camilia.app.premium.duo": 14.99,
  "web:stripe:monthly": 12.99,
  "web:stripe:yearly": 109.99 / 12,
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

serve(async (req) => {
  const corsResponse = handleCors(req);
  if (corsResponse) return corsResponse;

  try {
    const authHeader = req.headers.get("Authorization");
    const supabase = createSupabaseClient(authHeader);
    const serviceClient = createServiceClient();

    const { data: userData, error: userError } = await supabase.auth.getUser();
    if (userError || !userData?.user?.email) {
      return json({ error: "No autorizado" }, 401);
    }

    const adminEmails = (Deno.env.get("ADMIN_EMAILS") ?? "")
      .split(",")
      .map((e) => e.trim().toLowerCase())
      .filter(Boolean);

    if (!adminEmails.includes(userData.user.email.toLowerCase())) {
      return json({ error: "Acceso restringido a administradores" }, 403);
    }

    const now = Date.now();
    const dayAgo = new Date(now - 24 * 60 * 60 * 1000).toISOString();
    const weekAgo = new Date(now - 7 * 24 * 60 * 60 * 1000).toISOString();
    const monthAgo = new Date(now - 30 * 24 * 60 * 60 * 1000).toISOString();
    const nowIso = new Date(now).toISOString();

    const [
      profilesRes,
      newProfilesRes,
      activeSubsRes,
      expiredSubsRes,
      dauRes,
      wauRes,
      paywallRes,
      leadsRes,
      sourcesRes,
      waitlistRes,
      whoopWaitlistRes,
    ] = await Promise.all([
      serviceClient.from("profiles").select("id", { count: "exact", head: true }),
      serviceClient.from("profiles").select("id", { count: "exact", head: true })
        .gte("created_at", monthAgo),
      serviceClient.from("subscriptions").select("product_id, user_id")
        .eq("is_active", true).gt("expires_at", nowIso),
      serviceClient.from("subscriptions").select("id", { count: "exact", head: true })
        .lt("expires_at", nowIso).gte("expires_at", monthAgo),
      serviceClient.from("usage_events").select("user_id").gte("created_at", dayAgo),
      serviceClient.from("usage_events").select("user_id").gte("created_at", weekAgo),
      serviceClient.from("usage_events").select("id", { count: "exact", head: true })
        .eq("event_type", "paywall_shown").gte("created_at", monthAgo),
      serviceClient.from("web_leads").select("converted_at, created_at")
        .gte("created_at", monthAgo),
      serviceClient.from("profiles").select("acquisition_source, is_premium"),
      serviceClient.from("waitlist").select("id", { count: "exact", head: true })
        .eq("product", "coach_plus"),
      serviceClient.from("waitlist").select("id", { count: "exact", head: true })
        .eq("product", "whoop_api"),
    ]);

    // MRR estimado a partir de suscripciones activas
    const activeSubs = activeSubsRes.data ?? [];
    let mrr = 0;
    const byProduct: Record<string, number> = {};
    for (const sub of activeSubs) {
      const value = MONTHLY_VALUE[sub.product_id] ?? 0;
      mrr += value;
      byProduct[sub.product_id] = (byProduct[sub.product_id] ?? 0) + 1;
    }

    const dau = new Set((dauRes.data ?? []).map((r) => r.user_id)).size;
    const wau = new Set((wauRes.data ?? []).map((r) => r.user_id)).size;

    // Funnel por fuente de adquisición (orgánico = sin fuente)
    const sourceFunnel: Record<string, { users: number; premium: number }> = {};
    for (const profile of sourcesRes.data ?? []) {
      const source = profile.acquisition_source ?? "organic";
      sourceFunnel[source] ??= { users: 0, premium: 0 };
      sourceFunnel[source].users += 1;
      if (profile.is_premium) sourceFunnel[source].premium += 1;
    }

    const leads = leadsRes.data ?? [];
    const totalUsers = profilesRes.count ?? 0;
    const payingUsers = new Set(activeSubs.map((s) => s.user_id)).size;

    return json({
      generatedAt: nowIso,
      revenue: {
        mrrEstimate: Math.round(mrr * 100) / 100,
        activeSubscriptions: activeSubs.length,
        byProduct,
        expiredLast30d: expiredSubsRes.count ?? 0,
      },
      users: {
        total: totalUsers,
        newLast30d: newProfilesRes.count ?? 0,
        paying: payingUsers,
        payingRate: totalUsers > 0 ? Math.round((payingUsers / totalUsers) * 1000) / 10 : 0,
        dau,
        wau,
      },
      funnel: {
        paywallShownLast30d: paywallRes.count ?? 0,
        webLeadsLast30d: leads.length,
        webLeadsConverted: leads.filter((l) => l.converted_at).length,
        bySource: sourceFunnel,
      },
      waitlist: {
        coachPlus: waitlistRes.count ?? 0,
        whoopApi: whoopWaitlistRes.count ?? 0,
      },
    });
  } catch (error) {
    const msg = error instanceof Error ? error.message : "Error interno";
    return json({ error: msg }, 500);
  }
});
