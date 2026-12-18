import type { Metadata } from "next";
import { baseLang, FAQ, tx, type BaseLang, type LandingLang, type LandingPost } from "@/components/landing/content";
import { categoryById, image, postById, postPath, readingMinutes } from "@/lib/blog";
import { SUPPORT_EMAIL } from "@/lib/legal";
import { PLANS } from "@/lib/plans";
import { abs, APK_URL, SIGNUP_URL, SITE_URL } from "@/lib/site";

// SEO for the landing page (/ in Spanish, /en/ English, /fr/ French, /ar/ Arabic).

const PATH: Record<LandingLang, string> = { es: "/", en: "/en/", fr: "/fr/", ar: "/ar/" };
const LOCALE: Record<LandingLang, string> = { es: "es_MX", en: "en_US", fr: "fr_MA", ar: "ar_MA" };
const IN_LANGUAGE: Record<LandingLang, string> = { es: "es-MX", en: "en", fr: "fr", ar: "ar" };
const LANDING_LANGS: LandingLang[] = ["es", "en", "fr", "ar"];

const TITLE: Record<LandingLang, string> = {
  es: "Promofy: promociones y cupones para atraer clientes a tu negocio",
  en: "Promofy: local deals and coupons that bring customers to your door",
  fr: "Promofy : promotions et coupons pour attirer des clients dans votre commerce",
  ar: "Promofy: عروض وقسائم تجلب الزبائن إلى محلك",
};
const DESCRIPTION: Record<LandingLang, string> = {
  es: "Publica promociones y Promofy avisa a la gente que está cerca de tu negocio. Canje con QR y estadísticas en vivo. Empieza gratis, sin tarjeta.",
  en: "Post a deal and Promofy alerts people near your business. QR redemption and live stats. Start free, no card needed.",
  fr: "Publiez une offre et Promofy prévient les personnes proches de votre commerce. Validation par QR et statistiques en direct. Gratuit, sans carte.",
  ar: "انشر عرضًا وسينبّه Promofy الأشخاص القريبين من محلك. استبدال برمز QR وإحصائيات مباشرة. ابدأ مجانًا وبدون بطاقة.",
};
const OG_ALT: Record<LandingLang, string> = {
  es: "Promofy: tu oferta, en el celular de quien va pasando",
  en: "Promofy: your offer, on the phone of everyone walking by",
  fr: "Promofy : votre offre, sur le téléphone de chaque passant",
  ar: "Promofy: عرضك على هاتف كل من يمر بجانبك",
};
const ogImage = (lang: LandingLang) => abs(`/og/promofy-${baseLang(lang)}.jpg`);

export const landingUrl = (lang: LandingLang) => abs(PATH[lang]);

export function landingMetadata(lang: LandingLang): Metadata {
  const title = TITLE[lang];
  const description = DESCRIPTION[lang];
  return {
    metadataBase: new URL(SITE_URL),
    title: { absolute: title },
    description,
    alternates: {
      canonical: landingUrl(lang),
      languages: { es: landingUrl("es"), en: landingUrl("en"), fr: landingUrl("fr"), ar: landingUrl("ar"), "x-default": landingUrl("es") },
    },
    openGraph: {
      type: "website",
      siteName: "Promofy",
      url: landingUrl(lang),
      title,
      description,
      locale: LOCALE[lang],
      alternateLocale: LANDING_LANGS.filter((l) => l !== lang).map((l) => LOCALE[l]),
      images: [{ url: ogImage(lang), width: 1200, height: 630, alt: OG_ALT[lang], type: "image/jpeg" }],
    },
    twitter: { card: "summary_large_image", title, description, images: [ogImage(lang)] },
    robots: {
      index: true,
      follow: true,
      googleBot: { index: true, follow: true, "max-image-preview": "large", "max-snippet": -1, "max-video-preview": -1 },
    },
  };
}

/** Organization, WebSite, the consumer app, the business dashboard and the FAQ, as one JSON-LD graph. */
export function landingJsonLd(lang: LandingLang) {
  const url = landingUrl(lang);
  const org = abs("/#organization");
  const site = abs("/#website");
  const prices = PLANS.map((p) => p.price);
  const es = lang === "es";
  return {
    "@context": "https://schema.org",
    "@graph": [
      {
        "@type": "Organization",
        "@id": org,
        name: "Promofy",
        url: abs("/"),
        logo: { "@type": "ImageObject", url: abs("/brand/promofy-icon-1024.jpg"), width: 1024, height: 1024 },
        email: SUPPORT_EMAIL,
        contactPoint: {
          "@type": "ContactPoint",
          contactType: "customer support",
          email: SUPPORT_EMAIL,
          url: abs("/soporte/"),
          availableLanguage: ["es", "en", "fr", "ar"],
        },
        areaServed: { "@type": "Country", name: "Mexico" },
      },
      {
        "@type": "WebSite",
        "@id": site,
        url: abs("/"),
        name: "Promofy",
        inLanguage: ["es-MX", "en", "fr", "ar"],
        publisher: { "@id": org },
      },
      {
        "@type": "WebPage",
        "@id": `${url}#webpage`,
        url,
        name: TITLE[lang],
        description: DESCRIPTION[lang],
        inLanguage: IN_LANGUAGE[lang],
        isPartOf: { "@id": site },
        about: { "@id": org },
        primaryImageOfPage: { "@type": "ImageObject", url: ogImage(lang), width: 1200, height: 630 },
      },
      {
        "@type": "MobileApplication",
        "@id": abs("/#app"),
        name: "Promofy",
        description: es
          ? "App gratuita con promociones y cupones de los negocios que tienes cerca, con avisos cuando pasas por ahí."
          : "Free app with deals and coupons from businesses near you, with a heads-up when you walk by.",
        operatingSystem: "Android",
        applicationCategory: "LifestyleApplication",
        downloadUrl: APK_URL,
        inLanguage: "es-MX",
        offers: { "@type": "Offer", price: "0", priceCurrency: "MXN" },
        publisher: { "@id": org },
      },
      {
        "@type": "WebApplication",
        "@id": abs("/#business"),
        name: es ? "Promofy para negocios" : "Promofy for businesses",
        description: es
          ? "Panel web para publicar promociones que llegan a la gente cercana, validar cupones con QR y ver estadísticas."
          : "Web dashboard to post promotions that reach people nearby, validate QR coupons and see analytics.",
        url: SIGNUP_URL.startsWith("http") ? SIGNUP_URL : abs(SIGNUP_URL),
        applicationCategory: "BusinessApplication",
        operatingSystem: "Web",
        inLanguage: ["es-MX", "en"],
        offers: {
          "@type": "AggregateOffer",
          priceCurrency: "USD",
          lowPrice: String(Math.min(...prices)),
          highPrice: String(Math.max(...prices)),
          offerCount: PLANS.length,
        },
        publisher: { "@id": org },
      },
      {
        "@type": "FAQPage",
        "@id": `${url}#faq`,
        inLanguage: IN_LANGUAGE[lang],
        mainEntity: FAQ.map((f) => ({
          "@type": "Question",
          name: tx(lang, f.q.es, f.q.en),
          acceptedAnswer: { "@type": "Answer", text: tx(lang, f.a.es, f.a.en) },
        })),
      },
    ],
  };
}

/** The guides the landing links to (business topics first). */
const LANDING_POST_IDS = ["atraer-clientes", "ideas", "fidelizar"];

export function landingPosts(lang: BaseLang): LandingPost[] {
  return LANDING_POST_IDS.map(postById)
    .filter((p): p is NonNullable<typeof p> => !!p)
    .map((p) => ({
      href: postPath(p, lang),
      title: p[lang].title,
      category: categoryById(p.category)[lang].name,
      minutes: readingMinutes(p, lang),
      image: image.large(p),
      imageSmall: image.small(p),
      alt: p[lang].imageAlt,
    }));
}

/** Metadata for the single-URL public pages (support, privacy, terms, account deletion). */
export function publicPageMetadata(path: string, title: string, description: string): Metadata {
  const url = abs(path);
  return {
    metadataBase: new URL(SITE_URL),
    title: { absolute: title },
    description,
    alternates: { canonical: url },
    openGraph: {
      type: "website",
      siteName: "Promofy",
      url,
      title,
      description,
      locale: LOCALE.es,
      images: [{ url: ogImage("es"), width: 1200, height: 630, alt: OG_ALT.es, type: "image/jpeg" }],
    },
    twitter: { card: "summary_large_image", title, description, images: [ogImage("es")] },
  };
}
