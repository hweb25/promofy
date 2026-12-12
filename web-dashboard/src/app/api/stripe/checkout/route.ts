import { NextRequest, NextResponse } from "next/server";
import Stripe from "stripe";
import { PLANS } from "@/lib/plans";
import { requireBusinessOwner, siteUrl, supabaseAdmin } from "@/lib/server-auth";

const stripe = new Stripe(process.env.STRIPE_SECRET_KEY!, {
  apiVersion: "2024-04-10",
});

// Paid packages, charged at the price shown on the site (lib/plans.ts), so
// the Stripe account needs no pre-made prices. The webhook reads the tier
// from the subscription's metadata.
const PAID = Object.fromEntries(PLANS.filter((p) => p.price > 0).map((p) => [p.tier, p]));

export async function POST(req: NextRequest) {
  try {
    const { tier, businessId } = await req.json().catch(() => ({}));
    if (typeof tier !== "string" || !Object.prototype.hasOwnProperty.call(PAID, tier)) {
      return NextResponse.json({ error: "Invalid subscription tier" }, { status: 400 });
    }

    // Only the business's own owner can start a checkout for it.
    const auth = await requireBusinessOwner(req, typeof businessId === "string" ? businessId : undefined);
    if ("error" in auth) return NextResponse.json({ error: auth.error }, { status: auth.status });
    const { user, business } = auth;

    let customerId = business.stripe_customer_id;
    if (!customerId) {
      const customer = await stripe.customers.create({
        email: user.email,
        name: business.name,
        metadata: { supabase_user_id: user.id, business_id: business.id },
      });
      customerId = customer.id;
      await supabaseAdmin.from("businesses").update({ stripe_customer_id: customerId }).eq("id", business.id);
    }

    const origin = siteUrl(req);
    const session = await stripe.checkout.sessions.create({
      customer: customerId,
      mode: "subscription",
      payment_method_types: ["card"],
      line_items: [
        {
          quantity: 1,
          price_data: {
            currency: "usd",
            unit_amount: PAID[tier].price * 100,
            recurring: { interval: "month" },
            product_data: { name: `Promofy ${PAID[tier].name}`, metadata: { tier } },
          },
        },
      ],
      success_url: `${origin}/dashboard/subscription?success=true&tier=${tier}`,
      cancel_url: `${origin}/dashboard/subscription?canceled=true`,
      metadata: { business_id: business.id, user_id: user.id, tier },
      subscription_data: { metadata: { business_id: business.id, tier } },
    });

    return NextResponse.json({ url: session.url });
  } catch (error) {
    console.error("Stripe checkout error:", error);
    return NextResponse.json({ error: "Failed to create checkout session" }, { status: 500 });
  }
}
