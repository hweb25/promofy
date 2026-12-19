-- =====================================================================
-- Promofy: everything the live database still needs, in one file.
-- Paste it all into Supabase → SQL Editor → Run. Safe to run more than once.
--
--   022  correos automáticos: pedidos y citas (negocio y cliente), promoción
--        nueva (clientes cerca, máx. 1 al día, con enlace para darse de baja),
--        solicitudes de negocio y mensajes de soporte (admins)
--   023  niveles de clientes: puntos calculados en el servidor y ofertas
--        exclusivas por nivel (solo las usan clientes de ese nivel o más)
--
-- 004–021 are already on the live database (applied December 2026).
--
-- Generated from supabase/migrations/ by scripts/build-pending-sql.sh;
-- edit the migrations, not this file.
-- =====================================================================


-- ─────────────────────────────── 022_email_events ───────────────────────────────

-- ============================================
-- 022: Emails for orders, appointments, new promotions, applications and
-- support messages.
--
--   * When one of these rows is created or changes status, the database
--     tells the dashboard (pg_net, async: never slows down or blocks the
--     app). The dashboard reads the row again and sends the emails through
--     Zoho SMTP (see EMAIL.md). Only { table, id } travels.
--   * email_log: each event is emailed once.
--   * profiles.email_promos: customers can stop offer emails with the link
--     at the bottom (order and appointment emails keep coming).
--   * promo_email_log + get_email_audience(): who gets a new promotion by
--     email (customers in the business's city or reach, at most one offer
--     email a day each).
-- Needs 005 (place_key), 011 (tier_radius), 018, 020 and 021 (is_demo).
-- ============================================

CREATE EXTENSION IF NOT EXISTS pg_net;

ALTER TABLE profiles ADD COLUMN IF NOT EXISTS email_promos BOOLEAN NOT NULL DEFAULT true;

CREATE TABLE IF NOT EXISTS email_log (
    key TEXT PRIMARY KEY,
    recipients INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
ALTER TABLE email_log ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON email_log FROM PUBLIC, anon, authenticated;

CREATE TABLE IF NOT EXISTS promo_email_log (
    id BIGSERIAL PRIMARY KEY,
    consumer_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    promotion_id UUID REFERENCES promotions(id) ON DELETE SET NULL,
    sent_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS promo_email_log_consumer ON promo_email_log(consumer_id, sent_at DESC);
ALTER TABLE promo_email_log ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON promo_email_log FROM PUBLIC, anon, authenticated;

-- --------------------------------------------
-- Who gets a new promotion by email
-- --------------------------------------------
CREATE OR REPLACE FUNCTION get_email_audience(p_promotion_id UUID)
RETURNS TABLE (consumer_id UUID, email TEXT, full_name TEXT) AS $$
    SELECT pr.id, u.email::text, pr.full_name
      FROM promotions p
      JOIN businesses b ON b.id = p.business_id
      JOIN profiles pr ON pr.role = 'consumer'
                      AND COALESCE(pr.is_active, true)
                      AND pr.email_promos
                      AND pr.id <> b.owner_id
      JOIN auth.users u ON u.id = pr.id
                       AND u.email IS NOT NULL
                       AND u.email NOT LIKE '%@demo.promofy.com.mx'
                       AND (u.banned_until IS NULL OR u.banned_until < now())
     WHERE p.id = p_promotion_id
       AND b.is_active
       AND NOT b.is_demo
       AND (
            (pr.last_location IS NOT NULL
             AND ST_DWithin(pr.last_location, b.location, GREATEST(tier_radius(b.subscription_tier::text), 5000)))
         OR place_key(pr.city) = place_key(b.city)
         OR (b.subscription_tier::text = 'state' AND place_key(pr.state) = place_key(b.state))
       )
       AND NOT EXISTS (
            SELECT 1 FROM promo_email_log l
             WHERE l.consumer_id = pr.id AND l.sent_at > now() - INTERVAL '20 hours'
       )
     LIMIT 5000;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, extensions;

REVOKE ALL ON FUNCTION get_email_audience(UUID) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION get_email_audience(UUID) TO service_role;

-- --------------------------------------------
-- Tell the dashboard something happened
-- --------------------------------------------
CREATE OR REPLACE FUNCTION email_hook() RETURNS TRIGGER AS $$
BEGIN
    BEGIN
        PERFORM net.http_post(
            url := 'https://app.promofy.com.mx/api/hooks/email',
            body := jsonb_build_object('table', TG_TABLE_NAME, 'id', NEW.id),
            headers := '{"Content-Type": "application/json"}'::jsonb,
            timeout_milliseconds := 5000
        );
    EXCEPTION WHEN OTHERS THEN
        NULL; -- an email must never stop an order, a booking or a promotion
    END;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions;

REVOKE ALL ON FUNCTION email_hook() FROM PUBLIC, anon, authenticated;

-- Orders: new, and every status change.
DROP TRIGGER IF EXISTS email_order_new ON orders;
CREATE TRIGGER email_order_new AFTER INSERT ON orders
    FOR EACH ROW EXECUTE FUNCTION email_hook();
DROP TRIGGER IF EXISTS email_order_status ON orders;
CREATE TRIGGER email_order_status AFTER UPDATE OF status ON orders
    FOR EACH ROW WHEN (OLD.status IS DISTINCT FROM NEW.status) EXECUTE FUNCTION email_hook();

-- Appointments: new, and every status change.
DROP TRIGGER IF EXISTS email_appointment_new ON appointments;
CREATE TRIGGER email_appointment_new AFTER INSERT ON appointments
    FOR EACH ROW EXECUTE FUNCTION email_hook();
DROP TRIGGER IF EXISTS email_appointment_status ON appointments;
CREATE TRIGGER email_appointment_status AFTER UPDATE OF status ON appointments
    FOR EACH ROW WHEN (OLD.status IS DISTINCT FROM NEW.status) EXECUTE FUNCTION email_hook();

-- Promotions: when one goes live.
DROP TRIGGER IF EXISTS email_promotion_new ON promotions;
CREATE TRIGGER email_promotion_new AFTER INSERT ON promotions
    FOR EACH ROW WHEN (NEW.status = 'active') EXECUTE FUNCTION email_hook();
DROP TRIGGER IF EXISTS email_promotion_live ON promotions;
CREATE TRIGGER email_promotion_live AFTER UPDATE OF status ON promotions
    FOR EACH ROW WHEN (NEW.status = 'active' AND OLD.status IS DISTINCT FROM NEW.status) EXECUTE FUNCTION email_hook();

-- Businesses: an application sent for review.
DROP TRIGGER IF EXISTS email_business_application ON businesses;
CREATE TRIGGER email_business_application AFTER UPDATE OF onboarding_status ON businesses
    FOR EACH ROW WHEN (NEW.onboarding_status = 'pending' AND OLD.onboarding_status IS DISTINCT FROM NEW.onboarding_status)
    EXECUTE FUNCTION email_hook();

-- Support messages from the app.
DROP TRIGGER IF EXISTS email_support_ticket ON support_tickets;
CREATE TRIGGER email_support_ticket AFTER INSERT ON support_tickets
    FOR EACH ROW EXECUTE FUNCTION email_hook();


-- ─────────────────────────────── 023_customer_levels ───────────────────────────────

-- 023: Customer levels and level-exclusive deals.
--
-- Customers earn points by using Promofy (coupons saved and used, new places,
-- orders, appointments, loyalty stamps, weekly streak). Points give a level:
--
--   1 Explorador (0) · 2 Cazador de ofertas (100) · 3 Conocedor (300)
--   4 Experto local (700) · 5 Leyenda Promofy (1500)
--
-- What a level is worth: businesses can make a promotion exclusive to
-- customers from a level up (promotions.min_level). Everyone sees it, only
-- those with the level can use it. The level is worked out here, on the
-- server, so it can't be faked from the phone.

-- 1. The rule on each promotion ---------------------------------------------

ALTER TABLE promotions ADD COLUMN IF NOT EXISTS min_level SMALLINT NOT NULL DEFAULT 1;
DO $$ BEGIN
    ALTER TABLE promotions ADD CONSTRAINT promotions_min_level_check CHECK (min_level BETWEEN 1 AND 5);
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

-- 2. Points and level --------------------------------------------------------

CREATE SCHEMA IF NOT EXISTS private;

CREATE OR REPLACE FUNCTION private.customer_stats(p_uid UUID)
RETURNS JSON
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_claimed INT;
    v_redeemed INT;
    v_places INT;
    v_orders INT := 0;
    v_appts INT := 0;
    v_stamps INT := 0;
    v_streak INT := 0;
    v_week DATE := date_trunc('week', now())::date;
    v_points INT;
    v_level INT;
BEGIN
    SELECT count(*),
           count(*) FILTER (WHERE status = 'redeemed'),
           count(DISTINCT business_id) FILTER (WHERE status = 'redeemed')
      INTO v_claimed, v_redeemed, v_places
      FROM redemptions WHERE consumer_id = p_uid;

    IF to_regclass('public.orders') IS NOT NULL THEN
        EXECUTE 'SELECT count(*) FROM orders WHERE consumer_id = $1 AND status = ''completed''' INTO v_orders USING p_uid;
        EXECUTE 'SELECT count(*) FROM appointments WHERE consumer_id = $1 AND status = ''completed''' INTO v_appts USING p_uid;
    END IF;
    IF to_regclass('public.loyalty_cards') IS NOT NULL THEN
        EXECUTE 'SELECT coalesce(sum(total_stamps), 0) FROM loyalty_cards WHERE consumer_id = $1' INTO v_stamps USING p_uid;
    END IF;

    -- Weeks in a row (Monday start) with a coupon saved or used. A streak
    -- still counts when this week has nothing yet but last week did.
    IF NOT EXISTS (SELECT 1 FROM redemptions WHERE consumer_id = p_uid
                    AND (date_trunc('week', claimed_at)::date = v_week OR date_trunc('week', redeemed_at)::date = v_week)) THEN
        v_week := v_week - 7;
    END IF;
    WHILE v_streak < 52 AND EXISTS (SELECT 1 FROM redemptions WHERE consumer_id = p_uid
                    AND (date_trunc('week', claimed_at)::date = v_week OR date_trunc('week', redeemed_at)::date = v_week)) LOOP
        v_streak := v_streak + 1;
        v_week := v_week - 7;
    END LOOP;

    v_points := v_claimed * 10 + v_redeemed * 40 + v_places * 25
              + v_orders * 30 + v_appts * 30 + v_stamps * 15
              + LEAST(v_streak, 8) * 20;
    v_level := CASE WHEN v_points >= 1500 THEN 5 WHEN v_points >= 700 THEN 4
                    WHEN v_points >= 300 THEN 3 WHEN v_points >= 100 THEN 2 ELSE 1 END;

    RETURN json_build_object(
        'points', v_points, 'level', v_level,
        'claimed', v_claimed, 'redeemed', v_redeemed, 'places', v_places,
        'orders', v_orders, 'appointments', v_appts, 'stamps', v_stamps,
        'streak_weeks', v_streak
    );
END;
$$;
REVOKE ALL ON FUNCTION private.customer_stats(UUID) FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION private.customer_level(p_uid UUID)
RETURNS INT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$ SELECT (private.customer_stats(p_uid) ->> 'level')::int $$;
REVOKE ALL ON FUNCTION private.customer_level(UUID) FROM PUBLIC, anon, authenticated;

-- The signed-in customer's own points (the app's Profile).
CREATE OR REPLACE FUNCTION public.my_gamification()
RETURNS JSON
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$ SELECT CASE WHEN auth.uid() IS NULL THEN NULL ELSE private.customer_stats(auth.uid()) END $$;
REVOKE ALL ON FUNCTION public.my_gamification() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.my_gamification() TO authenticated;

-- A business sees the level of a customer whose coupon it scanned, so it can
-- recognise its best customers.
CREATE OR REPLACE FUNCTION public.redemption_customer_level(p_redemption_id UUID)
RETURNS INT
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_consumer UUID;
BEGIN
    SELECT r.consumer_id INTO v_consumer
      FROM redemptions r JOIN businesses b ON b.id = r.business_id
     WHERE r.id = p_redemption_id AND b.owner_id = auth.uid();
    IF v_consumer IS NULL THEN RETURN NULL; END IF;
    RETURN private.customer_level(v_consumer);
END;
$$;
REVOKE ALL ON FUNCTION public.redemption_customer_level(UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.redemption_customer_level(UUID) TO authenticated;

-- 3. Exclusive deals: only from the level up --------------------------------
-- Checked when a coupon is saved, and when the deal is used in an order or an
-- appointment, whatever app or call does it.

CREATE OR REPLACE FUNCTION private.check_promotion_level()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_min SMALLINT;
BEGIN
    IF NEW.promotion_id IS NULL THEN RETURN NEW; END IF;
    SELECT min_level INTO v_min FROM promotions WHERE id = NEW.promotion_id;
    IF coalesce(v_min, 1) > 1 AND private.customer_level(NEW.consumer_id) < v_min THEN
        RAISE EXCEPTION 'level_required:%', v_min
            USING HINT = 'Esta oferta es exclusiva para clientes de nivel ' || v_min || ' o más.';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS redemptions_level ON redemptions;
CREATE TRIGGER redemptions_level BEFORE INSERT ON redemptions
    FOR EACH ROW EXECUTE FUNCTION private.check_promotion_level();

DO $$ BEGIN
    IF to_regclass('public.orders') IS NOT NULL THEN
        DROP TRIGGER IF EXISTS orders_level ON orders;
        CREATE TRIGGER orders_level BEFORE INSERT ON orders
            FOR EACH ROW EXECUTE FUNCTION private.check_promotion_level();
        DROP TRIGGER IF EXISTS appointments_level ON appointments;
        CREATE TRIGGER appointments_level BEFORE INSERT ON appointments
            FOR EACH ROW EXECUTE FUNCTION private.check_promotion_level();
    END IF;
END $$;

-- 4. The deal view lists p.*: rebuilt so it carries min_level ---------------
-- (same definition as 020)

DROP VIEW IF EXISTS active_promotions_view;
CREATE VIEW active_promotions_view AS
SELECT
    p.*,
    b.name AS business_name,
    b.logo_url AS business_logo,
    b.category AS business_category,
    b.location AS business_location,
    b.geofence_radius_meters,
    b.operating_hours,
    ST_Y(b.location::geometry) AS latitude,
    ST_X(b.location::geometry) AS longitude,
    b.description AS business_description,
    b.address_line1 AS business_address,
    b.city AS business_city,
    b.offers_pickup AND NOT b.orders_paused AS business_offers_pickup,
    b.offers_delivery AND NOT b.orders_paused AS business_offers_delivery,
    b.offers_appointments AS business_offers_appointments
FROM promotions p
JOIN businesses b ON p.business_id = b.id
WHERE p.status = 'active'
  AND b.is_active = true
  AND p.starts_at <= NOW()
  AND p.ends_at >= NOW()
  AND (p.max_total_redemptions IS NULL OR p.current_redemptions < p.max_total_redemptions);

GRANT SELECT ON active_promotions_view TO anon, authenticated, service_role;

-- 5. Nearby deals carry min_level too ---------------------------------------
-- Same as 001, plus min_level (a new column needs DROP + CREATE).

DROP FUNCTION IF EXISTS get_nearby_promotions(DOUBLE PRECISION, DOUBLE PRECISION, INTEGER);
CREATE FUNCTION get_nearby_promotions(
    user_lat DOUBLE PRECISION,
    user_lng DOUBLE PRECISION,
    radius_meters INTEGER DEFAULT 5000
)
RETURNS TABLE (
    promotion_id UUID,
    title TEXT,
    description TEXT,
    image_url TEXT,
    discount_type TEXT,
    discount_value NUMERIC,
    business_name TEXT,
    business_logo TEXT,
    business_category business_category,
    latitude DOUBLE PRECISION,
    longitude DOUBLE PRECISION,
    distance_meters DOUBLE PRECISION,
    starts_at TIMESTAMPTZ,
    ends_at TIMESTAMPTZ,
    geofence_radius INTEGER,
    min_level SMALLINT
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        p.id AS promotion_id,
        p.title,
        p.description,
        p.image_url,
        p.discount_type,
        p.discount_value,
        b.name AS business_name,
        b.logo_url AS business_logo,
        b.category AS business_category,
        ST_Y(b.location::geometry) AS latitude,
        ST_X(b.location::geometry) AS longitude,
        ST_Distance(
            b.location,
            ST_SetSRID(ST_MakePoint(user_lng, user_lat), 4326)::geography
        ) AS distance_meters,
        p.starts_at,
        p.ends_at,
        b.geofence_radius_meters AS geofence_radius,
        p.min_level
    FROM promotions p
    JOIN businesses b ON p.business_id = b.id
    WHERE p.status = 'active'
      AND b.is_active = true
      AND p.starts_at <= NOW()
      AND p.ends_at >= NOW()
      AND (p.max_total_redemptions IS NULL OR p.current_redemptions < p.max_total_redemptions)
      AND ST_DWithin(
          b.location,
          ST_SetSRID(ST_MakePoint(user_lng, user_lat), 4326)::geography,
          radius_meters
      )
    ORDER BY distance_meters ASC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions;

GRANT EXECUTE ON FUNCTION get_nearby_promotions(DOUBLE PRECISION, DOUBLE PRECISION, INTEGER) TO anon, authenticated, service_role;
