import { publicPageMetadata } from "@/lib/landing-seo";

export const metadata = publicPageMetadata(
  "/privacidad/",
  "Aviso de privacidad | Promofy",
  "Qué datos personales trata Promofy, para qué los usa, con quién los comparte y cómo ejercer tus derechos ARCO."
);

export default function Layout({ children }: { children: React.ReactNode }) {
  return children;
}
