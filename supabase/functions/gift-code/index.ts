import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, handleCors } from "../_shared/cors.ts";
import {
  createSupabaseClient,
  createServiceClient,
  getUserId,
} from "../_shared/supabase.ts";

function generateCode(): string {
  // Sin caracteres ambiguos (0/O, 1/I/L)
  const chars = "ABCDEFGHJKMNPQRSTUVWXYZ23456789";
  let code = "";
  for (let i = 0; i < 8; i++) {
    code += chars[Math.floor(Math.random() * chars.length)];
  }
  return code;
}

serve(async (req) => {
  const corsResponse = handleCors(req);
  if (corsResponse) return corsResponse;

  try {
    const authHeader = req.headers.get("Authorization");
    const supabase = createSupabaseClient(authHeader);
    const serviceClient = createServiceClient();
    const userId = await getUserId(supabase);

    const { action, code } = await req.json();

    // Código de referido permanente del usuario + estadísticas
    if (action === "my_referral") {
      let { data: referral } = await serviceClient
        .from("referral_codes")
        .select("code")
        .eq("user_id", userId)
        .maybeSingle();

      if (!referral) {
        // Reintentar ante colisión de código (UNIQUE)
        for (let attempt = 0; attempt < 5 && !referral; attempt++) {
          const { data: inserted } = await serviceClient
            .from("referral_codes")
            .insert({ user_id: userId, code: `AMIGA-${generateCode().slice(0, 6)}` })
            .select("code")
            .maybeSingle();
          referral = inserted;
        }
      }

      const { data: redemptions } = await serviceClient
        .from("referral_redemptions")
        .select("redeemed_at, reward_granted_at")
        .eq("referrer_id", userId);

      return new Response(
        JSON.stringify({
          code: referral?.code ?? null,
          invitedCount: redemptions?.length ?? 0,
          convertedCount: redemptions?.filter((r) => r.reward_granted_at).length ?? 0,
        }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    // Canje de código de referido: 14 días premium para el invitado.
    // El referidor gana 30 días cuando el invitado paga (trigger en subscriptions).
    if (action === "redeem_referral") {
      if (!code?.trim()) {
        return new Response(JSON.stringify({ error: "Código requerido" }), {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      const { data: referral } = await serviceClient
        .from("referral_codes")
        .select("user_id, code")
        .eq("code", code.trim().toUpperCase())
        .maybeSingle();

      if (!referral) {
        return new Response(JSON.stringify({ error: "Código no válido" }), {
          status: 404,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }
      if (referral.user_id === userId) {
        return new Response(JSON.stringify({ error: "No puedes canjear tu propio código" }), {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      // Un canje de referido por usuario (UNIQUE en invited_user_id)
      const { error: redemptionError } = await serviceClient
        .from("referral_redemptions")
        .insert({
          referrer_id: referral.user_id,
          invited_user_id: userId,
          code: referral.code,
        });

      if (redemptionError) {
        return new Response(JSON.stringify({ error: "Ya canjeaste un código de invitación" }), {
          status: 409,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      const { data: profile } = await serviceClient
        .from("profiles")
        .select("premium_expires_at")
        .eq("id", userId)
        .single();

      const base = profile?.premium_expires_at && new Date(profile.premium_expires_at) > new Date()
        ? new Date(profile.premium_expires_at)
        : new Date();
      const newExpiry = new Date(base.getTime() + 14 * 24 * 60 * 60 * 1000);

      await serviceClient
        .from("profiles")
        .update({ is_premium: true, premium_expires_at: newExpiry.toISOString() })
        .eq("id", userId);

      return new Response(
        JSON.stringify({
          success: true,
          premiumUntil: newExpiry.toISOString(),
          message: "¡Código de invitación activado! Tienes 14 días de Premium.",
        }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    if (action === "create") {
      // Solo se gana al certificarse: 56+ días desde sugar_free_since
      const { data: profile } = await serviceClient
        .from("profiles")
        .select("sugar_free_since")
        .eq("id", userId)
        .single();

      const since = profile?.sugar_free_since ? new Date(profile.sugar_free_since) : null;
      const days = since ? Math.floor((Date.now() - since.getTime()) / (24 * 60 * 60 * 1000)) : 0;

      if (days < 56) {
        return new Response(
          JSON.stringify({ error: "El código regalo se desbloquea al completar 8 semanas (56 días)" }),
          { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
        );
      }

      // Reutilizar el código vigente si ya generó uno sin canjear
      const { data: existing } = await serviceClient
        .from("gift_codes")
        .select("code")
        .eq("created_by", userId)
        .is("redeemed_by", null)
        .gte("expires_at", new Date().toISOString())
        .limit(1)
        .maybeSingle();

      if (existing) {
        return new Response(JSON.stringify({ code: existing.code }), {
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      const newCode = generateCode();
      await serviceClient.from("gift_codes").insert({
        code: newCode,
        created_by: userId,
      });

      return new Response(JSON.stringify({ code: newCode }), {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    if (action === "redeem") {
      if (!code?.trim()) {
        return new Response(JSON.stringify({ error: "Código requerido" }), {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      const { data: gift } = await serviceClient
        .from("gift_codes")
        .select("*")
        .eq("code", code.trim().toUpperCase())
        .maybeSingle();

      if (!gift) {
        return new Response(JSON.stringify({ error: "Código no válido" }), {
          status: 404,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }
      if (gift.redeemed_by) {
        return new Response(JSON.stringify({ error: "Este código ya fue canjeado" }), {
          status: 409,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }
      if (new Date(gift.expires_at) < new Date()) {
        return new Response(JSON.stringify({ error: "Este código ha caducado" }), {
          status: 410,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }
      if (gift.created_by === userId) {
        return new Response(JSON.stringify({ error: "No puedes canjear tu propio código" }), {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      const { data: profile } = await serviceClient
        .from("profiles")
        .select("premium_expires_at")
        .eq("id", userId)
        .single();

      const base = profile?.premium_expires_at && new Date(profile.premium_expires_at) > new Date()
        ? new Date(profile.premium_expires_at)
        : new Date();
      const newExpiry = new Date(base.getTime() + gift.reward_days * 24 * 60 * 60 * 1000);

      await serviceClient
        .from("profiles")
        .update({ is_premium: true, premium_expires_at: newExpiry.toISOString() })
        .eq("id", userId);

      await serviceClient
        .from("gift_codes")
        .update({ redeemed_by: userId, redeemed_at: new Date().toISOString() })
        .eq("id", gift.id);

      return new Response(
        JSON.stringify({
          success: true,
          premiumUntil: newExpiry.toISOString(),
          message: `¡Regalo activado! Tienes ${gift.reward_days} días de Premium.`,
        }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    return new Response(JSON.stringify({ error: "Acción no válida" }), {
      status: 400,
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
