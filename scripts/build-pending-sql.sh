#!/usr/bin/env bash
# Rebuilds supabase/apply_pending.sql from the migrations the live
# database still needs, so they can be pasted into the SQL Editor at once.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=supabase/apply_pending.sql
FILES="022_email_events 023_customer_levels"
{
  cat scripts/pending-header.sql
  for f in $FILES; do
    printf '\n\n-- ─────────────────────────────── %s ───────────────────────────────\n\n' "$f"
    cat "supabase/migrations/$f.sql"
  done
} > "$OUT.tmp"
mv "$OUT.tmp" "$OUT"
echo "✓ $OUT"
