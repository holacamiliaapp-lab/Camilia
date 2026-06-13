import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, handleCors } from "../_shared/cors.ts";
import {
  createSupabaseClient,
  createServiceClient,
  getUserId,
} from "../_shared/supabase.ts";

function generateInviteCode(): string {
  const chars = "ABCDEFGHJKMNPQRSTUVWXYZ23456789";
  let code = "";
  for (let i = 0; i < 6; i++) {
    code += chars[Math.floor(Math.random() * chars.length)];
  }
  return code;
}

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

// deno-lint-ignore no-explicit-any
async function partnerSummary(serviceClient: any, partnerId: string) {
  const weekAgo = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString();

  const [profileRes, cravingsRes, sessionsRes] = await Promise.all([
    serviceClient
      .from("profiles")
      .select("display_name, current_streak")
      .eq("id", partnerId)
      .single(),
    serviceClient
      .from("craving_logs")
      .select("outcome")
      .eq("user_id", partnerId)
      .eq("outcome", "overcome")
      .gte("logged_at", weekAgo),
    serviceClient
      .from("session_logs")
      .select("completed_at")
      .eq("user_id", partnerId)
      .gte("created_at", weekAgo),
  ]);

  return {
    displayName: profileRes.data?.display_name ?? "Tu compañero/a",
    currentStreak: profileRes.data?.current_streak ?? 0,
    cravingsOvercomeWeek: cravingsRes.data?.length ?? 0,
    sessionsCompletedWeek:
      // deno-lint-ignore no-explicit-any
      (sessionsRes.data ?? []).filter((s: any) => s.completed_at).length,
  };
}

serve(async (req) => {
  const corsResponse = handleCors(req);
  if (corsResponse) return corsResponse;

  try {
    const authHeader = req.headers.get("Authorization");
    const supabase = createSupabaseClient(authHeader);
    const serviceClient = createServiceClient();
    const userId = await getUserId(supabase);

    const { action, code, message } = await req.json();

    // Par actual del usuario (pending o active)
    const { data: myPair } = await serviceClient
      .from("duo_pairs")
      .select("*")
      .or(`user_a.eq.${userId},user_b.eq.${userId}`)
      .neq("status", "ended")
      .limit(1)
      .maybeSingle();

    if (action === "status") {
      if (!myPair) return json({ pair: null });

      const partnerId = myPair.user_a === userId ? myPair.user_b : myPair.user_a;
      const partner = myPair.status === "active" && partnerId
        ? await partnerSummary(serviceClient, partnerId)
        : null;

      const { data: nudges } = await serviceClient
        .from("duo_nudges")
        .select("id, message, created_at")
        .eq("to_user", userId)
        .is("seen_at", null)
        .order("created_at", { ascending: false })
        .limit(5);

      return json({
        pair: { inviteCode: myPair.invite_code, status: myPair.status },
        partner,
        pendingNudges: nudges ?? [],
      });
    }

    if (action === "create") {
      if (myPair) {
        return json({ pair: { inviteCode: myPair.invite_code, status: myPair.status } });
      }
      const inviteCode = generateInviteCode();
      await serviceClient.from("duo_pairs").insert({
        user_a: userId,
        invite_code: inviteCode,
      });
      return json({ pair: { inviteCode, status: "pending" } });
    }

    if (action === "join") {
      if (myPair) return json({ error: "Ya tienes un dúo activo" }, 409);
      if (!code?.trim()) return json({ error: "Código requerido" }, 400);

      const { data: pair } = await serviceClient
        .from("duo_pairs")
        .select("*")
        .eq("invite_code", code.trim().toUpperCase())
        .eq("status", "pending")
        .maybeSingle();

      if (!pair) return json({ error: "Código no válido o ya usado" }, 404);
      if (pair.user_a === userId) return json({ error: "No puedes unirte a tu propio dúo" }, 400);

      await serviceClient
        .from("duo_pairs")
        .update({ user_b: userId, status: "active" })
        .eq("id", pair.id);

      return json({ success: true, message: "¡Dúo activado! Ya os acompañáis mutuamente." });
    }

    if (action === "nudge") {
      if (!myPair || myPair.status !== "active") {
        return json({ error: "No tienes un dúo activo" }, 400);
      }
      const partnerId = myPair.user_a === userId ? myPair.user_b : myPair.user_a;
      if (!partnerId) return json({ error: "Tu compañero/a aún no se ha unido" }, 400);

      // Máximo 3 ánimos al día para que sigan siendo especiales
      const todayStart = new Date();
      todayStart.setHours(0, 0, 0, 0);
      const { count } = await serviceClient
        .from("duo_nudges")
        .select("id", { count: "exact", head: true })
        .eq("from_user", userId)
        .gte("created_at", todayStart.toISOString());

      if ((count ?? 0) >= 3) {
        return json({ error: "Ya enviaste 3 ánimos hoy" }, 429);
      }

      await serviceClient.from("duo_nudges").insert({
        pair_id: myPair.id,
        from_user: userId,
        to_user: partnerId,
        message: (message ?? "¡Sigue así! Estoy contigo 💪").slice(0, 200),
      });

      return json({ success: true });
    }

    if (action === "leave") {
      if (!myPair) return json({ error: "No tienes dúo" }, 400);
      await serviceClient
        .from("duo_pairs")
        .update({ status: "ended" })
        .eq("id", myPair.id);
      return json({ success: true });
    }

    return json({ error: "Acción no válida" }, 400);
  } catch (error) {
    const msg = error instanceof Error ? error.message : "Error interno";
    return json({ error: msg }, 500);
  }
});
