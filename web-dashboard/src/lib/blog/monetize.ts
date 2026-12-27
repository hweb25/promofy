import site from "../../../site.config.json";

/*
 * How the blog earns money, all switched off until there is a real value:
 * - Google AdSense: set adsense.client ("ca-pub-…") and the two slot ids in
 *   site.config.json. With an empty client no script and no ad box is output.
 * - Affiliate links: posts link with [text](aff:<id>). Until the id has a url
 *   here, the text is shown without a link. With a url the link gets
 *   rel="sponsored nofollow" and the post shows a short disclosure.
 * - Leads: every post carries calls to action to sign up (business) or to
 *   download the app (consumer); see InlineCta in BlogPages.
 */

type AdSense = { client: string; slotInArticle: string; slotEnd: string };
const ads = ((site as { adsense?: AdSense }).adsense ?? { client: "", slotInArticle: "", slotEnd: "" }) as AdSense;

export const ADSENSE_CLIENT = /^ca-pub-\d{10,20}$/.test(ads.client) ? ads.client : "";
export const ADSENSE_SLOTS = { inArticle: ads.slotInArticle, end: ads.slotEnd };
export const adsOn = () => ADSENSE_CLIENT !== "";

export type Affiliate = { name: string; url: string };

/** Affiliate programmes. Add the url you get from each programme to turn the link on. */
export const AFFILIATES: Record<string, Affiliate> = {
  "terminal-pago": { name: "terminal de pago", url: "" },
  "canva": { name: "Canva", url: "" },
  "punto-de-venta": { name: "punto de venta", url: "" },
  "impresion": { name: "imprenta en línea", url: "" },
};

export const affiliate = (id: string): Affiliate | undefined => AFFILIATES[id];
export const usesActiveAffiliate = (body: string) =>
  Array.from(body.matchAll(/\]\(aff:([a-z0-9-]+)\)/g)).some((m) => !!AFFILIATES[m[1]]?.url);
