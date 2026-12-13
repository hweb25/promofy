// Supabase Edge Function: send-notification
// "Send me a test push" for the signed-in user: picks a live deal and pushes it
// to the caller's own phone through Firebase, exactly like a real deal alert.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { corsHeaders, dealDetails, dealHeadline, discountLabel, json, pushConfigured, sendDealPush } from "../_shared/fcm.ts";

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });

  try {
    const admin = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    const jwt = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
    const { data: { user } } = await admin.auth.getUser(jwt);
    if (!user) return json({ error: "Inicia sesión primero" }, 401);

    if (!pushConfigured()) return json({ error: "push_not_configured" }, 503);

    const { data: profile } = await admin
      .from("profiles").select("push_token, device_platform").eq("id", user.id).single();
    if (!profile?.push_token) return json({ error: "no_push_token" }, 400);

    const { data: promo } = await admin
      .from("promotions")
      .select("id, title, description, ends_at, image_url, discount_type, discount_value, businesses!inner(name, logo_url)")
      .eq("status", "active")
      .not("image_url", "is", null)
      .lte("starts_at", new Date().toISOString())
      .gte("ends_at", new Date().toISOString())
      .limit(1)
      .maybeSingle();

    // deno-lint-ignore no-explicit-any
    const biz = (promo as any)?.businesses;
    const label = discountLabel(promo?.discount_type, promo?.discount_value, promo?.title);
    const result = await sendDealPush(profile.push_token, profile.device_platform, {
      title: promo ? dealHeadline(promo.discount_type, promo.discount_value, biz?.name ?? "Promofy") : "¡Las notificaciones de Promofy funcionan! 🎉",
      body: promo ? dealDetails(promo) : "Recibirás alertas de ofertas como esta.",
      promotion_id: promo?.id,
      image_url: promo?.image_url,
      business_logo: biz?.logo_url,
      business_name: biz?.name,
      discount_label: promo ? label : null,
    });

    if (result === "invalid_token") {
      await admin.from("profiles").update({ push_token: null }).eq("id", user.id);
      return json({ error: "push_token_expired" }, 410);
    }
    return json({ success: true });
  } catch (err) {
    return json({ error: (err as Error).message }, 500);
  }
});
