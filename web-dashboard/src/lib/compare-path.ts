/** URL of the comparison page, kept apart from its content so links don't pull it into client bundles. */
export const COMPARE_SLUG = "promofy-vs-rappi-uber-eats-didi-food";
export const COMPARE_PATH = { es: `/${COMPARE_SLUG}/`, en: `/en/${COMPARE_SLUG}/` } as const;

/**
 * The delivery apps' own logos (Wikimedia Commons copies, unaltered), shown
 * only to identify each platform next to its name. `h` is the display height
 * in px, tuned so the three marks look the same size.
 */
export const COMPETITOR_LOGOS = [
  { name: "Rappi", src: "/compare/rappi.svg", width: 100, height: 42, h: 26 },
  { name: "Uber Eats", src: "/compare/uber-eats.svg", width: 1052, height: 170, h: 17 },
  { name: "DiDi Food", src: "/compare/didi.svg", width: 99, height: 29, h: 22 },
] as const;
