-- Packages = how far a business's notifications reach.
--   free    "Local"  5 km around the business
--   premium "Zona"   15 km
--   gold    "Ciudad" everyone in the business's city
--   state   "Estado" everyone in the business's state
-- City / state come from the business settings and from the city the
-- customer chose in the app (saved to profiles.city / profiles.state).

ALTER TYPE subscription_tier ADD VALUE IF NOT EXISTS 'state';

ALTER TABLE profiles ADD COLUMN IF NOT EXISTS city TEXT;
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS state TEXT;

-- Radius stored on the business follows its package (the app's local
-- proximity check uses it too).
ALTER TABLE businesses ALTER COLUMN geofence_radius_meters SET DEFAULT 5000;
UPDATE businesses
   SET geofence_radius_meters = CASE subscription_tier::text
         WHEN 'premium' THEN 15000
         WHEN 'gold'    THEN 40000
         WHEN 'state'   THEN 300000
         ELSE 5000 END;

-- "Mérida" = "merida", "Nuevo León" = "nuevo leon"
CREATE OR REPLACE FUNCTION place_key(p TEXT) RETURNS TEXT AS $$
    SELECT NULLIF(lower(translate(btrim(p), 'ÁÉÍÓÚÜÑáéíóúüñ', 'AEIOUUNaeiouun')), '');
$$ LANGUAGE sql IMMUTABLE;

-- Who should hear about a deal. Everyone must have a push token, have opened
-- the app in the last 30 days, and pass the per-business cooldown/daily cap.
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
             AND ST_DWithin(pr.last_location, b.location,
                   CASE b.subscription_tier::text
                     WHEN 'premium' THEN 15000
                     WHEN 'gold'    THEN 40000
                     WHEN 'state'   THEN 300000
                     ELSE 5000 END))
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
