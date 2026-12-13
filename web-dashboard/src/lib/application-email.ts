// Emails a business gets when its application is reviewed (Admin →
// Applications). Same look as the account emails in supabase/templates.
// Server-only: used by /api/admin/applications.

import { SUPPORT_EMAIL } from "@/lib/legal";

export type ReviewDecision = "approved" | "changes" | "rejected";

export interface ReviewEmailData {
  status: ReviewDecision;
  businessName: string;
  ownerName?: string | null;
  ownerEmail: string;
  note?: string | null;
  site: string;
}

const INK = "#111215";
const TEXT = "#4B5160";
const MUTED = "#8A90A0";
const LINE = "#E8EAF0";
const BG = "#F3F5F9";
const BLUE = "#2F6BFF";
const BLUE_DEEP = "#1A45B5";
const BLUE_TINT = "#EEF4FF";
const FONT = "'Plus Jakarta Sans',-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif";
const ICON = "https://raw.githubusercontent.com/hweb25/promofy/main/supabase/templates/assets/promofy-icon-96.png";

const esc = (s: string) =>
  s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;").replace(/'/g, "&#39;");
const para = (html: string, top = 16) =>
  `<p style="margin:${top}px 0 0;font-family:${FONT};font-size:15px;line-height:24px;color:${TEXT}">${html}</p>`;

function button(label: string, url: string) {
  return `
          <table role="presentation" cellpadding="0" cellspacing="0" border="0" style="margin:28px 0 0">
            <tr><td align="center" bgcolor="${INK}" style="border-radius:14px">
              <a href="${esc(url)}" target="_blank" style="display:inline-block;padding:16px 30px;font-family:${FONT};font-size:15px;font-weight:600;line-height:20px;color:#FFFFFF;text-decoration:none;border-radius:14px">${esc(label)}</a>
            </td></tr>
          </table>`;
}

function steps(title: string, items: string[]) {
  const rows = items
    .map(
      (t, i) => `
              <tr>
                <td valign="top" style="padding:8px 12px 0 0;width:26px">
                  <div style="width:24px;height:24px;border-radius:12px;background:${INK};color:#FFFFFF;font-family:${FONT};font-size:12px;font-weight:700;line-height:24px;text-align:center">${i + 1}</div>
                </td>
                <td valign="top" style="padding:8px 0 0;font-family:${FONT};font-size:14px;line-height:22px;color:${TEXT}">${t}</td>
              </tr>`,
    )
    .join("");
  return `
          <p style="margin:30px 0 4px;font-family:${FONT};font-size:16px;font-weight:700;line-height:22px;color:${INK}">${esc(title)}</p>
          <table role="presentation" cellpadding="0" cellspacing="0" border="0" width="100%">${rows}
          </table>`;
}

function noteBox(title: string, note: string) {
  return `
          <table role="presentation" cellpadding="0" cellspacing="0" border="0" width="100%" style="margin:24px 0 0">
            <tr><td bgcolor="${BLUE_TINT}" style="border-radius:14px;padding:16px 18px;border-left:3px solid ${BLUE}">
              <p style="margin:0 0 6px;font-family:${FONT};font-size:12px;font-weight:700;letter-spacing:1px;text-transform:uppercase;color:${BLUE_DEEP}">${esc(title)}</p>
              <p style="margin:0;font-family:${FONT};font-size:14px;line-height:22px;color:${INK};white-space:pre-line">${esc(note)}</p>
            </td></tr>
          </table>`;
}

function page(preheader: string, eyebrow: string, title: string, inner: string, site: string) {
  return `<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <meta name="color-scheme" content="light">
  <title>Promofy</title>
  <style>
    @media (max-width:600px) {
      .card { padding:32px 24px !important; border-radius:20px !important; }
      .h1 { font-size:24px !important; line-height:30px !important; }
    }
  </style>
</head>
<body style="margin:0;padding:0;background:${BG};-webkit-text-size-adjust:100%">
  <div style="display:none;max-height:0;overflow:hidden;opacity:0;color:transparent">${esc(preheader)}</div>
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
          <p style="margin:0 0 10px;font-family:${FONT};font-size:12px;font-weight:600;letter-spacing:1.4px;text-transform:uppercase;color:${BLUE}">${esc(eyebrow)}</p>
          <h1 class="h1" style="margin:0;font-family:${FONT};font-size:28px;font-weight:600;line-height:34px;letter-spacing:-0.5px;color:${INK}">${esc(title)}</h1>${inner}
          <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="margin:30px 0 0"><tr><td style="border-top:1px solid ${LINE};font-size:0;line-height:0">&nbsp;</td></tr></table>
          <p style="margin:18px 0 0;font-family:${FONT};font-size:13px;line-height:20px;color:${MUTED}">¿Dudas? Escríbenos a <a href="mailto:${SUPPORT_EMAIL}" style="color:${BLUE};text-decoration:none">${SUPPORT_EMAIL}</a>. Promofy nunca te pedirá tu contraseña.</p>
        </td></tr>
        <tr><td style="padding:24px 8px 0;font-family:${FONT};font-size:12px;line-height:19px;color:${MUTED};text-align:center">
          Promofy para negocios<br>
          <a href="${site}/privacidad" target="_blank" style="color:${MUTED};text-decoration:underline">Privacidad</a>
          &nbsp;·&nbsp;
          <a href="${site}/terminos" target="_blank" style="color:${MUTED};text-decoration:underline">Términos</a>
        </td></tr>
      </table>
    </td></tr>
  </table>
</body>
</html>`;
}

/** Subject, HTML and plain text for the email about a reviewed application. */
export function reviewEmail(d: ReviewEmailData): { subject: string; html: string; text: string } {
  const site = d.site.replace(/\/$/, "");
  const siteShort = site.replace(/^https?:\/\//, "");
  const link = `${site}/dashboard/solicitud`;
  const hello = d.ownerName ? `Hola, ${d.ownerName.split(" ")[0]}:` : "Hola:";
  const biz = d.businessName;

  if (d.status === "approved") {
    const subject = `¡${biz} ya está aprobado en Promofy!`;
    const login = [
      `Entra a <a href="${site}/auth" style="color:${BLUE};text-decoration:none;font-weight:600">${siteShort}</a> en tu computadora, o abre la app Promofy en tu celular.`,
      `Usa tu correo <strong style="color:${INK}">${esc(d.ownerEmail)}</strong> y la contraseña que elegiste al registrarte. ¿No la recuerdas? Toca «¿Olvidaste tu contraseña?».`,
      `En <strong style="color:${INK}">Solicitud</strong>, descarga tu guía y contrato en PDF, escribe tu nombre completo y acepta el contrato. En ese momento tu negocio aparece en la app.`,
    ];
    const qr = [
      "El cliente te enseña su cupón en la app Promofy: un código QR y, debajo, su código.",
      `En la app, toca <strong style="color:${INK}">Escanear</strong> y apunta al QR. En la computadora, entra a <strong style="color:${INK}">Validar código</strong> y escríbelo.`,
      "Revisa que el nombre y la foto coincidan. En cupones de cumpleaños puedes pedir una identificación.",
      `Cuando veas <strong style="color:${INK}">«Promoción aplicada»</strong>, aplica la oferta. Cada cupón sirve una sola vez.`,
    ];
    const inner =
      para(`${esc(hello)} revisamos tu solicitud y <strong style="color:${INK}">${esc(biz)}</strong> ya está aprobado. Solo te falta un paso: aceptar el contrato de servicio para que tu negocio aparezca en la app y puedas publicar tus promociones.`) +
      button("Aceptar contrato y activar", link) +
      steps("Cómo entrar", login) +
      steps("Cómo validar un cupón (QR)", qr) +
      para(`Todo esto, con más detalle y el contrato completo, está en tu guía en PDF: descárgala en <a href="${link}" style="color:${BLUE};text-decoration:none;font-weight:600">${siteShort}/dashboard/solicitud</a>.`, 26);
    const text = [
      hello,
      "",
      `Revisamos tu solicitud y ${biz} ya está aprobado. Solo falta aceptar el contrato para que aparezca en la app:`,
      link,
      "",
      "CÓMO ENTRAR",
      `1. Entra a ${site}/auth o abre la app Promofy.`,
      `2. Usa tu correo ${d.ownerEmail} y tu contraseña (¿no la recuerdas? toca «¿Olvidaste tu contraseña?»).`,
      "3. En Solicitud, descarga tu guía y contrato en PDF, escribe tu nombre completo y acepta.",
      "",
      "CÓMO VALIDAR UN CUPÓN (QR)",
      "1. El cliente te enseña su cupón en la app: un QR y su código.",
      "2. En la app toca Escanear y apunta al QR; en la computadora entra a Validar código y escríbelo.",
      "3. Revisa que el nombre y la foto coincidan (en cupones de cumpleaños puedes pedir identificación).",
      "4. Cuando veas «Promoción aplicada», aplica la oferta. Cada cupón sirve una sola vez.",
      "",
      `¿Dudas? ${SUPPORT_EMAIL}`,
    ].join("\n");
    return { subject, html: page(`${biz} ya está aprobado. Acepta el contrato y empieza a publicar.`, "Solicitud aprobada", "¡Tu negocio está aprobado!", inner, site), text };
  }

  if (d.status === "changes") {
    const subject = `Tu solicitud de ${biz} necesita un cambio`;
    const inner =
      para(`${esc(hello)} revisamos la solicitud de <strong style="color:${INK}">${esc(biz)}</strong> y nos falta algo para aprobarla:`) +
      noteBox("Qué necesitamos", d.note ?? "") +
      para("Entra a tu panel, corrige lo que te pedimos y vuelve a enviar la solicitud. La revisamos en cuanto llegue.", 22) +
      button("Corregir mi solicitud", link);
    const text = [hello, "", `Revisamos la solicitud de ${biz} y nos falta algo para aprobarla:`, "", d.note ?? "", "", "Corrígelo y vuelve a enviarla aquí:", link, "", `¿Dudas? ${SUPPORT_EMAIL}`].join("\n");
    return { subject, html: page("Nos falta algo para aprobar tu solicitud.", "Solicitud", "Necesitamos un cambio", inner, site), text };
  }

  const subject = `Tu solicitud de ${biz} en Promofy`;
  const inner =
    para(`${esc(hello)} gracias por tu interés en Promofy. Revisamos la solicitud de <strong style="color:${INK}">${esc(biz)}</strong> y por ahora no podemos aprobarla.`) +
    noteBox("Motivo", d.note ?? "") +
    para(`Si crees que es un error o tu situación cambia, escríbenos a <a href="mailto:${SUPPORT_EMAIL}" style="color:${BLUE};text-decoration:none">${SUPPORT_EMAIL}</a> y lo revisamos de nuevo.`, 22);
  const text = [hello, "", `Revisamos la solicitud de ${biz} y por ahora no podemos aprobarla.`, "", `Motivo: ${d.note ?? ""}`, "", `Si crees que es un error, escríbenos a ${SUPPORT_EMAIL}.`].join("\n");
  return { subject, html: page("Sobre tu solicitud en Promofy.", "Solicitud", "Tu solicitud no fue aprobada", inner, site), text };
}

/** Sends with Resend's API when RESEND_API_KEY is set. */
export async function sendEmail(to: string, mail: { subject: string; html: string; text: string }) {
  const key = process.env.RESEND_API_KEY;
  if (!key) return { sent: false as const, reason: "not_configured" as const };
  const from = process.env.EMAIL_FROM || "Promofy <no-reply@promofy.youssefelkarmi.tech>";
  const replyTo = process.env.EMAIL_REPLY_TO || SUPPORT_EMAIL;
  try {
    const res = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: { Authorization: `Bearer ${key}`, "Content-Type": "application/json" },
      body: JSON.stringify({ from, to: [to], reply_to: replyTo, subject: mail.subject, html: mail.html, text: mail.text }),
    });
    if (!res.ok) {
      const body = await res.text();
      return { sent: false as const, reason: "failed" as const, error: `${res.status} ${body.slice(0, 300)}` };
    }
    return { sent: true as const };
  } catch (e) {
    return { sent: false as const, reason: "failed" as const, error: e instanceof Error ? e.message : String(e) };
  }
}
