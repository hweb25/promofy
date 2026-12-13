// Supabase Edge Function: notify-deal
// Called by the database (trigger promotions_notify_live) when a deal goes
// live. Pushes it to phones last seen nearby, with photo, logo and discount.
// Deployed with --no-verify-jwt; protected by the x-promofy-hook secret.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { corsHeaders, dealDetails, dealHeadline, discountLabel, json, pushConfigured, sendDealPush } from "../_shared/fcm.ts";

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });

  const secret = Deno.env.get("PUSH_HOOK_SECRET");
  if (!secret || req.headers.get("x-promofy-hook") !== secret) {
    return json({ error: "forbidden" }, 403);
  }
  if (!pushConfigured()) return json({ sent: 0, reason: "push_not_configured" });

  try {
    const { promotion_id } = await req.json();
    if (!promotion_id) return json({ error: "promotion_id required" }, 400);

    const db = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    const { data: promo, error } = await db
      .from("promotions")
      .select("id, business_id, title, description, ends_at, image_url, discount_type, discount_value, businesses!inner(name, logo_url, city)")
      .eq("id", promotion_id)
      .single();
    if (error || !promo) return json({ error: "promotion not found" }, 404);

    // deno-lint-ignore no-explicit-any
    const biz = (promo as any).businesses;
    const label = discountLabel(promo.discount_type, promo.discount_value, promo.title);

    const { data: audience, error: aErr } = await db.rpc("get_push_audience", {
      p_promotion_id: promotion_id,
    });
    if (aErr) throw aErr;

    let sent = 0;
    for (const person of audience ?? []) {
      const d = person.distance_meters as number | null;
      const title = dealHeadline(promo.discount_type, promo.discount_value, biz.name);
      // City/State packages reach people far away (or with no recent GPS):
      // mention the city instead of a distance.
      const where = d == null || d > 20000
        ? (biz.city ? `en ${biz.city}` : "cerca de ti")
        : `a ${d < 1000 ? `${Math.round(d)} m` : `${(d / 1000).toFixed(1)} km`} de ti`;
      const body = dealDetails(promo, where);

      try {
        const result = await sendDealPush(person.push_token, person.device_platform, {
          title,
          body,
          promotion_id: promo.id,
          image_url: promo.image_url,
          business_logo: biz.logo_url,
          business_name: biz.name,
          discount_label: label,
        });
        if (result === "invalid_token") {
          await db.from("profiles").update({ push_token: null }).eq("id", person.consumer_id);
          continue;
        }
      } catch (e) {
        console.error("push failed", person.consumer_id, (e as Error).message);
        continue;
      }

      sent++;
      await Promise.all([
        db.from("notification_log").insert({
          consumer_id: person.consumer_id,
          business_id: promo.business_id,
          promotion_id: promo.id,
          title,
          body,
          trigger_latitude: person.latitude,
          trigger_longitude: person.longitude,
          distance_meters: person.distance_meters,
        }),
        db.from("notification_cooldowns").upsert({
          consumer_id: person.consumer_id,
          business_id: promo.business_id,
          last_notified_at: new Date().toISOString(),
        }, { onConflict: "consumer_id,business_id" }),
        db.from("analytics_events").insert({
          business_id: promo.business_id,
          event_type: "notification_sent",
          promotion_id: promo.id,
          consumer_id: person.consumer_id,
          metadata: { distance: person.distance_meters, source: "new_deal_push" },
        }),
      ]);
    }

    return json({ sent, audience: audience?.length ?? 0 });
  } catch (err) {
    return json({ error: (err as Error).message }, 500);
  }
});
