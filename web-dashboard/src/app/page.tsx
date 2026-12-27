import { AdSenseScript } from "@/components/AdSenseScript";
import { JsonLd } from "@/components/JsonLd";
import { preloadHeroImage } from "@/components/landing/hero";
import { Landing } from "@/components/landing/Landing";
import { landingJsonLd, landingMetadata, landingPosts } from "@/lib/landing-seo";

export const metadata = landingMetadata("es");

export default function HomePage() {
  preloadHeroImage();
  return (
    <>
      <AdSenseScript />
      <JsonLd data={landingJsonLd("es")} />
      <Landing lang="es" posts={landingPosts("es")} />
    </>
  );
}
