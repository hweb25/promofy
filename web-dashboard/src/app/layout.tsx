import { LangProvider } from "@/lib/i18n";
import type { Metadata, Viewport } from "next";
import "./globals.css";
import { Toaster } from "react-hot-toast";

export const metadata: Metadata = {
  openGraph: { images: ["/brand/promofy-icon-1024.jpg"] },
  title: "Promofy · Ofertas cerca de ti para negocios locales",
  description: "Envía tus ofertas a las personas que están cerca de tu negocio, canjéalas con un QR y mide los resultados en vivo.",
};

export const viewport: Viewport = {
  themeColor: "#111215",
  width: "device-width",
  initialScale: 1,
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="es">
      <body>
        <LangProvider>{children}</LangProvider>
        <Toaster
          position="top-right"
          toastOptions={{
            style: {
              borderRadius: "999px",
              fontFamily: "Plus Jakarta Sans, sans-serif",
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
