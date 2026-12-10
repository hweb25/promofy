import { LangProvider } from "@/lib/i18n";
import type { Metadata, Viewport } from "next";
import "./globals.css";
import { Toaster } from "react-hot-toast";

export const metadata: Metadata = {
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
      <head>
        <link
          rel="icon"
          href="data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24'%3E%3Crect width='24' height='24' rx='6' fill='%232f6bff'/%3E%3Cpath fill='white' transform='translate(4 4) scale(0.66)' d='M21.41 11.58l-9-9C12.05 2.22 11.55 2 11 2H4c-1.1 0-2 .9-2 2v7c0 .55.22 1.05.59 1.42l9 9c.36.36.86.58 1.41.58.55 0 1.05-.22 1.41-.59l7-7c.37-.36.59-.86.59-1.41 0-.55-.23-1.06-.59-1.42zM5.5 7C4.67 7 4 6.33 4 5.5S4.67 4 5.5 4 7 4.67 7 5.5 6.33 7 5.5 7z'/%3E%3C/svg%3E"
        />
      </head>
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
            success: { iconTheme: { primary: "#5c8fff", secondary: "#fff" } },
            error: { iconTheme: { primary: "#ff5a5a", secondary: "#fff" } },
          }}
        />
      </body>
    </html>
  );
}
