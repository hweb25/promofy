#!/usr/bin/env bash
# Moves the Promofy dashboard on the VPS to the new domain.
# Run as root on the VPS, from the promofy clone:
#
#   sudo bash scripts/vps/new-domain.sh check        # what is serving the site, and is the DNS ready?
#   sudo bash scripts/vps/new-domain.sh app          # serve app.promofy.com.mx (proxy + HTTPS certificate)
#   sudo bash scripts/vps/new-domain.sh deploy       # git pull, SITE_URL -> new domain, old dashboard host redirects, rebuild
#   sudo bash scripts/vps/new-domain.sh old-landing  # 301 the retired landing domain to promofy.com.mx
#
# Each step can be run again safely. Steps and their order are in DOMINIO.md.
# The domains can be changed with environment variables:
#   APP_DOMAIN (app.promofy.com.mx)  LANDING_DOMAIN (promofy.com.mx)
#   OLD_LANDING, OLD_APP: the retired .tech addresses. Until that domain is
#     deleted, visits there 301 to promofy.com.mx / APP_DOMAIN (same path).
#   UPSTREAM (127.0.0.1:3002)
#   CERTBOT_EMAIL (optional, only used if certbot has no account yet)
#   LANDING_URL (deploy): the landing that is online now; the dashboard's home
#     page, blog and legal links go there. LANDING_LIVE=1 means https://LANDING_DOMAIN,
#     and then account emails are also sent from no-reply@LANDING_DOMAIN.
#   FORCE=1 skips the DNS check.
#
# .github/workflows/domain.yml runs these steps over SSH by itself as soon as
# the DNS records point to the right places.
set -euo pipefail

APP_DOMAIN="${APP_DOMAIN:-app.promofy.com.mx}"
LANDING_DOMAIN="${LANDING_DOMAIN:-promofy.com.mx}"
OLD_LANDING="${OLD_LANDING:-promofy.youssefelkarmi.tech}"
OLD_APP="${OLD_APP:-dashboardpro.youssefelkarmi.tech}"
UPSTREAM="${UPSTREAM:-127.0.0.1:3002}"
CONTAINER="promofy-dashboard"

say()  { printf '\033[1m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[33m!!  %s\033[0m\n' "$*" >&2; }
die()  { printf '\033[31mxx  %s\033[0m\n' "$*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || die "Run as root (sudo bash $0 $*)."

# ---------------------------------------------------------------- helpers

# Which web server answers on port 80: nginx, caddy, docker (Traefik, Nginx
# Proxy Manager, Coolify...) or unknown.
detect_proxy() {
  local who=""
  if command -v ss >/dev/null 2>&1; then
    who="$(ss -ltnpH 'sport = :80' 2>/dev/null || true)"
  elif command -v netstat >/dev/null 2>&1; then
    who="$(netstat -ltnp 2>/dev/null | awk '$4 ~ /:80$/' || true)"
  fi
  case "$who" in
    *nginx*) echo nginx; return ;;
    *caddy*) echo caddy; return ;;
    *docker-proxy*) echo docker; return ;;
  esac
  if systemctl is-active --quiet nginx 2>/dev/null; then echo nginx; return; fi
  if systemctl is-active --quiet caddy 2>/dev/null; then echo caddy; return; fi
  echo unknown
}

server_ips() { hostname -I 2>/dev/null | tr ' ' '\n' | sed '/^$/d'; }

# Addresses a name resolves to, on one line ("no record" if none).
resolve() {
  local out
  out="$(getent "${2:-ahostsv4}" "$1" 2>/dev/null | awk '{print $1}' | sort -u | paste -sd' ' -)"
  echo "${out:-no record}"
}

# "<code> <redirect>" for a URL, or "no answer".
probe() {
  local out
  out="$(curl -sS -o /dev/null -w '%{http_code} %{redirect_url}' --max-time 10 "$1" 2>/dev/null)" || true
  case "$out" in ""|000*) echo "no answer" ;; *) echo "$out" ;; esac
}

# Is $1 pointing at this server?
dns_ok() {
  local name="$1" ips ip
  ips="$(getent ahostsv4 "$name" 2>/dev/null | awk '{print $1}' | sort -u)"
  [ -n "$ips" ] || return 1
  for ip in $ips; do
    server_ips | grep -qx "$ip" || return 1
  done
  return 0
}

require_dns() {
  local name="$1"
  if dns_ok "$name"; then
    say "DNS: $name points to this server."
  elif [ "${FORCE:-0}" = 1 ]; then
    warn "DNS: $name does not point here yet (FORCE=1, continuing)."
  else
    die "DNS: $name points to $(resolve "$name"), not to this server ($(server_ips | paste -sd' ' -)).
    Check the A record (DOMINIO.md), wait a few minutes and try again, or run with FORCE=1."
  fi
}

# set_env FILE KEY VALUE: replace KEY=... or append it.
set_env() {
  local file="$1" key="$2" value="$3"
  if grep -qE "^$key=" "$file"; then
    sed -i "s#^$key=.*#$key=$value#" "$file"
  else
    printf '\n%s=%s\n' "$key" "$value" >> "$file"
  fi
}

compose_dir() {
  docker inspect "$CONTAINER" --format '{{index .Config.Labels "com.docker.compose.project.working_dir"}}' 2>/dev/null || true
}

nginx_conf_path() {
  local name="$1"
  if [ -d /etc/nginx/sites-available ] && grep -rqs "sites-enabled" /etc/nginx/nginx.conf; then
    echo "/etc/nginx/sites-available/$name.conf"
  else
    echo "/etc/nginx/conf.d/$name.conf"
  fi
}

nginx_enable() {
  local file="$1"
  case "$file" in
    /etc/nginx/sites-available/*) ln -sf "$file" "/etc/nginx/sites-enabled/$(basename "$file")" ;;
  esac
  nginx -t
  systemctl reload nginx
}

certbot_nginx() {
  local domain="$1"
  command -v certbot >/dev/null 2>&1 || {
    say "Installing certbot..."
    apt-get update -qq && apt-get install -y -qq certbot python3-certbot-nginx
  }
  local acct=()
  if ! ls /etc/letsencrypt/accounts/*/directory/* >/dev/null 2>&1; then
    if [ -n "${CERTBOT_EMAIL:-}" ]; then acct=(--email "$CERTBOT_EMAIL"); else acct=(--register-unsafely-without-email); fi
  fi
  certbot --nginx -d "$domain" --redirect --non-interactive --agree-tos ${acct[@]+"${acct[@]}"}
}

caddy_add() {
  local domain="$1" body="$2" file=/etc/caddy/Caddyfile
  [ -f "$file" ] || die "Caddy is running but $file is missing."
  if grep -qE "^[[:space:]]*$(printf '%s' "$domain" | sed 's/\./\\./g')([[:space:],{]|$)" "$file"; then
    say "Caddy: $domain is already in $file, leaving it."
  else
    cp "$file" "$file.bak-$(date +%Y%m%d%H%M%S)"
    printf '\n%s {\n%s\n}\n' "$domain" "$body" >> "$file"
    say "Caddy: added $domain to $file."
  fi
  caddy validate --config "$file" --adapter caddyfile
  systemctl reload caddy
}

manual_help() {
  local what="$1"
  cat <<EOF

This server's port 80 is not handled by nginx or Caddy on the host
($(detect_proxy)). Set it up in the panel you use (Nginx Proxy Manager,
Traefik, Coolify, CloudPanel...):

$what

Then check it with:  sudo bash $0 check
EOF
  exit 2
}

# ---------------------------------------------------------------- steps

cmd_check() {
  say "Web server on port 80: $(detect_proxy)"
  say "This server's addresses: $(server_ips | paste -sd' ' -)"
  local d
  for d in "$APP_DOMAIN" "$OLD_LANDING" "$OLD_APP"; do
    if dns_ok "$d"; then echo "   $d -> this server"; else echo "   $d -> $(resolve "$d")"; fi
  done
  for d in "$LANDING_DOMAIN" "www.$LANDING_DOMAIN"; do
    echo "   $d -> $(resolve "$d" ahosts) (should be GitHub Pages)"
  done
  local dir; dir="$(compose_dir)"
  if [ -n "$dir" ]; then
    say "Dashboard container folder: $dir"
    if [ -f "$dir/.env" ]; then
      echo "   $(grep -E '^SITE_URL=' "$dir/.env" || echo 'SITE_URL not set')"
      echo "   $(grep -E '^LANDING_URL=' "$dir/.env" || echo 'LANDING_URL not set')"
      echo "   $(grep -E '^EMAIL_FROM=' "$dir/.env" || echo 'EMAIL_FROM not set')"
    fi
  else
    warn "Container $CONTAINER not found."
  fi
  if curl -fsS -o /dev/null --max-time 5 "http://$UPSTREAM/auth" 2>/dev/null; then
    say "Dashboard answers on $UPSTREAM."
  else
    warn "Dashboard does not answer on $UPSTREAM."
  fi
  for d in "$APP_DOMAIN" "$OLD_LANDING"; do
    echo "   https://$d/ -> $(probe "https://$d/")"
  done
}

cmd_app() {
  require_dns "$APP_DOMAIN"
  case "$(detect_proxy)" in
    nginx)
      local file; file="$(nginx_conf_path promofy-app)"
      if [ -f "$file" ]; then
        say "nginx: $file already exists, leaving it."
      else
        cat > "$file" <<EOF
# Promofy dashboard on $APP_DOMAIN (written by scripts/vps/new-domain.sh)
server {
    listen 80;
    listen [::]:80;
    server_name $APP_DOMAIN;

    client_max_body_size 25m;

    location / {
        proxy_pass http://$UPSTREAM;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_set_header X-Forwarded-Host \$host;
        proxy_read_timeout 120s;
    }
}
EOF
        say "nginx: wrote $file."
      fi
      nginx_enable "$file"
      certbot_nginx "$APP_DOMAIN"
      ;;
    caddy)
      caddy_add "$APP_DOMAIN" "    request_body {
        max_size 25MB
    }
    reverse_proxy $UPSTREAM"
      ;;
    *)
      manual_help "  Proxy host:   $APP_DOMAIN  ->  http://$UPSTREAM
  SSL:          Let's Encrypt certificate, force HTTPS
  Upload limit: 25 MB"
      ;;
  esac
  sleep 2
  if curl -fsS -o /dev/null --max-time 10 "https://$APP_DOMAIN/auth" 2>/dev/null; then
    say "https://$APP_DOMAIN/auth is live."
  else
    warn "https://$APP_DOMAIN/auth does not answer yet. Run: sudo bash $0 check"
  fi
}

cmd_deploy() {
  local dir; dir="$(compose_dir)"
  [ -n "$dir" ] || die "Container $CONTAINER not found; cannot tell where the dashboard lives."
  say "Dashboard folder: $dir"
  git -C "$dir" pull --ff-only
  local before=""
  if [ -f "$dir/.env" ]; then
    before="$(sha256sum "$dir/.env")"
    local backup; backup="$dir/.env.bak-$(date +%Y%m%d%H%M%S)"
    cp -p "$dir/.env" "$backup"
    set_env "$dir/.env" SITE_URL "https://$APP_DOMAIN"
    # Pages on the old dashboard address 301 to the new one (src/middleware.ts).
    set_env "$dir/.env" OLD_APP_HOSTS "$OLD_APP"
    local landing="${LANDING_URL:-}"
    [ "${LANDING_LIVE:-0}" = 1 ] && landing="https://$LANDING_DOMAIN"
    if [ -n "$landing" ]; then
      # Home page, blog and legal links in the dashboard go to the landing that is online.
      set_env "$dir/.env" LANDING_URL "$landing"
    fi
    if [ "$landing" = "https://$LANDING_DOMAIN" ]; then
      # Business application emails come from the new domain (verify it in Resend).
      set_env "$dir/.env" EMAIL_FROM "Promofy <no-reply@$LANDING_DOMAIN>"
    fi
    say "SITE_URL=https://$APP_DOMAIN, OLD_APP_HOSTS=$OLD_APP${landing:+, LANDING_URL=$landing} (old .env saved as $(basename "$backup"))."
  else
    warn "$dir/.env not found; SITE_URL not changed."
  fi
  if [ -n "$before" ] && [ "$before" = "$(sha256sum "$dir/.env")" ] && [ "${REBUILD:-0}" != 1 ] \
     && docker ps --format '{{.Names}}' | grep -qx "$CONTAINER"; then
    rm -f "$backup"
    say ".env already had these values; no rebuild needed (REBUILD=1 forces one)."
    return 0
  fi
  (cd "$dir" && docker compose up -d --build && docker image prune -f >/dev/null)
  sleep 5
  if curl -fsS -o /dev/null --max-time 10 "http://$UPSTREAM/auth" 2>/dev/null; then
    say "Dashboard rebuilt and answering on $UPSTREAM."
  else
    warn "Dashboard does not answer on $UPSTREAM yet: docker logs $CONTAINER --tail 50"
  fi
}

cmd_old_landing() {
  require_dns "$OLD_LANDING"
  case "$(detect_proxy)" in
    nginx)
      local file; file="$(nginx_conf_path promofy-old-landing)"
      if [ -f "$file" ]; then
        say "nginx: $file already exists, leaving it."
      else
        cat > "$file" <<EOF
# Old landing domain -> $LANDING_DOMAIN, same path (written by scripts/vps/new-domain.sh)
server {
    listen 80;
    listen [::]:80;
    server_name $OLD_LANDING;
    location / {
        return 301 https://$LANDING_DOMAIN\$request_uri;
    }
}
EOF
        say "nginx: wrote $file."
      fi
      nginx_enable "$file"
      certbot_nginx "$OLD_LANDING"
      # certbot adds its own http->https redirect; the https server keeps the 301 above.
      ;;
    caddy)
      caddy_add "$OLD_LANDING" "    redir https://$LANDING_DOMAIN{uri} permanent"
      ;;
    *)
      manual_help "  Redirect host: $OLD_LANDING  ->  https://$LANDING_DOMAIN  (301, keep the path)
  SSL:           Let's Encrypt certificate"
      ;;
  esac
  sleep 2
  echo "   https://$OLD_LANDING/blog/ -> $(probe "https://$OLD_LANDING/blog/")"
}

case "${1:-check}" in
  check)       cmd_check ;;
  app)         cmd_app ;;
  deploy)      cmd_deploy ;;
  old-landing) cmd_old_landing ;;
  *) die "Unknown step '$1'. Use: check | app | deploy | old-landing" ;;
esac
