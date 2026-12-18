-- =====================================================================
-- Promofy: everything the live database still needs, in one file.
-- Paste it all into Supabase → SQL Editor → Run. Safe to run more than once.
--
--   021  cuentas demo para negocios ("Probar la demo"): negocio de ejemplo
--        listo al instante, oculto a los clientes y sin notificaciones
--
-- 004–020 are already on the live database (applied December 2026).
--
-- Generated from supabase/migrations/ by scripts/build-pending-sql.sh;
-- edit the migrations, not this file.
-- =====================================================================


-- ─────────────────────────────── 021_demo_sandbox ───────────────────────────────

-- ============================================
-- 021: demo vendor accounts (sandbox)
--
-- "Probar la demo" in the dashboard and the app makes a throwaway business
-- account with sample data (menu, promotions, coupons, orders, appointments),
-- so anyone can try Promofy as a business without signing up and waiting for
-- approval. The dashboard's /api/demo route creates it with the service role.
--
-- A demo business:
--   - is live (it can publish promotions straight away),
--   - is never shown to customers: is_active stays false, so the map, the
--     feed, search and the business page skip it,
--   - never sends a notification to real customers,
--   - is deleted with its accounts after 24 hours (/api/demo cleans up).
--
-- Only the service role can mark a business as a demo; the app and the
-- dashboard can't set or clear is_demo.
--
-- Needs 018 (onboarding_status) and 011 (get_push_audience).
-- ============================================

ALTER TABLE businesses ADD COLUMN IF NOT EXISTS is_demo BOOLEAN NOT NULL DEFAULT false;
CREATE INDEX IF NOT EXISTS businesses_is_demo_idx ON businesses (created_at) WHERE is_demo;

-- The two throwaway accounts of each demo, so they can be deleted together.
CREATE TABLE IF NOT EXISTS demo_accounts (
    owner_id UUID PRIMARY KEY,
    customer_id UUID,
    business_id UUID,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
ALTER TABLE demo_accounts ENABLE ROW LEVEL SECURITY;
-- No policies: only the service role reads or writes it.
REVOKE ALL ON demo_accounts FROM PUBLIC, anon, authenticated;

-- Same as 018, plus: is_demo is set by the service role only, and a demo
-- business is always hidden from customers.
CREATE OR REPLACE FUNCTION protect_business() RETURNS TRIGGER AS $$
BEGIN
    IF is_api_user() THEN
        IF TG_OP = 'INSERT' THEN
            NEW.subscription_tier       := 'free';
            NEW.stripe_customer_id      := NULL;
            NEW.stripe_subscription_id  := NULL;
            NEW.subscription_expires_at := NULL;
            NEW.geofence_radius_meters  := tier_radius('free');
            NEW.is_verified             := false;
            NEW.verified_at             := NULL;
            NEW.onboarding_status       := 'draft';
            NEW.is_active               := false;
            NEW.is_demo                 := false;
        ELSE
            NEW.subscription_tier       := OLD.subscription_tier;
            NEW.stripe_customer_id      := OLD.stripe_customer_id;
            NEW.stripe_subscription_id  := OLD.stripe_subscription_id;
            NEW.subscription_expires_at := OLD.subscription_expires_at;
            NEW.geofence_radius_meters  := OLD.geofence_radius_meters;
            NEW.is_verified             := OLD.is_verified;
            NEW.verified_at             := OLD.verified_at;
            NEW.owner_id                := OLD.owner_id;
            NEW.onboarding_status       := OLD.onboarding_status;
            NEW.is_demo                 := OLD.is_demo;
            IF NEW.onboarding_status <> 'live' THEN
                NEW.is_active := false;
            END IF;
        END IF;
    END IF;
    IF NEW.is_demo THEN
        NEW.is_active := false;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = public;

-- Who hears about a deal: same as 011, but never for a hidden or demo business.
DROP FUNCTION IF EXISTS get_push_audience(UUID);
CREATE FUNCTION get_push_audience(p_promotion_id UUID)
RETURNS TABLE (
    consumer_id UUID,
    push_token TEXT,
    device_platform TEXT,
    distance_meters DOUBLE PRECISION,
    latitude DOUBLE PRECISION,
    longitude DOUBLE PRECISION
) AS $$
    SELECT pr.id, pr.push_token, pr.device_platform,
           CASE WHEN pr.last_location IS NOT NULL THEN ST_Distance(pr.last_location, b.location) END,
           ST_Y(pr.last_location::geometry), ST_X(pr.last_location::geometry)
      FROM promotions p
      JOIN businesses b ON b.id = p.business_id
      JOIN profiles pr ON pr.push_token IS NOT NULL
                      AND pr.is_active
                      AND pr.id <> b.owner_id
                      AND COALESCE(pr.last_seen_at, pr.updated_at) > NOW() - INTERVAL '30 days'
     WHERE p.id = p_promotion_id
       AND b.is_active
       AND NOT b.is_demo
       AND (
            (pr.last_location IS NOT NULL
             AND pr.last_seen_at > NOW() - INTERVAL '7 days'
             AND ST_DWithin(pr.last_location, b.location, tier_radius(b.subscription_tier::text)))
         OR (b.subscription_tier::text IN ('gold', 'state')
             AND place_key(pr.city) = place_key(b.city))
         OR (b.subscription_tier::text = 'state'
             AND place_key(pr.state) = place_key(b.state))
       )
       AND can_send_notification(pr.id, b.id, 24, COALESCE(pr.max_daily_notifications, 2));
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, extensions;

REVOKE ALL ON FUNCTION get_push_audience(UUID) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION get_push_audience(UUID) TO service_role;
