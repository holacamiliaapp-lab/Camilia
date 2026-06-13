import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, handleCors } from "../_shared/cors.ts";
import { createSupabaseClient, createServiceClient } from "../_shared/supabase.ts";

const MIN_USERS_FOR_METRICS = 5; // k-anonimato: nunca agregados de menos de 5 personas

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function generateOrgCode(): string {
  const chars = "ABCDEFGHJKMNPQRSTUVWXYZ23456789";
  let code = "CAM-";
  for (let i = 0; i < 8; i++) {
    code += chars[Math.floor(Math.random() * chars.length)];
  }
  return code;
}

// Panel B2B: métricas agregadas anónimas + gestión de códigos.
// Solo accesible para el admin de la organización (email del JWT).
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
    const adminEmail = userData.user.email;

    const { data: org } = await serviceClient
      .from("organizations")
      .select("*")
      .eq("admin_email", adminEmail)
      .maybeSingle();

    if (!org) {
      return json({ error: "No administras ninguna organización" }, 403);
    }

    const { action = "metrics", count = 10 } = await req.json().catch(() => ({}));

    if (action === "create_codes") {
      const safeCount = Math.min(Math.max(Number(count) || 1, 1), 50);

      // No emitir más códigos que plazas libres
      const { count: members } = await serviceClient
        .from("org_members")
        .select("id", { count: "exact", head: true })
        .eq("org_id", org.id);
      const { count: pendingCodes } = await serviceClient
        .from("org_codes")
        .select("id", { count: "exact", head: true })
        .eq("org_id", org.id)
        .is("redeemed_by", null);

      const available = org.seats - (members ?? 0) - (pendingCodes ?? 0);
      if (available <= 0) {
        return json({ error: "No quedan plazas libres para emitir más códigos" }, 409);
      }

      const toCreate = Math.min(safeCount, available);
      const rows = Array.from({ length: toCreate }, () => ({
        org_id: org.id,
        code: generateOrgCode(),
      }));

      const { data: created } = await serviceClient
        .from("org_codes")
        .insert(rows)
        .select("code, expires_at");

      return json({ codes: created ?? [] });
    }

    if (action === "list_codes") {
      const { data: codes } = await serviceClient
        .from("org_codes")
        .select("code, redeemed_at, expires_at")
        .eq("org_id", org.id)
        .order("created_at", { ascending: false });

      return json({
        organization: { name: org.name, seats: org.seats },
        codes: (codes ?? []).map((c) => ({
          code: c.code,
          redeemed: Boolean(c.redeemed_at),
          expiresAt: c.expires_at,
        })),
      });
    }

    // action === "metrics": agregados anónimos, nunca datos individuales
    const { data: members } = await serviceClient
      .from("org_members")
      .select("user_id")
      .eq("org_id", org.id);

    const memberIds = (members ?? []).map((m) => m.user_id);
    const seatsUsed = memberIds.length;

    if (seatsUsed < MIN_USERS_FOR_METRICS) {
      return json({
        organization: { name: org.name, seats: org.seats, seatsUsed },
        metrics: null,
        notice: `Las métricas se muestran a partir de ${MIN_USERS_FOR_METRICS} usuarios para proteger el anonimato.`,
      });
    }

    const monthAgo = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000).toISOString();

    const [sessionsRes, cravingsRes, activeRes] = await Promise.all([
      serviceClient
        .from("session_logs")
        .select("id", { count: "exact", head: true })
        .in("user_id", memberIds)
        .not("completed_at", "is", null)
        .gte("created_at", monthAgo),
      serviceClient
        .from("craving_logs")
        .select("id", { count: "exact", head: true })
        .in("user_id", memberIds)
        .eq("outcome", "overcome")
        .gte("logged_at", monthAgo),
      serviceClient
        .from("user_modules")
        .select("user_id, last_check_in")
        .in("user_id", memberIds)
        .gte("last_check_in", monthAgo),
    ]);

    const activeUsers = new Set((activeRes.data ?? []).map((r) => r.user_id)).size;

    return json({
      organization: { name: org.name, seats: org.seats, seatsUsed },
      metrics: {
        activeUsersLast30d: activeUsers,
        sessionsCompletedLast30d: sessionsRes.count ?? 0,
        cravingsOvercomeLast30d: cravingsRes.count ?? 0,
      },
    });
  } catch (error) {
    const msg = error instanceof Error ? error.message : "Error interno";
    return json({ error: msg }, 500);
  }
});
