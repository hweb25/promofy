import type { Metadata } from "next";
import { PLANS } from "@/lib/plans";
import { abs, SITE_URL } from "@/lib/site";
import { COMPARE_PATH } from "./compare-path";

/**
 * "Promofy vs Rappi, Uber Eats y DiDi Food": a comparison for business owners.
 *
 * Every figure about the delivery apps comes from a public source listed in
 * SOURCES and is dated by CHECKED. Re-check them before changing CHECKED, and
 * keep the wording factual: comparative advertising in Mexico must be
 * objective and verifiable (LFPC art. 32). Names only, never their logos.
 */
export type CompareLang = "es" | "en";
type L = Record<CompareLang, string>;

export { COMPARE_PATH, COMPARE_SLUG } from "./compare-path";
/** When the delivery apps' fees were last checked against SOURCES. */
export const CHECKED = "2026-12-14";

export { COMPETITOR_LOGOS } from "./compare-path";

export type Tone = "good" | "bad" | "neutral";
export type Cell = { tone: Tone; text: L };
export type Row = { label: L; promofy: Cell; others: [Cell, Cell, Cell] };

const same = (c: Cell): [Cell, Cell, Cell] => [c, c, c];
const paid = PLANS.filter((p) => p.price > 0);
const planLine: L = {
  es: `Plan Local gratis. ${paid.map((p) => `${tr(p.name)} ${p.price} USD`).join(", ")} al mes.`,
  en: `Local plan free. ${paid.map((p) => `${p.name} ${p.price} USD`).join(", ")} a month.`,
};
function tr(name: string) {
  return ({ Zone: "Zona", City: "Ciudad", State: "Estado" } as Record<string, string>)[name] ?? name;
}

export const ROWS: Row[] = [
  {
    label: { es: "Qué es", en: "What it is" },
    promofy: { tone: "neutral", text: { es: "Promociones que avisan a la gente que está cerca de tu local", en: "Deals that alert people near your business" } },
    others: same({ tone: "neutral", text: { es: "App de entrega a domicilio", en: "Food and goods delivery app" } }),
  },
  {
    label: { es: "Comisión por cada venta", en: "Fee on every sale" },
    promofy: { tone: "good", text: { es: "0 %", en: "0%" } },
    others: [
      { tone: "bad", text: { es: "30 % + IVA (tasa publicada para México; se negocia)", en: "30% + VAT (published rate for Mexico; negotiable)" } },
      { tone: "bad", text: { es: "25 % a 30 % + IVA, según el plan", en: "25% to 30% + VAT, depending on the plan" } },
      { tone: "bad", text: { es: "30 % + IVA con repartidor de DiDi", en: "30% + VAT with a DiDi courier" } },
    ],
  },
  {
    label: { es: "Lo que pagas", en: "What you pay" },
    promofy: { tone: "good", text: planLine },
    others: same({ tone: "neutral", text: { es: "Un porcentaje de cada pedido, para siempre", en: "A share of every order, for good" } }),
  },
  {
    label: { es: "Quién le cobra al cliente", en: "Who takes the payment" },
    promofy: { tone: "good", text: { es: "Tú, directo: en tu caja, al entregar el pedido o en la cita", en: "You, directly: at your till, on delivery or at the appointment" } },
    others: same({ tone: "neutral", text: { es: "La app cobra y te deposita después", en: "The app collects and pays you later" } }),
  },
  {
    label: { es: "Lleva gente a tu local", en: "Brings people through your door" },
    promofy: { tone: "good", text: { es: "Sí: el cliente llega, canjea con QR y puede pedir algo más", en: "Yes: they walk in, redeem with a QR and may order more" } },
    others: same({ tone: "neutral", text: { es: "Su fuerte es el domicilio; también hay pedidos para recoger, con su propia comisión", en: "Built for delivery; pickup orders exist, with their own fee" } }),
  },
  {
    label: { es: "Avisos a quien pasa cerca", en: "Alerts to people walking by" },
    promofy: { tone: "good", text: { es: "Sí: tú eliges la oferta y el alcance, de 2 km a todo el estado", en: "Yes: you pick the deal and the reach, from 2 km to the whole state" } },
    others: same({ tone: "bad", text: { es: "No: apareces cuando el cliente abre la app y busca", en: "No: you show up when someone opens the app and searches" } }),
  },
  {
    label: { es: "Promociones y anuncios", en: "Deals and ads" },
    promofy: { tone: "good", text: { es: "Es lo que hace: publicar promociones va incluido", en: "It's the whole point: posting deals is included" } },
    others: same({ tone: "neutral", text: { es: "Disponibles, con costo extra para tu negocio", en: "Available, at an extra cost to you" } }),
  },
  {
    label: { es: "Negocios de servicios (estética, gimnasio, spa, dentista)", en: "Service businesses (salon, gym, spa, dentist)" },
    promofy: { tone: "good", text: { es: "Sí, cualquier negocio con local, y pueden recibir citas", en: "Yes, any business with a storefront, and they can take bookings" } },
    others: same({ tone: "bad", text: { es: "No: solo lo que se puede enviar", en: "No: only what can be delivered" } }),
  },
  {
    label: { es: "Medición", en: "Tracking" },
    promofy: { tone: "good", text: { es: "Vistas, guardados y canjes en vivo", en: "Live views, saves and redemptions" } },
    others: same({ tone: "good", text: { es: "Panel con pedidos y ventas", en: "Dashboard with orders and sales" } }),
  },
  {
    label: { es: "Pedidos para recoger", en: "Pickup orders" },
    promofy: { tone: "good", text: { es: "Sí, sin comisión: el cliente pide en la app y te paga al recoger", en: "Yes, no fee: customers order in the app and pay you at pickup" } },
    others: same({ tone: "neutral", text: { es: "Sí, con su propia comisión", en: "Yes, with their own fee" } }),
  },
  {
    label: { es: "Entrega a domicilio", en: "Home delivery" },
    promofy: { tone: "good", text: { es: "Sí, con tu propio repartidor y sin comisión: te pagan al recibir", en: "Yes, with your own courier and no fee: you're paid on delivery" } },
    others: same({ tone: "good", text: { es: "Sí, con sus repartidores (y su comisión)", en: "Yes, with their couriers (and their fee)" } }),
  },
  {
    label: { es: "Citas con profesionales", en: "Appointments with your staff" },
    promofy: { tone: "good", text: { es: "Sí: el cliente elige servicio, profesional y horario; tú confirmas", en: "Yes: customers pick the service, the person and the time; you confirm" } },
    others: same({ tone: "bad", text: { es: "No", en: "No" } }),
  },
];

export const WINS: { title: L; text: L }[] = [
  {
    title: { es: "0 % de comisión", en: "0% commission" },
    text: {
      es: "Cada peso de la venta es tuyo. Pagas un plan fijo, o nada con el plan Local, y vendes todo lo que puedas.",
      en: "Every peso of the sale is yours. You pay a flat plan, or nothing on the Local plan, and sell as much as you can.",
    },
  },
  {
    title: { es: "Clientes en tu local", en: "Customers at your counter" },
    text: {
      es: "Llegan, los atiendes tú y pueden pedir algo más. Un cliente que conoce tu lugar es un cliente que vuelve.",
      en: "They walk in, you serve them, and they may order more. A customer who knows your place comes back.",
    },
  },
  {
    title: { es: "Avisos por cercanía", en: "Nearby alerts" },
    text: {
      es: "Tu oferta llega al celular de quien está a unas cuadras, justo cuando puede pasar.",
      en: "Your deal reaches the phone of someone a few blocks away, right when they can drop by.",
    },
  },
  {
    title: { es: "Llena tus horas flojas", en: "Fill your slow hours" },
    text: {
      es: "Publica un 2×1 el martes a las 4 pm y apágalo cuando se llene. Tú decides cuándo y cuánto.",
      en: "Post a 2-for-1 on Tuesday at 4 pm and switch it off when you're full. You decide when and how much.",
    },
  },
  {
    title: { es: "Para cualquier negocio", en: "For any business" },
    text: {
      es: "Estéticas, gimnasios, spas, dentistas o tiendas: lo que no se puede mandar a domicilio también se promociona.",
      en: "Salons, gyms, spas, dentists or shops: what can't be delivered can still be promoted.",
    },
  },
  {
    title: { es: "Cada canje, medido", en: "Every redemption counted" },
    text: {
      es: "El cupón se valida con QR en tu caja. Ves cuántos vieron, guardaron y canjearon tu oferta.",
      en: "The coupon is checked with a QR at your till. You see how many viewed, saved and redeemed your deal.",
    },
  },
];

export const WHEN_DELIVERY: { title: L; points: L[]; together: L } = {
  title: { es: "Cuándo sí te conviene una app de delivery", en: "When a delivery app is the right call" },
  points: [
    {
      es: "Si casi todas tus ventas son a domicilio y no tienes repartidores propios.",
      en: "If most of your sales are deliveries and you have no couriers of your own.",
    },
    {
      es: "Si quieres llegar a gente que nunca pasaría por tu calle: tienen millones de usuarios en México.",
      en: "If you want to reach people who would never walk down your street: they have millions of users in Mexico.",
    },
  ],
  together: {
    es: "La mejor jugada es usarlas juntas: deja el domicilio a la app de delivery y usa Promofy para llenar tu local sin pagar comisión.",
    en: "The smart move is to use both: leave delivery to the delivery app and use Promofy to fill your place without paying commission.",
  },
};

export const COMPARE_FAQ: { q: L; a: L }[] = [
  {
    q: { es: "¿Promofy es una app de delivery como Rappi, Uber Eats o DiDi Food?", en: "Is Promofy a delivery app like Rappi, Uber Eats or DiDi Food?" },
    a: {
      es: "No. Promofy no tiene repartidores ni cobra comisión. Publicas una promoción y Promofy avisa a la gente que está cerca de tu negocio. El cliente va a tu local y canjea su cupón con QR, o te pide desde la app para recoger o a domicilio. Siempre te paga a ti directo; si haces envíos, los llevas con tu propio repartidor.",
      en: "No. Promofy has no couriers and takes no fee. You post a deal and Promofy alerts people near your business. The customer comes in and redeems the coupon with a QR, or orders from the app for pickup or delivery. They always pay you directly; if you deliver, your own courier takes it.",
    },
  },
  {
    q: { es: "¿Cuánto cobra Rappi a los restaurantes en México?", en: "How much does Rappi charge restaurants in Mexico?" },
    a: {
      es: "Rappi publica una tasa de 30 % para México, más IVA sobre la comisión. El porcentaje se negocia con cada negocio y se confirma al registrarse.",
      en: "Rappi publishes a 30% rate for Mexico, plus VAT on the fee. The rate is negotiated with each business and confirmed at sign-up.",
    },
  },
  {
    q: { es: "¿Cuánto cobra Uber Eats a los restaurantes en México?", en: "How much does Uber Eats charge restaurants in Mexico?" },
    a: {
      es: "Uber Eats tiene planes con comisión de 25 % a 30 % por pedido, más IVA. En los pedidos para recoger la comisión es menor (15 % en el plan Lite, según su anuncio para México).",
      en: "Uber Eats has plans with a 25% to 30% fee per order, plus VAT. Pickup orders pay less (15% on the Lite plan, according to its Mexico announcement).",
    },
  },
  {
    q: { es: "¿Cuánto cobra DiDi Food a los restaurantes en México?", en: "How much does DiDi Food charge restaurants in Mexico?" },
    a: {
      es: "DiDi Food cobra una tarifa de servicio de 30 % por venta cuando entrega un repartidor de DiDi, más 16 % de IVA sobre esa tarifa. Los pedidos para recoger tienen una tarifa menor.",
      en: "DiDi Food charges a 30% service fee per sale when a DiDi courier delivers, plus 16% VAT on that fee. Pickup orders have a lower fee.",
    },
  },
  {
    q: { es: "¿Cuánto cobra Promofy?", en: "How much does Promofy cost?" },
    a: {
      es: `Promofy no cobra comisión por venta. ${planLine.es} El costo real es la promoción que tú decides ofrecer.`,
      en: `Promofy takes no fee on sales. ${planLine.en} Your real cost is the deal you choose to offer.`,
    },
  },
  {
    q: { es: "¿Puedo usar Promofy y seguir en Rappi, Uber Eats o DiDi Food?", en: "Can I use Promofy and stay on Rappi, Uber Eats or DiDi Food?" },
    a: {
      es: "Sí. Son complementarios: la app de delivery atiende los pedidos a domicilio y Promofy te trae clientes al local, sin comisión.",
      en: "Yes. They complement each other: the delivery app handles home orders and Promofy brings people to your place, with no commission.",
    },
  },
];

export const SOURCES: { name: string; title: L; url: string }[] = [
  {
    name: "Rappi",
    title: { es: "Rappi Partners: requisitos para inscribirse en Rappi Restaurantes (tasa para México)", en: "Rappi Partners: requirements to join Rappi Restaurants (rate for Mexico)" },
    url: "https://merchants.rappi.com/es-co/blog/requisitos-para-inscribirse-en-rappi-restaurantes",
  },
  {
    name: "Uber Eats",
    title: { es: "Uber Newsroom México: nuevo programa de comisiones para PyMEs (planes Lite, Plus y Premium)", en: "Uber Newsroom Mexico: new fee programme for small businesses (Lite, Plus and Premium plans)" },
    url: "https://www.uber.com/mx/es/newsroom/uber-eats-comisiones-para-pymes-mexico/",
  },
  {
    name: "DiDi Food",
    title: { es: "DiDi Food México: cómo revisar el detalle de tus ventas (tarifa de servicio e IVA)", en: "DiDi Food Mexico: how to read your sales statement (service fee and VAT)" },
    url: "https://web.didiglobal.com/mx/restaurantes/ganancias.pdf",
  },
];

export const COPY = {
  eyebrow: { es: "Comparativa 2026", en: "2026 comparison" },
  h1: { es: "Promofy vs Rappi, Uber Eats y DiDi Food", en: "Promofy vs Rappi, Uber Eats and DiDi Food" },
  lead: {
    es: "Las apps de delivery cobran hasta 30 % + IVA por cada pedido. Promofy hace otra cosa: avisa a la gente que está cerca y la lleva a tu local, sin comisión por venta.",
    en: "Delivery apps charge up to 30% + VAT on every order. Promofy does something else: it alerts people nearby and brings them to your place, with no fee on sales.",
  },
  stats: [
    { value: { es: "0 %", en: "0%" }, label: { es: "de comisión por venta en Promofy", en: "fee on sales with Promofy" } },
    { value: { es: "hasta 30 %", en: "up to 30%" }, label: { es: "+ IVA por pedido en apps de delivery", en: "+ VAT per order on delivery apps" } },
    { value: { es: "~$130", en: "~$130" }, label: { es: "te quedan de un pedido de $200 con 30 % + IVA", en: "is what's left of a $200 order at 30% + VAT" } },
  ],
  tableTitle: { es: "Cara a cara", en: "Side by side" },
  tableNote: {
    es: "Comisiones según información pública de cada plataforma; pueden variar por ciudad, plan y negocio.",
    en: "Fees from each platform's public information; they can vary by city, plan and business.",
  },
  calcTitle: { es: "Haz la cuenta", en: "Do the maths" },
  calcText: {
    es: "Mueve los valores: ve cuánto se lleva una app de delivery cada mes y cuánto te quedas tú con Promofy.",
    en: "Move the values: see what a delivery app takes every month and what you keep with Promofy.",
  },
  winsTitle: { es: "Dónde gana Promofy", en: "Where Promofy wins" },
  faqTitle: { es: "Preguntas frecuentes", en: "Frequently asked questions" },
  sourcesTitle: { es: "Fuentes", en: "Sources" },
  disclaimer: {
    es: "Rappi, Uber Eats y DiDi Food, sus nombres y logotipos, son marcas de sus respectivos dueños y se muestran solo para identificar a cada plataforma. Promofy no está afiliado a ellas ni cuenta con su patrocinio. Las comisiones vienen de las fuentes públicas de arriba, consultadas el 14 de diciembre de 2026, y pueden cambiar: confirma la tarifa vigente con cada plataforma.",
    en: "Rappi, Uber Eats and DiDi Food, their names and logos, are trademarks of their respective owners, shown only to identify each platform. Promofy is not affiliated with or sponsored by them. Fees come from the public sources above, checked on 14 December 2026, and may change: confirm the current rate with each platform.",
  },
  updated: { es: "Actualizado el 14 de diciembre de 2026", en: "Updated 14 December 2026" },
  ctaTitle: { es: "Llena tu local sin pagar comisión", en: "Fill your place without paying commission" },
  ctaText: { es: "Publica tu primera promoción hoy. El plan Local es gratis y no pedimos tarjeta.", en: "Post your first deal today. The Local plan is free and no card is needed." },
  ctaButton: { es: "Empieza gratis", en: "Start free" },
  breadcrumb: { es: "Promofy vs apps de delivery", en: "Promofy vs delivery apps" },
};

/* ---------- SEO ---------- */

const TITLE: L = {
  es: "Promofy vs Rappi, Uber Eats y DiDi Food: comisiones 2026",
  en: "Promofy vs Rappi, Uber Eats and DiDi Food: 2026 fees",
};
const DESCRIPTION: L = {
  es: "Rappi, Uber Eats y DiDi Food cobran hasta 30 % + IVA por pedido. Compara costos y funciones, y calcula cuánto te quedas con Promofy: 0 % de comisión.",
  en: "Rappi, Uber Eats and DiDi Food charge up to 30% + VAT per order in Mexico. Compare fees and features, and see what you keep with Promofy: 0% commission.",
};
const OG_ALT: L = {
  es: "Promofy vs apps de delivery: 0 % de comisión contra hasta 30 % + IVA",
  en: "Promofy vs delivery apps: 0% commission against up to 30% + VAT",
};
const ogImage = (lang: CompareLang) => abs(`/og/compare-${lang}.jpg`);

export function compareMetadata(lang: CompareLang): Metadata {
  const url = abs(COMPARE_PATH[lang]);
  return {
    metadataBase: new URL(SITE_URL),
    title: { absolute: TITLE[lang] },
    description: DESCRIPTION[lang],
    alternates: {
      canonical: url,
      languages: { es: abs(COMPARE_PATH.es), en: abs(COMPARE_PATH.en), "x-default": abs(COMPARE_PATH.es) },
    },
    openGraph: {
      type: "article",
      siteName: "Promofy",
      url,
      title: TITLE[lang],
      description: DESCRIPTION[lang],
      locale: lang === "es" ? "es_MX" : "en_US",
      alternateLocale: lang === "es" ? ["en_US"] : ["es_MX"],
      modifiedTime: `${CHECKED}T12:00:00Z`,
      images: [{ url: ogImage(lang), width: 1200, height: 630, alt: OG_ALT[lang], type: "image/jpeg" }],
    },
    twitter: { card: "summary_large_image", title: TITLE[lang], description: DESCRIPTION[lang], images: [ogImage(lang)] },
    robots: { index: true, follow: true, googleBot: { index: true, follow: true, "max-image-preview": "large", "max-snippet": -1 } },
  };
}

export function compareJsonLd(lang: CompareLang) {
  const url = abs(COMPARE_PATH[lang]);
  const home = abs(lang === "es" ? "/" : "/en/");
  return {
    "@context": "https://schema.org",
    "@graph": [
      {
        "@type": "WebPage",
        "@id": `${url}#webpage`,
        url,
        name: TITLE[lang],
        description: DESCRIPTION[lang],
        inLanguage: lang === "es" ? "es-MX" : "en",
        isPartOf: { "@id": abs("/#website") },
        about: { "@id": abs("/#organization") },
        dateModified: CHECKED,
        primaryImageOfPage: { "@type": "ImageObject", url: ogImage(lang), width: 1200, height: 630 },
        breadcrumb: { "@id": `${url}#breadcrumb` },
        citation: SOURCES.map((s) => s.url),
      },
      {
        "@type": "BreadcrumbList",
        "@id": `${url}#breadcrumb`,
        itemListElement: [
          { "@type": "ListItem", position: 1, name: "Promofy", item: home },
          { "@type": "ListItem", position: 2, name: COPY.breadcrumb[lang], item: url },
        ],
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        inLanguage: lang === "es" ? "es-MX" : "en",
        mainEntity: COMPARE_FAQ.map((f) => ({
          "@type": "Question",
          name: f.q[lang],
          acceptedAnswer: { "@type": "Answer", text: f.a[lang] },
        })),
      },
    ],
  };
}
