import { preload } from "react-dom";

/** The hero photo (the landing's largest element), shared by the <img> and its preload. */
export const HERO_IMAGE = {
  src: "/landing/calle-1000.webp",
  srcSet: "/landing/calle-480.webp 480w, /landing/calle-720.webp 720w, /landing/calle-1000.webp 1000w",
  sizes: "(min-width: 1024px) 480px, 92vw",
};

/** Starts the hero photo download from the <head>, before the browser reaches the <img>. */
export function preloadHeroImage() {
  preload(HERO_IMAGE.src, { as: "image", imageSrcSet: HERO_IMAGE.srcSet, imageSizes: HERO_IMAGE.sizes, fetchPriority: "high" });
}
