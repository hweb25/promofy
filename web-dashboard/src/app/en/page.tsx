import { AdSenseScript } from "@/components/AdSenseScript";
import { JsonLd } from "@/components/JsonLd";
import { preloadHeroImage } from "@/components/landing/hero";
import { Landing } from "@/components/landing/Landing";
import { landingJsonLd, landingMetadata, landingPosts } from "@/lib/landing-seo";

export const metadata = landingMetadata("en");

export default function HomePageEn() {
  preloadHeroImage();
  return (
    <>
      <AdSenseScript />
      <JsonLd data={landingJsonLd("en")} />
      <Landing lang="en" posts={landingPosts("en")} />
    </>
  );
}
