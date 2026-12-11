#!/usr/bin/env node
// Puts the Promofy account emails on the Supabase project and, when an SMTP
// password is given, makes them come from Promofy instead of "Supabase Auth".
//
//   SUPABASE_ACCESS_TOKEN=sbp_...  SMTP_PASS=re_...  node scripts/email/apply.mjs
//   node scripts/email/apply.mjs --dry-run      only show what would change
//
// SUPABASE_ACCESS_TOKEN  personal token: supabase.com/dashboard/account/tokens
// SMTP_PASS              the mail service password; for Resend, an API key
// Optional: SENDER_EMAIL (default no-reply@promofy.youssefelkarmi.tech),
//   SENDER_NAME (Promofy), SMTP_HOST (smtp.resend.com), SMTP_PORT (465),
//   SMTP_USER (resend), SITE_URL (https://dashboardpro.youssefelkarmi.tech)
//
// Templates come from supabase/templates (built by build_templates.py).
// Nothing secret is printed.
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const DRY = process.argv.includes('--dry-run');
const env = (k, d) => (process.env[k] && process.env[k].trim()) || d;

const ref = readFileSync(join(ROOT, 'supabase', 'config.toml'), 'utf8').match(/^id = "(.+)"/m)[1];
const token = env('SUPABASE_ACCESS_TOKEN');
if (!token) {
  console.error('Set SUPABASE_ACCESS_TOKEN (create one at supabase.com/dashboard/account/tokens).');
  process.exit(1);
}
const api = `${env('SUPABASE_API_URL', 'https://api.supabase.com')}/v1/projects/${ref}/config/auth`;
const headers = { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' };

const site = env('SITE_URL', 'https://dashboardpro.youssefelkarmi.tech').replace(/\/$/, '');
const smtpPass = env('SMTP_PASS') || env('RESEND_API_KEY');

const res = await fetch(api, { headers });
if (!res.ok) {
  console.error(`Could not read the auth settings (${res.status}). Check the token and that it can manage project ${ref}.`);
  process.exit(1);
}
const now = await res.json();

const body = {};
const subjects = JSON.parse(readFileSync(join(ROOT, 'supabase', 'templates', 'subjects.json'), 'utf8'));
for (const [name, subject] of Object.entries(subjects)) {
  body[`mailer_subjects_${name}`] = subject;
  body[`mailer_templates_${name}_content`] = readFileSync(join(ROOT, 'supabase', 'templates', `${name}.html`), 'utf8');
}
// The emails say codes and links last 1 hour, and the app expects 6 digits.
body.mailer_otp_exp = 3600;
body.mailer_otp_length = 6;
body.mailer_autoconfirm = false;

// Where the email buttons may send people back to.
body.site_url = site;
const allow = new Set(String(now.uri_allow_list || '').split(',').map((s) => s.trim()).filter(Boolean));
for (const u of [`${site}/**`, 'io.promofy.app://login-callback']) allow.add(u);
body.uri_allow_list = [...allow].join(',');

if (smtpPass) {
  Object.assign(body, {
    smtp_host: env('SMTP_HOST', 'smtp.resend.com'),
    smtp_port: env('SMTP_PORT', '465'),
    smtp_user: env('SMTP_USER', 'resend'),
    smtp_pass: smtpPass,
    smtp_admin_email: env('SENDER_EMAIL', 'no-reply@promofy.youssefelkarmi.tech'),
    smtp_sender_name: env('SENDER_NAME', 'Promofy'),
    smtp_max_frequency: 60,
    // With your own mail service Supabase allows more; the API leaves it at 2 an hour unless set.
    rate_limit_email_sent: Math.max(Number(now.rate_limit_email_sent) || 0, 100),
  });
} else if (!now.smtp_host) {
  console.warn('! No SMTP_PASS given and the project has no mail service of its own yet.');
  console.warn('  Supabase then sends as "Supabase Auth", 2 emails an hour, only to your team.');
}

const shown = Object.fromEntries(
  Object.entries(body).map(([k, v]) => [k, k === 'smtp_pass' ? '(hidden)' : k.endsWith('_content') ? `${v.length} chars` : v]),
);
console.log(`Project ${ref}:`);
for (const [k, v] of Object.entries(shown)) console.log(`  ${k}: ${v}`);
if (DRY) process.exit(0);

async function patch(b) {
  const r = await fetch(api, { method: 'PATCH', headers, body: JSON.stringify(b) });
  return { ok: r.ok, status: r.status, text: r.ok ? '' : await r.text() };
}
let out = await patch(body);
// The API has taken the port both as text and as a number over time.
if (!out.ok && body.smtp_port && /smtp_port/i.test(out.text)) out = await patch({ ...body, smtp_port: Number(body.smtp_port) });
if (!out.ok) {
  console.error(`Supabase refused the change (${out.status}): ${out.text.slice(0, 400)}`);
  process.exit(1);
}
console.log(smtpPass
  ? `Done: emails now come from ${body.smtp_sender_name} <${body.smtp_admin_email}> with the Promofy templates.`
  : 'Done: Promofy templates saved.');
