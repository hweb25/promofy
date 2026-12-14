# Promofy en promofy.com.mx

Promofy usa solo `promofy.com.mx`:

| Dirección | Qué es | Dónde vive |
|---|---|---|
| `https://promofy.com.mx` | Landing, blog (`/blog`), soporte y páginas legales | GitHub Pages (rama `gh-pages`) |
| `https://www.promofy.com.mx` | Redirige solo a `promofy.com.mx` | GitHub Pages |
| `https://app.promofy.com.mx` | Panel para negocios y súper-admin | VPS (contenedor `promofy-dashboard`) |
| `soporte@promofy.com.mx` | Correo de soporte (app, panel, Google Play) | Tu proveedor de correo |
| `privacidad@promofy.com.mx` | Correo para temas de privacidad | Tu proveedor de correo |
| `no-reply@promofy.com.mx` | Remitente de los correos automáticos | Resend |

## El dominio .tech se retira

La app, el panel, la landing, los correos y los textos legales ya no mencionan `youssefelkarmi.tech`.

Mientras `promofy.com.mx` no responde, nada se cae: la landing sigue publicada donde está ahora y el panel sigue enlazando a ella. En cuanto el DNS nuevo responde, todo pasa a `promofy.com.mx` solo (sección 3).

Hasta que borres el `.tech`, sus direcciones redirigen con 301 a la misma página en `promofy.com.mx`. Así funcionan los enlaces viejos de Google, de los correos ya enviados y de las apps instaladas antes del cambio.

**Bórralo solo cuando funcione todo lo de la sección 6.** Si lo borras antes, fallan el inicio de sesión desde los correos y el envío de correos.

## 1. Registros DNS en Cloudflare

`promofy.com.mx` usa los servidores de nombres de Cloudflare (`koa.ns.cloudflare.com` y `alla.ns.cloudflare.com`, puestos en Akky). Los registros se agregan en Cloudflare → `promofy.com.mx` → **DNS → Records → Add record**.

**Todos con la nube gris ("DNS only"), no naranja.** Con la nube naranja, GitHub no ve sus propias IPs y no emite el certificado de la landing, y la automatización no detecta que el DNS ya apunta bien.

**Si se quedan en naranja también funciona**, a través de Cloudflare (SSL/TLS en modo *Full*): la landing se publica en cuanto GitHub responde por el dominio, y el panel responde por Cloudflare. El HTTPS lo pone Cloudflare y GitHub no emite su propio certificado, así que *Enforce HTTPS* de GitHub queda apagado. Con la nube gris todo es más simple.

**O automático:** el workflow `cloudflare-dns.yml` (`scripts/cloudflare/dns.mjs`) deja estos registros tal cual con la API de Cloudflare. Solo toca los A, AAAA y CNAME de `@`, `www` y `app`; los MX y TXT no. Necesita el secreto de GitHub `CLOUDFLARE_API_TOKEN`: Cloudflare → My Profile → API Tokens → Create Token → plantilla *Edit zone DNS* → *Specific zone* `promofy.com.mx`.

| Tipo | Nombre / Host | Valor | Para qué |
|---|---|---|---|
| A | `@` | `185.199.108.153` | Landing (GitHub Pages) |
| A | `@` | `185.199.109.153` | Landing (GitHub Pages) |
| A | `@` | `185.199.110.153` | Landing (GitHub Pages) |
| A | `@` | `185.199.111.153` | Landing (GitHub Pages) |
| CNAME | `www` | `hweb25.github.io` | `www` → redirige a `promofy.com.mx` |
| A | `app` | `187.4.215.92` | Panel en el VPS |

- **TTL:** *Auto*.
- **`@`** es el dominio sin nada delante.
- **No agregues AAAA para `app`**, salvo que tu VPS sirva el sitio por IPv6. Un AAAA que no responde hace fallar el certificado HTTPS.
- **El CNAME de `www`** lleva solo `hweb25.github.io`, sin `/promofy` ni `https://`.
- **Opcional, IPv6 de la landing:** AAAA en `@` con `2606:50c0:8000::153`, `2606:50c0:8001::153`, `2606:50c0:8002::153` y `2606:50c0:8003::153`.

**Comprobar:** <https://dnschecker.org> con `promofy.com.mx` debe mostrar las IPs `185.199.x.153`. Si muestra IPs de Cloudflare (`104.x` o `172.x`), el registro tiene la nube naranja.

### Registros opcionales (recomendados)

| Tipo | Nombre / Host | Valor | Para qué |
|---|---|---|---|
| TXT | `@` | `google-site-verification=…` | Verificar el dominio en Google Search Console. El valor te lo da Google (sección 4). |
| TXT | `_github-pages-challenge-hweb25` | el código que te da GitHub | Verificar el dominio en GitHub, para que nadie más pueda usarlo en GitHub Pages. Está en github.com → tu foto → Settings → Pages → *Add a domain*. |

## 2. Correo en promofy.com.mx

### Enviar (Resend)

Los correos de la app (confirmar cuenta, recuperar contraseña) y los del panel (solicitudes de negocios) salen desde `no-reply@promofy.com.mx`.

1. Resend → *Domains → Add domain* → `promofy.com.mx`.
2. En Cloudflare agrega los registros que muestra Resend: un TXT `resend._domainkey`, y un MX y un TXT en `send`. Copia los valores tal cual. Pulsa *Verify*.
3. Cuando Resend lo marque **Verified**, en Supabase → Authentication → Emails → **SMTP Settings**, cambia *Sender email* a `no-reply@promofy.com.mx`. Nombre: `Promofy`.

El panel ya usa `no-reply@promofy.com.mx` en cuanto `promofy.com.mx` responde (`EMAIL_FROM` en el `.env` del VPS).

### Recibir

`soporte@` y `privacidad@promofy.com.mx` aparecen en la app, en el panel, en las páginas legales y en Google Play. Tienen que existir:

- **Cloudflare → Email → Email Routing** (gratis): crea `soporte` y `privacidad` y que se reenvíen a tu correo personal. Cloudflare agrega solo sus registros MX y TXT. Para contestar desde esas direcciones necesitas un buzón de verdad (Hostinger Correo, Zoho, Google Workspace).

Los MX de recibir van en `@`; los de Resend van en `send`. No chocan.

## 3. El cambio es automático

Dos workflows revisan cada hora qué ya responde y hacen solo lo que falta. El resumen de cada ejecución está en GitHub → Actions → *Domain switch* y *Publish landing page*.

- **`landing.yml`**: publica la landing en `promofy.com.mx` en cuanto su DNS apunta a GitHub Pages, con los botones de iniciar sesión hacia `app.promofy.com.mx` en cuanto responde. Activa *Enforce HTTPS* cuando GitHub emite el certificado (de 15 minutos a 1 hora). Antes de eso deja la landing donde está publicada.
- **`domain.yml`**: entra al VPS por SSH (con los secretos del deploy) y corre `scripts/vps/new-domain.sh`:
  1. Publica `app.promofy.com.mx` con HTTPS.
  2. Cambia el `.env` del panel (`SITE_URL`, `LANDING_URL`, `EMAIL_FROM`) y lo recompila.
  3. Hace que las páginas del panel viejo redirijan con 301 a `app.promofy.com.mx`. `/api` sigue igual, por los webhooks y las apps instaladas.
  4. Redirige la landing vieja con 301. Para eso, en la zona DNS de `youssefelkarmi.tech` (Hostinger), cambia `promofy` de CNAME `hweb25.github.io` a **A `187.4.215.92`**. Hazlo **después** de que `https://promofy.com.mx` abra, no antes.
- **`deploy-dashboard.yml`**: en cada cambio del panel, recompila con los enlaces hacia la landing que está publicada en ese momento.

### Si hay que hacerlo a mano

Entra al VPS por SSH y ve a la carpeta del proyecto:

```bash
cd "$(docker inspect promofy-dashboard --format '{{index .Config.Labels "com.docker.compose.project.working_dir"}}')/.."
git pull
sudo bash scripts/vps/new-domain.sh check                        # qué servidor web hay y si el DNS ya apunta bien
sudo bash scripts/vps/new-domain.sh app                          # app.promofy.com.mx con HTTPS
sudo LANDING_LIVE=1 bash scripts/vps/new-domain.sh deploy        # .env al dominio nuevo + recompilar
sudo bash scripts/vps/new-domain.sh old-landing                  # 301 de la landing vieja
```

El script detecta nginx o Caddy y saca el certificado con Let's Encrypt. Si usas otro panel (Nginx Proxy Manager, Coolify…), te dice qué poner ahí. Antes de cambiar el `.env` guarda una copia, y cada paso se puede repetir.

## 4. Google Search Console

1. <https://search.google.com/search-console> → *Agregar propiedad* → **Dominio** → `promofy.com.mx`.
2. Google te da un registro TXT. Agrégalo en Cloudflare (`@`, tipo TXT) y pulsa *Verificar*.
3. *Sitemaps* → envía `https://promofy.com.mx/sitemap.xml` (landing, blog en español e inglés y páginas legales).
4. *Inspección de URLs* → `https://promofy.com.mx/` → **Solicitar indexación**. Lo mismo con `/en/` y `/blog/`.
5. Si tenías la propiedad del dominio viejo, entra a ella → Configuración → **Cambio de dirección** → `promofy.com.mx`. Necesita el 301 de la landing vieja (sección 3, punto 4). Hazlo antes de borrar el `.tech`.

Bing Webmaster Tools (<https://www.bing.com/webmasters>) importa la propiedad desde Search Console con un clic.

## 5. Por qué el blog va en `/blog`

Google trata un subdominio casi como un sitio aparte. Con el blog en `promofy.com.mx/blog`, lo que ganan los artículos suma directo a la landing. El inglés va en `promofy.com.mx/en/`, con `hreflang` entre cada página y su versión en el otro idioma.

El único subdominio es `app`: el panel es privado y no compite en Google (`robots.txt` bloquea `/auth`, `/dashboard` y `/admin`).

## 6. Antes de borrar el .tech

| ✓ | Qué | Dónde |
|---|---|---|
| ☐ | `https://promofy.com.mx` y `https://app.promofy.com.mx/auth` abren con candado | Navegador |
| ☐ | **Site URL** = `https://app.promofy.com.mx`; en **Redirect URLs** está `https://app.promofy.com.mx/**` | Supabase → Authentication → URL Configuration |
| ☐ | `promofy.com.mx` **Verified** y remitente `no-reply@promofy.com.mx` | Resend y Supabase → SMTP Settings (sección 2) |
| ☐ | `soporte@` y `privacidad@promofy.com.mx` reciben correo | Mándales un correo de prueba |
| ☐ | Webhook con URL `https://app.promofy.com.mx/api/stripe/webhook`. **Edita** el que ya tienes: uno nuevo cambia el *signing secret* | Stripe → Developers → Webhooks |
| ☐ | Si la llave de Google Maps está restringida por sitio, agrega `https://app.promofy.com.mx/*` | Google Cloud → Credenciales |
| ☐ | Cambio de dirección hecho | Search Console (sección 4) |
| ☐ | Los usuarios ya tienen la app nueva. Las versiones de antes abren el panel viejo para confirmar el correo y recuperar la contraseña | Google Play / APK |

Después de borrarlo, en Supabase quita de **Redirect URLs** las direcciones del `.tech`.

```bash
curl -sI https://promofy.com.mx/ | head -1                 # 200
curl -sI https://www.promofy.com.mx/ | grep -i location    # → https://promofy.com.mx/
curl -sI https://app.promofy.com.mx/auth | head -1         # 200
curl -sI https://app.promofy.com.mx/ | grep -i location    # → https://promofy.com.mx/
```

## Dónde está cada cosa en el código

- **`web-dashboard/site.config.json`**: los dos dominios, en un solo lugar. Lo leen el build de la landing (`scripts/build-landing.sh`), el panel (`next.config.js`) y `src/lib/site.ts`.
- **App móvil:** `mobile/lib/config/app_config.dart` (enlaces al panel), `mobile/lib/services/support_service.dart` (correo de soporte), `mobile/lib/widgets/account_actions.dart` (páginas legales).
- **Correos:** `web-dashboard/src/lib/legal.ts` (soporte y privacidad), `supabase/templates/` (correos de la cuenta, generados con `scripts/email/build_templates.py`).
- **El panel en producción:**
  - `/` abre la página de inicio (la landing); el inicio de sesión está en `/auth`. Si llega con `?code=` o un error de Supabase, va a `/auth`.
  - `/blog`, `/en`, `/soporte`, `/privacidad`, `/terminos`, `/eliminar-cuenta` y `/sitemap.xml` redirigen con 301 a la landing, para que no haya contenido duplicado.
