import { CATEGORIES } from "./categories";
import { MARKETING_LOCAL } from "./posts/marketing-local";
import { PROMOCIONES } from "./posts/promociones";
import { RESTAURANTES } from "./posts/restaurantes";
import { FIDELIZACION } from "./posts/fidelizacion";
import { AHORRO } from "./posts/ahorro";
import { GUIAS } from "./posts/guias";
import type { BlogLang, Category, CategoryId, Post } from "./types";

export type { BlogLang, Category, CategoryId, Post } from "./types";
export { CATEGORIES };

/** The public site the blog lives on (canonical URLs, sitemap, Open Graph). */
export const SITE_URL = (process.env.NEXT_PUBLIC_SITE_URL || "https://promofy.youssefelkarmi.tech").replace(/\/$/, "");
/** Sign-in and sign-up live on the dashboard; empty means the same site. */
export const APP_URL = (process.env.NEXT_PUBLIC_DASHBOARD_URL || "").replace(/\/$/, "");
export const SIGNUP_URL = `${APP_URL}/auth?mode=signup`;
export const APK_URL = "https://github.com/hweb25/promofy/releases/latest/download/app-release.apk";

export const POSTS: Post[] = [...MARKETING_LOCAL, ...PROMOCIONES, ...RESTAURANTES, ...FIDELIZACION, ...AHORRO, ...GUIAS];

export const LANGS: BlogLang[] = ["es", "en"];
const HREFLANG: Record<BlogLang, string> = { es: "es", en: "en" };
export const OG_LOCALE: Record<BlogLang, string> = { es: "es_MX", en: "en_US" };

export const abs = (path: string) => SITE_URL + path;

export const blogPath = (lang: BlogLang) => (lang === "es" ? "/blog/" : "/en/blog/");
export const categoryById = (id: CategoryId) => CATEGORIES.find((c) => c.id === id)!;
export const categoryPath = (c: Category, lang: BlogLang) => `${blogPath(lang)}${c[lang].slug}/`;
export const postPath = (p: Post, lang: BlogLang) => `${categoryPath(categoryById(p.category), lang)}${p[lang].slug}/`;

export const postsIn = (id: CategoryId) => POSTS.filter((p) => p.category === id);
export const postById = (id: string) => POSTS.find((p) => p.id === id);

export const findCategory = (lang: BlogLang, slug: string) => CATEGORIES.find((c) => c[lang].slug === slug);
export function findPost(lang: BlogLang, categorySlug: string, slug: string) {
  const c = findCategory(lang, categorySlug);
  return c ? POSTS.find((p) => p.category === c.id && p[lang].slug === slug) : undefined;
}

/** hreflang alternates for a page that exists in both languages. */
export function alternates(paths: Record<BlogLang, string>, lang: BlogLang) {
  return {
    canonical: abs(paths[lang]),
    languages: {
      [HREFLANG.es]: abs(paths.es),
      [HREFLANG.en]: abs(paths.en),
      "x-default": abs(paths.es),
    },
  };
}

/** Featured image files, made by scripts/blog-images (see public/blog). */
export const image = {
  large: (p: Post) => `/blog/${p.image}.webp`, // 1200×675
  small: (p: Post) => `/blog/${p.image}-640.webp`, // 640×360
  og: (p: Post) => `/blog/og/${p.image}.jpg`, // 1200×630
};

export function wordCount(markdown: string) {
  return markdown.replace(/[#>*|\-\[\]()]/g, " ").split(/\s+/).filter(Boolean).length;
}
export const readingMinutes = (p: Post, lang: BlogLang) => Math.max(2, Math.round(wordCount(p[lang].body) / 200));

/** Other posts of the same category first, then the rest. */
export function related(p: Post, n = 3) {
  const same = POSTS.filter((x) => x.category === p.category && x.id !== p.id);
  const start = same.findIndex((x) => x.id > p.id);
  const rotated = start > 0 ? [...same.slice(start), ...same.slice(0, start)] : same;
  return rotated.slice(0, n);
}

export const T = {
  blog: { es: "Blog", en: "Blog" },
  blogTitle: { es: "Blog de Promofy", en: "Promofy blog" },
  blogLead: {
    es: "Ideas y guías para que más gente de tu zona conozca tu negocio, y consejos para ahorrar cuando sales en tu ciudad.",
    en: "Ideas and guides to get more people nearby through your door, plus tips to save money when you go out in your city.",
  },
  blogDescription: {
    es: "Marketing local, promociones, restaurantes, fidelización de clientes y ahorro: guías prácticas para negocios de barrio y para quien busca ofertas cerca.",
    en: "Local marketing, promotions, restaurants, customer loyalty and saving: practical guides for neighbourhood businesses and people looking for deals nearby.",
  },
  seeAll: { es: "Ver todo", en: "See all" },
  minRead: { es: "min de lectura", en: "min read" },
  by: { es: "Equipo Promofy", en: "Promofy team" },
  onThisPage: { es: "En este artículo", en: "In this article" },
  keepReading: { es: "Sigue leyendo", en: "Keep reading" },
  categories: { es: "Categorías", en: "Categories" },
  articles: { es: "artículos", en: "articles" },
  home: { es: "Inicio", en: "Home" },
  startFree: { es: "Empieza gratis", en: "Start free" },
  latest: { es: "Lo más reciente", en: "Latest" },
  otherCategories: { es: "Otras categorías", en: "Other categories" },
  readArticle: { es: "Leer artículo", en: "Read article" },
} as const;

export function formatDate(iso: string, lang: BlogLang) {
  return new Date(iso + "T12:00:00Z").toLocaleDateString(lang === "es" ? "es-MX" : "en-US", {
    day: "numeric",
    month: "long",
    year: "numeric",
    timeZone: "UTC",
  });
}
