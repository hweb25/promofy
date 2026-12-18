#!/usr/bin/env bash
# Builds the public site (landing /, /en/, blog, legal pages) as a static
# site in landing-out/, ready for GitHub Pages at $LANDING_DOMAIN.
# Sign-in / sign-up buttons point to the dashboard at $DASHBOARD_URL.
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=$PWD
# Both addresses come from web-dashboard/site.config.json (see DOMINIO.md);
# LANDING_DOMAIN / DASHBOARD_URL override them for a one-off build.
CFG_LANDING=$(node -p 'new URL(require("./web-dashboard/site.config.json").landing).host')
CFG_APP=$(node -p 'require("./web-dashboard/site.config.json").app.replace(/\/$/, "")')
DOMAIN=${LANDING_DOMAIN:-$CFG_LANDING}
APP=${DASHBOARD_URL:-$CFG_APP}

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
tar -C web-dashboard --exclude=node_modules --exclude=.next --exclude=out -cf - . | tar -xf - -C "$W"
# Only the landing page: the dashboard, sign-in and API stay on $APP.
rm -rf "$W/src/app/api" "$W/src/app/auth" "$W/src/app/dashboard" "$W/src/app/admin"
# Sign-in / sign-up links use NEXT_PUBLIC_DASHBOARD_URL (set below).
cat > "$W/next.config.js" <<'CFG'
// No experimental.inlineCss: 50 KB of CSS in <head> pushes the og: tags past
// what link-preview bots (WhatsApp, LinkedIn) read, and a shared stylesheet is
// cached across pages anyway.
module.exports = { output: "export", trailingSlash: true, images: { unoptimized: true } };
CFG

if [ -d web-dashboard/node_modules ]; then
  ln -s "$ROOT/web-dashboard/node_modules" "$W/node_modules"
else
  (cd "$W" && if [ -f package-lock.json ]; then npm ci --no-audit --no-fund; else npm install --no-audit --no-fund; fi)
fi

# Public values (the same ones the mobile app ships with).
export NEXT_PUBLIC_SUPABASE_URL=https://dgaspeqiaazcqaatjedr.supabase.co
# (the formatter may put the key on the line after its name, so join lines first)
export NEXT_PUBLIC_SUPABASE_ANON_KEY=$(tr -d '\n' < mobile/lib/config/app_config.dart | sed -n "s/.*supabaseAnonKey = *'\([^']*\)'.*/\1/p")
if [ -z "$NEXT_PUBLIC_SUPABASE_ANON_KEY" ]; then echo "✗ supabaseAnonKey not found in app_config.dart" >&2; exit 1; fi
# Blog canonical URLs and sitemap use the landing domain; sign-up links go to the dashboard.
export NEXT_PUBLIC_SITE_URL="https://$DOMAIN"
export NEXT_PUBLIC_DASHBOARD_URL="$APP"
export NEXT_TELEMETRY_DISABLED=1
(cd "$W" && npx next build)

rm -rf landing-out
cp -r "$W/out" landing-out
# The root layout renders <html lang="es">; the English blog lives under /en/.
find landing-out/en -name '*.html' -exec sed -i 's/<html lang="es"/<html lang="en"/' {} +
# The French and Arabic landing pages (Arabic reads right to left).
sed -i 's/<html lang="es"/<html lang="fr"/' landing-out/fr/index.html
sed -i 's/<html lang="es"/<html lang="ar" dir="rtl"/' landing-out/ar/index.html
# /auth and /dashboard live on the dashboard site: send anyone who types them here.
for path in auth dashboard admin; do
  mkdir -p "landing-out/$path"
  cat > "landing-out/$path/index.html" <<HTML
<!doctype html><html lang="es"><head><meta charset="utf-8">
<title>Promofy</title><meta name="robots" content="noindex">
<meta http-equiv="refresh" content="0; url=$APP/$path">
<link rel="canonical" href="$APP/$path">
<script>location.replace("$APP/$path" + location.search + location.hash)</script>
</head><body><a href="$APP/$path">Promofy</a></body></html>
HTML
done

echo "$DOMAIN" > landing-out/CNAME
touch landing-out/.nojekyll
echo "✓ landing-out/ ready for https://$DOMAIN"
