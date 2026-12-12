# Publishing Promofy on Google Play

A checklist of everything Google Play asks for, with the answers that match
what the app really does. Copy them into Play Console as you go.

Package name: `com.promofy.app` · Category: **Shopping** (or Lifestyle)

---

## 1. Already done in the app

| Requirement | Where |
|---|---|
| Targets Android 16 (API 36), required for new apps and updates from Aug 31, 2026 | `mobile/android/app/build.gradle` |
| Delete account inside the app | Mi cuenta → Eliminar cuenta (`delete_my_account`) |
| Delete account from the web, without the app | https://promofy.youssefelkarmi.tech/eliminar-cuenta/ |
| Privacy policy (ES/EN) | https://promofy.youssefelkarmi.tech/privacidad/ |
| Terms | https://promofy.youssefelkarmi.tech/terminos/ |
| Support page | https://promofy.youssefelkarmi.tech/soporte/ |
| In-app support (message us, FAQ) | Mi cuenta → Ayuda y soporte · Mi negocio → menú → Ayuda y soporte |
| Report a promotion (Play's user-generated content rule) | Deal card → Ver detalles → Reportar esta promoción |
| Moderation of reports | Web admin panel → Support & reports (pause a promotion in one click) |
| Location only while the app is open, never in the background | No `ACCESS_BACKGROUND_LOCATION` in the manifest |
| No plans sold inside the app | "Tu plan" only shows the current plan. Plans are bought on the website (see §6) |

## 2. Things only you can do first

1. **Developer account.** Pay the one-time US$25 at https://play.google.com/console.
   - **Personal account created after Nov 13, 2023:** before you can publish to
     production, Google requires a **closed test with at least 12 testers who stay
     opted in for 14 days in a row**. Start this early; it is the slowest step.
   - **Organization account:** skips that step, but needs a D-U-N-S number for
     your company.
2. **Email boxes.** Create `soporte@youssefelkarmi.tech` and
   `privacidad@youssefelkarmi.tech` (or forward them to your inbox). The app,
   the website and the store listing all point to them.
3. **Upload key.** Play needs an **App Bundle (.aab)**, signed with a private
   upload key.
   - The keystore committed in `mobile/android/app/` is public (this repo is
     public), so it must not be the Play upload key.
   - Make a new one on your computer: `keytool -genkey -v -keystore upload.jks
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload`. Keep it and its
     password safe and out of the repo.
   - Ask Claude to add a GitHub Actions job that builds a signed `.aab` from
     GitHub secrets. You add the secrets yourself, in the repo's Settings →
     Secrets.
   - Turn on **Play App Signing** when Play Console offers it. Google then keeps
     the real signing key, and a lost upload key can be reset.
4. **Reviewer accounts.** Make two accounts that Google's reviewers can log in
   with, using passwords you choose:
   - a **customer** account, with a city picked;
   - a **business** account with one store and one live promotion.
5. **Database.** Run `supabase/apply_pending.sql` in the Supabase SQL Editor, so
   support messages and reports work in production.

## 3. App content (Play Console → Policy → App content)

**Privacy policy:** `https://promofy.youssefelkarmi.tech/privacidad/`

**App access:** *All or some functionality is restricted.* Add both reviewer
accounts (email + password) with this note:

> Customer: sign in, allow location (or pick a city), open any deal and tap
> «Obtener cupón». Business: sign in, open «Validar código» to scan a coupon QR
> or type its code.

**Ads:** **Yes, my app contains ads.** The deals are the app's content, but
businesses pay for wider reach, so answering "yes" is the safe choice. The app
has no ad network SDK.

**Content rating (IARC questionnaire):** category *All other app types*.
- Violence, sex, bad language, gambling: **No**.
- References to alcohol: **Yes**, because bars post drink deals.
- Users can interact or share content: **Yes**, because businesses publish
  promotions that everyone sees, and there is in-app reporting and moderation.
- Shares the user's location with other users: **No**.
- Digital purchases in the app: **No**.

**Target audience:** **18 and over** only. There are alcohol offers, and this
keeps the app out of the Families program.

**News app:** No · **Government app:** No · **Financial features:** none ·
**Health:** none · **COVID-19 tracing:** No.

**Data safety:**
- Encrypted in transit: **Yes** (HTTPS).
- Users can request deletion: **Yes**, in the app and at the
  `/eliminar-cuenta/` URL above.
- Data shared with third parties: **None**. Supabase and Firebase are service
  providers working for you. When a customer redeems a coupon and the business
  sees "Ana M.", that is user-initiated, which Play's rules exempt.

| Data type | Collected | Optional? | Purpose |
|---|---|---|---|
| Location → **Precise** and Approximate | Yes | Optional: without it the app uses the city the person picks | App functionality, Personalization |
| Personal info → **Name** | Yes | Required | App functionality, Account management |
| Personal info → **Email address** | Yes | Required | Account management, App functionality (support replies) |
| Personal info → **User IDs** | Yes | Required | Account management |
| Personal info → **Phone number** | Yes | Optional | Account management |
| Photos and videos → **Photos** (profile photo, store logo and photos) | Yes | Optional | App functionality |
| App activity → **App interactions** (views, clicks, coupons claimed and redeemed) | Yes | Required | Analytics, App functionality |
| App activity → **Other user-generated content** (support messages, reports, business promotions) | Yes | Optional | App functionality |
| Device or other IDs (push notification token) | Yes | Optional | App functionality (notifications) |

Not collected: financial info, health, messages/contacts, audio, files, calendar,
web browsing, crash logs. The camera only scans QR codes and takes photos the
person chooses. Nothing the camera sees is stored.

**Permissions** (no form needed, but reviewers check them):
- `ACCESS_FINE_LOCATION`: shows deals near you, only while the app is open.
- `CAMERA`: scans coupon QR codes (business) and takes profile or store photos.
- `POST_NOTIFICATIONS`: alerts about new deals nearby. Off until the person allows it.

## 4. Store listing (Spanish, ready to paste)

**App name** (30 max): `Promofy: ofertas cerca de ti`

**Short description** (80 max):
`Ofertas y cupones de negocios cerca de ti. Guárdalos y canjéalos con un QR.`

**Full description:**

```
Promofy te muestra las ofertas de los negocios que tienes cerca: cafeterías, restaurantes, panaderías, pastelerías, súper, spas, salones de belleza, tiendas de ropa, perfumerías, gimnasios, atracciones y mucho más.

CÓMO FUNCIONA
• Elige tu ciudad y lo que te interesa.
• Desliza las tarjetas para ver cada oferta: foto, horario, condiciones y a qué distancia está.
• Toca «Obtener cupón» y muéstralo en caja. El negocio escanea el QR y la promoción se aplica.

TUS CUPONES, SIEMPRE A MANO
• Se guardan en la pestaña Cupones y funcionan sin internet.
• Guárdalos como imagen o PDF.

MAPA DE OFERTAS
• Mira en el mapa qué negocios tienen promociones a tu alrededor y filtra por tipo de negocio.

AVISOS ÚTILES, NO SPAM
• Recibe un aviso cuando hay una oferta nueva cerca de ti, como máximo dos al día. Puedes desactivarlos cuando quieras.
• Promofy usa tu ubicación solo mientras usas la app, nunca en segundo plano.

¿TIENES UN NEGOCIO?
• Publica tus promociones gratis para las personas que están a 2 km.
• Valida los cupones escaneando el QR y ve quién es tu cliente.
• Mide vistas, cupones y canjes en tiempo real.

Ayuda: soporte@youssefelkarmi.tech
Privacidad: https://promofy.youssefelkarmi.tech/privacidad/
```

**Graphics:**
- App icon, 512×512 PNG: `store/icon-512.png`
- Feature graphic, 1024×500: `store/feature-graphic.png`
- Phone screenshots: at least 2 (up to 8), 9:16. Take them on your phone from
  the real app, for example: deal cards, coupon with QR, map, Cupones tab, and
  the business «Validar código» screen. They have to show the real app, so don't
  use the landing page mockups.

**Contact details:** email `soporte@youssefelkarmi.tech`, website
`https://promofy.youssefelkarmi.tech`.

## 5. Release steps

1. Internal testing: upload the `.aab` and install it from the Play link on your
   own phone.
2. Closed testing: add 12+ testers (their Google emails or a Google Group) and
   keep them opted in for 14 days. Fix what they report.
3. Apply for production access. Then roll out production at 20% first, then 100%.

## 6. Payments: why the app doesn't sell plans

Business plans (Zona, Ciudad, Estado) add reach **inside the app**. Google treats
that as a digital service: selling it in the app would need Google Play Billing,
and pointing people from the app to an outside payment page breaks the rules.

So:
- the app shows only the current plan ("Tu plan");
- buying, changing or cancelling happens on the website (`/dashboard/subscription`,
  paid with Stripe);
- keep it that way: no prices, "buy" buttons or "pay on the web" text in the app.

## 7. Apple App Store, when you get there

- Apple Developer Program costs US$99 a year.
- The app offers Google and Facebook sign-in, so Apple also requires an
  equivalent private sign-in option, usually **Sign in with Apple** (guideline 4.8).
- Apple has the same rule about selling digital services in the app (guideline 3.1.1).
