#!/usr/bin/env bash
# Turns on server push for Promofy in one go.
#   SUPABASE_ACCESS_TOKEN=sbp_... ./scripts/deploy-push.sh [firebase-service-account.json]
# - applies migrations 004_push.sql, 005_packages.sql, 006_coupons.sql, 007_security.sql, 008_redemption_names_realtime.sql, 009_redemption_customer.sql and 010_storage_upload_fix.sql
# - deploys send-notification, notify-deal and notify-order (orders and appointments)
# - sets PUSH_HOOK_SECRET (+ FIREBASE_SERVICE_ACCOUNT if a JSON file is given)
# - points the database triggers at notify-deal and notify-order
set -euo pipefail
cd "$(dirname "$0")/.."

REF=$(sed -n 's/^id = "\(.*\)"/\1/p' supabase/config.toml | head -1)
API="https://api.supabase.com/v1/projects/$REF"
AUTH="Authorization: Bearer ${SUPABASE_ACCESS_TOKEN:?set SUPABASE_ACCESS_TOKEN}"

sql() {
  python3 -c 'import json,sys; print(json.dumps({"query": sys.stdin.read()}))' |
    curl -fsS -X POST "$API/database/query" -H "$AUTH" -H "Content-Type: application/json" -d @- >/dev/null
}

echo "→ Database: migrations 004_push.sql, 005_packages.sql, 006_coupons.sql, 007_security.sql, 008_redemption_names_realtime.sql, 009_redemption_customer.sql, 010_storage_upload_fix.sql"
sql < supabase/migrations/004_push.sql
sql < supabase/migrations/005_packages.sql
sql < supabase/migrations/006_coupons.sql
sql < supabase/migrations/007_security.sql
sql < supabase/migrations/008_redemption_names_realtime.sql
sql < supabase/migrations/009_redemption_customer.sql
sql < supabase/migrations/010_storage_upload_fix.sql

SECRET=$(openssl rand -hex 24)
echo "→ Function secrets"
SECRETS="[{\"name\":\"PUSH_HOOK_SECRET\",\"value\":\"$SECRET\"}"
if [ -n "${1:-}" ]; then
  SA=$(python3 -c 'import json,sys; print(json.dumps(json.dumps(json.load(open(sys.argv[1])))))' "$1")
  SECRETS="$SECRETS,{\"name\":\"FIREBASE_SERVICE_ACCOUNT\",\"value\":$SA}"
fi
curl -fsS -X POST "$API/secrets" -H "$AUTH" -H "Content-Type: application/json" -d "$SECRETS]" >/dev/null

echo "→ Database: trigger settings"
sql <<SQL
INSERT INTO private.settings(key, value) VALUES
  ('notify_deal_url', 'https://$REF.supabase.co/functions/v1/notify-deal'),
  ('notify_order_url', 'https://$REF.supabase.co/functions/v1/notify-order'),
  ('push_hook_secret', '$SECRET')
ON CONFLICT (key) DO UPDATE SET value = EXCLUDED.value;
SQL

echo "→ Deploying functions"
npx -y supabase@latest functions deploy send-notification --project-ref "$REF" --use-api
npx -y supabase@latest functions deploy notify-deal --project-ref "$REF" --use-api --no-verify-jwt
npx -y supabase@latest functions deploy notify-order --project-ref "$REF" --use-api --no-verify-jwt

echo "✓ Server push is set up."
