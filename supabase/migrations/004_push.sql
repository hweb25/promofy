-- ============================================
-- 004: Server push for new deals
-- When a deal goes live, phones last seen near the business get a push
-- (through the notify-deal Edge Function), even if the app is closed.
-- ============================================

CREATE EXTENSION IF NOT EXISTS pg_net;

-- Last known position of each phone (sent by the app while it is open).
ALTER TABLE profiles
    ADD COLUMN IF NOT EXISTS last_location GEOGRAPHY(POINT, 4326),
    ADD COLUMN IF NOT EXISTS last_seen_at TIMESTAMPTZ;

CREATE INDEX IF NOT EXISTS idx_profiles_last_location ON profiles USING GIST (last_location);

CREATE OR REPLACE FUNCTION update_my_location(lat DOUBLE PRECISION, lng DOUBLE PRECISION)
RETURNS VOID AS $$
    UPDATE profiles
       SET last_location = ST_SetSRID(ST_MakePoint(lng, lat), 4326)::geography,
           last_seen_at  = NOW()
     WHERE id = auth.uid();
$$ LANGUAGE sql SECURITY DEFINER SET search_path = public, extensions;

REVOKE ALL ON FUNCTION update_my_location(DOUBLE PRECISION, DOUBLE PRECISION) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION update_my_location(DOUBLE PRECISION, DOUBLE PRECISION) TO authenticated;

-- Who should hear about a deal: seen nearby in the last 7 days, has a push
-- token, and passes the per-business cooldown and daily cap.
-- Reach is the business's paid radius, but never less than 1 km.
CREATE OR REPLACE FUNCTION get_push_audience(p_promotion_id UUID)
RETURNS TABLE (
    consumer_id UUID,
    push_token TEXT,
    device_platform TEXT,
    distance_meters DOUBLE PRECISION,
    latitude DOUBLE PRECISION,
    longitude DOUBLE PRECISION
) AS $$
    SELECT pr.id, pr.push_token, pr.device_platform,
           ST_Distance(pr.last_location, b.location),
           ST_Y(pr.last_location::geometry), ST_X(pr.last_location::geometry)
      FROM promotions p
      JOIN businesses b ON b.id = p.business_id
      JOIN profiles pr ON pr.push_token IS NOT NULL
                      AND pr.is_active
                      AND pr.last_location IS NOT NULL
                      AND pr.last_seen_at > NOW() - INTERVAL '7 days'
                      AND pr.id <> b.owner_id
                      AND ST_DWithin(pr.last_location, b.location,
                                     GREATEST(COALESCE(b.geofence_radius_meters, 100), 1000))
     WHERE p.id = p_promotion_id
       AND can_send_notification(pr.id, b.id, 24, COALESCE(pr.max_daily_notifications, 2));
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, extensions;

REVOKE ALL ON FUNCTION get_push_audience(UUID) FROM PUBLIC, anon, authenticated;

-- Private settings the trigger needs (function URL + shared secret).
-- Filled in at deploy time; not readable by app users.
CREATE SCHEMA IF NOT EXISTS private;
REVOKE ALL ON SCHEMA private FROM PUBLIC, anon, authenticated;
CREATE TABLE IF NOT EXISTS private.settings (key TEXT PRIMARY KEY, value TEXT NOT NULL);

CREATE OR REPLACE FUNCTION private.notify_deal_live()
RETURNS TRIGGER AS $$
DECLARE
    v_url TEXT;
    v_secret TEXT;
BEGIN
    IF NEW.status = 'active'
       AND NEW.starts_at <= NOW() AND NEW.ends_at >= NOW()
       AND (TG_OP = 'INSERT' OR OLD.status IS DISTINCT FROM 'active') THEN
        SELECT value INTO v_url FROM private.settings WHERE key = 'notify_deal_url';
        SELECT value INTO v_secret FROM private.settings WHERE key = 'push_hook_secret';
        IF v_url IS NOT NULL AND v_secret IS NOT NULL THEN
            PERFORM net.http_post(
                url := v_url,
                body := jsonb_build_object('promotion_id', NEW.id),
                headers := jsonb_build_object('Content-Type', 'application/json',
                                              'x-promofy-hook', v_secret)
            );
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions;

DROP TRIGGER IF EXISTS promotions_notify_live ON promotions;
CREATE TRIGGER promotions_notify_live
    AFTER INSERT OR UPDATE OF status ON promotions
    FOR EACH ROW EXECUTE FUNCTION private.notify_deal_live();
