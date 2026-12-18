import { JsonLd } from "@/components/JsonLd";
import { preloadHeroImage } from "@/components/landing/hero";
import { Landing } from "@/components/landing/Landing";
import { landingJsonLd, landingMetadata } from "@/lib/landing-seo";

export const metadata = landingMetadata("ar");

/** The blog exists in Spanish and English only, so this page shows no blog posts. */
export default function HomePageAr() {
  preloadHeroImage();
  return (
    <>
      <JsonLd data={landingJsonLd("ar")} />
      <Landing lang="ar" posts={[]} />
    </>
  );
}
