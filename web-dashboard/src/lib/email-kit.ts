// Building blocks for Promofy's emails: same look as the app and dashboard
// (white card, brand blue, Plus Jakarta Sans, black buttons). Tables and
// inline styles only, so Gmail, Outlook and Apple Mail show them the same.
// Server-only.
import { SUPPORT_EMAIL } from "@/lib/legal";

export type EmailLang = "es" | "fr" | "en";

export const INK = "#111215";
export const TEXT = "#4B5160";
export const MUTED = "#8A90A0";
export const LINE = "#E8EAF0";
export const BG = "#F3F5F9";
export const BLUE = "#2F6BFF";
export const BLUE_DEEP = "#1A45B5";
export const BLUE_TINT = "#EEF4FF";
export const FONT = "'Plus Jakarta Sans',-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif";
const ICON = "https://raw.githubusercontent.com/hweb25/promofy/main/supabase/templates/assets/promofy-icon-96.png";

export const esc = (s: string | number | null | undefined) =>
  String(s ?? "").replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;").replace(/'/g, "&#39;");

/** The language of a business's emails: French in Morocco and France, Spanish elsewhere. */
export function langOf(country: string | null | undefined): EmailLang {
  const c = (country ?? "").toUpperCase();
  return c === "MA" || c === "FR" ? "fr" : "es";
}

export function money(n: number | string | null | undefined, currency = "MXN"): string {
  if (n === null || n === undefined || n === "") return "";
  const v = Number(n);
  if (currency === "EUR") return `${v.toFixed(2).replace(".", ",").replace(",00", "")} €`;
  if (currency === "MAD") return `${Number.isInteger(v) ? v.toLocaleString("fr-FR") : v.toFixed(2).replace(".", ",")} DH`;
  return `$${Number.isInteger(v) ? v.toLocaleString("en-US") : v.toFixed(2)}`;
}

const TZ: Record<string, string> = { MA: "Africa/Casablanca", MX: "America/Mexico_City", ES: "Europe/Madrid", FR: "Europe/Paris" };
const LOCALE: Record<EmailLang, string> = { es: "es-MX", fr: "fr-FR", en: "en-US" };

/** "samedi 20 décembre, 18:30" in the business's time zone. */
export function when(iso: string | null | undefined, lang: EmailLang, country?: string | null): string {
  if (!iso) return "";
  return new Intl.DateTimeFormat(LOCALE[lang], {
    weekday: "long",
    day: "numeric",
    month: "long",
    hour: "2-digit",
    minute: "2-digit",
    timeZone: TZ[(country ?? "").toUpperCase()] ?? "America/Mexico_City",
  }).format(new Date(iso));
}

export const para = (html: string, top = 16) =>
  `<p style="margin:${top}px 0 0;font-family:${FONT};font-size:15px;line-height:24px;color:${TEXT}">${html}</p>`;

export const strong = (s: string) => `<strong style="color:${INK}">${esc(s)}</strong>`;

export function button(label: string, url: string, top = 28) {
  return `
          <table role="presentation" cellpadding="0" cellspacing="0" border="0" style="margin:${top}px 0 0">
            <tr><td align="center" bgcolor="${INK}" style="border-radius:14px">
              <a href="${esc(url)}" target="_blank" style="display:inline-block;padding:16px 30px;font-family:${FONT};font-size:15px;font-weight:600;line-height:20px;color:#FFFFFF;text-decoration:none;border-radius:14px">${esc(label)}</a>
            </td></tr>
          </table>`;
}

/** A coloured status pill, like the chips in the dashboard. */
export function pill(label: string, tone: "blue" | "green" | "amber" | "red" = "blue") {
  const c = { blue: [BLUE_TINT, BLUE_DEEP], green: ["#E8F8EF", "#0F7A45"], amber: ["#FFF4E0", "#9A5B00"], red: ["#FDECEC", "#B42318"] }[tone];
  return `<span style="display:inline-block;padding:6px 12px;border-radius:999px;background:${c[0]};color:${c[1]};font-family:${FONT};font-size:12px;font-weight:700;letter-spacing:0.3px">${esc(label)}</span>`;
}

/** Label / value rows in a soft grey box (order details, appointment details…). */
export function details(rows: [string, string | null | undefined][], top = 24) {
  const body = rows
    .filter(([, v]) => v !== null && v !== undefined && v !== "")
    .map(
      ([k, v], i) => `
              <tr>
                <td style="padding:${i ? 10 : 0}px 12px 0 0;font-family:${FONT};font-size:13px;line-height:20px;color:${MUTED};white-space:nowrap;vertical-align:top">${esc(k)}</td>
                <td align="right" style="padding:${i ? 10 : 0}px 0 0;font-family:${FONT};font-size:14px;line-height:20px;color:${INK};font-weight:600">${esc(v)}</td>
              </tr>`,
    )
    .join("");
  return `
          <table role="presentation" cellpadding="0" cellspacing="0" border="0" width="100%" style="margin:${top}px 0 0">
            <tr><td bgcolor="${BG}" style="border-radius:16px;padding:18px 20px">
              <table role="presentation" cellpadding="0" cellspacing="0" border="0" width="100%">${body}
              </table>
            </td></tr>
          </table>`;
}

/** Order lines: "2 × Latte ......... 70 DH", then the totals. */
export function itemsTable(items: { name: string; qty: number; total: number }[], totals: [string, string, boolean?][], currency: string) {
  const lines = items
    .map(
      (it) => `
              <tr>
                <td style="padding:10px 0;border-bottom:1px solid ${LINE};font-family:${FONT};font-size:14px;line-height:20px;color:${INK}"><span style="color:${MUTED}">${esc(it.qty)} ×</span>&nbsp; ${esc(it.name)}</td>
                <td align="right" style="padding:10px 0;border-bottom:1px solid ${LINE};font-family:${FONT};font-size:14px;line-height:20px;color:${INK};white-space:nowrap">${esc(money(it.total, currency))}</td>
              </tr>`,
    )
    .join("");
  const sums = totals
    .map(
      ([k, v, big]) => `
              <tr>
                <td style="padding:${big ? 14 : 8}px 0 0;font-family:${FONT};font-size:${big ? 16 : 13}px;line-height:20px;color:${big ? INK : MUTED};font-weight:${big ? 700 : 400}">${esc(k)}</td>
                <td align="right" style="padding:${big ? 14 : 8}px 0 0;font-family:${FONT};font-size:${big ? 18 : 13}px;line-height:20px;color:${INK};font-weight:${big ? 700 : 600};white-space:nowrap">${esc(v)}</td>
              </tr>`,
    )
    .join("");
  return `
          <table role="presentation" cellpadding="0" cellspacing="0" border="0" width="100%" style="margin:22px 0 0">${lines}${sums}
          </table>`;
}

/** The offer as a card: photo, business, title and discount, like in the app. */
export function promoCard(p: { image?: string | null; business: string; logo?: string | null; title: string; badge?: string | null; text?: string | null; meta?: string | null }) {
  const img = p.image
    ? `<tr><td style="padding:0"><img src="${esc(p.image)}" width="480" alt="" style="display:block;width:100%;max-width:480px;height:auto;border:0;border-radius:18px 18px 0 0"></td></tr>`
    : "";
  const logo = p.logo
    ? `<td style="padding-right:10px;width:36px"><img src="${esc(p.logo)}" width="36" height="36" alt="" style="display:block;border:0;border-radius:10px"></td>`
    : "";
  return `
          <table role="presentation" cellpadding="0" cellspacing="0" border="0" width="100%" style="margin:26px 0 0;border:1px solid ${LINE};border-radius:18px">${img}
            <tr><td style="padding:18px 20px 20px">
              <table role="presentation" cellpadding="0" cellspacing="0" border="0"><tr>${logo}
                <td style="font-family:${FONT};font-size:13px;font-weight:600;color:${MUTED}">${esc(p.business)}</td>
              </tr></table>
              <p style="margin:10px 0 0;font-family:${FONT};font-size:20px;font-weight:700;line-height:26px;letter-spacing:-0.3px;color:${INK}">${esc(p.title)}</p>
              ${p.badge ? `<p style="margin:10px 0 0">${pill(p.badge, "blue")}</p>` : ""}
              ${p.text ? `<p style="margin:10px 0 0;font-family:${FONT};font-size:14px;line-height:22px;color:${TEXT}">${esc(p.text)}</p>` : ""}
              ${p.meta ? `<p style="margin:10px 0 0;font-family:${FONT};font-size:13px;line-height:20px;color:${MUTED}">${esc(p.meta)}</p>` : ""}
            </td></tr>
          </table>`;
}

const FOOT: Record<EmailLang, { help: string; never: string; privacy: string; terms: string; tagline: string; unsub: string }> = {
  es: { help: "¿Dudas? Escríbenos a", never: "Promofy nunca te pedirá tu contraseña.", privacy: "Privacidad", terms: "Términos", tagline: "Promofy · ofertas de los negocios cerca de ti", unsub: "Dejar de recibir ofertas por correo" },
  fr: { help: "Une question ? Écrivez-nous à", never: "Promofy ne vous demandera jamais votre mot de passe.", privacy: "Confidentialité", terms: "Conditions", tagline: "Promofy · les offres des commerces près de chez vous", unsub: "Ne plus recevoir les offres par e-mail" },
  en: { help: "Questions? Write to", never: "Promofy will never ask for your password.", privacy: "Privacy", terms: "Terms", tagline: "Promofy · deals from businesses near you", unsub: "Stop getting deals by email" },
};

/** The whole email: logo, white card with eyebrow + title + content, footer. */
export function layout(o: { lang: EmailLang; preheader: string; eyebrow: string; title: string; inner: string; site: string; unsubscribe?: string }) {
  const f = FOOT[o.lang];
  const site = o.site.replace(/\/$/, "");
  return `<!DOCTYPE html>
<html lang="${o.lang}">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <meta name="color-scheme" content="light">
  <meta name="supported-color-schemes" content="light">
  <title>Promofy</title>
  <style>
    @media (max-width:600px) {
      .card { padding:30px 22px !important; border-radius:20px !important; }
      .h1 { font-size:24px !important; line-height:30px !important; }
    }
  </style>
</head>
<body style="margin:0;padding:0;background:${BG};-webkit-text-size-adjust:100%">
  <div style="display:none;max-height:0;overflow:hidden;opacity:0;color:transparent">${esc(o.preheader)}</div>
  <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" bgcolor="${BG}" style="background:${BG}">
    <tr><td align="center" style="padding:32px 16px 40px">
      <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="max-width:560px">
        <tr><td style="padding:0 4px 20px">
          <table role="presentation" cellpadding="0" cellspacing="0" border="0"><tr>
            <td style="padding-right:10px"><img src="${ICON}" width="40" height="40" alt="" style="display:block;border:0;border-radius:11px"></td>
            <td style="font-family:${FONT};font-size:21px;font-weight:700;letter-spacing:-0.4px;color:${INK}"><span style="color:#1F55E0">Promo</span>fy</td>
          </tr></table>
        </td></tr>
        <tr><td class="card" bgcolor="#FFFFFF" style="background:#FFFFFF;border:1px solid ${LINE};border-radius:24px;padding:40px 40px 36px">
          <p style="margin:0 0 10px;font-family:${FONT};font-size:12px;font-weight:600;letter-spacing:1.4px;text-transform:uppercase;color:${BLUE}">${esc(o.eyebrow)}</p>
          <h1 class="h1" style="margin:0;font-family:${FONT};font-size:28px;font-weight:600;line-height:34px;letter-spacing:-0.5px;color:${INK}">${esc(o.title)}</h1>${o.inner}
          <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="margin:30px 0 0"><tr><td style="border-top:1px solid ${LINE};font-size:0;line-height:0">&nbsp;</td></tr></table>
          <p style="margin:18px 0 0;font-family:${FONT};font-size:13px;line-height:20px;color:${MUTED}">${f.help} <a href="mailto:${SUPPORT_EMAIL}" style="color:${BLUE};text-decoration:none">${SUPPORT_EMAIL}</a>. ${f.never}</p>
        </td></tr>
        <tr><td style="padding:24px 8px 0;font-family:${FONT};font-size:12px;line-height:19px;color:${MUTED};text-align:center">
          ${f.tagline}<br>
          <a href="${site}/privacidad" target="_blank" style="color:${MUTED};text-decoration:underline">${f.privacy}</a>
          &nbsp;·&nbsp;
          <a href="${site}/terminos" target="_blank" style="color:${MUTED};text-decoration:underline">${f.terms}</a>${
            o.unsubscribe
              ? `<br><a href="${esc(o.unsubscribe)}" target="_blank" style="color:${MUTED};text-decoration:underline">${f.unsub}</a>`
              : ""
          }
        </td></tr>
      </table>
    </td></tr>
  </table>
</body>
</html>`;
}
