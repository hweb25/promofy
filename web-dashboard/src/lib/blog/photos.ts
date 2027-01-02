import type { BlogLang, Post } from "./types";
import photoManifest from "./photos.json";

/** A photo from Unsplash, saved by scripts/blog-photos/fetch.mjs in /public/blog/photos. */
export type BlogPhoto = {
  id: string;
  /** Base name in /public/blog/photos, without extension. */
  file: string;
  query: string;
  /** Description from Unsplash (English). */
  altEn: string;
  /** Spanish description, written after the photo was chosen. */
  altEs?: string;
  author: string;
  authorUrl: string;
  photoUrl: string;
};

const manifest = photoManifest as Record<string, BlogPhoto[]>;

/** The post's photos: the first is its cover, the others go inside the article. */
export const photosOf = (p: Post): BlogPhoto[] => manifest[p.id] ?? [];

export const photoSrc = {
  large: (photo: BlogPhoto) => `/blog/photos/${photo.file}.webp`, // 1200×675
  small: (photo: BlogPhoto) => `/blog/photos/${photo.file}-640.webp`, // 640×360
};

export function photoAlt(photo: BlogPhoto, p: Post, lang: BlogLang) {
  if (lang === "es") return photo.altEs ?? p.es.title;
  return photo.altEn || p.en.title;
}

export const UNSPLASH_URL = "https://unsplash.com/?utm_source=promofy&utm_medium=referral";
