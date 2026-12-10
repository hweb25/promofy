import { NextRequest, NextResponse } from "next/server";
import Stripe from "stripe";
import { PLANS } from "@/lib/plans";
import { supabaseAdmin } from "@/lib/server-auth";

const stripe = new Stripe(process.env.STRIPE_SECRET_KEY!, {
  apiVersion: "2024-04-10",
});

const TIER_RADIUS: Record<string, number> = Object.fromEntries(PLANS.map((p) => [p.tier, p.radiusMeters]));
const FREE_RADIUS = TIER_RADIUS.free;

export async function POST(req: NextRequest) {
  const body = await req.text();
  const signature = req.headers.get("stripe-signature");
  if (!signature || !process.env.STRIPE_WEBHOOK_SECRET) {
    return NextResponse.json({ error: "Invalid signature" }, { status: 400 });
  }

  let event: Stripe.Event;

  try {
    event = stripe.webhooks.constructEvent(
      body,
      signature,
      process.env.STRIPE_WEBHOOK_SECRET!
    );
  } catch (err: any) {
    console.error("Webhook signature verification failed:", err.message);
    return NextResponse.json({ error: "Invalid signature" }, { status: 400 });
  }

  try {
    switch (event.type) {
      case "checkout.session.completed": {
        const session = event.data.object as Stripe.Checkout.Session;
        const businessId = session.metadata?.business_id;
        const tier = session.metadata?.tier;

        if (businessId && tier) {
          await supabaseAdmin
            .from("businesses")
            .update({
              subscription_tier: tier,
              geofence_radius_meters: TIER_RADIUS[tier] || FREE_RADIUS,
              stripe_customer_id: session.customer as string,
              stripe_subscription_id: session.subscription as string,
            })
            .eq("id", businessId);
        }
        break;
      }

      case "customer.subscription.updated": {
        const subscription = event.data.object as Stripe.Subscription;
        const businessId = subscription.metadata?.business_id;
        const tier = subscription.metadata?.tier;

        if (businessId) {
          const isActive = ["active", "trialing"].includes(
            subscription.status
          );
          await supabaseAdmin
            .from("businesses")
            .update({
              subscription_tier: isActive ? (tier ?? "free") : "free",
              geofence_radius_meters: isActive ? (TIER_RADIUS[tier!] || FREE_RADIUS) : FREE_RADIUS,
            })
            .eq("id", businessId);
        }
        break;
      }

      case "customer.subscription.deleted": {
        const subscription = event.data.object as Stripe.Subscription;
        const businessId = subscription.metadata?.business_id;

        if (businessId) {
          await supabaseAdmin
            .from("businesses")
            .update({
              subscription_tier: "free",
              geofence_radius_meters: FREE_RADIUS,
              stripe_subscription_id: null,
            })
            .eq("id", businessId);
        }
        break;
      }

      case "invoice.payment_failed": {
        const invoice = event.data.object as Stripe.Invoice;
        console.error(
          "Payment failed for customer:",
          invoice.customer,
          "Subscription:",
          (invoice as any).subscription
        );
        break;
      }
    }
  } catch (error) {
    console.error("Webhook handler error:", error);
    return NextResponse.json(
      { error: "Webhook handler failed" },
      { status: 500 }
    );
  }

  return NextResponse.json({ received: true });
}
