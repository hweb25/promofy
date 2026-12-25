export type BlogLang = "es" | "en";

export type CategoryId = "marketing-local" | "promociones" | "restaurantes" | "fidelizacion" | "ahorro" | "guias";

/** Who a post is written for: decides the call to action under it. */
export type Audience = "business" | "consumer";

export type CategoryText = {
  slug: string;
  name: string;
  /** Page title for search results (about 60 characters). */
  title: string;
  /** Meta description (about 150 characters). */
  description: string;
};

export type Category = {
  id: CategoryId;
  audience: Audience;
  es: CategoryText;
  en: CategoryText;
};

export type PostText = {
  slug: string;
  title: string;
  /** Meta description and the lead under the title (about 150 characters). */
  description: string;
  imageAlt: string;
  /**
   * The article in a small Markdown: "## " and "### " headings, paragraphs,
   * "- " and "1. " lists, "> " tips, "|" tables, **bold** and [links](…).
   * Links can point to other posts with post:<id> and to categories with cat:<id>.
   */
  body: string;
};

export type Post = {
  id: string;
  category: CategoryId;
  /** Base name of the featured image in /public/blog (without extension). */
  image: string;
  /** ISO date (YYYY-MM-DD). */
  date: string;
  /** ISO date of the last real content update, when later than date. */
  updated?: string;
  /** Optional vertical (9:16) video shown instead of the featured image: files in /public. */
  video?: { src: string; poster: string; seconds: number };
  es: PostText;
  en: PostText;
};
