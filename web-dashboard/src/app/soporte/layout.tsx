import { publicPageMetadata } from "@/lib/landing-seo";

export const metadata = publicPageMetadata(
  "/soporte/",
  "Ayuda y soporte | Promofy",
  "Respuestas rápidas sobre la app y el panel de Promofy: cupones, promociones, cuenta y pagos. Y cómo contactarnos si necesitas ayuda."
);

export default function Layout({ children }: { children: React.ReactNode }) {
  return children;
}
