// Supabase Edge Function: stripe-webhook
// Handles Stripe subscription events to update business plans.
// Every request must carry a valid Stripe signature (STRIPE_WEBHOOK_SECRET);
// anything else is rejected, so nobody can fake a payment.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

// Plan by Stripe price; radius matches the packages (Local 5 km, Zona 15 km,
// Ciudad 40 km, Estado 300 km).
const TIER_MAP: Record<string, { tier: string; radius: number }> = {
  "price_1TICCK2cfjexrkBqpbr03cXE": { tier: "premium", radius: 15000 },
  "price_1TICCL2cfjexrkBqIFUwYHbg": { tier: "gold", radius: 40000 },
};
const statePrice = Deno.env.get("STRIPE_STATE_PRICE_ID");
if (statePrice) TIER_MAP[statePrice] = { tier: "state", radius: 300000 };
const FREE = { tier: "free", radius: 5000 };

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });

// Stripe signature check (same as stripe.webhooks.constructEvent):
// header "t=<unix>,v1=<hex hmac-sha256 of `${t}.${body}`>", 5 minute tolerance.
async function verifyStripeSignature(body: string, header: string | null, secret: string): Promise<boolean> {
  if (!header) return false;
  const parts = header.split(",").map((p) => p.split("="));
  const t = parts.find(([k]) => k === "t")?.[1];
  const sigs = parts.filter(([k]) => k === "v1").map(([, v]) => v);
  if (!t || sigs.length === 0) return false;
  if (Math.abs(Date.now() / 1000 - Number(t)) > 300) return false;

  const key = await crypto.subtle.importKey(
    "raw", new TextEncoder().encode(secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign"],
  );
  const mac = new Uint8Array(await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(`${t}.${body}`)));
  const expected = Array.from(mac, (b) => b.toString(16).padStart(2, "0")).join("");
  return sigs.some((s) => {
    if (s.length !== expected.length) return false;
    let diff = 0;
    for (let i = 0; i < s.length; i++) diff |= s.charCodeAt(i) ^ expected.charCodeAt(i);
    return diff === 0;
  });
}

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") return json({ error: "method not allowed" }, 405);

  const secret = Deno.env.get("STRIPE_WEBHOOK_SECRET");
  if (!secret) return json({ error: "webhook not configured" }, 503);

  const body = await req.text();
  if (!(await verifyStripeSignature(body, req.headers.get("stripe-signature"), secret))) {
    return json({ error: "invalid signature" }, 400);
  }

  try {
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
    );

    const event = JSON.parse(body);

    switch (event.type) {
      case "checkout.session.completed": {
        const session = event.data.object;
        const customerId = session.customer;
        const subscriptionId = session.subscription;

        // Update business with Stripe IDs
        if (session.metadata?.business_id) {
          await supabase
            .from("businesses")
            .update({
              stripe_customer_id: customerId,
              stripe_subscription_id: subscriptionId,
            })
            .eq("id", session.metadata.business_id);
        }
        break;
      }

      case "customer.subscription.updated":
      case "customer.subscription.created": {
        const subscription = event.data.object;
        const priceId = subscription.items.data[0]?.price?.id;
        const customerId = subscription.customer;

        const active = ["active", "trialing"].includes(subscription.status);
        const tierConfig = (active && TIER_MAP[priceId]) || FREE;

        // Find business by Stripe customer ID
        const { data: business } = await supabase
          .from("businesses")
          .select("id")
          .eq("stripe_customer_id", customerId)
          .single();

        if (business) {
          await supabase
            .from("businesses")
            .update({
              subscription_tier: tierConfig.tier,
              geofence_radius_meters: tierConfig.radius,
              stripe_subscription_id: subscription.id,
              subscription_expires_at: new Date(
                subscription.current_period_end * 1000
              ).toISOString(),
            })
            .eq("id", business.id);
        }
        break;
      }

      case "customer.subscription.deleted": {
        const subscription = event.data.object;
        const customerId = subscription.customer;

        // Downgrade to free
        const { data: business } = await supabase
          .from("businesses")
          .select("id")
          .eq("stripe_customer_id", customerId)
          .single();

        if (business) {
          await supabase
            .from("businesses")
            .update({
              subscription_tier: FREE.tier,
              geofence_radius_meters: FREE.radius,
              stripe_subscription_id: null,
              subscription_expires_at: null,
            })
            .eq("id", business.id);
        }
        break;
      }

      case "invoice.payment_failed": {
        const invoice = event.data.object;
        const customerId = invoice.customer;

        // TODO: Send email notification about failed payment
        console.log(`Payment failed for customer: ${customerId}`);
        break;
      }
    }

    return json({ received: true });
  } catch (err) {
    console.error("Webhook error:", err);
    return json({ error: "webhook handler failed" }, 500);
  }
});
