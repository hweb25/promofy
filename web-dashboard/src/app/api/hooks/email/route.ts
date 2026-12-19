import { NextRequest, NextResponse } from "next/server";
import { supabaseAdmin } from "@/lib/server-auth";
import { emailConfigured, promoEmailCap, sendMail, type Mail } from "@/lib/mailer";
import { langOf, type EmailLang } from "@/lib/email-kit";
import {
  apptCancelledForBusiness,
  apptForCustomer,
  apptNewForBusiness,
  applicationForAdmins,
  orderCancelledForBusiness,
  orderForCustomer,
  orderNewForBusiness,
  promoForCustomer,
  promoLiveForBusiness,
  supportForAdmins,
  type AppointmentRow,
  type OrderRow,
  type PromoRow,
} from "@/lib/event-emails";
import { unsubscribeUrl } from "@/lib/unsubscribe";

/**
 * Called by the database (migration 022, pg_net) when an order or an
 * appointment is created or changes status, a promotion goes live, a business
 * sends its application or someone writes to support:
 *
 *   POST { table, id } → 202
 *
 * The body only says what changed; everything is read again here with the
 * service role. Each event is emailed once (email_log), and only while it's
 * fresh, so calling this by hand can't resend anything or spam anyone.
 */
const TABLES = new Set(["orders", "appointments", "promotions", "businesses", "support_tickets"]);
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const FRESH_MS = 30 * 60 * 1000;
const DEMO_DOMAIN = "@demo.promofy.com.mx";
const ADMIN_LANG = (process.env.ADMIN_EMAIL_LANG === "fr" ? "fr" : "es") as EmailLang;

export async function POST(req: NextRequest) {
  const body = (await req.json().catch(() => ({}))) as { table?: string; id?: string };
  if (!body.table || !TABLES.has(body.table) || !body.id || !UUID.test(body.id)) {
    return NextResponse.json({ error: "Bad request" }, { status: 400 });
  }
  if (!process.env.SUPABASE_SERVICE_ROLE_KEY || !emailConfigured()) {
    return NextResponse.json({ ok: false, reason: "not_configured" }, { status: 202 });
  }
  // Answer at once (the database doesn't wait) and send in the background.
  void handle(body.table, body.id).catch((e) => console.error("[email hook]", body.table, body.id, e));
  return NextResponse.json({ ok: true }, { status: 202 });
}

const fresh = (ts?: string | null) => !!ts && Date.now() - new Date(ts).getTime() < FRESH_MS;

/** True the first time a key is seen: that event hasn't been emailed yet. */
async function claim(key: string): Promise<boolean> {
  const { error } = await supabaseAdmin.from("email_log").insert({ key });
  if (!error) return true;
  if (error.code !== "23505") console.error("[email hook] email_log", error.message);
  return false;
}

async function emailOf(userId: string | null | undefined): Promise<string | null> {
  if (!userId) return null;
  const { data } = await supabaseAdmin.auth.admin.getUserById(userId);
  const email = data.user?.email ?? null;
  return email && !email.endsWith(DEMO_DOMAIN) ? email : null;
}

async function nameOf(userId: string): Promise<string | null> {
  const { data } = await supabaseAdmin.from("profiles").select("full_name").eq("id", userId).maybeSingle();
  return (data?.full_name as string | null) || null;
}

async function send(to: string | null, mail: Mail | null, headers?: Record<string, string>) {
  if (!to || !mail) return false;
  const r = await sendMail(to, mail, { headers });
  if (!r.sent) console.error("[email hook] send", to.replace(/(.).+@/, "$1…@"), r.reason, r.error ?? "");
  return r.sent;
}

async function adminEmails(): Promise<string[]> {
  const { data } = await supabaseAdmin.from("profiles").select("id").eq("role", "admin").neq("is_active", false);
  const emails = await Promise.all((data ?? []).map((r) => emailOf(r.id as string)));
  return Array.from(new Set(emails.filter((e): e is string => !!e)));
}

const BIZ_COLS = "name, country, city, address, phone, logo_url, owner_id, is_demo, is_active";
type BizRow = { name: string; country: string | null; city: string | null; address: string | null; phone: string | null; logo_url: string | null; owner_id: string; is_demo?: boolean; is_active?: boolean };

async function handle(table: string, id: string) {
  if (table === "orders") {
    const { data } = await supabaseAdmin.from("orders").select(`*, business:businesses(${BIZ_COLS})`).eq("id", id).maybeSingle();
    if (!data) return;
    const o = data as OrderRow & { consumer_id: string; updated_at: string; business: BizRow };
    const b = o.business;
    if (!b || b.is_demo || !fresh(o.updated_at)) return;
    if (!(await claim(`order:${id}:${o.status}`))) return;
    const lang = langOf(b.country);
    const customer = await emailOf(o.consumer_id);
    if (o.status === "pending") await send(await emailOf(b.owner_id), orderNewForBusiness(o, b, lang));
    if (o.status === "cancelled") await send(await emailOf(b.owner_id), orderCancelledForBusiness(o, b, lang));
    await send(customer, orderForCustomer(o, b, lang, await nameOf(o.consumer_id)));
    return;
  }

  if (table === "appointments") {
    const { data } = await supabaseAdmin.from("appointments").select(`*, business:businesses(${BIZ_COLS})`).eq("id", id).maybeSingle();
    if (!data) return;
    const a = data as AppointmentRow & { consumer_id: string; updated_at: string; business: BizRow };
    const b = a.business;
    if (!b || b.is_demo || !fresh(a.updated_at)) return;
    if (!(await claim(`appointment:${id}:${a.status}`))) return;
    const lang = langOf(b.country);
    if (a.status === "requested") await send(await emailOf(b.owner_id), apptNewForBusiness(a, b, lang));
    if (a.status === "cancelled") await send(await emailOf(b.owner_id), apptCancelledForBusiness(a, b, lang));
    await send(await emailOf(a.consumer_id), apptForCustomer(a, b, lang, await nameOf(a.consumer_id)));
    return;
  }

  if (table === "promotions") {
    const { data } = await supabaseAdmin.from("promotions").select(`*, business:businesses(${BIZ_COLS})`).eq("id", id).maybeSingle();
    if (!data) return;
    const p = data as PromoRow & { status: string; updated_at: string; starts_at: string; business: BizRow };
    const b = p.business;
    if (!b || b.is_demo || !b.is_active || p.status !== "active" || !fresh(p.updated_at)) return;
    if (p.ends_at && new Date(p.ends_at).getTime() < Date.now()) return;
    if (!(await claim(`promo:${id}`))) return;
    const lang = langOf(b.country);
    const c = (b.country ?? "").toUpperCase();
    const currency = c === "MA" ? "MAD" : c === "ES" || c === "FR" ? "EUR" : "MXN";
    const { data: audience, error } = await supabaseAdmin.rpc("get_email_audience", { p_promotion_id: id });
    if (error) console.error("[email hook] audience", error.message);
    let sent = 0;
    for (const r of ((audience ?? []) as { consumer_id: string; email: string; full_name: string | null }[]).slice(0, promoEmailCap())) {
      const unsub = unsubscribeUrl(r.consumer_id);
      const ok = await send(r.email, promoForCustomer(p, b, lang, currency, r.full_name, unsub), {
        "List-Unsubscribe": `<${unsub}>`,
        "List-Unsubscribe-Post": "List-Unsubscribe=One-Click",
      });
      if (ok) {
        sent++;
        await supabaseAdmin.from("promo_email_log").insert({ consumer_id: r.consumer_id, promotion_id: id });
      }
    }
    await supabaseAdmin.from("email_log").update({ recipients: sent }).eq("key", `promo:${id}`);
    await send(await emailOf(b.owner_id), promoLiveForBusiness(p, b, lang, currency, sent));
    return;
  }

  if (table === "businesses") {
    const { data } = await supabaseAdmin.from("businesses").select(`${BIZ_COLS}, onboarding_status, updated_at`).eq("id", id).maybeSingle();
    if (!data) return;
    const b = data as BizRow & { onboarding_status: string; updated_at: string };
    if (b.is_demo || b.onboarding_status !== "pending" || !fresh(b.updated_at)) return;
    if (!(await claim(`application:${id}:${b.updated_at}`))) return;
    const mail = applicationForAdmins({ ...b, owner_email: await emailOf(b.owner_id) }, ADMIN_LANG);
    for (const to of await adminEmails()) await send(to, mail);
    return;
  }

  if (table === "support_tickets") {
    const { data } = await supabaseAdmin.from("support_tickets").select("*").eq("id", id).maybeSingle();
    if (!data) return;
    const s = data as { user_id: string; topic: string; message: string; email: string | null; platform: string | null; app_version: string | null; created_at: string };
    if (!fresh(s.created_at)) return;
    if (!(await claim(`support:${id}`))) return;
    const mail = supportForAdmins({ ...s, email: s.email || (await emailOf(s.user_id)) }, ADMIN_LANG);
    for (const to of await adminEmails()) await send(to, mail);
  }
}
