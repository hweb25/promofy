# Promofy en promofy.com.mx

Cómo queda cada sitio:

| Dirección | Qué es | Dónde vive |
|---|---|---|
| `https://promofy.com.mx` | Landing, blog (`/blog`), soporte y páginas legales | GitHub Pages (rama `gh-pages`) |
| `https://www.promofy.com.mx` | Redirige solo a `promofy.com.mx` | GitHub Pages |
| `https://app.promofy.com.mx` | Panel para negocios y súper-admin | VPS (contenedor `promofy-dashboard`) |

Las direcciones viejas siguen funcionando:

- `dashboardpro.youssefelkarmi.tech` sigue abriendo el panel. Lo usan las versiones de la app que ya están instaladas y los correos que ya se enviaron.
- `promofy.youssefelkarmi.tech` redirige con 301 a la misma página en `promofy.com.mx` (paso 5). Google pasa el posicionamiento a la dirección nueva.

## 1. Registros DNS de promofy.com.mx

El dominio está en **Akky**. Los registros se agregan en su servicio de DNS:

1. Entra a **MIS DOMINIOS**. En la fila de `promofy.com.mx`, columna **Servicios**, haz clic en **DNS-C**.
2. Activa **ACTIVAR SERVICIO**. Akky pone sus propios servidores de nombres; la pantalla "DNS 1 … DNS 5" se queda vacía.
3. Con **Agregar registro**, agrega los registros de la tabla. Luego pulsa **GUARDAR** y **ACEPTAR**.

**Con Hostinger** (donde ya está `youssefelkarmi.tech`):

1. En hPanel → **Dominios → Agregar/Conectar dominio** → usar un dominio que ya tengo → `promofy.com.mx`.
2. En Akky, en la pantalla de DNS del dominio, pon los servidores que muestra Hostinger. Son los mismos de tu otro dominio: **DNS 1** `nova.dns-parking.com` y **DNS 2** `cosmos.dns-parking.com`.
3. En Hostinger → `promofy.com.mx` → **Registros DNS**, borra los A y CNAME que trae por defecto en `@` y `www`, y agrega los de la tabla.

**Con Cloudflare** (gratis): agrega el sitio y copia sus 2 servidores de nombres en DNS 1 y DNS 2 de Akky. Crea los mismos registros con la nube **gris** ("DNS only").

Antes, **borra los registros A, AAAA o CNAME que el registrador haya puesto por defecto en `@` y `www`** (página de "parking" o "próximamente"). Si quedan, se mezclan con los de GitHub.

| Tipo | Nombre / Host | Valor | Para qué |
|---|---|---|---|
| A | `@` | `185.199.108.153` | Landing (GitHub Pages) |
| A | `@` | `185.199.109.153` | Landing (GitHub Pages) |
| A | `@` | `185.199.110.153` | Landing (GitHub Pages) |
| A | `@` | `185.199.111.153` | Landing (GitHub Pages) |
| AAAA | `@` | `2606:50c0:8000::153` | Landing por IPv6 |
| AAAA | `@` | `2606:50c0:8001::153` | Landing por IPv6 |
| AAAA | `@` | `2606:50c0:8002::153` | Landing por IPv6 |
| AAAA | `@` | `2606:50c0:8003::153` | Landing por IPv6 |
| CNAME | `www` | `hweb25.github.io` | `www` → redirige a `promofy.com.mx` |
| A | `app` | `187.4.215.92` | Panel en el VPS |

- **TTL:** 3600 está bien. Si tu panel lo permite, usa 300 mientras haces el cambio.
- **`@`** es el dominio sin nada delante. Algunos paneles piden dejar el campo vacío o escribir `promofy.com.mx.`.
- **No agregues AAAA para `app`**, salvo que sepas que tu VPS sirve el sitio por IPv6. Un AAAA que no responde hace fallar el certificado HTTPS.
- **El CNAME de `www`** lleva solo `hweb25.github.io`, sin `/promofy` ni `https://`.

### Registros opcionales (recomendados)

| Tipo | Nombre / Host | Valor | Para qué |
|---|---|---|---|
| TXT | `@` | `google-site-verification=…` | Verificar el dominio en Google Search Console. El valor exacto te lo da Google (sección 4). |
| TXT | `_github-pages-challenge-hweb25` | el código que te da GitHub | Verificar el dominio en GitHub. Así nadie más puede usar `promofy.com.mx` en GitHub Pages. Está en github.com → tu foto → Settings → Pages → *Add a domain*. |

### Correo en el dominio nuevo (solo si lo quieres)

Los correos siguen saliendo desde `@youssefelkarmi.tech`, que ya está verificado en Resend, así que no hace falta tocar nada.

Si quieres enviar desde `no-reply@promofy.com.mx`:

1. En Resend: *Domains → Add domain → `promofy.com.mx`*.
2. Copia los registros que te muestra: un TXT `resend._domainkey`, más un MX y un TXT en `send`. Copia los valores tal cual.
3. Avísame cuando Resend lo marque como *Verified* y cambio el remitente.

Si además quieres *recibir* correo (por ejemplo `soporte@promofy.com.mx`), necesitas los registros MX de tu proveedor de correo (Google Workspace, Zoho, el del registrador…).

## 2. Por qué el blog va en `/blog` y no en `blog.promofy.com.mx`

Google trata un subdominio casi como un sitio aparte. Con el blog en `promofy.com.mx/blog`, la autoridad que ganan los artículos (enlaces, visitas, tiempo en página) suma directo a la landing y a la marca.

Lo mismo con el idioma: el inglés va en `promofy.com.mx/en/`, con etiquetas `hreflang` entre cada página y su versión en el otro idioma. Así Google muestra la versión correcta en México, España o Estados Unidos.

Por eso el único subdominio que hace falta es `app`. El panel es una aplicación privada y no debe competir con la landing en Google: tiene `robots.txt` que bloquea `/auth`, `/dashboard` y `/admin`.

## 3. El cambio, en orden

**Ahora es automático.** Dos workflows revisan cada hora qué ya responde y hacen solo lo que falta:

- `landing.yml` publica la landing en `promofy.com.mx` en cuanto su DNS apunta a GitHub Pages, y activa *Enforce HTTPS* cuando el certificado está listo.
- `domain.yml` entra al VPS por SSH (con los mismos secretos del deploy) y corre `scripts/vps/new-domain.sh`. Primero publica `app.promofy.com.mx` con HTTPS. Luego hace que las páginas de `dashboardpro` redirijan con 301 al dominio nuevo; `/api` sigue igual, por los webhooks y las apps instaladas. Al final redirige `promofy.youssefelkarmi.tech` con 301.

Lo único que te toca:

1. Los registros de la sección 1 en Akky.
2. Cuando `https://promofy.com.mx` abra: en la zona DNS de `youssefelkarmi.tech` (Hostinger), cambia `promofy` de CNAME `hweb25.github.io` a **A `187.4.215.92`**. Hazlo después, no antes, o la landing actual se cae.
3. Los pasos 7 a 10 de la tabla de abajo: Supabase, Stripe, Google Maps y Search Console.

La tabla de abajo es el detalle de cada paso, por si alguno hay que hacerlo a mano. El resumen de cada ejecución está en GitHub → Actions → *Domain switch*.

| # | Quién | Qué |
|---|---|---|
| 1 | Tú | Agregas los registros de la sección 1 y me avisas. |
| 2 | Claude | Compruebo que el DNS ya responde. Luego cambio `web-dashboard/site.config.json` a `promofy.com.mx` / `app.promofy.com.mx`, y también los enlaces de la app móvil, los correos de Supabase y los textos legales. Subo el cambio. |
| 3 | Automático | GitHub publica la landing con el dominio nuevo (archivo `CNAME`). GitHub tarda entre 15 minutos y 1 hora en emitir el certificado HTTPS. |
| 4 | Tú | En github.com/hweb25/promofy → Settings → Pages, activa **Enforce HTTPS** cuando la casilla se habilite. |
| 5 | Tú | Cambias `promofy.youssefelkarmi.tech` (en la zona DNS de `youssefelkarmi.tech`) de CNAME/GitHub a **A → `187.4.215.92`**. Hazlo **después** del paso 3, no antes, o la landing actual se cae. |
| 6 | Tú, en el VPS | Corres el script (sección 3.1). |
| 7 | Tú | Supabase → Authentication → URL Configuration: **Site URL** = `https://app.promofy.com.mx`. En **Redirect URLs** agrega `https://app.promofy.com.mx/**` y deja las de `dashboardpro` hasta que todos actualicen la app. |
| 8 | Tú | Stripe → Developers → Webhooks: **edita** el endpoint que ya tienes y cambia la URL a `https://app.promofy.com.mx/api/stripe/webhook`. Edítalo, no crees uno nuevo: uno nuevo cambia el *signing secret* y tendrías que ponerlo otra vez en el `.env` del VPS. |
| 9 | Tú | Si la llave de Google Maps del panel está restringida por sitio web, agrega `https://app.promofy.com.mx/*` en Google Cloud → Credenciales. |
| 10 | Tú | Search Console (sección 4). |

### 3.1 Script del VPS

Entra al VPS por SSH. Ve a la carpeta del proyecto. Si no la recuerdas:

```bash
cd "$(docker inspect promofy-dashboard --format '{{index .Config.Labels "com.docker.compose.project.working_dir"}}')/.."
git pull
```

Luego corre, en este orden:

```bash
sudo bash scripts/vps/new-domain.sh check        # qué servidor web hay y si el DNS ya apunta bien
sudo bash scripts/vps/new-domain.sh app          # publica app.promofy.com.mx con HTTPS (después del paso 1)
sudo bash scripts/vps/new-domain.sh deploy       # recompila el panel con el dominio nuevo (después del paso 2)
sudo bash scripts/vps/new-domain.sh old-landing  # 301 del dominio viejo de la landing (después del paso 5)
```

- **Servidor web:** el script detecta si el VPS usa nginx o Caddy, escribe la configuración y saca el certificado con Let's Encrypt.
- **Otro panel:** si usas Nginx Proxy Manager, Coolify u otro, te dice exactamente qué poner ahí.
- **Seguridad:** no toca la configuración de `dashboardpro`. Antes de cambiar el `.env` guarda una copia.
- **Repetir:** cada paso se puede repetir sin problema.

## 4. Google Search Console

1. Entra a <https://search.google.com/search-console> → *Agregar propiedad* → **Dominio** → `promofy.com.mx`.
2. Google te da un registro TXT. Agrégalo en el DNS (`@`, tipo TXT) y pulsa *Verificar*. Puede tardar unos minutos.
3. *Sitemaps* → envía `https://promofy.com.mx/sitemap.xml`. Incluye la landing, el blog completo en español e inglés y las páginas legales, con sus imágenes.
4. *Inspección de URLs* → pega `https://promofy.com.mx/` → **Solicitar indexación**. Haz lo mismo con `https://promofy.com.mx/en/` y `https://promofy.com.mx/blog/`.
5. Si ya tenías `promofy.youssefelkarmi.tech` en Search Console, entra a esa propiedad → Configuración → **Cambio de dirección** → elige `promofy.com.mx`. Necesita el paso 5 hecho, para que Google vea el 301.

Bing Webmaster Tools (<https://www.bing.com/webmasters>) puede importar la propiedad desde Search Console con un clic. El índice de Bing también lo usan DuckDuckGo y varios buscadores con IA.

## 5. Comprobar que todo quedó

```bash
curl -sI https://promofy.com.mx/ | head -1                 # 200
curl -sI https://www.promofy.com.mx/ | grep -i location    # → https://promofy.com.mx/
curl -sI https://app.promofy.com.mx/auth | head -1         # 200
curl -sI https://promofy.youssefelkarmi.tech/blog/ | grep -i location   # → https://promofy.com.mx/blog/
curl -sI https://dashboardpro.youssefelkarmi.tech/ | grep -i location   # → /auth (sigue funcionando)
```

## Dónde está cada cosa en el código

- **`web-dashboard/site.config.json`**: los dos dominios, en un solo lugar. Lo leen el build de la landing (`scripts/build-landing.sh`), el panel (`next.config.js`) y `src/lib/site.ts`.
- **El panel en producción:**
  - `/` abre la página de inicio (la landing); el inicio de sesión está en `/auth`. Si llega con `?code=` o un error de Supabase, va a `/auth`.
  - `/blog`, `/en`, `/soporte`, `/privacidad`, `/terminos`, `/eliminar-cuenta` y `/sitemap.xml` redirigen con 301 a la landing, para que no haya contenido duplicado.
