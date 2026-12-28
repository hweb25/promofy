// Supabase Edge Function: notify-order
// Called by the database (triggers orders_notify / appointments_notify, migration
// 020) when an order or appointment is created or changes status:
//   - new order or appointment request → the business owner
//   - the business moves it on (accepted, ready, confirmed…) → the customer
//   - the customer cancels → the business owner
// Deployed with --no-verify-jwt; protected by the x-promofy-hook secret.

import { createClient, SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2";
import { corsHeaders, json, pushConfigured, sendPush } from "../_shared/fcm.ts";

type Payload = { kind: "orders" | "appointments"; id: string; status: string; event: "insert" | "update" };

function money(v: number | null | undefined, currency: string) {
  if (v == null) return "";
  const whole = Math.round(v) === v;
  if (currency === "EUR" || currency === "MAD") {
    const n = whole ? String(Math.round(v)) : v.toFixed(2).replace(".", ",");
    return currency === "EUR" ? `${n} €` : `${n} DH`;
  }
  return whole ? `$${Math.round(v)}` : `$${v.toFixed(2)}`;
}

function when(iso: string, country: string | null) {
  const tz = country === "MA" ? "Africa/Casablanca" : country === "ES" ? "Europe/Madrid" : country === "FR" ? "Europe/Paris" : "America/Mexico_City";
  return new Date(iso).toLocaleString("es-MX", { timeZone: tz, weekday: "short", day: "numeric", month: "short", hour: "2-digit", minute: "2-digit" });
}

async function push(db: SupabaseClient, userId: string | null, fields: Record<string, unknown>) {
  if (!userId) return false;
  const { data: p } = await db.from("profiles").select("push_token, device_platform").eq("id", userId).maybeSingle();
  if (!p?.push_token) return false;
  const r = await sendPush(p.push_token, p.device_platform, fields);
  if (r === "invalid_token") {
    await db.from("profiles").update({ push_token: null }).eq("id", userId);
    return false;
  }
  return true;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });

  const secret = Deno.env.get("PUSH_HOOK_SECRET");
  if (!secret || req.headers.get("x-promofy-hook") !== secret) return json({ error: "forbidden" }, 403);
  if (!pushConfigured()) return json({ sent: 0, reason: "push_not_configured" });

  try {
    const { kind, id, event } = (await req.json()) as Payload;
    if (!id || (kind !== "orders" && kind !== "appointments")) return json({ error: "bad payload" }, 400);

    const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
    const { data: row } = await db
      .from(kind)
      .select("*, businesses!inner(name, logo_url, owner_id, country)")
      .eq("id", id)
      .maybeSingle();
    if (!row) return json({ error: "not found" }, 404);

    // deno-lint-ignore no-explicit-any
    const r = row as any;
    const biz = r.businesses;
    const owner = biz.owner_id as string;
    const byCustomer = typeof r.status_note === "string" && /por el cliente/i.test(r.status_note);
    let sent = false;

    if (kind === "orders") {
      const n = r.number;
      const items = (r.items ?? []).reduce((a: number, l: { qty?: number }) => a + (l.qty ?? 0), 0);
      const mode = r.mode === "delivery" ? "a domicilio" : "para recoger";
      if (event === "insert") {
        sent = await push(db, owner, {
          kind: "order",
          route: "/business/inbox",
          title: `Pedido nuevo #${n}, ${mode}`,
          body: `${r.customer_name} · ${items} ${items === 1 ? "producto" : "productos"} · ${money(Number(r.total), r.currency)}. Acéptalo en la app.`,
          tag: `order-${id}`,
        });
      } else if (r.status === "cancelled" && byCustomer) {
        sent = await push(db, owner, {
          kind: "order",
          route: "/business/inbox",
          title: `El cliente canceló el pedido #${n}`,
          body: `${r.customer_name} ya no lo quiere. No lo prepares.`,
          tag: `order-${id}`,
        });
      } else {
        const eta = r.eta ? new Date(r.eta).toLocaleTimeString("es-MX", { hour: "2-digit", minute: "2-digit", timeZone: biz.country === "MA" ? "Africa/Casablanca" : biz.country === "ES" ? "Europe/Madrid" : biz.country === "FR" ? "Europe/Paris" : "America/Mexico_City" }) : null;
        const copy: Record<string, [string, string]> = {
          accepted: [`${biz.name} aceptó tu pedido`, eta ? `Estará ${r.mode === "delivery" ? "contigo" : "listo"} hacia las ${eta}.` : "Ya lo están preparando."],
          ready: r.mode === "delivery"
            ? ["Tu pedido está listo", "Sale en un momento."]
            : ["Tu pedido está listo para recoger", `Pasa por él a ${biz.name}.`],
          on_the_way: ["Tu pedido va en camino", `${biz.name} ya lo mandó.`],
          completed: [r.mode === "delivery" ? "Pedido entregado" : "Pedido recogido", `Gracias por pedir en ${biz.name}.`],
          rejected: [`${biz.name} no pudo tomar tu pedido`, r.status_note ?? "Puedes intentar con otra cosa o más tarde."],
          cancelled: [`${biz.name} canceló tu pedido`, r.status_note ?? "Si ya pagaste, comunícate con el negocio."],
        };
        const c = copy[r.status];
        if (c) {
          sent = await push(db, r.consumer_id, {
            kind: "order",
            route: `/consumer/orders/${id}`,
            title: c[0],
            body: c[1],
            business_logo: biz.logo_url,
            tag: `order-${id}`,
          });
        }
      }
    } else {
      const at = when(r.starts_at, biz.country);
      if (event === "insert") {
        const asks = r.status === "requested";
        sent = await push(db, owner, {
          kind: "appointment",
          route: "/business/inbox?tab=citas",
          title: asks ? "Cita por confirmar" : "Cita nueva",
          body: `${r.service_name} · ${at} · ${r.customer_name}.${asks ? " Confírmala en la app." : ""}`,
          tag: `appt-${id}`,
        });
      } else if (r.status === "cancelled" && byCustomer) {
        sent = await push(db, owner, {
          kind: "appointment",
          route: "/business/inbox?tab=citas",
          title: "El cliente canceló una cita",
          body: `${r.service_name} · ${at} · ${r.customer_name}. Ese horario quedó libre.`,
          tag: `appt-${id}`,
        });
      } else {
        const copy: Record<string, [string, string]> = {
          confirmed: [`${biz.name} confirmó tu cita`, `${r.service_name} · ${at}.`],
          declined: [`${biz.name} no puede atender tu cita`, r.status_note ?? "Elige otro horario en la app."],
          cancelled: [`${biz.name} canceló tu cita`, r.status_note ?? `${r.service_name} · ${at}.`],
        };
        const c = copy[r.status];
        if (c) {
          sent = await push(db, r.consumer_id, {
            kind: "appointment",
            route: `/consumer/appointments/${id}`,
            title: c[0],
            body: c[1],
            business_logo: biz.logo_url,
            tag: `appt-${id}`,
          });
        }
      }
    }
    return json({ sent: sent ? 1 : 0 });
  } catch (err) {
    return json({ error: (err as Error).message }, 500);
  }
});
