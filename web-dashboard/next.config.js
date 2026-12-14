/** @type {import('next').NextConfig} */

const site = require("./site.config.json");
// The public site (landing, blog, legal pages) lives on its own domain; this
// server is the dashboard. See DOMINIO.md.
const LANDING = (process.env.NEXT_PUBLIC_SITE_URL || site.landing).replace(/\/$/, "");

// Security headers for every page and API route.
const securityHeaders = [
  { key: "Strict-Transport-Security", value: "max-age=63072000; includeSubDomains" },
  { key: "X-Content-Type-Options", value: "nosniff" },
  { key: "X-Frame-Options", value: "DENY" },
  { key: "Referrer-Policy", value: "strict-origin-when-cross-origin" },
  // Camera for scanning coupons, location for the map picker; nothing else.
  { key: "Permissions-Policy", value: "camera=(self), geolocation=(self), microphone=(), payment=(), usb=()" },
  { key: "Content-Security-Policy", value: "frame-ancestors 'none'; base-uri 'self'; object-src 'none'; form-action 'self'" },
];

const nextConfig = {
  poweredByHeader: false,
  images: {
    remotePatterns: [
      {
        protocol: "https",
        hostname: "*.supabase.co",
      },
    ],
  },
  async headers() {
    return [{ source: "/:path*", headers: securityHeaders }];
  },
  // In production the dashboard sends public pages to the landing domain, so
  // Google sees one copy of each (no duplicates across the two domains).
  // `next dev` keeps them here for previewing.
  async redirects() {
    if (process.env.NODE_ENV !== "production") return [];
    const to = (path) => `${LANDING}${path}`;
    return [
      // The dashboard's address on its own opens the Promofy home page (landing);
      // sign-in is at /auth. Sign-in links that land on "/" with a code or an
      // error (Supabase falls back to the Site URL) still go to /auth.
      ...["code", "token_hash", "error", "error_description"].map((key) => ({
        source: "/",
        has: [{ type: "query", key }],
        destination: "/auth",
        permanent: false,
      })),
      { source: "/", destination: to("/"), permanent: false },
      { source: "/en", destination: to("/en/"), permanent: true },
      { source: "/en/:path+", destination: to("/en/:path+/"), permanent: true },
      { source: "/blog", destination: to("/blog/"), permanent: true },
      { source: "/blog/:path+", destination: to("/blog/:path+/"), permanent: true },
      ...["soporte", "privacidad", "terminos", "eliminar-cuenta", "promofy-vs-rappi-uber-eats-didi-food"].map((p) => ({
        source: `/${p}`,
        destination: to(`/${p}/`),
        permanent: true,
      })),
      { source: "/sitemap.xml", destination: to("/sitemap.xml"), permanent: true },
    ];
  },
};

module.exports = nextConfig;
