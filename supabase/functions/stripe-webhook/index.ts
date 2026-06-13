import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createServiceClient } from "../_shared/supabase.ts";
import { stripeGet, verifyStripeSignature } from "../_shared/stripe.ts";

// Webhook de Stripe: activa premium B2C, crea organizaciones B2B,
// extiende renovaciones y desactiva cancelaciones.
// Desplegar con --no-verify-jwt (Stripe no envía JWT); la seguridad
// la da la verificación de firma con STRIPE_WEBHOOK_SECRET.

function ok(): Response {
  return new Response(JSON.stringify({ received: true }), {
    headers: { "Content-Type": "application/json" },
  });
}

// deno-lint-ignore no-explicit-any
type Client = any;

/** Encuentra o crea un usuario de Supabase por email. Devuelve su id. */
async function findOrCreateUser(serviceClient: Client, email: string): Promise<string> {
  // PostgREST no expone auth.users; usamos la Admin API de GoTrue
  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

  const lookup = await fetch(
    `${supabaseUrl}/auth/v1/admin/users?page=1&per_page=1&filter=${encodeURIComponent(email)}`,
    { headers: { apikey: serviceKey, Authorization: `Bearer ${serviceKey}` } },
  );
  const lookupData = await lookup.json();
  const existing = (lookupData?.users ?? []).find(
    (u: { email?: string }) => u.email?.toLowerCase() === email.toLowerCase(),
  );
  if (existing) return existing.id;

  const created = await fetch(`${supabaseUrl}/auth/v1/admin/users`, {
    method: "POST",
    headers: {
      apikey: serviceKey,
      Authorization: `Bearer ${serviceKey}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({ email, email_confirm: true }),
  });
  const createdData = await created.json();
  if (!created.ok) throw new Error(createdData?.msg ?? "No se pudo crear el usuario");
  return createdData.id;
}

async function activatePremium(
  serviceClient: Client,
  userId: string,
  expiresAt: string,
  productId: string,
  sessionId: string,
  subscriptionId: string | null,
  metadata: Record<string, string>,
) {
  await serviceClient
    .from("profiles")
    .update({
      is_premium: true,
      premium_expires_at: expiresAt,
      acquisition_source: metadata.utm_source ?? "web_funnel",
      acquisition_campaign: metadata.utm_campaign ?? null,
      language: metadata.language ?? "es",
    })
    .eq("id", userId);

  await serviceClient.from("subscriptions").upsert({
    user_id: userId,
    product_id: productId,
    transaction_id: sessionId,
    original_transaction_id: subscriptionId ?? sessionId,
    expires_at: expiresAt,
    is_active: true,
  }, { onConflict: "transaction_id" });
}

function generateOrgCode(): string {
  const chars = "ABCDEFGHJKMNPQRSTUVWXYZ23456789";
  let code = "CAM-";
  for (let i = 0; i < 8; i++) {
    code += chars[Math.floor(Math.random() * chars.length)];
  }
  return code;
}

// deno-lint-ignore no-explicit-any
async function handleCheckoutCompleted(serviceClient: Client, session: any) {
  const metadata: Record<string, string> = session.metadata ?? {};
  const email: string | null = session.customer_details?.email ?? session.customer_email ?? null;
  if (!email) return;

  // Fechas exactas desde la suscripción de Stripe
  let expiresAt = new Date(Date.now() + 37 * 24 * 60 * 60 * 1000).toISOString();
  const subscriptionId: string | null = typeof session.subscription === "string"
    ? session.subscription
    : null;
  if (subscriptionId) {
    try {
      const sub = await stripeGet(`/subscriptions/${subscriptionId}`);
      const periodEnd = (sub.trial_end ?? sub.current_period_end) as number | undefined;
      const currentEnd = sub.current_period_end as number | undefined;
      const end = Math.max(Number(periodEnd ?? 0), Number(currentEnd ?? 0));
      if (end > 0) expiresAt = new Date(end * 1000).toISOString();
    } catch (_) { /* fallback a la estimación */ }
  }

  if (metadata.kind === "b2b") {
    // Crear organización + códigos + usuario admin
    const seats = Math.min(Math.max(Number(metadata.seats) || 5, 1), 500);
    const adminEmail = metadata.admin_email ?? email;

    const { data: org } = await serviceClient
      .from("organizations")
      .insert({
        name: metadata.org_name ?? "Organización",
        admin_email: adminEmail,
        seats,
        premium_days: 365,
      })
      .select("id")
      .single();

    if (org) {
      const rows = Array.from({ length: seats }, () => ({
        org_id: org.id,
        code: generateOrgCode(),
      }));
      await serviceClient.from("org_codes").insert(rows);
    }

    await findOrCreateUser(serviceClient, adminEmail);
    return;
  }

  // B2C: activar premium del usuario
  const userId = await findOrCreateUser(serviceClient, email);
  const plan = metadata.plan === "yearly" ? "yearly" : "monthly";
  await activatePremium(
    serviceClient,
    userId,
    expiresAt,
    `web:stripe:${plan}`,
    String(session.id),
    subscriptionId,
    metadata,
  );

  // Marcar lead convertido y completar recompensa de referido si aplica
  await serviceClient
    .from("web_leads")
    .update({ converted_at: new Date().toISOString() })
    .eq("email", email)
    .is("converted_at", null);
}

// deno-lint-ignore no-explicit-any
async function handleInvoicePaid(serviceClient: Client, invoice: any) {
  const subscriptionId: string | null = typeof invoice.subscription === "string"
    ? invoice.subscription
    : null;
  if (!subscriptionId) return;

  const periodEnd = invoice.lines?.data?.[0]?.period?.end as number | undefined;
  if (!periodEnd) return;
  const expiresAt = new Date(periodEnd * 1000).toISOString();

  const { data: sub } = await serviceClient
    .from("subscriptions")
    .select("user_id")
    .eq("original_transaction_id", subscriptionId)
    .maybeSingle();
  if (!sub) return;

  await serviceClient
    .from("subscriptions")
    .update({ expires_at: expiresAt, is_active: true })
    .eq("original_transaction_id", subscriptionId);

  await serviceClient
    .from("profiles")
    .update({ is_premium: true, premium_expires_at: expiresAt })
    .eq("id", sub.user_id);
}

// deno-lint-ignore no-explicit-any
async function handleSubscriptionDeleted(serviceClient: Client, subscription: any) {
  const subscriptionId = String(subscription.id);

  const { data: sub } = await serviceClient
    .from("subscriptions")
    .select("user_id, expires_at")
    .eq("original_transaction_id", subscriptionId)
    .maybeSingle();
  if (!sub) return;

  await serviceClient
    .from("subscriptions")
    .update({ is_active: false })
    .eq("original_transaction_id", subscriptionId);
  // El premium sigue hasta expires_at; SubscriptionService lo revoca al expirar.
}

serve(async (req) => {
  try {
    const payload = await req.text();
    const secret = Deno.env.get("STRIPE_WEBHOOK_SECRET");
    if (!secret) {
      return new Response(JSON.stringify({ error: "Webhook no configurado" }), { status: 500 });
    }

    const valid = await verifyStripeSignature(
      payload,
      req.headers.get("stripe-signature"),
      secret,
    );
    if (!valid) {
      return new Response(JSON.stringify({ error: "Firma inválida" }), { status: 400 });
    }

    const event = JSON.parse(payload);
    const serviceClient = createServiceClient();

    switch (event.type) {
      case "checkout.session.completed":
        await handleCheckoutCompleted(serviceClient, event.data.object);
        break;
      case "invoice.paid":
        await handleInvoicePaid(serviceClient, event.data.object);
        break;
      case "customer.subscription.deleted":
        await handleSubscriptionDeleted(serviceClient, event.data.object);
        break;
      default:
        break;
    }

    return ok();
  } catch (error) {
    const msg = error instanceof Error ? error.message : "Error interno";
    return new Response(JSON.stringify({ error: msg }), { status: 500 });
  }
});
