import { NextRequest, NextResponse } from "next/server";
import Stripe from "stripe";
import { requireBusinessOwner, siteUrl } from "@/lib/server-auth";

const stripe = new Stripe(process.env.STRIPE_SECRET_KEY!, {
  apiVersion: "2024-04-10",
});

export async function POST(req: NextRequest) {
  try {
    const { businessId } = await req.json().catch(() => ({}));
    // The customer comes from the signed-in owner's business, never from the request.
    const auth = await requireBusinessOwner(req, typeof businessId === "string" ? businessId : undefined);
    if ("error" in auth) return NextResponse.json({ error: auth.error }, { status: auth.status });
    if (!auth.business.stripe_customer_id) {
      return NextResponse.json({ error: "No active subscription to manage" }, { status: 400 });
    }

    const session = await stripe.billingPortal.sessions.create({
      customer: auth.business.stripe_customer_id,
      return_url: `${siteUrl(req)}/dashboard/subscription`,
    });
    return NextResponse.json({ url: session.url });
  } catch (error) {
    console.error("Portal error:", error);
    return NextResponse.json({ error: "Failed to open billing portal" }, { status: 500 });
  }
}
