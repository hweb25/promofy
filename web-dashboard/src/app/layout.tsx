import { ADSENSE_CLIENT } from "@/lib/blog/monetize";
import { LangProvider } from "@/lib/i18n";
import { SITE_URL } from "@/lib/site";
import type { Metadata, Viewport } from "next";
import localFont from "next/font/local";
import "./globals.css";
import { Toaster } from "react-hot-toast";

// Self-hosted (no request to Google Fonts): the text paints sooner and the
// fallback font is size-matched, so nothing jumps when the real one arrives.
const sans = localFont({
  src: "./fonts/plus-jakarta-sans-latin.woff2",
  weight: "400 700",
  style: "normal",
  display: "swap",
  variable: "--font-sans",
  fallback: ["system-ui", "-apple-system", "Segoe UI", "Roboto", "Arial", "sans-serif"],
});
const serif = localFont({
  src: [
    { path: "./fonts/instrument-serif-latin.woff2", weight: "400", style: "normal" },
    { path: "./fonts/instrument-serif-italic-latin.woff2", weight: "400", style: "italic" },
  ],
  display: "swap",
  variable: "--font-serif",
  preload: false,
  fallback: ["Georgia", "serif"],
});

// Defaults for pages without their own metadata (dashboard, sign-in…).
// Public pages (landing, blog, legal) set their own title, canonical and cards.
export const metadata: Metadata = {
  metadataBase: new URL(SITE_URL),
  applicationName: "Promofy",
  title: "Promofy · Ofertas cerca de ti para negocios locales",
  description: "Envía tus ofertas a las personas que están cerca de tu negocio, canjéalas con un QR y mide los resultados en vivo.",
  openGraph: { siteName: "Promofy", images: ["/og/promofy-es.jpg"] },
  twitter: { card: "summary_large_image" },
  formatDetection: { telephone: false },
  // Lets Google AdSense verify the site (ads themselves only load on blog pages).
  ...(ADSENSE_CLIENT ? { other: { "google-adsense-account": ADSENSE_CLIENT } } : {}),
};

export const viewport: Viewport = {
  themeColor: "#111215",
  width: "device-width",
  initialScale: 1,
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="es" className={`${sans.variable} ${serif.variable}`}>
      <body>
        <LangProvider>{children}</LangProvider>
        <Toaster
          position="top-right"
          toastOptions={{
            style: {
              borderRadius: "999px",
              fontFamily: "var(--font-sans), sans-serif",
              fontSize: "14px",
              background: "#111215",
              color: "#fff",
            },
            success: { iconTheme: { primary: "#2f6bff", secondary: "#ffffff" } },
            error: { iconTheme: { primary: "#ff5a5a", secondary: "#fff" } },
          }}
        />
      </body>
    </html>
  );
}
