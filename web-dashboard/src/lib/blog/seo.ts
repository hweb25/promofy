import type { Metadata } from "next";
import {
  abs,
  alternates,
  blogPath,
  categoryById,
  categoryPath,
  image,
  OG_LOCALE,
  postPath,
  POSTS,
  postsIn,
  SITE_URL,
  T,
  wordCount,
  type BlogLang,
  type Category,
  type Post,
} from "./index";

const other = (lang: BlogLang): BlogLang => (lang === "es" ? "en" : "es");
const robots: Metadata["robots"] = {
  index: true,
  follow: true,
  googleBot: { index: true, follow: true, "max-image-preview": "large", "max-snippet": -1 },
};

/** The post shown first on the blog home; its picture is also the blog's share image. */
export const FEATURED_POST_ID = "ml-presupuesto";
const featured = () => POSTS.find((p) => p.id === FEATURED_POST_ID) ?? POSTS[0];

const ogImage = (p: Post, lang: BlogLang) => ({ url: abs(image.og(p)), width: 1200, height: 630, alt: p[lang].imageAlt, type: "image/jpeg" });

export function blogHomeMetadata(lang: BlogLang): Metadata {
  const title = lang === "es" ? "Blog de Promofy: marketing local, promociones y ahorro" : "Promofy blog: local marketing, promotions and saving";
  const description = T.blogDescription[lang];
  const f = featured();
  return {
    metadataBase: new URL(SITE_URL),
    title: { absolute: title },
    description,
    alternates: alternates({ es: blogPath("es"), en: blogPath("en") }, lang),
    openGraph: {
      type: "website",
      siteName: "Promofy",
      url: abs(blogPath(lang)),
      title,
      description,
      locale: OG_LOCALE[lang],
      alternateLocale: [OG_LOCALE[other(lang)]],
      images: [ogImage(f, lang)],
    },
    twitter: { card: "summary_large_image", title, description, images: [abs(image.og(f))] },
    robots,
  };
}

export function categoryMetadata(c: Category, lang: BlogLang): Metadata {
  const t = c[lang];
  const title = `${t.title} | Promofy`;
  const first = postsIn(c.id)[0];
  return {
    metadataBase: new URL(SITE_URL),
    title: { absolute: title },
    description: t.description,
    alternates: alternates({ es: categoryPath(c, "es"), en: categoryPath(c, "en") }, lang),
    openGraph: {
      type: "website",
      siteName: "Promofy",
      url: abs(categoryPath(c, lang)),
      title,
      description: t.description,
      locale: OG_LOCALE[lang],
      alternateLocale: [OG_LOCALE[other(lang)]],
      images: first ? [ogImage(first, lang)] : undefined,
    },
    twitter: { card: "summary_large_image", title, description: t.description, images: first ? [abs(image.og(first))] : undefined },
    robots,
  };
}

export function postMetadata(p: Post, lang: BlogLang): Metadata {
  const t = p[lang];
  const c = categoryById(p.category);
  const title = `${t.title} | Promofy`;
  return {
    metadataBase: new URL(SITE_URL),
    title: { absolute: title },
    description: t.description,
    alternates: alternates({ es: postPath(p, "es"), en: postPath(p, "en") }, lang),
    authors: [{ name: T.by[lang], url: abs(blogPath(lang)) }],
    openGraph: {
      type: "article",
      siteName: "Promofy",
      url: abs(postPath(p, lang)),
      title: t.title,
      description: t.description,
      locale: OG_LOCALE[lang],
      alternateLocale: [OG_LOCALE[other(lang)]],
      publishedTime: p.date,
      modifiedTime: p.updated ?? p.date,
      section: c[lang].name,
      images: [ogImage(p, lang)],
    },
    twitter: { card: "summary_large_image", title: t.title, description: t.description, images: [abs(image.og(p))] },
    robots,
  };
}

/* ---------- Structured data (schema.org JSON-LD) ---------- */

const publisher = {
  "@type": "Organization",
  "@id": `${SITE_URL}/#organization`,
  name: "Promofy",
  url: `${SITE_URL}/`,
  logo: { "@type": "ImageObject", url: abs("/brand/promofy-icon-1024.jpg"), width: 1024, height: 1024 },
};

const crumbs = (items: { name: string; path: string }[]) => ({
  "@type": "BreadcrumbList",
  itemListElement: items.map((it, i) => ({ "@type": "ListItem", position: i + 1, name: it.name, item: abs(it.path) })),
});

export function blogHomeJsonLd(lang: BlogLang) {
  return {
    "@context": "https://schema.org",
    "@graph": [
      publisher,
      {
        "@type": "Blog",
        "@id": abs(blogPath(lang)) + "#blog",
        name: T.blogTitle[lang],
        description: T.blogDescription[lang],
        url: abs(blogPath(lang)),
        inLanguage: lang,
        publisher: { "@id": publisher["@id"] },
        blogPost: POSTS.map((p) => ({
          "@type": "BlogPosting",
          headline: p[lang].title,
          url: abs(postPath(p, lang)),
          datePublished: p.date,
          image: abs(image.large(p)),
        })),
      },
    ],
  };
}

export function categoryJsonLd(c: Category, lang: BlogLang) {
  const posts = postsIn(c.id);
  return {
    "@context": "https://schema.org",
    "@graph": [
      {
        "@type": "CollectionPage",
        name: c[lang].title,
        description: c[lang].description,
        url: abs(categoryPath(c, lang)),
        inLanguage: lang,
        isPartOf: { "@type": "Blog", name: T.blogTitle[lang], url: abs(blogPath(lang)) },
        mainEntity: {
          "@type": "ItemList",
          itemListElement: posts.map((p, i) => ({ "@type": "ListItem", position: i + 1, url: abs(postPath(p, lang)), name: p[lang].title })),
        },
      },
      crumbs([
        { name: T.blog[lang], path: blogPath(lang) },
        { name: c[lang].name, path: categoryPath(c, lang) },
      ]),
    ],
  };
}

export function postJsonLd(p: Post, lang: BlogLang) {
  const t = p[lang];
  const c = categoryById(p.category);
  const url = abs(postPath(p, lang));
  return {
    "@context": "https://schema.org",
    "@graph": [
      {
        "@type": "BlogPosting",
        "@id": url + "#article",
        mainEntityOfPage: { "@type": "WebPage", "@id": url },
        url,
        headline: t.title,
        description: t.description,
        image: [
          { "@type": "ImageObject", url: abs(image.large(p)), width: 1200, height: 675, caption: image.alt(p, lang) },
          { "@type": "ImageObject", url: abs(image.og(p)), width: 1200, height: 630 },
        ],
        datePublished: p.date,
        dateModified: p.updated ?? p.date,
        inLanguage: lang,
        articleSection: c[lang].name,
        wordCount: wordCount(t.body),
        author: { "@type": "Organization", name: T.by[lang], url: abs(blogPath(lang)) },
        publisher,
        isPartOf: { "@type": "Blog", name: T.blogTitle[lang], url: abs(blogPath(lang)) },
        translationOfWork: lang === "en" ? { "@id": abs(postPath(p, "es")) + "#article" } : undefined,
        video: p.video
          ? {
              "@type": "VideoObject",
              name: t.title,
              description: t.description,
              thumbnailUrl: [abs(p.video.poster)],
              contentUrl: abs(p.video.src),
              uploadDate: p.date,
              duration: `PT${p.video.seconds}S`,
              inLanguage: "es",
            }
          : undefined,
      },
      crumbs([
        { name: T.blog[lang], path: blogPath(lang) },
        { name: c[lang].name, path: categoryPath(c, lang) },
        { name: t.title, path: postPath(p, lang) },
      ]),
    ],
  };
}

