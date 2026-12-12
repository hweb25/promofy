-- ============================================
-- 011: package reach, one place for the numbers
--   free    "Local"   2 km around the business              (gratis)
--   premium "Zona"    5 km                                    ($19/mes)
--   gold    "Ciudad"  everyone in the business's city (30 km) ($49/mes)
--   state   "Estado"  everyone in the business's state (250 km) ($99/mes)
-- Keep in step with web-dashboard/src/lib/plans.ts,
-- mobile/lib/config/app_config.dart and supabase/functions/stripe-webhook.
-- Needs 005 (profiles.city/state, place_key) and 007 (is_api_user).
-- ============================================

CREATE OR REPLACE FUNCTION tier_radius(p_tier TEXT) RETURNS INTEGER AS $$
    SELECT CASE p_tier
             WHEN 'premium' THEN 5000
             WHEN 'gold'    THEN 30000
             WHEN 'state'   THEN 250000
             ELSE 2000 END;
$$ LANGUAGE sql IMMUTABLE;

ALTER TABLE businesses ALTER COLUMN geofence_radius_meters SET DEFAULT 2000;
UPDATE businesses
   SET geofence_radius_meters = tier_radius(subscription_tier::text)
 WHERE geofence_radius_meters IS DISTINCT FROM tier_radius(subscription_tier::text);

-- New businesses start on Local with its reach (007 set 5 km).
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
        ELSE
            NEW.subscription_tier       := OLD.subscription_tier;
            NEW.stripe_customer_id      := OLD.stripe_customer_id;
            NEW.stripe_subscription_id  := OLD.stripe_subscription_id;
            NEW.subscription_expires_at := OLD.subscription_expires_at;
            NEW.geofence_radius_meters  := OLD.geofence_radius_meters;
            NEW.is_verified             := OLD.is_verified;
            NEW.verified_at             := OLD.verified_at;
            NEW.owner_id                := OLD.owner_id;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = public;

-- Who hears about a deal (same rules as 005, radius from tier_radius()).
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
       AND (
            -- Local / Zona: by distance, with a fresh location (last 7 days)
            (pr.last_location IS NOT NULL
             AND pr.last_seen_at > NOW() - INTERVAL '7 days'
             AND ST_DWithin(pr.last_location, b.location, tier_radius(b.subscription_tier::text)))
            -- Ciudad: same city
         OR (b.subscription_tier::text IN ('gold', 'state')
             AND place_key(pr.city) = place_key(b.city))
            -- Estado: same state
         OR (b.subscription_tier::text = 'state'
             AND place_key(pr.state) = place_key(b.state))
       )
       AND can_send_notification(pr.id, b.id, 24, COALESCE(pr.max_daily_notifications, 2));
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, extensions;

REVOKE ALL ON FUNCTION get_push_audience(UUID) FROM PUBLIC, anon, authenticated;
