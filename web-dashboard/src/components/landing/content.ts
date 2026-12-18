// Text shared by the landing page and its structured data (FAQPage), so the
// answers Google reads are exactly the ones people see.

import { LANDING_TX } from "./i18n";

/** The landing page's languages: es and en have their own text; fr and ar are translated from the English. */
export type LandingLang = "es" | "en" | "fr" | "ar";
/** The languages the blog and comparison pages exist in. */
export type BaseLang = "es" | "en";
type L = Record<BaseLang, string>;

export const baseLang = (l: LandingLang): BaseLang => (l === "es" ? "es" : "en");

/** Text in the page's language: Spanish, English, or French/Arabic looked up by the English. */
export function tx(lang: LandingLang, es: string, en: string): string {
  if (lang === "es") return es;
  if (lang === "en") return en;
  return LANDING_TX[lang][en] ?? en;
}

export const FAQ: { q: L; a: L }[] = [
  {
    q: { es: "¿Necesito una app para mi negocio?", en: "Do I need an app for my business?" },
    a: {
      es: "No. Todo se maneja desde el panel web de Promofy. Tus clientes usan la app de Promofy.",
      en: "No. Everything is managed from the Promofy web dashboard. Your customers use the Promofy app.",
    },
  },
  {
    q: { es: "¿Cómo saben mis clientes de la oferta?", en: "How do customers hear about my offer?" },
    a: {
      es: "Cuando alguien con la app está dentro de tu radio y le interesa tu categoría, recibe una notificación con la foto de tu oferta.",
      en: "When someone with the app is inside your radius and interested in your category, they get a notification with your offer photo.",
    },
  },
  {
    q: { es: "¿Hasta dónde llegan mis notificaciones?", en: "How far do my notifications reach?" },
    a: {
      es: "Depende de tu paquete: Local llega a 2 km a la redonda (gratis), Zona a 5 km, Ciudad a todas las personas de tu ciudad y Estado a todo tu estado.",
      en: "It depends on your package: Local reaches 2 km around you (free), Zone 5 km, City everyone in your city, and State your whole state.",
    },
  },
  {
    q: { es: "¿Pueden recibir demasiadas notificaciones?", en: "Could people get too many notifications?" },
    a: {
      es: "No. Promofy limita cuántas recibe cada persona al día y nunca repite la misma oferta.",
      en: "No. Promofy caps how many each person gets per day and never repeats the same offer.",
    },
  },
  {
    q: { es: "¿Cómo funciona la tarjeta de sellos?", en: "How does the stamp card work?" },
    a: {
      es: "Tú eliges cuántas visitas llenan la tarjeta (por ejemplo 8) y el premio. Tu cliente suma un sello cada vez que canjea un cupón o le escaneas su QR de cliente, máximo uno cada 4 horas. Al llenarla recibe un código de premio que escaneas en su siguiente visita. Está incluida en todos los planes.",
      en: "You choose how many visits fill the card (for example 8) and the reward. Your customer gets a stamp each time they redeem a coupon or you scan their customer QR, at most one every 4 hours. A full card gives them a reward code you scan on their next visit. It's included in every plan.",
    },
  },
  {
    q: { es: "¿Qué es «Completa tu plan»?", en: "What is “Complete the plan”?" },
    a: {
      es: "Cuando alguien ve una oferta, la app le sugiere otra que combina en un negocio cercano: después del café, un pan dulce; después de comer, el postre. Así los negocios de la zona se mandan clientes entre sí, sin costo extra.",
      en: "When someone looks at an offer, the app suggests one that goes with it at a business nearby: coffee, then a pastry; lunch, then dessert. Local businesses send each other customers, at no extra cost.",
    },
  },
  {
    q: { es: "¿Puedo cancelar en cualquier momento?", en: "Can I cancel any time?" },
    a: {
      es: "Sí. Los planes son mensuales y puedes cambiar o cancelar desde el panel.",
      en: "Yes. Plans are monthly and you can change or cancel from the dashboard.",
    },
  },
  {
    q: { es: "¿En qué ciudades funciona?", en: "Which cities does it work in?" },
    a: {
      es: "En cualquier lugar: la cercanía se calcula con GPS. Empezamos en las principales ciudades de México.",
      en: "Anywhere: proximity is based on GPS. We're starting in Mexico's main cities.",
    },
  },
];

/** A blog post as the landing shows it (picked on the server, so no post text ships to the browser). */
export type LandingPost = {
  href: string;
  title: string;
  category: string;
  minutes: number;
  image: string;
  imageSmall: string;
  alt: string;
};
