import { publicPageMetadata } from "@/lib/landing-seo";

export const metadata = publicPageMetadata(
  "/terminos/",
  "Términos y condiciones | Promofy",
  "Las reglas para usar la app Promofy, el sitio y el panel para negocios: cuentas, promociones, cupones, pagos y responsabilidades."
);

export default function Layout({ children }: { children: React.ReactNode }) {
  return children;
}
