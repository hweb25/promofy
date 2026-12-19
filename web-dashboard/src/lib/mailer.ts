// Sends email from the server. Any SMTP account when SMTP_USER and SMTP_PASS
// are in the server's .env: SMTP2GO (mail.smtp2go.com), Gmail
// (smtp.gmail.com) or Zoho (see
// EMAIL.md). Resend's API as a fallback when only RESEND_API_KEY is set.
// Server-only.
import nodemailer, { type Transporter } from "nodemailer";
import { SUPPORT_EMAIL } from "@/lib/legal";

export type Mail = { subject: string; html: string; text: string };
export type SendResult =
  | { sent: true }
  | { sent: false; reason: "not_configured" | "failed"; error?: string };

let transporter: Transporter | null = null;

function smtp(): Transporter | null {
  if (!process.env.SMTP_USER || !process.env.SMTP_PASS) return null;
  if (!transporter) {
    const port = Number(process.env.SMTP_PORT || 465);
    transporter = nodemailer.createTransport({
      host: process.env.SMTP_HOST || "smtp.zoho.com",
      port,
      secure: port === 465,
      auth: { user: process.env.SMTP_USER, pass: process.env.SMTP_PASS },
      pool: true,
      maxConnections: 3,
      // Gmail and Zoho allow a few messages per second; stay well under it.
      rateDelta: 1000,
      rateLimit: isGmail() ? 2 : 5,
    });
  }
  return transporter;
}

export function isGmail(): boolean {
  return /gmail|googlemail/i.test(process.env.SMTP_HOST || "");
}

/**
 * The sender: EMAIL_FROM, else the SMTP account itself. Gmail and Zoho only
 * send as the account, so with Gmail the name is kept and the address is
 * always the account's.
 */
function sender(): string {
  const user = process.env.SMTP_USER;
  if (user && isGmail()) {
    const name = (process.env.EMAIL_FROM || "").match(/^\s*"?([^"<]+?)"?\s*</)?.[1] || "Promofy";
    return `${name} <${user}>`;
  }
  return process.env.EMAIL_FROM || (user ? `Promofy <${user}>` : "Promofy <no-reply@promofy.com.mx>");
}

/**
 * The most promo emails one new promotion may send. Gmail allows about 500
 * a day per account, so the default stays under it there.
 */
export function promoEmailCap(): number {
  const n = Number(process.env.EMAIL_PROMO_MAX);
  if (Number.isFinite(n) && n > 0) return Math.floor(n);
  // SMTP2GO's free plan: 1,000 emails a month, 200 a day.
  if (/smtp2go/i.test(process.env.SMTP_HOST || "")) return 150;
  return isGmail() ? 300 : 5000;
}

export function emailConfigured(): boolean {
  return !!(process.env.SMTP_USER && process.env.SMTP_PASS) || !!process.env.RESEND_API_KEY;
}

export async function sendMail(to: string, mail: Mail, opts: { headers?: Record<string, string> } = {}): Promise<SendResult> {
  const replyTo = process.env.EMAIL_REPLY_TO || SUPPORT_EMAIL;
  const t = smtp();
  if (t) {
    try {
      await t.sendMail({ from: sender(), to, replyTo, subject: mail.subject, html: mail.html, text: mail.text, headers: opts.headers });
      return { sent: true };
    } catch (e) {
      return { sent: false, reason: "failed", error: e instanceof Error ? e.message : String(e) };
    }
  }
  const key = process.env.RESEND_API_KEY;
  if (!key) return { sent: false, reason: "not_configured" };
  try {
    const res = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: { Authorization: `Bearer ${key}`, "Content-Type": "application/json" },
      body: JSON.stringify({ from: sender(), to: [to], reply_to: replyTo, subject: mail.subject, html: mail.html, text: mail.text, headers: opts.headers }),
    });
    if (!res.ok) return { sent: false, reason: "failed", error: `${res.status} ${(await res.text()).slice(0, 300)}` };
    return { sent: true };
  } catch (e) {
    return { sent: false, reason: "failed", error: e instanceof Error ? e.message : String(e) };
  }
}
