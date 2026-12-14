-- =====================================================================
-- Promofy: everything the live database still needs, in one file.
-- Paste it all into Supabase → SQL Editor → Run. Safe to run more than once.
--
--   020  pedidos para recoger y a domicilio, citas con profesionales,
--        promociones por modalidad (en el local, recoger, domicilio, citas)
--        y envío gratis
--
-- 004–019 are already on the live database (applied December 2026).
--
-- Generated from supabase/migrations/ by scripts/build-pending-sql.sh;
-- edit the migrations, not this file.
-- =====================================================================


-- ─────────────────────────────── 020_orders_appointments ───────────────────────────────

-- =====================================================================
-- 020  Pedidos para recoger, a domicilio y citas con profesionales
--
--   * Each business chooses how its customers can buy, besides coming in
--     with a coupon: orders to pick up ("para recoger"), orders delivered
--     by the business's own couriers ("a domicilio"), and appointments with
--     its professionals ("citas": barber, spa, dentist…).
--   * Orders are made from the business's menu. Prices, discounts and the
--     delivery fee are worked out here from the database, never taken from
--     the app. The customer pays the business on pickup or delivery (cash,
--     card or transfer): Promofy charges no commission.
--   * Appointments: a service from the menu with a duration, a professional
--     (or "cualquiera"), and a time among the free slots. The business
--     confirms or declines (or confirms automatically).
--   * Promotions say where they apply: en el local (coupon), para recoger,
--     a domicilio, citas. New offer: envío gratis. Optional minimum order.
--   * Customers and owners only read orders and appointments; every change
--     goes through the functions below. Both tables are live (Realtime).
-- Safe to run more than once.
-- =====================================================================

-- 1. What each business offers --------------------------------------------

ALTER TABLE businesses ADD COLUMN IF NOT EXISTS offers_pickup BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE businesses ADD COLUMN IF NOT EXISTS offers_delivery BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE businesses ADD COLUMN IF NOT EXISTS offers_appointments BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE businesses ADD COLUMN IF NOT EXISTS orders_paused BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE businesses ADD COLUMN IF NOT EXISTS delivery_radius_km NUMERIC(5, 1) NOT NULL DEFAULT 3;
ALTER TABLE businesses ADD COLUMN IF NOT EXISTS delivery_fee NUMERIC(10, 2) NOT NULL DEFAULT 0;
ALTER TABLE businesses ADD COLUMN IF NOT EXISTS delivery_min_order NUMERIC(10, 2) NOT NULL DEFAULT 0;
ALTER TABLE businesses ADD COLUMN IF NOT EXISTS pickup_minutes SMALLINT NOT NULL DEFAULT 20;
ALTER TABLE businesses ADD COLUMN IF NOT EXISTS delivery_minutes SMALLINT NOT NULL DEFAULT 45;
ALTER TABLE businesses ADD COLUMN IF NOT EXISTS payment_methods TEXT[] NOT NULL DEFAULT '{cash,card}';
ALTER TABLE businesses ADD COLUMN IF NOT EXISTS slot_minutes SMALLINT NOT NULL DEFAULT 30;
ALTER TABLE businesses ADD COLUMN IF NOT EXISTS booking_lead_minutes SMALLINT NOT NULL DEFAULT 60;
ALTER TABLE businesses ADD COLUMN IF NOT EXISTS booking_days_ahead SMALLINT NOT NULL DEFAULT 30;
ALTER TABLE businesses ADD COLUMN IF NOT EXISTS auto_confirm_appointments BOOLEAN NOT NULL DEFAULT false;

ALTER TABLE businesses DROP CONSTRAINT IF EXISTS businesses_fulfillment_check;
ALTER TABLE businesses ADD CONSTRAINT businesses_fulfillment_check CHECK (
    delivery_radius_km BETWEEN 0.5 AND 50
    AND delivery_fee >= 0 AND delivery_fee < 10000
    AND delivery_min_order >= 0 AND delivery_min_order < 100000
    AND pickup_minutes BETWEEN 5 AND 240
    AND delivery_minutes BETWEEN 10 AND 240
    AND cardinality(payment_methods) >= 1
    AND payment_methods <@ ARRAY['cash', 'card', 'transfer']
    AND slot_minutes IN (10, 15, 20, 30, 45, 60, 90, 120)
    AND booking_lead_minutes BETWEEN 0 AND 10080
    AND booking_days_ahead BETWEEN 1 AND 180
);

-- 2. Services: a menu item with a duration can be booked -----------------

ALTER TABLE menu_items ADD COLUMN IF NOT EXISTS duration_minutes SMALLINT;
ALTER TABLE menu_items DROP CONSTRAINT IF EXISTS menu_items_duration_check;
ALTER TABLE menu_items ADD CONSTRAINT menu_items_duration_check
    CHECK (duration_minutes IS NULL OR duration_minutes BETWEEN 5 AND 600);

-- 3. Professionals --------------------------------------------------------

CREATE TABLE IF NOT EXISTS business_staff (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id UUID NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
    name TEXT NOT NULL CHECK (char_length(btrim(name)) BETWEEN 1 AND 80),
    title TEXT CHECK (title IS NULL OR char_length(title) <= 80),
    bio TEXT CHECK (bio IS NULL OR char_length(bio) <= 300),
    photo_url TEXT CHECK (photo_url IS NULL OR (char_length(photo_url) <= 1000 AND photo_url ~* '^https://')),
    -- Same shape as businesses.operating_hours; empty = the business's hours.
    hours JSONB NOT NULL DEFAULT '{}',
    -- Services this person does; empty = all of them.
    service_ids UUID[] NOT NULL DEFAULT '{}',
    active BOOLEAN NOT NULL DEFAULT true,
    sort_order INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS business_staff_business ON business_staff(business_id, sort_order, created_at);

ALTER TABLE business_staff ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Anyone reads active staff of active businesses" ON business_staff;
CREATE POLICY "Anyone reads active staff of active businesses" ON business_staff
    FOR SELECT USING (
        (active AND EXISTS (SELECT 1 FROM businesses b WHERE b.id = business_staff.business_id AND b.is_active))
        OR EXISTS (SELECT 1 FROM businesses b WHERE b.id = business_staff.business_id AND b.owner_id = auth.uid())
    );

DROP POLICY IF EXISTS "Owners manage their staff" ON business_staff;
CREATE POLICY "Owners manage their staff" ON business_staff
    FOR ALL TO authenticated
    USING (EXISTS (SELECT 1 FROM businesses b WHERE b.id = business_staff.business_id AND b.owner_id = auth.uid()))
    WITH CHECK (EXISTS (SELECT 1 FROM businesses b WHERE b.id = business_staff.business_id AND b.owner_id = auth.uid()));

GRANT SELECT ON business_staff TO anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON business_staff TO authenticated;

CREATE OR REPLACE FUNCTION business_staff_guard()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
    NEW.updated_at := now();
    NEW.name := btrim(NEW.name);
    NEW.title := nullif(btrim(coalesce(NEW.title, '')), '');
    NEW.bio := nullif(btrim(coalesce(NEW.bio, '')), '');
    IF jsonb_typeof(NEW.hours) IS DISTINCT FROM 'object' THEN
        NEW.hours := '{}';
    END IF;
    IF TG_OP = 'INSERT' AND (SELECT count(*) FROM business_staff WHERE business_id = NEW.business_id) >= 50 THEN
        RAISE EXCEPTION 'Puedes tener como máximo 50 profesionales por negocio';
    END IF;
    IF TG_OP = 'UPDATE' AND NEW.business_id <> OLD.business_id THEN
        RAISE EXCEPTION 'No se puede mover a un profesional a otro negocio';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS business_staff_guard ON business_staff;
CREATE TRIGGER business_staff_guard
    BEFORE INSERT OR UPDATE ON business_staff
    FOR EACH ROW EXECUTE FUNCTION business_staff_guard();

-- 4. Promotions: where they apply, free delivery, minimum order -----------

ALTER TABLE promotions ADD COLUMN IF NOT EXISTS channels TEXT[] NOT NULL DEFAULT '{in_store}';
ALTER TABLE promotions ADD COLUMN IF NOT EXISTS min_order NUMERIC(10, 2);

ALTER TABLE promotions DROP CONSTRAINT IF EXISTS promotions_channels_check;
ALTER TABLE promotions ADD CONSTRAINT promotions_channels_check CHECK (
    cardinality(channels) >= 1
    AND channels <@ ARRAY['in_store', 'pickup', 'delivery', 'appointment']
    AND (min_order IS NULL OR (min_order >= 0 AND min_order < 100000))
);

ALTER TABLE promotions DROP CONSTRAINT IF EXISTS promotions_discount_type_check;
ALTER TABLE promotions ADD CONSTRAINT promotions_discount_type_check
    CHECK (discount_type IN ('percentage', 'fixed', 'bogo', 'three_for_two', 'free_item', 'birthday', 'free_delivery', 'custom'));

-- Free delivery only makes sense for delivery; no channel twice.
CREATE OR REPLACE FUNCTION promotions_channels_guard()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
    IF NEW.discount_type = 'free_delivery' THEN
        NEW.channels := ARRAY['delivery'];
    ELSE
        NEW.channels := ARRAY(SELECT DISTINCT unnest(NEW.channels) ORDER BY 1);
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS promotions_channels_guard ON promotions;
CREATE TRIGGER promotions_channels_guard
    BEFORE INSERT OR UPDATE OF channels, discount_type ON promotions
    FOR EACH ROW EXECUTE FUNCTION promotions_channels_guard();

-- A coupon to show in the store only for deals that apply in the store.
CREATE OR REPLACE FUNCTION redemptions_in_store_only()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM promotions p
                WHERE p.id = NEW.promotion_id AND NOT ('in_store' = ANY(p.channels))) THEN
        RAISE EXCEPTION 'Esta promoción es para pedidos o citas desde la app, no para canjear en el local'
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS redemptions_in_store_only ON redemptions;
CREATE TRIGGER redemptions_in_store_only
    BEFORE INSERT ON redemptions
    FOR EACH ROW EXECUTE FUNCTION redemptions_in_store_only();

-- The deal view lists p.*, so it is rebuilt to take in the new columns,
-- plus what the business offers (same definition as 017 otherwise).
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

-- 5. Orders and appointments ------------------------------------------------

CREATE TABLE IF NOT EXISTS orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id UUID NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
    consumer_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    number INTEGER NOT NULL,
    mode TEXT NOT NULL CHECK (mode IN ('pickup', 'delivery')),
    status TEXT NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending', 'accepted', 'ready', 'on_the_way', 'completed', 'rejected', 'cancelled')),
    -- [{id, name, price, qty, total}] as they were when ordered.
    items JSONB NOT NULL,
    item_count INTEGER NOT NULL,
    subtotal NUMERIC(10, 2) NOT NULL,
    discount NUMERIC(10, 2) NOT NULL DEFAULT 0,
    delivery_fee NUMERIC(10, 2) NOT NULL DEFAULT 0,
    total NUMERIC(10, 2) NOT NULL,
    currency TEXT NOT NULL DEFAULT 'MXN',
    promotion_id UUID REFERENCES promotions(id) ON DELETE SET NULL,
    promotion_title TEXT,
    -- True when the business applies the deal by hand when charging.
    promotion_manual BOOLEAN NOT NULL DEFAULT false,
    scheduled_for TIMESTAMPTZ,
    eta TIMESTAMPTZ,
    customer_name TEXT NOT NULL,
    customer_phone TEXT,
    delivery_address TEXT,
    delivery_reference TEXT,
    delivery_location GEOGRAPHY(POINT, 4326),
    delivery_distance_m INTEGER,
    payment_method TEXT NOT NULL CHECK (payment_method IN ('cash', 'card', 'transfer')),
    pay_with NUMERIC(10, 2),
    notes TEXT CHECK (notes IS NULL OR char_length(notes) <= 500),
    status_note TEXT CHECK (status_note IS NULL OR char_length(status_note) <= 200),
    accepted_at TIMESTAMPTZ,
    ready_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    cancelled_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (business_id, number)
);
CREATE INDEX IF NOT EXISTS orders_business ON orders(business_id, created_at DESC);
CREATE INDEX IF NOT EXISTS orders_business_open ON orders(business_id, status)
    WHERE status IN ('pending', 'accepted', 'ready', 'on_the_way');
CREATE INDEX IF NOT EXISTS orders_consumer ON orders(consumer_id, created_at DESC);
CREATE INDEX IF NOT EXISTS orders_promotion ON orders(promotion_id) WHERE promotion_id IS NOT NULL;

CREATE TABLE IF NOT EXISTS appointments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id UUID NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
    consumer_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    staff_id UUID REFERENCES business_staff(id) ON DELETE SET NULL,
    staff_name TEXT,
    service_id UUID REFERENCES menu_items(id) ON DELETE SET NULL,
    service_name TEXT NOT NULL,
    duration_minutes SMALLINT NOT NULL,
    price NUMERIC(10, 2),
    discount NUMERIC(10, 2) NOT NULL DEFAULT 0,
    total NUMERIC(10, 2),
    currency TEXT NOT NULL DEFAULT 'MXN',
    promotion_id UUID REFERENCES promotions(id) ON DELETE SET NULL,
    promotion_title TEXT,
    promotion_manual BOOLEAN NOT NULL DEFAULT false,
    starts_at TIMESTAMPTZ NOT NULL,
    ends_at TIMESTAMPTZ NOT NULL,
    status TEXT NOT NULL DEFAULT 'requested'
        CHECK (status IN ('requested', 'confirmed', 'completed', 'no_show', 'declined', 'cancelled')),
    customer_name TEXT NOT NULL,
    customer_phone TEXT,
    notes TEXT CHECK (notes IS NULL OR char_length(notes) <= 500),
    status_note TEXT CHECK (status_note IS NULL OR char_length(status_note) <= 200),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK (ends_at > starts_at)
);
CREATE INDEX IF NOT EXISTS appointments_business_time ON appointments(business_id, starts_at);
CREATE INDEX IF NOT EXISTS appointments_staff_time ON appointments(staff_id, starts_at) WHERE staff_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS appointments_consumer ON appointments(consumer_id, starts_at DESC);
CREATE INDEX IF NOT EXISTS appointments_promotion ON appointments(promotion_id) WHERE promotion_id IS NOT NULL;

DROP TRIGGER IF EXISTS update_orders_updated_at ON orders;
CREATE TRIGGER update_orders_updated_at
    BEFORE UPDATE ON orders
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();
DROP TRIGGER IF EXISTS update_appointments_updated_at ON appointments;
CREATE TRIGGER update_appointments_updated_at
    BEFORE UPDATE ON appointments
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE appointments ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Read own or business orders" ON orders;
CREATE POLICY "Read own or business orders" ON orders
    FOR SELECT TO authenticated USING (
        consumer_id = auth.uid()
        OR EXISTS (SELECT 1 FROM businesses b WHERE b.id = orders.business_id AND b.owner_id = auth.uid())
    );
DROP POLICY IF EXISTS "Read own or business appointments" ON appointments;
CREATE POLICY "Read own or business appointments" ON appointments
    FOR SELECT TO authenticated USING (
        consumer_id = auth.uid()
        OR EXISTS (SELECT 1 FROM businesses b WHERE b.id = appointments.business_id AND b.owner_id = auth.uid())
    );

REVOKE ALL ON orders, appointments FROM anon;
REVOKE INSERT, UPDATE, DELETE ON orders, appointments FROM authenticated;
GRANT SELECT ON orders, appointments TO authenticated;

-- Live updates for the business's order board and the customer's tracker.
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
        IF NOT EXISTS (SELECT 1 FROM pg_publication_tables
                        WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'orders') THEN
            ALTER PUBLICATION supabase_realtime ADD TABLE public.orders;
        END IF;
        IF NOT EXISTS (SELECT 1 FROM pg_publication_tables
                        WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'appointments') THEN
            ALTER PUBLICATION supabase_realtime ADD TABLE public.appointments;
        END IF;
    END IF;
END $$;

-- 6. Helpers: time zone, opening hours ------------------------------------

CREATE SCHEMA IF NOT EXISTS private;
REVOKE ALL ON SCHEMA private FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION business_timezone(p_country TEXT)
RETURNS TEXT
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT CASE upper(coalesce(p_country, ''))
        WHEN 'ES' THEN 'Europe/Madrid'
        WHEN 'FR' THEN 'Europe/Paris'
        WHEN 'CO' THEN 'America/Bogota'
        WHEN 'MA' THEN 'Africa/Casablanca'
        ELSE 'America/Mexico_City'
    END;
$$;

CREATE OR REPLACE FUNCTION business_currency(p_country TEXT)
RETURNS TEXT
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT CASE upper(coalesce(p_country, ''))
        WHEN 'ES' THEN 'EUR' WHEN 'FR' THEN 'EUR' WHEN 'CO' THEN 'COP' WHEN 'MA' THEN 'MAD'
        ELSE 'MXN'
    END;
$$;

CREATE OR REPLACE FUNCTION weekday_key(p_date DATE)
RETURNS TEXT
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT (ARRAY['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'])
           [extract(isodow FROM p_date)::int];
$$;

-- Opening window of one day as minutes from midnight. Closing at or before
-- opening means past midnight (20:00–02:00) or 24 hours (09:00–09:00).
-- Both NULL when closed or not set.
CREATE OR REPLACE FUNCTION hours_window(p_hours JSONB, p_day TEXT, OUT open_min INT, OUT close_min INT)
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    d JSONB;
    o TEXT;
    c TEXT;
BEGIN
    d := p_hours -> p_day;
    IF d IS NULL OR jsonb_typeof(d) <> 'object' OR coalesce((d ->> 'closed')::text, 'false') = 'true' THEN
        RETURN;
    END IF;
    o := d ->> 'open';
    c := d ->> 'close';
    IF o IS NULL OR c IS NULL OR o !~ '^\d{1,2}:\d{2}' OR c !~ '^\d{1,2}:\d{2}' THEN
        RETURN;
    END IF;
    open_min := split_part(o, ':', 1)::int * 60 + left(split_part(o, ':', 2), 2)::int;
    close_min := split_part(c, ':', 1)::int * 60 + left(split_part(c, ':', 2), 2)::int;
    IF open_min > 1440 OR close_min > 1440 THEN
        open_min := NULL;
        close_min := NULL;
        RETURN;
    END IF;
    IF close_min <= open_min THEN
        close_min := close_min + 1440;
    END IF;
END;
$$;

CREATE OR REPLACE FUNCTION has_hours(p_hours JSONB)
RETURNS BOOLEAN
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT EXISTS (
        SELECT 1 FROM unnest(ARRAY['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday']) d
         WHERE (hours_window(coalesce(p_hours, '{}'), d)).open_min IS NOT NULL
    );
$$;

-- Open at that moment? True when the business hasn't set its hours.
CREATE OR REPLACE FUNCTION business_open_at(p_hours JSONB, p_tz TEXT, p_at TIMESTAMPTZ)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    loc TIMESTAMP := p_at AT TIME ZONE p_tz;
    t INT := extract(hour FROM loc)::int * 60 + extract(minute FROM loc)::int;
    w RECORD;
BEGIN
    IF NOT has_hours(p_hours) THEN
        RETURN true;
    END IF;
    SELECT * INTO w FROM hours_window(p_hours, weekday_key(loc::date));
    IF w.open_min IS NOT NULL AND t >= w.open_min AND t < w.close_min THEN
        RETURN true;
    END IF;
    SELECT * INTO w FROM hours_window(p_hours, weekday_key(loc::date - 1));
    IF w.open_min IS NOT NULL AND w.close_min > 1440 AND t + 1440 < w.close_min THEN
        RETURN true;
    END IF;
    RETURN false;
END;
$$;

-- How many times this person has used (or holds) a promotion, whichever way.
CREATE OR REPLACE FUNCTION private.promotion_uses(p_promotion_id UUID, p_uid UUID, p_birthday BOOLEAN)
RETURNS INTEGER
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT
        (SELECT count(*) FROM redemptions r
          WHERE r.promotion_id = p_promotion_id AND r.consumer_id = p_uid
            AND r.status IN ('claimed', 'redeemed')
            AND (NOT p_birthday OR r.claimed_at > now() - INTERVAL '300 days'))::int
      + (SELECT count(*) FROM orders o
          WHERE o.promotion_id = p_promotion_id AND o.consumer_id = p_uid
            AND o.status NOT IN ('rejected', 'cancelled')
            AND (NOT p_birthday OR o.created_at > now() - INTERVAL '300 days'))::int
      + (SELECT count(*) FROM appointments a
          WHERE a.promotion_id = p_promotion_id AND a.consumer_id = p_uid
            AND a.status NOT IN ('declined', 'cancelled', 'no_show')
            AND (NOT p_birthday OR a.created_at > now() - INTERVAL '300 days'))::int;
$$;

-- Common checks on a promotion used in an order or appointment. Returns an
-- error message, or NULL when it can be used.
CREATE OR REPLACE FUNCTION private.promotion_problem(p promotions, p_channel TEXT, p_uid UUID)
RETURNS TEXT
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_bm SMALLINT;
    v_bd SMALLINT;
BEGIN
    IF p.id IS NULL OR p.status::text <> 'active' OR p.starts_at > now() OR p.ends_at < now() THEN
        RETURN 'Esta promoción ya no está disponible';
    END IF;
    IF NOT (p_channel = ANY(p.channels)) THEN
        RETURN CASE p_channel
            WHEN 'pickup' THEN 'Esta promoción no aplica para pedidos para recoger'
            WHEN 'delivery' THEN 'Esta promoción no aplica para pedidos a domicilio'
            ELSE 'Esta promoción no aplica para citas' END;
    END IF;
    IF p.max_total_redemptions IS NOT NULL AND p.current_redemptions >= p.max_total_redemptions THEN
        RETURN 'Esta promoción se agotó';
    END IF;
    IF p_uid IS NOT NULL THEN
        IF p.discount_type = 'birthday' THEN
            SELECT birthday_month, birthday_day INTO v_bm, v_bd FROM profiles WHERE id = p_uid;
            IF v_bm IS NULL THEN
                RETURN 'Agrega tu cumpleaños en tu cuenta para usar esta promoción';
            END IF;
            IF abs(nearest_birthday(v_bm, v_bd) - current_date) > 7 THEN
                RETURN 'Esta promoción es para la semana de tu cumpleaños';
            END IF;
        END IF;
        IF private.promotion_uses(p.id, p_uid, p.discount_type = 'birthday') >= coalesce(p.max_per_user, 1) THEN
            RETURN 'Ya usaste esta promoción';
        END IF;
    END IF;
    RETURN NULL;
END;
$$;

-- 7. Prices of an order (never trusted from the app) -----------------------

CREATE OR REPLACE FUNCTION private.order_price(
    p_uid UUID,
    p_business_id UUID,
    p_mode TEXT,
    p_items JSONB,
    p_promotion_id UUID,
    p_lat DOUBLE PRECISION,
    p_lng DOUBLE PRECISION
)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
    b RECORD;
    p promotions;
    v_lines JSONB;
    v_wanted INT;
    v_found INT;
    v_count INT;
    v_subtotal NUMERIC(10, 2);
    v_fee NUMERIC(10, 2) := 0;
    v_fee_waived NUMERIC(10, 2) := 0;
    v_discount NUMERIC(10, 2) := 0;
    v_manual BOOLEAN := false;
    v_dist DOUBLE PRECISION;
    v_problem TEXT;
    v_item_qty INT := 0;
    v_item_price NUMERIC(10, 2) := 0;
    v_item_name TEXT;
    v_n INT;
    v_cur TEXT;
BEGIN
    SELECT * INTO b FROM businesses WHERE id = p_business_id AND is_active AND onboarding_status = 'live';
    IF b.id IS NULL THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Este negocio no está disponible');
    END IF;
    v_cur := business_currency(b.country);
    IF p_mode = 'pickup' AND NOT b.offers_pickup THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Este negocio no tiene pedidos para recoger');
    ELSIF p_mode = 'delivery' AND NOT b.offers_delivery THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Este negocio no tiene entrega a domicilio');
    ELSIF p_mode IS NULL OR p_mode NOT IN ('pickup', 'delivery') THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Elige para recoger o a domicilio');
    END IF;
    IF b.orders_paused THEN
        RETURN jsonb_build_object('ok', false, 'error', 'El negocio no está recibiendo pedidos en este momento');
    END IF;

    IF p_items IS NULL OR jsonb_typeof(p_items) <> 'array' OR jsonb_array_length(p_items) = 0 THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Tu pedido está vacío');
    END IF;
    IF jsonb_array_length(p_items) > 50 THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Máximo 50 productos distintos por pedido');
    END IF;
    IF EXISTS (SELECT 1 FROM jsonb_array_elements(p_items) e
                WHERE coalesce(e ->> 'id', '') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                   OR coalesce(e ->> 'qty', '1') !~ '^\d{1,3}$') THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Pedido no válido');
    END IF;

    WITH req AS (
        SELECT (e ->> 'id')::uuid AS id, sum(least(greatest(coalesce((e ->> 'qty')::int, 1), 1), 50))::int AS qty
          FROM jsonb_array_elements(p_items) e
         GROUP BY 1
    ),
    hit AS (
        SELECT m.id, m.name, m.price, req.qty
          FROM req
          JOIN menu_items m ON m.id = req.id
         WHERE m.business_id = b.id AND m.is_available AND m.price IS NOT NULL AND m.duration_minutes IS NULL
    )
    SELECT (SELECT count(*) FROM req),
           count(*),
           coalesce(sum(hit.qty), 0),
           coalesce(sum(hit.price * hit.qty), 0),
           coalesce(jsonb_agg(jsonb_build_object('id', hit.id, 'name', hit.name, 'price', hit.price,
                                                 'qty', hit.qty, 'total', hit.price * hit.qty)
                              ORDER BY hit.name), '[]')
      INTO v_wanted, v_found, v_count, v_subtotal, v_lines
      FROM hit;

    IF v_found < v_wanted THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Algún producto ya no está disponible. Revisa tu pedido.');
    END IF;
    IF v_count > 100 THEN
        RETURN jsonb_build_object('ok', false, 'error', 'Máximo 100 piezas por pedido');
    END IF;

    IF p_mode = 'delivery' THEN
        IF p_lat IS NULL OR p_lng IS NULL OR p_lat NOT BETWEEN -90 AND 90 OR p_lng NOT BETWEEN -180 AND 180 THEN
            RETURN jsonb_build_object('ok', false, 'error', 'Indica a dónde te lo llevamos');
        END IF;
        v_dist := ST_Distance(b.location, ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)::geography);
        IF v_dist > b.delivery_radius_km * 1000 THEN
            RETURN jsonb_build_object('ok', false, 'error',
                format('Tu dirección está fuera de la zona de entrega (%s km)', trim(to_char(b.delivery_radius_km, 'FM990.0'))),
                'distance_m', round(v_dist));
        END IF;
        IF v_subtotal < b.delivery_min_order THEN
            RETURN jsonb_build_object('ok', false, 'error',
                format('El pedido mínimo a domicilio es de %s', trim(to_char(b.delivery_min_order, 'FM999990.00'))),
                'min_order', b.delivery_min_order, 'subtotal', v_subtotal);
        END IF;
        v_fee := b.delivery_fee;
    END IF;

    IF p_promotion_id IS NOT NULL THEN
        SELECT * INTO p FROM promotions WHERE id = p_promotion_id AND business_id = b.id;
        v_problem := private.promotion_problem(p, p_mode, p_uid);
        IF v_problem IS NOT NULL THEN
            RETURN jsonb_build_object('ok', false, 'error', v_problem, 'promotion_error', true);
        END IF;
        IF p.min_order IS NOT NULL AND v_subtotal < p.min_order THEN
            RETURN jsonb_build_object('ok', false, 'promotion_error', true, 'error',
                format('Esta promoción es para pedidos desde %s', trim(to_char(p.min_order, 'FM999990.00'))));
        END IF;

        IF p.menu_item_id IS NOT NULL THEN
            SELECT coalesce((l ->> 'qty')::int, 0), coalesce((l ->> 'price')::numeric, 0)
              INTO v_item_qty, v_item_price
              FROM jsonb_array_elements(v_lines) l
             WHERE (l ->> 'id')::uuid = p.menu_item_id;
            v_item_qty := coalesce(v_item_qty, 0);
            SELECT name INTO v_item_name FROM menu_items WHERE id = p.menu_item_id;
            IF v_item_qty = 0 AND p.discount_type IN ('percentage', 'fixed', 'bogo', 'three_for_two', 'free_item') THEN
                RETURN jsonb_build_object('ok', false, 'promotion_error', true,
                    'needs_item', p.menu_item_id,
                    'error', format('Agrega «%s» a tu pedido para usar esta promoción', coalesce(v_item_name, 'el producto')));
            END IF;
        END IF;

        CASE p.discount_type
            WHEN 'percentage' THEN
                v_discount := round(
                    (CASE WHEN p.menu_item_id IS NOT NULL THEN v_item_price * v_item_qty ELSE v_subtotal END)
                    * least(greatest(coalesce(p.discount_value, 0), 0), 100) / 100, 2);
            WHEN 'fixed' THEN
                v_discount := least(greatest(coalesce(p.discount_value, 0), 0),
                                    CASE WHEN p.menu_item_id IS NOT NULL THEN v_item_price ELSE v_subtotal END);
            WHEN 'bogo', 'three_for_two' THEN
                v_n := CASE p.discount_type WHEN 'bogo' THEN 2 ELSE 3 END;
                IF p.menu_item_id IS NOT NULL THEN
                    v_discount := (v_item_qty / v_n) * v_item_price;
                ELSE
                    -- Every second (third) piece is free, the cheaper ones first.
                    SELECT coalesce(sum(price) FILTER (WHERE rn % v_n = 0), 0) INTO v_discount
                      FROM (
                          SELECT (l ->> 'price')::numeric AS price,
                                 row_number() OVER (ORDER BY (l ->> 'price')::numeric DESC) AS rn
                            FROM jsonb_array_elements(v_lines) l,
                                 generate_series(1, (l ->> 'qty')::int)
                      ) u;
                END IF;
            WHEN 'free_item' THEN
                IF p.menu_item_id IS NOT NULL THEN
                    v_discount := v_item_price;
                ELSE
                    v_manual := true;
                END IF;
            WHEN 'free_delivery' THEN
                v_fee_waived := v_fee;
                v_fee := 0;
            WHEN 'birthday' THEN
                IF p.menu_item_id IS NOT NULL AND v_item_qty > 0 THEN
                    v_discount := v_item_price;
                ELSIF coalesce(p.discount_value, 0) > 0 THEN
                    v_discount := round(v_subtotal * least(p.discount_value, 100) / 100, 2);
                ELSE
                    v_manual := true;
                END IF;
            ELSE
                v_manual := true;
        END CASE;
        v_discount := least(greatest(v_discount, 0), v_subtotal);
    END IF;

    RETURN jsonb_build_object(
        'ok', true,
        'lines', v_lines,
        'item_count', v_count,
        'subtotal', v_subtotal,
        'discount', v_discount,
        'delivery_fee', v_fee,
        'delivery_fee_waived', v_fee_waived,
        'total', v_subtotal - v_discount + v_fee,
        'currency', v_cur,
        'promotion_title', CASE WHEN p_promotion_id IS NOT NULL THEN p.title END,
        'promotion_manual', v_manual,
        'distance_m', CASE WHEN v_dist IS NOT NULL THEN round(v_dist) END,
        'eta_minutes', CASE p_mode WHEN 'delivery' THEN b.delivery_minutes ELSE b.pickup_minutes END
    );
END;
$$;

REVOKE ALL ON FUNCTION private.order_price(UUID, UUID, TEXT, JSONB, UUID, DOUBLE PRECISION, DOUBLE PRECISION) FROM PUBLIC;
REVOKE ALL ON FUNCTION private.promotion_problem(promotions, TEXT, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION private.promotion_uses(UUID, UUID, BOOLEAN) FROM PUBLIC;

-- Totals before ordering (the app shows them as the cart changes).
CREATE OR REPLACE FUNCTION quote_order(
    p_business_id UUID,
    p_mode TEXT,
    p_items JSONB,
    p_promotion_id UUID DEFAULT NULL,
    p_lat DOUBLE PRECISION DEFAULT NULL,
    p_lng DOUBLE PRECISION DEFAULT NULL
)
RETURNS JSONB
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT private.order_price(auth.uid(), p_business_id, p_mode, p_items, p_promotion_id, p_lat, p_lng);
$$;

REVOKE ALL ON FUNCTION quote_order(UUID, TEXT, JSONB, UUID, DOUBLE PRECISION, DOUBLE PRECISION) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION quote_order(UUID, TEXT, JSONB, UUID, DOUBLE PRECISION, DOUBLE PRECISION) TO anon, authenticated;

-- 8. Placing and handling orders --------------------------------------------

CREATE OR REPLACE FUNCTION place_order(
    p_business_id UUID,
    p_mode TEXT,
    p_items JSONB,
    p_promotion_id UUID DEFAULT NULL,
    p_scheduled_for TIMESTAMPTZ DEFAULT NULL,
    p_customer_name TEXT DEFAULT NULL,
    p_customer_phone TEXT DEFAULT NULL,
    p_address TEXT DEFAULT NULL,
    p_address_reference TEXT DEFAULT NULL,
    p_lat DOUBLE PRECISION DEFAULT NULL,
    p_lng DOUBLE PRECISION DEFAULT NULL,
    p_payment_method TEXT DEFAULT 'cash',
    p_pay_with NUMERIC DEFAULT NULL,
    p_notes TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
    v_uid UUID := auth.uid();
    b RECORD;
    q JSONB;
    v_name TEXT := nullif(btrim(coalesce(p_customer_name, '')), '');
    v_phone TEXT := nullif(btrim(coalesce(p_customer_phone, '')), '');
    v_address TEXT := nullif(btrim(coalesce(p_address, '')), '');
    v_ref TEXT := nullif(btrim(coalesce(p_address_reference, '')), '');
    v_notes TEXT := nullif(btrim(coalesce(p_notes, '')), '');
    v_tz TEXT;
    v_eta TIMESTAMPTZ;
    v_number INT;
    v_id UUID;
BEGIN
    IF v_uid IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Inicia sesión para hacer tu pedido');
    END IF;
    INSERT INTO profiles (id) SELECT v_uid WHERE EXISTS (SELECT 1 FROM auth.users WHERE id = v_uid)
    ON CONFLICT (id) DO NOTHING;

    -- One order at a time per business, so numbers never clash.
    SELECT * INTO b FROM businesses WHERE id = p_business_id FOR UPDATE;
    IF b.id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Este negocio no está disponible');
    END IF;

    IF (SELECT count(*) FROM orders WHERE consumer_id = v_uid AND business_id = b.id
           AND status IN ('pending', 'accepted', 'ready', 'on_the_way')) >= 3 THEN
        RETURN jsonb_build_object('success', false, 'error', 'Ya tienes 3 pedidos en curso en este negocio');
    END IF;
    IF (SELECT count(*) FROM orders WHERE consumer_id = v_uid AND created_at > now() - INTERVAL '1 hour') >= 10 THEN
        RETURN jsonb_build_object('success', false, 'error', 'Demasiados pedidos seguidos. Inténtalo más tarde.');
    END IF;

    q := private.order_price(v_uid, b.id, p_mode, p_items, p_promotion_id, p_lat, p_lng);
    IF NOT (q ->> 'ok')::boolean THEN
        RETURN q - 'ok' || jsonb_build_object('success', false);
    END IF;

    IF v_name IS NULL THEN
        SELECT nullif(btrim(full_name), '') INTO v_name FROM profiles WHERE id = v_uid;
    END IF;
    IF v_name IS NULL OR char_length(v_name) NOT BETWEEN 2 AND 80 THEN
        RETURN jsonb_build_object('success', false, 'error', 'Escribe tu nombre');
    END IF;
    IF v_phone IS NOT NULL AND v_phone !~ '^[0-9 +().-]{7,20}$' THEN
        RETURN jsonb_build_object('success', false, 'error', 'Revisa tu teléfono');
    END IF;
    IF p_mode = 'delivery' THEN
        IF v_phone IS NULL THEN
            RETURN jsonb_build_object('success', false, 'error', 'Escribe tu teléfono para la entrega');
        END IF;
        IF v_address IS NULL OR char_length(v_address) NOT BETWEEN 5 AND 200 THEN
            RETURN jsonb_build_object('success', false, 'error', 'Escribe tu dirección (calle, número, colonia)');
        END IF;
        IF v_ref IS NOT NULL AND char_length(v_ref) > 200 THEN
            RETURN jsonb_build_object('success', false, 'error', 'Las indicaciones son demasiado largas');
        END IF;
    ELSE
        v_address := NULL;
        v_ref := NULL;
    END IF;
    IF p_payment_method IS NULL OR NOT (p_payment_method = ANY(b.payment_methods)) THEN
        RETURN jsonb_build_object('success', false, 'error', 'Elige una forma de pago que acepte el negocio');
    END IF;
    IF p_pay_with IS NOT NULL AND (p_payment_method <> 'cash' OR p_pay_with < (q ->> 'total')::numeric OR p_pay_with >= 100000) THEN
        RETURN jsonb_build_object('success', false, 'error', 'Revisa con cuánto vas a pagar');
    END IF;
    IF v_notes IS NOT NULL AND char_length(v_notes) > 500 THEN
        RETURN jsonb_build_object('success', false, 'error', 'La nota es demasiado larga');
    END IF;

    v_tz := business_timezone(b.country);
    IF p_scheduled_for IS NOT NULL THEN
        IF p_scheduled_for < now() + INTERVAL '10 minutes' OR p_scheduled_for > now() + INTERVAL '7 days' THEN
            RETURN jsonb_build_object('success', false, 'error', 'Elige una hora entre 10 minutos y 7 días a partir de ahora');
        END IF;
        IF NOT business_open_at(b.operating_hours, v_tz, p_scheduled_for) THEN
            RETURN jsonb_build_object('success', false, 'error', 'El negocio está cerrado a esa hora');
        END IF;
        v_eta := p_scheduled_for;
    ELSE
        IF NOT business_open_at(b.operating_hours, v_tz, now()) THEN
            RETURN jsonb_build_object('success', false, 'closed', true,
                'error', 'El negocio está cerrado ahora. Programa tu pedido para cuando abra.');
        END IF;
        v_eta := now() + make_interval(mins => (q ->> 'eta_minutes')::int);
    END IF;

    SELECT coalesce(max(number), 0) + 1 INTO v_number FROM orders WHERE business_id = b.id;

    INSERT INTO orders (
        business_id, consumer_id, number, mode, items, item_count, subtotal, discount, delivery_fee, total,
        currency, promotion_id, promotion_title, promotion_manual, scheduled_for, eta,
        customer_name, customer_phone, delivery_address, delivery_reference, delivery_location, delivery_distance_m,
        payment_method, pay_with, notes
    ) VALUES (
        b.id, v_uid, v_number, p_mode, q -> 'lines', (q ->> 'item_count')::int,
        (q ->> 'subtotal')::numeric, (q ->> 'discount')::numeric, (q ->> 'delivery_fee')::numeric, (q ->> 'total')::numeric,
        q ->> 'currency', p_promotion_id, q ->> 'promotion_title', coalesce((q ->> 'promotion_manual')::boolean, false),
        p_scheduled_for, v_eta,
        v_name, v_phone, v_address, v_ref,
        CASE WHEN p_mode = 'delivery' THEN ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)::geography END,
        (q ->> 'distance_m')::int,
        p_payment_method, p_pay_with, v_notes
    )
    RETURNING id INTO v_id;

    RETURN jsonb_build_object('success', true, 'id', v_id, 'number', v_number,
                              'total', (q ->> 'total')::numeric, 'eta', v_eta);
END;
$$;

REVOKE ALL ON FUNCTION place_order(UUID, TEXT, JSONB, UUID, TIMESTAMPTZ, TEXT, TEXT, TEXT, TEXT,
    DOUBLE PRECISION, DOUBLE PRECISION, TEXT, NUMERIC, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION place_order(UUID, TEXT, JSONB, UUID, TIMESTAMPTZ, TEXT, TEXT, TEXT, TEXT,
    DOUBLE PRECISION, DOUBLE PRECISION, TEXT, NUMERIC, TEXT) TO authenticated;

-- The business moves an order along:
--   pending → accepted | rejected
--   accepted → ready | on_the_way (delivery) | completed | cancelled
--   ready → on_the_way (delivery) | completed | cancelled
--   on_the_way → completed | cancelled
-- p_minutes, when accepting: how long it will take (5–240), else the usual.
CREATE OR REPLACE FUNCTION set_order_status(
    p_order_id UUID,
    p_status TEXT,
    p_note TEXT DEFAULT NULL,
    p_minutes INTEGER DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_uid UUID := auth.uid();
    o RECORD;
    v_ok BOOLEAN;
    v_note TEXT := nullif(btrim(coalesce(p_note, '')), '');
BEGIN
    SELECT ord.* INTO o FROM orders ord JOIN businesses biz ON biz.id = ord.business_id
     WHERE ord.id = p_order_id AND (biz.owner_id = v_uid OR is_admin())
     FOR UPDATE OF ord;
    IF o.id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Pedido no encontrado');
    END IF;
    IF v_note IS NOT NULL AND char_length(v_note) > 200 THEN
        RETURN jsonb_build_object('success', false, 'error', 'La nota es demasiado larga');
    END IF;

    v_ok := CASE o.status
        WHEN 'pending' THEN p_status IN ('accepted', 'rejected')
        WHEN 'accepted' THEN p_status IN ('ready', 'completed', 'cancelled') OR (p_status = 'on_the_way' AND o.mode = 'delivery')
        WHEN 'ready' THEN p_status IN ('completed', 'cancelled') OR (p_status = 'on_the_way' AND o.mode = 'delivery')
        WHEN 'on_the_way' THEN p_status IN ('completed', 'cancelled')
        ELSE false
    END;
    IF NOT v_ok THEN
        RETURN jsonb_build_object('success', false, 'error', 'Este pedido ya cambió de estado. Actualiza la lista.',
                                  'status', o.status);
    END IF;

    UPDATE orders SET
        status = p_status,
        status_note = coalesce(v_note, status_note),
        accepted_at = CASE WHEN p_status = 'accepted' THEN now() ELSE accepted_at END,
        eta = CASE WHEN p_status = 'accepted' AND p_minutes BETWEEN 5 AND 240 AND scheduled_for IS NULL
                   THEN now() + make_interval(mins => p_minutes) ELSE eta END,
        ready_at = CASE WHEN p_status IN ('ready', 'on_the_way') AND ready_at IS NULL THEN now() ELSE ready_at END,
        completed_at = CASE WHEN p_status = 'completed' THEN now() ELSE completed_at END,
        cancelled_at = CASE WHEN p_status IN ('rejected', 'cancelled') THEN now() ELSE cancelled_at END
     WHERE id = o.id;

    IF p_status = 'completed' AND o.promotion_id IS NOT NULL THEN
        UPDATE promotions SET current_redemptions = current_redemptions + 1 WHERE id = o.promotion_id;
    END IF;

    RETURN jsonb_build_object('success', true, 'status', p_status);
END;
$$;

REVOKE ALL ON FUNCTION set_order_status(UUID, TEXT, TEXT, INTEGER) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION set_order_status(UUID, TEXT, TEXT, INTEGER) TO authenticated;

-- The customer can cancel until the business accepts the order.
CREATE OR REPLACE FUNCTION cancel_my_order(p_order_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_uid UUID := auth.uid();
    o RECORD;
BEGIN
    SELECT * INTO o FROM orders WHERE id = p_order_id AND consumer_id = v_uid FOR UPDATE;
    IF o.id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Pedido no encontrado');
    END IF;
    IF o.status <> 'pending' THEN
        RETURN jsonb_build_object('success', false, 'status', o.status,
            'error', 'El negocio ya está preparando tu pedido. Llámale para cambiarlo.');
    END IF;
    UPDATE orders SET status = 'cancelled', cancelled_at = now(), status_note = 'Cancelado por el cliente'
     WHERE id = o.id;
    RETURN jsonb_build_object('success', true, 'status', 'cancelled');
END;
$$;

REVOKE ALL ON FUNCTION cancel_my_order(UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION cancel_my_order(UUID) TO authenticated;

-- 9. Appointments -----------------------------------------------------------

-- Every free (time, professional) pair of a service on a day. With no
-- professionals set up, the business itself takes one appointment at a time.
-- Without opening hours: Monday to Saturday, 9:00 to 19:00.
CREATE OR REPLACE FUNCTION private.free_slots(p_business_id UUID, p_service_id UUID, p_staff_id UUID, p_date DATE)
RETURNS TABLE (slot TIMESTAMPTZ, staff_id UUID)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    b RECORD;
    s RECORD;
    r RECORD;
    w RECORD;
    v_tz TEXT;
    v_day TEXT;
    v_has_staff BOOLEAN;
    v_hours JSONB;
    v_default JSONB := '{"monday":{"open":"09:00","close":"19:00"},"tuesday":{"open":"09:00","close":"19:00"},
        "wednesday":{"open":"09:00","close":"19:00"},"thursday":{"open":"09:00","close":"19:00"},
        "friday":{"open":"09:00","close":"19:00"},"saturday":{"open":"09:00","close":"19:00"}}';
    v_earliest TIMESTAMPTZ;
    v_latest TIMESTAMPTZ;
    t INT;
    st TIMESTAMPTZ;
    en TIMESTAMPTZ;
BEGIN
    SELECT * INTO b FROM businesses WHERE id = p_business_id AND is_active AND offers_appointments;
    IF b.id IS NULL OR p_date IS NULL THEN
        RETURN;
    END IF;
    SELECT * INTO s FROM menu_items
     WHERE id = p_service_id AND business_id = b.id AND is_available AND duration_minutes IS NOT NULL;
    IF s.id IS NULL THEN
        RETURN;
    END IF;

    v_tz := business_timezone(b.country);
    v_day := weekday_key(p_date);
    v_earliest := now() + make_interval(mins => b.booking_lead_minutes);
    v_latest := now() + make_interval(days => b.booking_days_ahead);
    IF (p_date + 1)::timestamp AT TIME ZONE v_tz < v_earliest OR p_date::timestamp AT TIME ZONE v_tz > v_latest THEN
        RETURN;
    END IF;
    v_has_staff := EXISTS (SELECT 1 FROM business_staff x WHERE x.business_id = b.id AND x.active);

    FOR r IN
        SELECT x.id, x.hours FROM business_staff x
         WHERE v_has_staff AND x.business_id = b.id AND x.active
           AND (cardinality(x.service_ids) = 0 OR s.id = ANY(x.service_ids))
           AND (p_staff_id IS NULL OR x.id = p_staff_id)
        UNION ALL
        SELECT NULL::uuid, '{}'::jsonb WHERE NOT v_has_staff
    LOOP
        v_hours := CASE WHEN has_hours(r.hours) THEN r.hours
                        WHEN has_hours(b.operating_hours) THEN b.operating_hours
                        ELSE v_default END;
        SELECT * INTO w FROM hours_window(v_hours, v_day);
        CONTINUE WHEN w.open_min IS NULL;
        t := w.open_min;
        WHILE t + s.duration_minutes <= least(w.close_min, w.open_min + 1440) LOOP
            st := (p_date::timestamp + make_interval(mins => t)) AT TIME ZONE v_tz;
            en := st + make_interval(mins => s.duration_minutes);
            IF st >= v_earliest AND st <= v_latest AND NOT EXISTS (
                SELECT 1 FROM appointments a
                 WHERE a.business_id = b.id
                   AND a.status IN ('requested', 'confirmed')
                   AND (r.id IS NULL OR a.staff_id IS NULL OR a.staff_id = r.id)
                   AND a.starts_at < en AND a.ends_at > st
            ) THEN
                slot := st;
                staff_id := r.id;
                RETURN NEXT;
            END IF;
            t := t + b.slot_minutes;
        END LOOP;
    END LOOP;
END;
$$;

REVOKE ALL ON FUNCTION private.free_slots(UUID, UUID, UUID, DATE) FROM PUBLIC;

-- Free times of a service on a day (in the business's time zone), for the
-- booking screen. Shows when someone is free, never who booked.
CREATE OR REPLACE FUNCTION appointment_slots(
    p_business_id UUID,
    p_service_id UUID,
    p_date DATE,
    p_staff_id UUID DEFAULT NULL
)
RETURNS TABLE (starts_at TIMESTAMPTZ, label TEXT)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT DISTINCT f.slot,
           to_char(f.slot AT TIME ZONE business_timezone(b.country), 'HH24:MI')
      FROM private.free_slots(p_business_id, p_service_id, p_staff_id, p_date) f
      JOIN businesses b ON b.id = p_business_id
     ORDER BY 1;
$$;

REVOKE ALL ON FUNCTION appointment_slots(UUID, UUID, DATE, UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION appointment_slots(UUID, UUID, DATE, UUID) TO anon, authenticated;

CREATE OR REPLACE FUNCTION book_appointment(
    p_business_id UUID,
    p_service_id UUID,
    p_starts_at TIMESTAMPTZ,
    p_staff_id UUID DEFAULT NULL,
    p_promotion_id UUID DEFAULT NULL,
    p_customer_name TEXT DEFAULT NULL,
    p_customer_phone TEXT DEFAULT NULL,
    p_notes TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_uid UUID := auth.uid();
    b RECORD;
    s RECORD;
    p promotions;
    v_tz TEXT;
    v_staff UUID;
    v_staff_name TEXT;
    v_found BOOLEAN;
    v_name TEXT := nullif(btrim(coalesce(p_customer_name, '')), '');
    v_phone TEXT := nullif(btrim(coalesce(p_customer_phone, '')), '');
    v_notes TEXT := nullif(btrim(coalesce(p_notes, '')), '');
    v_problem TEXT;
    v_discount NUMERIC(10, 2) := 0;
    v_manual BOOLEAN := false;
    v_status TEXT;
    v_id UUID;
BEGIN
    IF v_uid IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Inicia sesión para agendar tu cita');
    END IF;
    INSERT INTO profiles (id) SELECT v_uid WHERE EXISTS (SELECT 1 FROM auth.users WHERE id = v_uid)
    ON CONFLICT (id) DO NOTHING;

    -- One booking at a time per business, so two people can't take the same slot.
    SELECT * INTO b FROM businesses
     WHERE id = p_business_id AND is_active AND onboarding_status = 'live'
     FOR UPDATE;
    IF b.id IS NULL OR NOT b.offers_appointments THEN
        RETURN jsonb_build_object('success', false, 'error', 'Este negocio no tiene citas en línea');
    END IF;
    SELECT * INTO s FROM menu_items
     WHERE id = p_service_id AND business_id = b.id AND is_available AND duration_minutes IS NOT NULL;
    IF s.id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Ese servicio ya no está disponible');
    END IF;

    IF (SELECT count(*) FROM appointments WHERE consumer_id = v_uid AND business_id = b.id
           AND status IN ('requested', 'confirmed') AND starts_at > now()) >= 3 THEN
        RETURN jsonb_build_object('success', false, 'error', 'Ya tienes 3 citas próximas en este negocio');
    END IF;
    IF (SELECT count(*) FROM appointments WHERE consumer_id = v_uid AND created_at > now() - INTERVAL '1 hour') >= 10 THEN
        RETURN jsonb_build_object('success', false, 'error', 'Demasiadas citas seguidas. Inténtalo más tarde.');
    END IF;

    IF v_name IS NULL THEN
        SELECT nullif(btrim(full_name), '') INTO v_name FROM profiles WHERE id = v_uid;
    END IF;
    IF v_name IS NULL OR char_length(v_name) NOT BETWEEN 2 AND 80 THEN
        RETURN jsonb_build_object('success', false, 'error', 'Escribe tu nombre');
    END IF;
    IF v_phone IS NULL OR v_phone !~ '^[0-9 +().-]{7,20}$' THEN
        RETURN jsonb_build_object('success', false, 'error', 'Escribe tu teléfono para confirmar la cita');
    END IF;
    IF v_notes IS NOT NULL AND char_length(v_notes) > 500 THEN
        RETURN jsonb_build_object('success', false, 'error', 'La nota es demasiado larga');
    END IF;

    v_tz := business_timezone(b.country);
    -- The professional with the fewest appointments that day gets it.
    SELECT f.staff_id, true INTO v_staff, v_found
      FROM private.free_slots(b.id, s.id, p_staff_id, (p_starts_at AT TIME ZONE v_tz)::date) f
     WHERE f.slot = p_starts_at
     ORDER BY (SELECT count(*) FROM appointments a
                WHERE a.staff_id = f.staff_id AND a.status IN ('requested', 'confirmed')
                  AND (a.starts_at AT TIME ZONE v_tz)::date = (p_starts_at AT TIME ZONE v_tz)::date)
     LIMIT 1;
    IF NOT coalesce(v_found, false) THEN
        RETURN jsonb_build_object('success', false, 'taken', true, 'error', 'Ese horario ya no está disponible. Elige otro.');
    END IF;
    SELECT name INTO v_staff_name FROM business_staff WHERE id = v_staff;

    IF p_promotion_id IS NOT NULL THEN
        SELECT * INTO p FROM promotions WHERE id = p_promotion_id AND business_id = b.id;
        v_problem := private.promotion_problem(p, 'appointment', v_uid);
        IF v_problem IS NOT NULL THEN
            RETURN jsonb_build_object('success', false, 'promotion_error', true, 'error', v_problem);
        END IF;
        IF p.menu_item_id IS NOT NULL AND p.menu_item_id <> s.id THEN
            RETURN jsonb_build_object('success', false, 'promotion_error', true,
                'error', format('Esta promoción es para «%s»', (SELECT name FROM menu_items WHERE id = p.menu_item_id)));
        END IF;
        IF p.min_order IS NOT NULL AND coalesce(s.price, 0) < p.min_order THEN
            RETURN jsonb_build_object('success', false, 'promotion_error', true,
                'error', format('Esta promoción es para servicios desde %s', trim(to_char(p.min_order, 'FM999990.00'))));
        END IF;
        IF s.price IS NULL THEN
            v_manual := true;
        ELSE
            CASE p.discount_type
                WHEN 'percentage' THEN
                    v_discount := round(s.price * least(greatest(coalesce(p.discount_value, 0), 0), 100) / 100, 2);
                WHEN 'fixed' THEN
                    v_discount := least(greatest(coalesce(p.discount_value, 0), 0), s.price);
                WHEN 'free_item' THEN
                    v_discount := s.price;
                WHEN 'birthday' THEN
                    IF p.menu_item_id IS NOT NULL THEN
                        v_discount := s.price;
                    ELSIF coalesce(p.discount_value, 0) > 0 THEN
                        v_discount := round(s.price * least(p.discount_value, 100) / 100, 2);
                    ELSE
                        v_manual := true;
                    END IF;
                ELSE
                    v_manual := true;
            END CASE;
        END IF;
    END IF;

    v_status := CASE WHEN b.auto_confirm_appointments THEN 'confirmed' ELSE 'requested' END;

    INSERT INTO appointments (
        business_id, consumer_id, staff_id, staff_name, service_id, service_name, duration_minutes,
        price, discount, total, currency, promotion_id, promotion_title, promotion_manual,
        starts_at, ends_at, status, customer_name, customer_phone, notes
    ) VALUES (
        b.id, v_uid, v_staff, v_staff_name, s.id, s.name, s.duration_minutes,
        s.price, v_discount, CASE WHEN s.price IS NOT NULL THEN s.price - v_discount END,
        business_currency(b.country), p_promotion_id, CASE WHEN p_promotion_id IS NOT NULL THEN p.title END, v_manual,
        p_starts_at, p_starts_at + make_interval(mins => s.duration_minutes), v_status,
        v_name, v_phone, v_notes
    )
    RETURNING id INTO v_id;

    RETURN jsonb_build_object('success', true, 'id', v_id, 'status', v_status, 'starts_at', p_starts_at,
                              'staff_name', v_staff_name);
END;
$$;

REVOKE ALL ON FUNCTION book_appointment(UUID, UUID, TIMESTAMPTZ, UUID, UUID, TEXT, TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION book_appointment(UUID, UUID, TIMESTAMPTZ, UUID, UUID, TEXT, TEXT, TEXT) TO authenticated;

-- The business answers a request and closes the appointment:
--   requested → confirmed | declined | cancelled
--   confirmed → completed | no_show | cancelled
-- p_staff_id, when confirming: hand it to another professional.
CREATE OR REPLACE FUNCTION set_appointment_status(
    p_appointment_id UUID,
    p_status TEXT,
    p_note TEXT DEFAULT NULL,
    p_staff_id UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_uid UUID := auth.uid();
    a RECORD;
    v_ok BOOLEAN;
    v_note TEXT := nullif(btrim(coalesce(p_note, '')), '');
    v_staff_name TEXT;
BEGIN
    SELECT apt.* INTO a FROM appointments apt JOIN businesses biz ON biz.id = apt.business_id
     WHERE apt.id = p_appointment_id AND (biz.owner_id = v_uid OR is_admin())
     FOR UPDATE OF apt;
    IF a.id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cita no encontrada');
    END IF;
    IF v_note IS NOT NULL AND char_length(v_note) > 200 THEN
        RETURN jsonb_build_object('success', false, 'error', 'La nota es demasiado larga');
    END IF;
    v_ok := CASE a.status
        WHEN 'requested' THEN p_status IN ('confirmed', 'declined', 'cancelled')
        WHEN 'confirmed' THEN p_status IN ('completed', 'no_show', 'cancelled')
        ELSE false
    END;
    IF NOT v_ok THEN
        RETURN jsonb_build_object('success', false, 'status', a.status,
            'error', 'Esta cita ya cambió de estado. Actualiza la lista.');
    END IF;
    IF p_staff_id IS NOT NULL THEN
        SELECT name INTO v_staff_name FROM business_staff WHERE id = p_staff_id AND business_id = a.business_id;
        IF v_staff_name IS NULL THEN
            RETURN jsonb_build_object('success', false, 'error', 'Ese profesional no es de este negocio');
        END IF;
    END IF;

    UPDATE appointments SET
        status = p_status,
        status_note = coalesce(v_note, status_note),
        staff_id = coalesce(p_staff_id, staff_id),
        staff_name = coalesce(v_staff_name, staff_name)
     WHERE id = a.id;

    IF p_status = 'completed' AND a.promotion_id IS NOT NULL THEN
        UPDATE promotions SET current_redemptions = current_redemptions + 1 WHERE id = a.promotion_id;
    END IF;
    RETURN jsonb_build_object('success', true, 'status', p_status);
END;
$$;

REVOKE ALL ON FUNCTION set_appointment_status(UUID, TEXT, TEXT, UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION set_appointment_status(UUID, TEXT, TEXT, UUID) TO authenticated;

-- The customer can cancel an upcoming appointment.
CREATE OR REPLACE FUNCTION cancel_my_appointment(p_appointment_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_uid UUID := auth.uid();
    a RECORD;
BEGIN
    SELECT * INTO a FROM appointments WHERE id = p_appointment_id AND consumer_id = v_uid FOR UPDATE;
    IF a.id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cita no encontrada');
    END IF;
    IF a.status NOT IN ('requested', 'confirmed') OR a.starts_at <= now() THEN
        RETURN jsonb_build_object('success', false, 'status', a.status, 'error', 'Esta cita ya no se puede cancelar');
    END IF;
    UPDATE appointments SET status = 'cancelled', status_note = 'Cancelada por el cliente' WHERE id = a.id;
    RETURN jsonb_build_object('success', true, 'status', 'cancelled');
END;
$$;

REVOKE ALL ON FUNCTION cancel_my_appointment(UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION cancel_my_appointment(UUID) TO authenticated;

-- 10. Push: new orders and requests to the business, updates to the customer.
-- Uses the same function URL secret as deal alerts once notify-order is
-- deployed (scripts/deploy-push.sh); until then nothing is sent and the
-- apps still update live.

CREATE OR REPLACE FUNCTION private.notify_order_change()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
    v_url TEXT;
    v_secret TEXT;
BEGIN
    IF TG_OP = 'UPDATE' AND NEW.status IS NOT DISTINCT FROM OLD.status THEN
        RETURN NEW;
    END IF;
    SELECT value INTO v_url FROM private.settings WHERE key = 'notify_order_url';
    SELECT value INTO v_secret FROM private.settings WHERE key = 'push_hook_secret';
    IF v_url IS NOT NULL AND v_secret IS NOT NULL THEN
        PERFORM net.http_post(
            url := v_url,
            body := jsonb_build_object('kind', TG_TABLE_NAME, 'id', NEW.id, 'status', NEW.status,
                                       'event', lower(TG_OP)),
            headers := jsonb_build_object('Content-Type', 'application/json', 'x-promofy-hook', v_secret)
        );
    END IF;
    RETURN NEW;
EXCEPTION WHEN others THEN
    -- A push problem must never block an order.
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS orders_notify ON orders;
CREATE TRIGGER orders_notify
    AFTER INSERT OR UPDATE OF status ON orders
    FOR EACH ROW EXECUTE FUNCTION private.notify_order_change();
DROP TRIGGER IF EXISTS appointments_notify ON appointments;
CREATE TRIGGER appointments_notify
    AFTER INSERT OR UPDATE OF status ON appointments
    FOR EACH ROW EXECUTE FUNCTION private.notify_order_change();

-- Deleting an account takes its orders and appointments with it (cascade
-- from profiles); a business keeps the numbers of its past orders.
