import { ADSENSE_CLIENT, adsOn } from "@/lib/blog/monetize";

/** Google AdSense loader, rendered into <head>. Used on the public site only (home + blog), never in the dashboard. */
export function AdSenseScript() {
  if (!adsOn()) return null;
  return <script async src={`https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=${ADSENSE_CLIENT}`} crossOrigin="anonymous" />;
}
