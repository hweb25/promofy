import { JsonLd } from "@/components/JsonLd";
import { preloadHeroImage } from "@/components/landing/hero";
import { Landing } from "@/components/landing/Landing";
import { landingJsonLd, landingMetadata } from "@/lib/landing-seo";

export const metadata = landingMetadata("fr");

/** The blog exists in Spanish and English only, so this page shows no blog posts. */
export default function HomePageFr() {
  preloadHeroImage();
  return (
    <>
      <JsonLd data={landingJsonLd("fr")} />
      <Landing lang="fr" posts={[]} />
    </>
  );
}
