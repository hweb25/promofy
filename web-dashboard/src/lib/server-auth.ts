import { NextRequest } from "next/server";
import { createClient, User } from "@supabase/supabase-js";

// Server-only Supabase client (service role). Never import this from a page.
export const supabaseAdmin = createClient(
  process.env.NEXT_PUBLIC_SUPABASE_URL!,
  process.env.SUPABASE_SERVICE_ROLE_KEY!,
  { auth: { persistSession: false, autoRefreshToken: false } }
);

export type OwnedBusiness = { id: string; name: string; stripe_customer_id: string | null };

/**
 * The signed-in user (from "Authorization: Bearer <supabase access token>")
 * and the business they own. Returns null when the token is missing/invalid
 * or the business isn't theirs, so API routes can answer 401/403.
 */
export async function requireBusinessOwner(
  req: NextRequest,
  businessId?: string
): Promise<{ user: User; business: OwnedBusiness } | { error: string; status: number }> {
  const token = (req.headers.get("authorization") ?? "").replace(/^Bearer\s+/i, "");
  if (!token) return { error: "Sign in first", status: 401 };

  const { data, error } = await supabaseAdmin.auth.getUser(token);
  if (error || !data.user) return { error: "Sign in first", status: 401 };

  let query = supabaseAdmin
    .from("businesses")
    .select("id, name, stripe_customer_id")
    .eq("owner_id", data.user.id);
  if (businessId) query = query.eq("id", businessId);
  const { data: business } = await query.order("created_at", { ascending: false }).limit(1).maybeSingle();
  if (!business) return { error: "Business not found", status: 403 };

  return { user: data.user, business: business as OwnedBusiness };
}

/** Where Stripe sends people back: the configured site, else this request's origin. */
export function siteUrl(req: NextRequest): string {
  return (process.env.SITE_URL || req.nextUrl.origin).replace(/\/$/, "");
}
