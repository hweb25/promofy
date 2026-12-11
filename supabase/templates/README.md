# Promofy account emails

The emails Supabase Auth sends for Promofy, in Spanish and in the Promofy style:

| File | When it is sent | Subject |
| --- | --- | --- |
| `confirmation.html` | sign-up | Confirma tu cuenta de Promofy |
| `recovery.html` | "forgot password" | Restablece tu contraseña de Promofy |
| `magic_link.html` | sign-in link | Tu enlace para entrar en Promofy |
| `email_change.html` | changing the account email | Confirma tu nuevo correo en Promofy |
| `invite.html` | invitation from the Supabase dashboard | Te invitaron a Promofy |
| `reauthentication.html` | code before a sensitive change | Tu código de verificación de Promofy |

The sign-up email has a button and a 6-digit code. In the app, people type the
code in the "Confirma tu correo" sheet and are signed in straight away. The
button opens `/auth/confirmado` on the dashboard, which says the email is
confirmed (or that the link expired, with a way to get a new one).

To change the wording or the look, edit `scripts/email/build_templates.py` and
run it; do not edit the HTML files by hand.

## Making them live (once)

Supabase's own mailer always sends as "Supabase Auth", only 2 emails an hour,
and only to members of your Supabase team. Real customers need a mail service
of your own. Resend is free up to 3,000 emails a month:

1. **Resend** (resend.com):
   - Domains → Add domain → `promofy.youssefelkarmi.tech`.
   - Add the DNS records Resend shows at your domain provider. They are a TXT
     record on `resend._domainkey.promofy`, plus an MX record and a TXT record
     on `send.promofy`. Then press Verify.
   - API Keys → Create API key with "Sending access", and copy it.
   - Leave click tracking off: it rewrites links and breaks them.
2. **Supabase token**: supabase.com/dashboard/account/tokens → Generate new token.
3. Put them in place, either way:
   - **GitHub**: Settings → Secrets and variables → Actions → add
     `SUPABASE_ACCESS_TOKEN` and `RESEND_API_KEY`. Then go to Actions →
     "Account emails" → Run workflow. From then on, it runs again whenever
     the templates change.
   - **Terminal**:
     `SUPABASE_ACCESS_TOKEN=… SMTP_PASS=… node scripts/email/apply.mjs`.
     Add `--dry-run` first to see what it would change.

The script sets:

- **Sender**: "Promofy <no-reply@promofy.youssefelkarmi.tech>". Change it with
  `SENDER_EMAIL` or `SENDER_NAME`.
- **Mail server**: Resend's SMTP server, with a limit of 100 emails an hour.
- **Content**: the six templates and their subjects.
- **Codes**: 6 digits, valid for 1 hour.
- **Links**: the Site URL becomes `https://dashboardpro.youssefelkarmi.tech`, and
  `https://dashboardpro.youssefelkarmi.tech/**` is added to the allowed
  redirect URLs. Redirect URLs already there are kept.

**By hand instead**, in the Supabase dashboard:

- **Authentication → Emails → SMTP Settings**: host `smtp.resend.com`, port
  465, user `resend`, password = the Resend API key, sender email and name as
  above.
- **Authentication → Emails → Templates**: paste each file and its subject.
- **Authentication → URL Configuration**: set the Site URL and add the
  redirect URL above.

Then sign up in the app with a real address to check.
