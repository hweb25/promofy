import type { MetadataRoute } from "next";

export const dynamic = "force-static";

export default function manifest(): MetadataRoute.Manifest {
  return {
    name: "Promofy",
    short_name: "Promofy",
    description: "Promociones y cupones de los negocios que tienes cerca.",
    lang: "es-MX",
    start_url: "/",
    display: "browser",
    background_color: "#ffffff",
    theme_color: "#111215",
    icons: [
      { src: "/icon.png", sizes: "512x512", type: "image/png" },
      { src: "/apple-icon.png", sizes: "180x180", type: "image/png" },
    ],
  };
}
