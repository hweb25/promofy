#!/usr/bin/env bash
# Rebuilds supabase/apply_pending.sql from the migrations the live
# database still needs, so they can be pasted into the SQL Editor at once.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=supabase/apply_pending.sql
FILES="004_push 005_packages 006_coupons 007_security 008_redemption_names_realtime 009_redemption_customer 010_storage_upload_fix 011_package_reach 012_categories 013_admin_support 014_business_leads 015_menu_items 016_free_plans 017_menu_promotions 018_business_applications 019_loyalty"
{
  cat scripts/pending-header.sql
  for f in $FILES; do
    printf '\n\n-- ─────────────────────────────── %s ───────────────────────────────\n\n' "$f"
    cat "supabase/migrations/$f.sql"
  done
} > "$OUT.tmp"
mv "$OUT.tmp" "$OUT"
echo "✓ $OUT"
