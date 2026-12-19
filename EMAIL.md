# Promofy emails (Gmail or Zoho Mail SMTP)

## Quick start without Zoho: SMTP2GO

1. Create a free account at smtp2go.com (1,000 emails a month, 200 a day).
2. Sending → Verified Senders → add the domain `promofy.com.mx` and put the
   CNAME records it shows in Cloudflare DNS (or verify one sender address).
3. Sending → API Keys → add a key (permission: send emails).
4. GitHub → Settings → Secrets and variables → Actions → add
   `SMTP2GO_API_KEY` (the key) and `EMAIL_FROM` =
   `Promofy <no-reply@promofy.com.mx>` (a verified sender). The next
   dashboard deploy writes them into the server's `.env` and restarts it.
   (SMTP also works: `SMTP_HOST=mail.smtp2go.com`, `SMTP_USER`, `SMTP_PASS`.)

With SMTP2GO one new promotion emails at most 150 customers
(`EMAIL_PROMO_MAX` changes it).

## Quick start without Zoho: Gmail

Any Gmail account works (best a dedicated one, e.g. a Promofy Gmail):

1. Google Account → Security → turn on **2-Step Verification**.
2. Google Account → Security → **App passwords** → create one named
   "Promofy". Google shows 16 letters: that is `SMTP_PASS`.
3. On the VPS, in the dashboard's `.env` (type the password there, never in a
   chat or a commit):

   ```bash
   SMTP_HOST=smtp.gmail.com
   SMTP_PORT=465
   SMTP_USER=the-gmail-address
   SMTP_PASS=the-16-letter-app-password
   EMAIL_FROM=Promofy <the-gmail-address>
   EMAIL_REPLY_TO=soporte@promofy.com.mx
   ADMIN_EMAIL_LANG=fr
   ```

4. `docker compose up -d --force-recreate`, then steps 3 and 5 below.

   Without touching the VPS: add the repository secrets `SMTP_USER` (the
   Gmail address) and `SMTP_PASS` (the app password) in GitHub → Settings →
   Secrets and variables → Actions. The next dashboard deploy writes them into
   the server's `.env` and restarts it.

Gmail sends about 500 emails a day per account, so with Gmail one new
promotion emails at most 300 customers (`EMAIL_PROMO_MAX` changes it). The
emails show "Promofy" as the sender name and the Gmail address. Moving to
Zoho later only means changing these lines.


Promofy sends these emails by itself, in French for businesses in Morocco and
in Spanish elsewhere, with the same design as the app and the dashboard:

| When | Who gets it |
|---|---|
| New order (pickup or delivery) | The business (items, total, customer, address) and the customer (receipt) |
| Order accepted / ready / on the way / delivered / rejected / cancelled | The customer (and the business if the customer cancels) |
| New appointment request | The business and the customer |
| Appointment confirmed / declined / cancelled | The customer (and the business if the customer cancels) |
| A promotion goes live | Customers in the business's city or reach (at most one offer email a day each, with an unsubscribe link), plus a receipt for the business |
| A business sends its application | Every admin |
| A support message from the app | Every admin |

The account emails (confirm sign-up, reset password…) are sent by Supabase;
step 4 makes them go through Zoho too.

## 1. Zoho Mail

1. Use a Zoho Mail mailbox on the domain, e.g. `no-reply@promofy.com.mx`
   (or `hola@promofy.com.mx`). The domain must be verified in Zoho, with Zoho's
   SPF and DKIM records added in Cloudflare DNS (Zoho Mail → Admin Console →
   Domains shows them), so the emails don't land in spam.
2. If two-factor sign-in is on for that mailbox, create an **app password**:
   Zoho Accounts → Security → App Passwords. Use it below instead of the
   normal password.
3. SMTP server, by account type:
   - Zoho Mail with your own domain (paid plans): `smtppro.zoho.com`
   - Free / personal: `smtp.zoho.com`
   - Account in the EU data centre: `smtppro.zoho.eu` / `smtp.zoho.eu`

   Port `465` (SSL).

## 2. Server (VPS)

Add these lines to the dashboard's `.env` on the VPS (the folder with
`docker-compose.yml`), typing the password there — never in a chat or a commit:

```bash
SMTP_HOST=smtppro.zoho.com
SMTP_PORT=465
SMTP_USER=no-reply@promofy.com.mx
SMTP_PASS=the-zoho-app-password
EMAIL_FROM=Promofy <no-reply@promofy.com.mx>
EMAIL_REPLY_TO=soporte@promofy.com.mx
# Language of the admin alerts: es or fr
ADMIN_EMAIL_LANG=fr
```

`EMAIL_FROM` must be the Zoho mailbox itself or one of its aliases (Zoho
refuses any other sender). Then restart the dashboard so it reads them:

```bash
docker compose up -d --force-recreate
```

## 3. Database

Run `supabase/apply_pending.sql` (migration 022) in Supabase → SQL Editor.
It adds the triggers that tell the dashboard when to send an email.

## 4. Account emails through Zoho (optional, recommended)

Supabase → Authentication → Emails → SMTP Settings → enable custom SMTP:
host, port 465, user and app password as above, sender
`no-reply@promofy.com.mx`, sender name `Promofy`.

## 5. Check it

Admin → Users → **Send test email**: a sample arrives at the admin's own
address. If it fails, the message says why (wrong password, sender not
allowed…).

## How it works

`supabase/migrations/022_email_events.sql` calls
`https://app.promofy.com.mx/api/hooks/email` with `{ table, id }` (pg_net,
asynchronous: an email never slows down or blocks an order). The dashboard
reads the row again with the service role, sends with
`web-dashboard/src/lib/mailer.ts`, and records the event in `email_log`, so
each email goes out once. Templates: `web-dashboard/src/lib/email-kit.ts`
(layout) and `event-emails.ts` (texts).
