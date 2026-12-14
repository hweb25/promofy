import { publicPageMetadata } from "@/lib/landing-seo";

export const metadata = publicPageMetadata(
  "/eliminar-cuenta/",
  "Eliminar tu cuenta | Promofy",
  "Cómo eliminar tu cuenta de Promofy y tus datos cuando quieras: desde la app, desde el panel web o por correo."
);

export default function Layout({ children }: { children: React.ReactNode }) {
  return children;
}
