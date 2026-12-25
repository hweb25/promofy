import type { MetadataRoute } from "next";
import { abs, blogPath, CATEGORIES, categoryPath, image, POSTS, postPath, postsIn, type BlogLang } from "@/lib/blog";
import { CHECKED, COMPARE_PATH } from "@/lib/compare";

export const dynamic = "force-static";

const LANGS: BlogLang[] = ["es", "en"];
/** Bump when the landing or the legal pages change. */
const LANDING_UPDATED = new Date("2026-12-18T12:00:00Z");
const LEGAL_PAGES_UPDATED = new Date("2026-12-12T12:00:00Z");

function pair(paths: Record<BlogLang, string>, extra: Omit<MetadataRoute.Sitemap[number], "url" | "alternates"> = {}): MetadataRoute.Sitemap {
  const languages = { es: abs(paths.es), en: abs(paths.en), "x-default": abs(paths.es) };
  return LANGS.map((l) => ({ url: abs(paths[l]), alternates: { languages }, ...extra }));
}

export default function sitemap(): MetadataRoute.Sitemap {
  const latest = POSTS.reduce((d, p) => ((p.updated ?? p.date) > d ? (p.updated ?? p.date) : d), "2026-01-01");
  const lastModified = new Date(latest + "T12:00:00Z");
  return [
    ...(() => {
      // The landing page also exists in French and Arabic.
      const home = { es: "/", en: "/en/", fr: "/fr/", ar: "/ar/" } as const;
      const languages = { ...Object.fromEntries(Object.entries(home).map(([l, p]) => [l, abs(p)])), "x-default": abs("/") };
      return Object.values(home).map((p) => ({ url: abs(p), alternates: { languages }, lastModified: LANDING_UPDATED, changeFrequency: "weekly" as const, priority: 1, images: [abs("/og/promofy-es.jpg")] }));
    })(),
    ...["/soporte/", "/privacidad/", "/terminos/", "/eliminar-cuenta/"].map((p) => ({
      url: abs(p),
      lastModified: LEGAL_PAGES_UPDATED,
      changeFrequency: "yearly" as const,
      priority: 0.3,
    })),
    ...pair(COMPARE_PATH, { lastModified: new Date(CHECKED + "T12:00:00Z"), changeFrequency: "monthly", priority: 0.8, images: [abs("/og/compare-es.jpg")] }),
    ...pair({ es: blogPath("es"), en: blogPath("en") }, { lastModified, changeFrequency: "weekly", priority: 0.9 }),
    ...CATEGORIES.flatMap((c) =>
      pair(
        { es: categoryPath(c, "es"), en: categoryPath(c, "en") },
        { lastModified: new Date(postsIn(c.id).reduce((d, p) => (p.date > d ? p.date : d), "2026-01-01") + "T12:00:00Z"), changeFrequency: "weekly", priority: 0.7 }
      )
    ),
    ...POSTS.flatMap((p) =>
      pair(
        { es: postPath(p, "es"), en: postPath(p, "en") },
        { lastModified: new Date((p.updated ?? p.date) + "T12:00:00Z"), changeFrequency: "monthly", priority: 0.8, images: [abs(image.large(p))] }
      )
    ),
  ];
}
