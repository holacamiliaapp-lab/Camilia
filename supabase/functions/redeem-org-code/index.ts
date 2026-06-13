import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, handleCors } from "../_shared/cors.ts";
import {
  createSupabaseClient,
  createServiceClient,
  getUserId,
} from "../_shared/supabase.ts";

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

// Canje de código de empresa: valida el código, ocupa una plaza
// y activa premium con origen b2b durante organization.premium_days.
serve(async (req) => {
  const corsResponse = handleCors(req);
  if (corsResponse) return corsResponse;

  try {
    const authHeader = req.headers.get("Authorization");
    const supabase = createSupabaseClient(authHeader);
    const serviceClient = createServiceClient();
    const userId = await getUserId(supabase);

    const { code } = await req.json();
    if (!code?.trim()) return json({ error: "Código requerido" }, 400);

    const { data: orgCode } = await serviceClient
      .from("org_codes")
      .select("*, organizations(id, name, seats, premium_days)")
      .eq("code", code.trim().toUpperCase())
      .maybeSingle();

    if (!orgCode) return json({ error: "Código de empresa no válido" }, 404);
    if (orgCode.redeemed_by) return json({ error: "Este código ya fue usado" }, 409);
    if (new Date(orgCode.expires_at) < new Date()) {
      return json({ error: "Este código ha caducado" }, 410);
    }

    const org = orgCode.organizations;
    if (!org) return json({ error: "Organización no encontrada" }, 404);

    // Verificar plazas disponibles
    const { count: usedSeats } = await serviceClient
      .from("org_members")
      .select("id", { count: "exact", head: true })
      .eq("org_id", org.id);

    if ((usedSeats ?? 0) >= org.seats) {
      return json({ error: "No quedan plazas disponibles en esta organización" }, 409);
    }

    // Evitar doble canje del mismo usuario en la misma org
    const { data: existingMember } = await serviceClient
      .from("org_members")
      .select("id")
      .eq("org_id", org.id)
      .eq("user_id", userId)
      .maybeSingle();

    if (existingMember) {
      return json({ error: "Ya eres miembro de esta organización" }, 409);
    }

    // Activar: marcar código, crear membresía, conceder premium
    await serviceClient
      .from("org_codes")
      .update({ redeemed_by: userId, redeemed_at: new Date().toISOString() })
      .eq("id", orgCode.id);

    await serviceClient
      .from("org_members")
      .insert({ org_id: org.id, user_id: userId });

    const { data: profile } = await serviceClient
      .from("profiles")
      .select("premium_expires_at")
      .eq("id", userId)
      .single();

    const base = profile?.premium_expires_at && new Date(profile.premium_expires_at) > new Date()
      ? new Date(profile.premium_expires_at)
      : new Date();
    const newExpiry = new Date(base.getTime() + org.premium_days * 24 * 60 * 60 * 1000);

    await serviceClient
      .from("profiles")
      .update({ is_premium: true, premium_expires_at: newExpiry.toISOString() })
      .eq("id", userId);

    // Registrar origen b2b en subscriptions para trazabilidad
    await serviceClient.from("subscriptions").upsert({
      user_id: userId,
      product_id: `b2b:${org.id}`,
      transaction_id: `org_code:${orgCode.id}`,
      original_transaction_id: `org_code:${orgCode.id}`,
      expires_at: newExpiry.toISOString(),
      is_active: true,
    }, { onConflict: "transaction_id" });

    return json({
      success: true,
      organizationName: org.name,
      premiumUntil: newExpiry.toISOString(),
      message: `¡Bienvenido/a! ${org.name} te regala Camilia Premium.`,
    });
  } catch (error) {
    const msg = error instanceof Error ? error.message : "Error interno";
    return json({ error: msg }, 500);
  }
});
