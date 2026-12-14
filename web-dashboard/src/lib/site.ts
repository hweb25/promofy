import site from "../../site.config.json";

/**
 * The two public addresses of Promofy. They come from site.config.json, so a
 * domain change is one edit there (see DOMINIO.md). The landing build sets
 * NEXT_PUBLIC_SITE_URL / NEXT_PUBLIC_DASHBOARD_URL from the same file.
 */

/** The public site: landing, blog, legal pages (canonical URLs, sitemap, Open Graph). */
export const SITE_URL = (process.env.NEXT_PUBLIC_SITE_URL || site.landing).replace(/\/$/, "");

/** Where the dashboard lives. */
export const DASHBOARD_URL = site.app.replace(/\/$/, "");

/**
 * Prefix for sign-in / sign-up links on public pages: empty when the page is
 * served by the dashboard itself, the dashboard's address on the static landing.
 */
export const APP_URL = (process.env.NEXT_PUBLIC_DASHBOARD_URL || "").replace(/\/$/, "");
export const SIGNIN_URL = `${APP_URL}/auth`;
export const SIGNUP_URL = `${APP_URL}/auth?mode=signup`;

export const APK_URL = "https://github.com/hweb25/promofy/releases/latest/download/app-release.apk";

export const abs = (path: string) => SITE_URL + path;
