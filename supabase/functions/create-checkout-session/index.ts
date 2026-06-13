import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { corsHeaders, handleCors } from "../_shared/cors.ts";
import { stripeRequest } from "../_shared/stripe.ts";

// Crea una sesión de Stripe Checkout para el funnel web (B2C)
// o para Camilia for Teams (B2B, plan=teams con cantidad de plazas).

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
    const {
      plan,
      email,
      language = "es",
      utmSource,
      utmCampaign,
      successUrl,
      cancelUrl,
      seats,
      orgName,
      adminEmail,
    } = await req.json();

    if (!successUrl || !cancelUrl) {
      return json({ error: "successUrl y cancelUrl requeridos" }, 400);
    }

    const params: Record<string, string> = {
      mode: "subscription",
      success_url: `${successUrl}${successUrl.includes("?") ? "&" : "?"}session_id={CHECKOUT_SESSION_ID}`,
      cancel_url: cancelUrl,
      "metadata[language]": language,
      allow_promotion_codes: "true",
    };
    if (utmSource) params["metadata[utm_source]"] = utmSource;
    if (utmCampaign) params["metadata[utm_campaign]"] = utmCampaign;

    if (plan === "monthly" || plan === "yearly") {
      const priceId = plan === "monthly"
        ? Deno.env.get("STRIPE_PRICE_MONTHLY")
        : Deno.env.get("STRIPE_PRICE_YEARLY");
      if (!priceId) return json({ error: `Precio ${plan} no configurado` }, 500);

      params["line_items[0][price]"] = priceId;
      params["line_items[0][quantity]"] = "1";
      params["metadata[plan]"] = plan;
      params["metadata[kind]"] = "b2c";
      if (plan === "monthly") {
        params["subscription_data[trial_period_days]"] = "7";
      }
      if (email) params.customer_email = email;
    } else if (plan === "teams") {
      const priceId = Deno.env.get("STRIPE_PRICE_TEAMS_SEAT");
      if (!priceId) return json({ error: "Precio teams no configurado" }, 500);

      const seatCount = Math.min(Math.max(Number(seats) || 5, 5), 500);
      if (!orgName?.trim() || !adminEmail?.includes("@")) {
        return json({ error: "Nombre de empresa y email de admin requeridos" }, 400);
      }

      params["line_items[0][price]"] = priceId;
      params["line_items[0][quantity]"] = String(seatCount);
      params["metadata[plan]"] = "teams";
      params["metadata[kind]"] = "b2b";
      params["metadata[org_name]"] = orgName.trim().slice(0, 100);
      params["metadata[admin_email]"] = adminEmail.trim().toLowerCase();
      params["metadata[seats]"] = String(seatCount);
      params.customer_email = adminEmail.trim().toLowerCase();
    } else {
      return json({ error: "Plan no válido" }, 400);
    }

    const session = await stripeRequest("/checkout/sessions", params);
    return json({ url: session.url, sessionId: session.id });
  } catch (error) {
    const msg = error instanceof Error ? error.message : "Error interno";
    return json({ error: msg }, 500);
  }
});
