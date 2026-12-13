-- =====================================================================
-- 017  Promotions from the menu
--
--   * Two more kinds of offer: 3x2 and birthday (a gift or a discount in
--     the week of the customer's birthday).
--   * A promotion can point at the dish or service it is about
--     (promotions.menu_item_id), so "Crear promoción" on a menu item fills
--     in the name, photo and price.
--   * Customers can add their birthday (day and month only, no year) in
--     their account. Only they can read it; a business only sees it when
--     it scans a birthday coupon, to check the date.
--     It can be fixed within 24 hours of saving it, then changed once a year.
--   * A birthday coupon can only be claimed from 7 days before to 7 days
--     after the birthday, and it stops working 7 days after it.
-- Safe to run more than once.
-- =====================================================================

-- 1. New kinds of offer --------------------------------------------------

ALTER TABLE promotions DROP CONSTRAINT IF EXISTS promotions_discount_type_check;
ALTER TABLE promotions ADD CONSTRAINT promotions_discount_type_check
    CHECK (discount_type IN ('percentage', 'fixed', 'bogo', 'three_for_two', 'free_item', 'birthday', 'custom'));

-- 2. Promotion → menu item ----------------------------------------------

ALTER TABLE promotions ADD COLUMN IF NOT EXISTS menu_item_id UUID REFERENCES menu_items(id) ON DELETE SET NULL;
CREATE INDEX IF NOT EXISTS promotions_menu_item ON promotions(menu_item_id) WHERE menu_item_id IS NOT NULL;

-- The deal view lists p.*, so it is rebuilt to take in the new column
-- (same definition as 015; running 015 again afterwards gives the same view).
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
    b.city AS business_city
FROM promotions p
JOIN businesses b ON p.business_id = b.id
WHERE p.status = 'active'
  AND b.is_active = true
  AND p.starts_at <= NOW()
  AND p.ends_at >= NOW()
  AND (p.max_total_redemptions IS NULL OR p.current_redemptions < p.max_total_redemptions);

GRANT SELECT ON active_promotions_view TO anon, authenticated, service_role;

-- The item has to be on the same business's menu.
CREATE OR REPLACE FUNCTION promotions_menu_item_guard()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    IF NEW.menu_item_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM menu_items m WHERE m.id = NEW.menu_item_id AND m.business_id = NEW.business_id
    ) THEN
        RAISE EXCEPTION 'Ese producto no está en el menú de este negocio';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS promotions_menu_item_guard ON promotions;
CREATE TRIGGER promotions_menu_item_guard
    BEFORE INSERT OR UPDATE OF menu_item_id, business_id ON promotions
    FOR EACH ROW EXECUTE FUNCTION promotions_menu_item_guard();

-- 3. Customer birthdays ---------------------------------------------------

ALTER TABLE profiles ADD COLUMN IF NOT EXISTS birthday_month SMALLINT;
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS birthday_day SMALLINT;
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS birthday_set_at TIMESTAMPTZ;

ALTER TABLE profiles DROP CONSTRAINT IF EXISTS profiles_birthday_check;
ALTER TABLE profiles ADD CONSTRAINT profiles_birthday_check CHECK (
    (birthday_month IS NULL AND birthday_day IS NULL)
    OR (birthday_month BETWEEN 1 AND 12 AND birthday_day BETWEEN 1 AND 31)
);

CREATE OR REPLACE FUNCTION profiles_birthday_guard()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
    IF NEW.birthday_month IS NOT NULL THEN
        -- 2000 is a leap year, so 29 February is accepted.
        BEGIN
            PERFORM make_date(2000, NEW.birthday_month, NEW.birthday_day);
        EXCEPTION WHEN others THEN
            RAISE EXCEPTION 'Esa fecha no existe';
        END;
    END IF;

    IF TG_OP = 'UPDATE' AND is_api_user() THEN
        IF NEW.birthday_month IS DISTINCT FROM OLD.birthday_month
           OR NEW.birthday_day IS DISTINCT FROM OLD.birthday_day THEN
            IF OLD.birthday_set_at IS NOT NULL
               AND OLD.birthday_set_at < now() - INTERVAL '24 hours'
               AND OLD.birthday_set_at > now() - INTERVAL '365 days' THEN
                RAISE EXCEPTION 'Solo puedes cambiar tu cumpleaños una vez al año';
            END IF;
            -- The first save starts the clock; fixes within 24 hours keep it.
            IF OLD.birthday_set_at IS NULL OR OLD.birthday_set_at <= now() - INTERVAL '365 days' THEN
                NEW.birthday_set_at := now();
            ELSE
                NEW.birthday_set_at := OLD.birthday_set_at;
            END IF;
        ELSE
            NEW.birthday_set_at := OLD.birthday_set_at;
        END IF;
    ELSIF TG_OP = 'INSERT' AND is_api_user() THEN
        NEW.birthday_set_at := CASE WHEN NEW.birthday_month IS NULL THEN NULL ELSE now() END;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS profiles_birthday_guard ON profiles;
CREATE TRIGGER profiles_birthday_guard
    BEFORE INSERT OR UPDATE ON profiles
    FOR EACH ROW EXECUTE FUNCTION profiles_birthday_guard();

-- The birthday closest to today (last year's, this year's or next year's).
-- 29 February counts as 28 February in other years.
CREATE OR REPLACE FUNCTION nearest_birthday(p_month SMALLINT, p_day SMALLINT)
RETURNS DATE
LANGUAGE sql
STABLE
SET search_path = public
AS $$
    SELECT d
    FROM (
        SELECT make_date(y, p_month::int,
                         least(p_day::int, extract(day FROM (make_date(y, p_month::int, 1) + INTERVAL '1 month - 1 day'))::int)) AS d
        FROM generate_series(extract(year FROM current_date)::int - 1, extract(year FROM current_date)::int + 1) AS y
    ) c
    WHERE p_month IS NOT NULL AND p_day IS NOT NULL
    ORDER BY abs(d - current_date)
    LIMIT 1;
$$;

REVOKE ALL ON FUNCTION nearest_birthday(SMALLINT, SMALLINT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION nearest_birthday(SMALLINT, SMALLINT) TO authenticated, service_role;

-- 4. Claiming: birthday offers only in the birthday week -----------------
-- Same as 006, plus the birthday check and expiry.

CREATE OR REPLACE FUNCTION claim_promotion(
    p_consumer_id UUID,
    p_promotion_id UUID
)
RETURNS JSON AS $$
DECLARE
    v_uid UUID := auth.uid();
    v_promo RECORD;
    v_existing RECORD;
    v_user_claims INTEGER;
    v_code TEXT;
    v_id UUID;
    v_expires TIMESTAMPTZ;
    v_bm SMALLINT;
    v_bd SMALLINT;
    v_bday DATE;
BEGIN
    -- Only server code (service role) may claim on someone else's behalf.
    IF v_uid IS NULL AND COALESCE(auth.role(), '') = 'service_role' THEN
        v_uid := p_consumer_id;
    END IF;
    IF v_uid IS NULL THEN
        RETURN json_build_object('success', false, 'error', 'Inicia sesión para canjear');
    END IF;

    -- Accounts made before the sign-up trigger existed may lack a profile.
    INSERT INTO profiles (id) SELECT v_uid WHERE EXISTS (SELECT 1 FROM auth.users WHERE id = v_uid)
    ON CONFLICT (id) DO NOTHING;

    SELECT id, business_id, max_per_user, max_total_redemptions, current_redemptions, starts_at, ends_at, discount_type
      INTO v_promo
      FROM promotions
     WHERE id = p_promotion_id AND status = 'active';

    IF v_promo.id IS NULL OR v_promo.ends_at < NOW() THEN
        RETURN json_build_object('success', false, 'error', 'Esta oferta ya no está disponible');
    END IF;

    -- Already holding a valid coupon for this deal? Give it back.
    SELECT id, redemption_code, expires_at INTO v_existing
      FROM redemptions
     WHERE promotion_id = p_promotion_id
       AND consumer_id = v_uid
       AND status = 'claimed'
       AND expires_at > NOW()
     ORDER BY claimed_at DESC
     LIMIT 1;

    IF v_existing.id IS NOT NULL THEN
        RETURN json_build_object(
            'success', true, 'already', true,
            'redemption_id', v_existing.id,
            'code', v_existing.redemption_code,
            'expires_at', v_existing.expires_at
        );
    END IF;

    IF v_promo.discount_type = 'birthday' THEN
        SELECT birthday_month, birthday_day INTO v_bm, v_bd FROM profiles WHERE id = v_uid;
        IF v_bm IS NULL THEN
            RETURN json_build_object('success', false, 'needs_birthday', true,
                'error', 'Agrega tu cumpleaños en tu cuenta para usar esta oferta');
        END IF;
        v_bday := nearest_birthday(v_bm, v_bd);
        IF abs(v_bday - current_date) > 7 THEN
            RETURN json_build_object('success', false,
                'error', 'Esta oferta es para la semana de tu cumpleaños');
        END IF;
    END IF;

    IF v_promo.max_total_redemptions IS NOT NULL
       AND v_promo.current_redemptions >= v_promo.max_total_redemptions THEN
        RETURN json_build_object('success', false, 'error', 'Esta oferta se agotó');
    END IF;

    SELECT COUNT(*) INTO v_user_claims
      FROM redemptions
     WHERE promotion_id = p_promotion_id
       AND consumer_id = v_uid
       AND status IN ('claimed', 'redeemed')
       -- A birthday gift can be had again the next year.
       AND (v_promo.discount_type IS DISTINCT FROM 'birthday' OR claimed_at > now() - INTERVAL '300 days');

    IF v_user_claims >= COALESCE(v_promo.max_per_user, 1) THEN
        RETURN json_build_object('success', false, 'error', 'Ya usaste esta oferta');
    END IF;

    -- 8-character code without look-alike letters (no 0/O, 1/I).
    LOOP
        v_code := '';
        FOR i IN 1..8 LOOP
            v_code := v_code || substr('ABCDEFGHJKLMNPQRSTUVWXYZ23456789', 1 + floor(random() * 32)::int, 1);
        END LOOP;
        EXIT WHEN NOT EXISTS (SELECT 1 FROM redemptions WHERE redemption_code = v_code);
    END LOOP;

    v_id := gen_random_uuid();
    v_expires := LEAST(v_promo.ends_at, NOW() + INTERVAL '30 days');
    IF v_bday IS NOT NULL THEN
        -- Good until the end of the 7th day after the birthday.
        v_expires := LEAST(v_expires, (v_bday + 8)::timestamptz);
    END IF;

    INSERT INTO redemptions (id, promotion_id, consumer_id, business_id, redemption_code, qr_data, expires_at)
    VALUES (v_id, p_promotion_id, v_uid, v_promo.business_id, v_code, v_code, v_expires);

    UPDATE promotions SET current_redemptions = current_redemptions + 1 WHERE id = p_promotion_id;

    INSERT INTO analytics_events (business_id, event_type, promotion_id, consumer_id)
    VALUES (v_promo.business_id, 'offer_claimed', p_promotion_id, v_uid);

    RETURN json_build_object(
        'success', true,
        'redemption_id', v_id,
        'code', v_code,
        'expires_at', v_expires
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions;

REVOKE ALL ON FUNCTION claim_promotion(UUID, UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION claim_promotion(UUID, UUID) TO authenticated, service_role;

-- 5. Scanning: show the birthday on birthday coupons ----------------------
-- Same as 009, plus 'birthday' ("14/12") when the coupon is a birthday offer.

CREATE OR REPLACE FUNCTION redemption_customer(p_redemption_id UUID)
RETURNS JSON AS $$
DECLARE
    r redemptions%ROWTYPE;
    p profiles%ROWTYPE;
    v_visits INT;
    v_type TEXT;
BEGIN
    SELECT * INTO r FROM redemptions WHERE id = p_redemption_id;
    IF NOT FOUND OR NOT EXISTS (
        SELECT 1 FROM businesses b WHERE b.id = r.business_id AND b.owner_id = auth.uid()
    ) THEN
        RETURN NULL;
    END IF;

    SELECT * INTO p FROM profiles WHERE id = r.consumer_id;
    SELECT discount_type INTO v_type FROM promotions WHERE id = r.promotion_id;

    SELECT count(*) INTO v_visits
    FROM redemptions x
    WHERE x.consumer_id = r.consumer_id
      AND x.business_id = r.business_id
      AND x.status = 'redeemed'
      AND x.id <> r.id;

    RETURN json_build_object(
        'name', coalesce(short_display_name(p.full_name), r.customer_name),
        'avatar_url', coalesce(safe_avatar_url(p.avatar_url), r.customer_avatar_url),
        'member_since', p.created_at,
        'previous_visits', v_visits,
        'birthday', CASE WHEN v_type = 'birthday' AND p.birthday_month IS NOT NULL
                         THEN lpad(p.birthday_day::text, 2, '0') || '/' || lpad(p.birthday_month::text, 2, '0') END
    );
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public;

REVOKE ALL ON FUNCTION redemption_customer(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION redemption_customer(UUID) FROM anon;
GRANT EXECUTE ON FUNCTION redemption_customer(UUID) TO authenticated;
