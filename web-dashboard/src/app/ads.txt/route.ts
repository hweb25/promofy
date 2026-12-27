import { ADSENSE_CLIENT } from "@/lib/blog/monetize";

export const dynamic = "force-static";

/** ads.txt: authorises Google to sell ads on this site once AdSense is set up. */
export function GET() {
  const body = ADSENSE_CLIENT
    ? `google.com, ${ADSENSE_CLIENT.replace("ca-", "")}, DIRECT, f08c47fec0942fa0\n`
    : "# AdSense not set up yet\n";
  return new Response(body, { headers: { "content-type": "text/plain; charset=utf-8" } });
}
