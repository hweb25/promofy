import { NextRequest, NextResponse } from "next/server";
import { randomBytes } from "crypto";
import { supabaseAdmin } from "@/lib/server-auth";

/**
 * "Try the demo": makes a throwaway business account with sample data
 * (menu, promotions, coupons, orders, statistics), so anyone can see the
 * dashboard and the app as a business without signing up or waiting for
 * approval. Needs migration 021 (businesses.is_demo, demo_accounts).
 *
 *   POST { lang?: "es"|"en"|"fr"|"ar", country?: "MX"|"MA"|"ES" }
 *     → { email, password }   (the page then signs in with them)
 *
 * The demo business is live but never shown to customers and never sends
 * notifications (see 021). Demos are deleted after 24 hours.
 */
export const runtime = "nodejs";

const DEMO_DOMAIN = "demo.promofy.com.mx";
const MAX_AGE_MS = 24 * 3600 * 1000;

// A few demos per address per hour, and a ceiling for everyone.
const perIp = new Map<string, number[]>();
let recent: number[] = [];
function allowed(ip: string): boolean {
  const now = Date.now();
  const hour = now - 3600 * 1000;
  recent = recent.filter((t) => t > hour);
  const mine = (perIp.get(ip) ?? []).filter((t) => t > hour);
  if (mine.length >= 5 || recent.length >= 120) return false;
  mine.push(now);
  recent.push(now);
  perIp.set(ip, mine);
  if (perIp.size > 5000) perIp.clear();
  return true;
}

type Lang = "es" | "en" | "fr" | "ar";
type Country = "MX" | "MA" | "ES";

const PLACES: Record<Country, { city: string; state: string; address: string; lat: number; lng: number; currency: string; prices: number[] }> = {
  MA: { city: "Casablanca", state: "Casablanca-Settat", address: "Boulevard d'Anfa, Maârif", lat: 33.5822, lng: -7.6368, currency: "MAD", prices: [18, 25, 32, 15, 28, 22] },
  MX: { city: "Ciudad de México", state: "CDMX", address: "Av. Álvaro Obregón 120, Roma Norte", lat: 19.4194, lng: -99.1617, currency: "MXN", prices: [45, 65, 85, 40, 75, 55] },
  ES: { city: "Valencia", state: "Comunidad Valenciana", address: "Carrer de Colón 20", lat: 39.4699, lng: -0.3763, currency: "EUR", prices: [2.2, 3.5, 6.5, 1.8, 4.5, 3.2] },
};

type Texts = {
  description: string;
  menu: { section: string; name: string; description: string }[];
  promos: { title: string; description: string }[];
  customer: string;
  notes: string[];
};

const TEXTS: Record<Lang, Texts> = {
  es: {
    description: "Café de especialidad, pan horneado cada mañana y desayunos todo el día. (Negocio de demostración)",
    menu: [
      { section: "Café", name: "Espresso", description: "Doble, de grano de origen." },
      { section: "Café", name: "Capuchino", description: "Con leche cremosa y canela." },
      { section: "Desayunos", name: "Tostada de aguacate", description: "Pan de masa madre, aguacate y huevo." },
      { section: "Panadería", name: "Croissant de mantequilla", description: "Recién horneado." },
      { section: "Desayunos", name: "Bowl de yogur y fruta", description: "Granola de la casa y miel." },
      { section: "Bebidas", name: "Limonada de menta", description: "Natural, sin azúcar añadida." },
    ],
    promos: [
      { title: "20% en tu capuchino", description: "De 8 a 11 h, presentando tu cupón en caja." },
      { title: "2x1 en croissants", description: "Llévate dos croissants por el precio de uno." },
      { title: "Café gratis con tu desayuno", description: "Pide cualquier desayuno y el espresso va por nuestra cuenta." },
      { title: "Happy hour de limonadas", description: "Borrador: aún no publicada." },
    ],
    customer: "Ana Martínez",
    notes: ["Sin azúcar, por favor", "Paso en 15 minutos", ""],
  },
  en: {
    description: "Specialty coffee, bread baked every morning and breakfast all day. (Demo business)",
    menu: [
      { section: "Coffee", name: "Espresso", description: "Double shot, single origin." },
      { section: "Coffee", name: "Cappuccino", description: "Creamy milk and cinnamon." },
      { section: "Breakfast", name: "Avocado toast", description: "Sourdough, avocado and egg." },
      { section: "Bakery", name: "Butter croissant", description: "Freshly baked." },
      { section: "Breakfast", name: "Yogurt & fruit bowl", description: "House granola and honey." },
      { section: "Drinks", name: "Mint lemonade", description: "Fresh, no added sugar." },
    ],
    promos: [
      { title: "20% off your cappuccino", description: "8 to 11 am, show your coupon at the counter." },
      { title: "2-for-1 croissants", description: "Two croissants for the price of one." },
      { title: "Free coffee with your breakfast", description: "Order any breakfast and the espresso is on us." },
      { title: "Lemonade happy hour", description: "Draft: not published yet." },
    ],
    customer: "Ana Martínez",
    notes: ["No sugar, please", "I'll be there in 15 minutes", ""],
  },
  fr: {
    description: "Café de spécialité, pain cuit chaque matin et petit-déjeuner toute la journée. (Commerce de démonstration)",
    menu: [
      { section: "Café", name: "Espresso", description: "Double, grain d'origine." },
      { section: "Café", name: "Cappuccino", description: "Lait onctueux et cannelle." },
      { section: "Petit-déjeuner", name: "Tartine avocat", description: "Pain au levain, avocat et œuf." },
      { section: "Boulangerie", name: "Croissant pur beurre", description: "Tout juste sorti du four." },
      { section: "Petit-déjeuner", name: "Bol yaourt et fruits", description: "Granola maison et miel." },
      { section: "Boissons", name: "Citronnade à la menthe", description: "Fraîche, sans sucre ajouté." },
    ],
    promos: [
      { title: "-20 % sur votre cappuccino", description: "De 8 h à 11 h, sur présentation du coupon en caisse." },
      { title: "2 croissants pour le prix d'un", description: "Le deuxième croissant est offert." },
      { title: "Café offert avec votre petit-déjeuner", description: "Commandez un petit-déjeuner, l'espresso est offert." },
      { title: "Happy hour citronnade", description: "Brouillon : pas encore publiée." },
    ],
    customer: "Ana Martínez",
    notes: ["Sans sucre, s'il vous plaît", "J'arrive dans 15 minutes", ""],
  },
  ar: {
    description: "قهوة مختصة، خبز طازج كل صباح وفطور طوال اليوم. (نشاط تجريبي)",
    menu: [
      { section: "قهوة", name: "إسبريسو", description: "مزدوج، بن أحادي المصدر." },
      { section: "قهوة", name: "كابتشينو", description: "حليب كريمي وقرفة." },
      { section: "فطور", name: "توست الأفوكادو", description: "خبز بالخميرة الطبيعية، أفوكادو وبيض." },
      { section: "مخبزة", name: "كرواسون بالزبدة", description: "طازج من الفرن." },
      { section: "فطور", name: "زبادي بالفواكه", description: "غرانولا منزلية وعسل." },
      { section: "مشروبات", name: "ليموناضة بالنعناع", description: "طبيعية، بدون سكر مضاف." },
    ],
    promos: [
      { title: "خصم 20% على الكابتشينو", description: "من 8 إلى 11 صباحاً، عند تقديم القسيمة." },
      { title: "كرواسونان بسعر واحد", description: "الكرواسون الثاني مجاناً." },
      { title: "قهوة مجانية مع فطورك", description: "اطلب أي فطور والإسبريسو علينا." },
      { title: "ساعة الليموناضة", description: "مسودة: لم تُنشر بعد." },
    ],
    customer: "Ana Martínez",
    notes: ["بدون سكر من فضلك", "سأصل بعد 15 دقيقة", ""],
  },
};

const PHOTOS = [
  "1442512595331-e89e73853f31", // coffee
  "1541167760496-1628856ab772", // latte
  "1484723091739-30a097e8f929", // breakfast
  "1555507036-ab1f4038808a", // croissant
  "1488477181946-6428a0291777", // yogurt bowl
  "1461023058943-07fcbe16d735", // iced drink
];
const photo = (id: string) => `https://images.unsplash.com/photo-${id}?auto=format&fit=crop&q=80&w=800`;

const code = (n = 8) =>
  Array.from(randomBytes(n), (b) => "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"[b % 32]).join("");

/** Deletes demos older than a day (both accounts; the rest cascades). */
async function cleanUp() {
  const before = new Date(Date.now() - MAX_AGE_MS).toISOString();
  const { data } = await supabaseAdmin
    .from("demo_accounts")
    .select("owner_id, customer_id")
    .lt("created_at", before)
    .limit(25);
  for (const row of data ?? []) {
    for (const id of [row.owner_id, row.customer_id]) {
      if (id) await supabaseAdmin.auth.admin.deleteUser(id).catch(() => null);
    }
    await supabaseAdmin.from("demo_accounts").delete().eq("owner_id", row.owner_id);
  }
}

async function newUser(email: string, password: string, meta: Record<string, string>) {
  const { data, error } = await supabaseAdmin.auth.admin.createUser({
    email,
    password,
    email_confirm: true,
    user_metadata: meta,
  });
  if (error || !data.user) throw new Error(error?.message ?? "user");
  return data.user.id;
}

export async function POST(req: NextRequest) {
  const ip = (req.headers.get("x-forwarded-for") ?? "").split(",")[0].trim() || "local";
  if (!allowed(ip)) {
    return NextResponse.json({ error: "Too many demos from here. Try again in an hour." }, { status: 429 });
  }

  const body = (await req.json().catch(() => ({}))) as { lang?: string; country?: string };
  const lang: Lang = (["es", "en", "fr", "ar"] as const).find((l) => l === body.lang) ?? "es";
  const country: Country =
    (["MX", "MA", "ES"] as const).find((c) => c === body.country?.toUpperCase()) ??
    (lang === "fr" || lang === "ar" ? "MA" : "MX");
  const t = TEXTS[lang];
  const place = PLACES[country];

  await cleanUp().catch(() => null);

  const id = code(10).toLowerCase();
  const email = `demo-${id}@${DEMO_DOMAIN}`;
  const password = randomBytes(18).toString("base64url");
  let ownerId: string | null = null;
  let customerId: string | null = null;

  try {
    ownerId = await newUser(email, password, { full_name: "Demo Café Aurora", role: "business_owner" });
    customerId = await newUser(`demo-${id}-cliente@${DEMO_DOMAIN}`, randomBytes(18).toString("base64url"), {
      full_name: t.customer,
    });
    await supabaseAdmin.from("demo_accounts").insert({ owner_id: ownerId, customer_id: customerId });
    await supabaseAdmin.from("profiles").update({ role: "business_owner" }).eq("id", ownerId);

    const hours = Object.fromEntries(
      ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"].map((d) => [
        d,
        { open: "08:00", close: d === "sunday" ? "15:00" : "21:00" },
      ])
    );
    const { data: biz, error: bizErr } = await supabaseAdmin
      .from("businesses")
      .insert({
        owner_id: ownerId,
        name: "Café Aurora",
        description: t.description,
        category: "cafe",
        logo_url: photo("1509042239860-f550ce710b93"),
        cover_image_url: photo("1554118811-1e0d58224f24"),
        phone: country === "MA" ? "+212 522 000 000" : country === "ES" ? "+34 960 000 000" : "+52 55 0000 0000",
        address_line1: place.address,
        city: place.city,
        state: place.state,
        country,
        location: `POINT(${place.lng} ${place.lat})`,
        operating_hours: hours,
        is_verified: true,
        is_active: false,
        is_demo: true,
        onboarding_status: "live",
        offers_pickup: true,
        offers_delivery: true,
        payment_methods: ["cash", "card"],
      })
      .select("id")
      .single();
    if (bizErr || !biz) throw new Error(bizErr?.message ?? "business");
    const businessId = biz.id as string;
    await supabaseAdmin.from("demo_accounts").update({ business_id: businessId }).eq("owner_id", ownerId);

    const { data: items } = await supabaseAdmin
      .from("menu_items")
      .insert(
        t.menu.map((m, i) => ({
          business_id: businessId,
          section: m.section,
          name: m.name,
          description: m.description,
          price: place.prices[i],
          image_url: photo(PHOTOS[i]),
          sort_order: i,
        }))
      )
      .select("id, name, price");

    const now = Date.now();
    const day = 24 * 3600 * 1000;
    const iso = (ms: number) => new Date(ms).toISOString();
    const redeemedPer = [9, 6, 4, 0];
    const { data: promos, error: promoErr } = await supabaseAdmin
      .from("promotions")
      .insert(
        t.promos.map((p, i) => ({
          business_id: businessId,
          title: p.title,
          description: p.description,
          image_url: photo(PHOTOS[[1, 3, 0, 5][i]]),
          discount_type: ["percentage", "bogo", "free_item", "percentage"][i],
          discount_value: [20, null, null, 15][i],
          original_price: [place.prices[1], place.prices[3], place.prices[0], place.prices[5]][i],
          status: i === 3 ? "draft" : "active",
          starts_at: iso(now - 14 * day),
          ends_at: iso(now + 30 * day),
          max_per_user: 1,
          current_redemptions: redeemedPer[i],
          categories: ["cafe"],
          channels: i === 1 ? ["in_store", "pickup"] : ["in_store"],
        }))
      )
      .select("id, title");
    if (promoErr || !promos) throw new Error(promoErr?.message ?? "promotions");

    // Coupons: redeemed over the last two weeks, plus two waiting at the counter.
    const coupons: Record<string, unknown>[] = [];
    promos.slice(0, 3).forEach((p, i) => {
      for (let k = 0; k < redeemedPer[i]; k++) {
        const at = now - ((k * 37 + i * 11) % 13) * day - (k % 5) * 3600 * 1000;
        const c = code();
        coupons.push({
          promotion_id: p.id,
          consumer_id: customerId,
          business_id: businessId,
          redemption_code: c,
          qr_data: JSON.stringify({ code: c, promotion_id: p.id }),
          status: "redeemed",
          claimed_at: iso(at - 20 * 60 * 1000),
          redeemed_at: iso(at),
          expires_at: iso(at + 10 * 60 * 1000),
        });
      }
    });
    for (const p of promos.slice(0, 2)) {
      const c = code();
      coupons.push({
        promotion_id: p.id,
        consumer_id: customerId,
        business_id: businessId,
        redemption_code: c,
        qr_data: JSON.stringify({ code: c, promotion_id: p.id }),
        status: "claimed",
        claimed_at: iso(now - 5 * 60 * 1000),
        expires_at: iso(now + 7 * day),
      });
    }
    await supabaseAdmin.from("redemptions").insert(coupons);

    // Notifications sent, for the statistics (about 1 in 4 opened).
    const sent: Record<string, unknown>[] = [];
    promos.slice(0, 3).forEach((p, i) => {
      for (let k = 0; k < 40 - i * 10; k++) {
        const at = now - ((k * 7 + i * 3) % 14) * day - (k % 9) * 3600 * 1000;
        sent.push({
          consumer_id: customerId,
          business_id: businessId,
          promotion_id: p.id,
          title: p.title,
          body: "Café Aurora",
          sent_at: iso(at),
          opened_at: k % 4 === 0 ? iso(at + 5 * 60 * 1000) : null,
          distance_meters: 80 + ((k * 53) % 900),
        });
      }
    });
    await supabaseAdmin.from("notification_log").insert(sent);

    // The dashboard charts read analytics_events: sent → opened → viewed → claimed → redeemed.
    const events: Record<string, unknown>[] = [];
    const ev = (type: string, promotion_id: unknown, at: number) =>
      events.push({ business_id: businessId, promotion_id, consumer_id: customerId, event_type: type, created_at: iso(at) });
    for (const n of sent) {
      const at = Date.parse(n.sent_at as string);
      ev("notification_sent", n.promotion_id, at);
      if (n.opened_at) ev("notification_opened", n.promotion_id, at + 5 * 60 * 1000);
    }
    promos.slice(0, 3).forEach((p, i) => {
      for (let k = 0; k < 30 - i * 6; k++) ev("promotion_viewed", p.id, now - ((k * 5 + i) % 14) * day - (k % 7) * 3600 * 1000);
    });
    for (const c of coupons) {
      ev("offer_claimed", c.promotion_id, Date.parse(c.claimed_at as string));
      if (c.redeemed_at) ev("offer_redeemed", c.promotion_id, Date.parse(c.redeemed_at as string));
    }
    await supabaseAdmin.from("analytics_events").insert(events);

    // Orders: one waiting, one being prepared, one done.
    const menu = items ?? [];
    if (menu.length >= 4) {
      const line = (m: { id: string; name: string; price: number }, qty: number) => ({
        id: m.id,
        name: m.name,
        price: Number(m.price),
        qty,
        total: Number(m.price) * qty,
      });
      const orders = [
        { status: "pending", mode: "pickup", lines: [line(menu[1], 2), line(menu[3], 1)], ago: 4, fee: 0 },
        { status: "accepted", mode: "delivery", lines: [line(menu[2], 1), line(menu[5], 1)], ago: 25, fee: place.prices[3] },
        { status: "completed", mode: "pickup", lines: [line(menu[0], 1), line(menu[4], 1)], ago: 26 * 60, fee: 0 },
      ];
      await supabaseAdmin.from("orders").insert(
        orders.map((o, i) => {
          const subtotal = o.lines.reduce((s, l) => s + l.total, 0);
          const created = now - o.ago * 60 * 1000;
          return {
            business_id: businessId,
            consumer_id: customerId,
            number: i + 1,
            mode: o.mode,
            status: o.status,
            items: o.lines,
            item_count: o.lines.reduce((s, l) => s + l.qty, 0),
            subtotal,
            delivery_fee: o.fee,
            total: subtotal + o.fee,
            currency: place.currency,
            customer_name: "Ana M.",
            customer_phone: country === "MA" ? "+212 600 000 000" : "+52 55 1234 5678",
            delivery_address: o.mode === "delivery" ? place.address : null,
            payment_method: i === 1 ? "card" : "cash",
            notes: t.notes[i] || null,
            accepted_at: o.status !== "pending" ? new Date(created + 2 * 60 * 1000).toISOString() : null,
            completed_at: o.status === "completed" ? new Date(created + 20 * 60 * 1000).toISOString() : null,
            created_at: new Date(created).toISOString(),
          };
        })
      );
    }

    return NextResponse.json({ email, password });
  } catch (e) {
    // Leave nothing half made.
    for (const id of [ownerId, customerId]) {
      if (id) await supabaseAdmin.auth.admin.deleteUser(id).catch(() => null);
    }
    if (ownerId) await supabaseAdmin.from("demo_accounts").delete().eq("owner_id", ownerId);
    const msg = e instanceof Error ? e.message : "";
    const notReady = /is_demo|demo_accounts/.test(msg);
    return NextResponse.json(
      { error: notReady ? "The demo isn't set up on the server yet." : "The demo could not be created. Try again." },
      { status: notReady ? 503 : 500 }
    );
  }
}
