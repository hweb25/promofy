-- Support, reports and the super-admin panel.
--
--   * support_tickets: "Ayuda y soporte" messages people send from the app.
--   * content_reports: "Reportar" on a promotion or business (Google Play
--     asks apps with content from other users to let people flag it).
--   * admin_* functions: everything the admin panel shows or changes. They
--     check that the caller's profile has role 'admin'; nobody else gets
--     anything. No table policy lets an admin read other people's rows
--     directly, so the public API stays as closed as before.
--
-- Make an account admin with supabase/make_admin.sql (SQL editor only).

-- --------------------------------------------
-- 1. Who is admin
-- --------------------------------------------
CREATE OR REPLACE FUNCTION is_admin() RETURNS BOOLEAN AS $$
    SELECT EXISTS (
        SELECT 1 FROM profiles
        WHERE id = auth.uid() AND role = 'admin' AND COALESCE(is_active, true)
    );
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;

CREATE OR REPLACE FUNCTION admin_guard() RETURNS VOID AS $$
BEGIN
    IF NOT is_admin() THEN
        RAISE EXCEPTION 'Solo para administradores' USING ERRCODE = '42501';
    END IF;
END;
$$ LANGUAGE plpgsql STABLE SET search_path = public;

REVOKE ALL ON FUNCTION is_admin() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION is_admin() TO authenticated;
REVOKE ALL ON FUNCTION admin_guard() FROM PUBLIC, anon, authenticated;

-- An admin keeps the role when the app switches modes ("Cambiar a cliente");
-- only the SQL editor or another admin changes it.
CREATE OR REPLACE FUNCTION protect_profile() RETURNS TRIGGER AS $$
BEGIN
    IF is_api_user() THEN
        IF TG_OP = 'INSERT' THEN
            IF NEW.role::text NOT IN ('consumer', 'business_owner') THEN
                NEW.role := 'consumer';
            END IF;
            NEW.is_active := true;
        ELSE
            IF NEW.role IS DISTINCT FROM OLD.role
               AND (OLD.role::text = 'admin' OR NEW.role::text NOT IN ('consumer', 'business_owner')) THEN
                NEW.role := OLD.role;
            END IF;
            NEW.is_active := OLD.is_active;
            NEW.id := OLD.id;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = public;

-- --------------------------------------------
-- 2. Support messages
-- --------------------------------------------
CREATE TABLE IF NOT EXISTS support_tickets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES profiles(id) ON DELETE CASCADE,
    email TEXT CHECK (email IS NULL OR char_length(email) <= 320),
    topic TEXT NOT NULL DEFAULT 'otro'
        CHECK (topic IN ('cuenta', 'cupon', 'negocio', 'pago', 'privacidad', 'error', 'otro')),
    message TEXT NOT NULL CHECK (char_length(message) BETWEEN 5 AND 4000),
    platform TEXT CHECK (platform IS NULL OR char_length(platform) <= 40),
    app_version TEXT CHECK (app_version IS NULL OR char_length(app_version) <= 40),
    status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'closed')),
    admin_note TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    closed_at TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS idx_support_tickets_user ON support_tickets(user_id);
CREATE INDEX IF NOT EXISTS idx_support_tickets_open ON support_tickets(created_at DESC) WHERE status = 'open';

ALTER TABLE support_tickets ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Send own support messages" ON support_tickets;
CREATE POLICY "Send own support messages" ON support_tickets
    FOR INSERT TO authenticated WITH CHECK (user_id = auth.uid());
DROP POLICY IF EXISTS "Read own support messages" ON support_tickets;
CREATE POLICY "Read own support messages" ON support_tickets
    FOR SELECT TO authenticated USING (user_id = auth.uid());
GRANT SELECT, INSERT ON support_tickets TO authenticated;

CREATE OR REPLACE FUNCTION protect_support_ticket() RETURNS TRIGGER AS $$
BEGIN
    IF is_api_user() THEN
        NEW.user_id    := auth.uid();
        NEW.status     := 'open';
        NEW.admin_note := NULL;
        NEW.closed_at  := NULL;
        NEW.created_at := NOW();
        IF (SELECT count(*) FROM support_tickets
             WHERE user_id = NEW.user_id AND created_at > NOW() - INTERVAL '1 day') >= 10 THEN
            RAISE EXCEPTION 'Has enviado muchos mensajes hoy. Inténtalo mañana o escríbenos por correo.'
                USING ERRCODE = '54000';
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = public;

DROP TRIGGER IF EXISTS support_tickets_protect ON support_tickets;
CREATE TRIGGER support_tickets_protect
    BEFORE INSERT ON support_tickets
    FOR EACH ROW EXECUTE FUNCTION protect_support_ticket();

-- --------------------------------------------
-- 3. Reports on promotions / businesses
-- --------------------------------------------
CREATE TABLE IF NOT EXISTS content_reports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reporter_id UUID NOT NULL DEFAULT auth.uid() REFERENCES profiles(id) ON DELETE CASCADE,
    promotion_id UUID REFERENCES promotions(id) ON DELETE CASCADE,
    business_id UUID REFERENCES businesses(id) ON DELETE CASCADE,
    reason TEXT NOT NULL CHECK (reason IN ('enganosa', 'ofensiva', 'ilegal', 'spam', 'otro')),
    details TEXT CHECK (details IS NULL OR char_length(details) <= 2000),
    status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'resolved', 'dismissed')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    resolved_at TIMESTAMPTZ,
    CHECK (promotion_id IS NOT NULL OR business_id IS NOT NULL)
);
-- One open report per person and promotion.
CREATE UNIQUE INDEX IF NOT EXISTS content_reports_once
    ON content_reports(reporter_id, promotion_id) WHERE status = 'open' AND promotion_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_content_reports_open ON content_reports(created_at DESC) WHERE status = 'open';

ALTER TABLE content_reports ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Send own reports" ON content_reports;
CREATE POLICY "Send own reports" ON content_reports
    FOR INSERT TO authenticated WITH CHECK (reporter_id = auth.uid());
DROP POLICY IF EXISTS "Read own reports" ON content_reports;
CREATE POLICY "Read own reports" ON content_reports
    FOR SELECT TO authenticated USING (reporter_id = auth.uid());
GRANT SELECT, INSERT ON content_reports TO authenticated;

CREATE OR REPLACE FUNCTION protect_content_report() RETURNS TRIGGER AS $$
BEGIN
    IF NEW.promotion_id IS NOT NULL THEN
        NEW.business_id := (SELECT business_id FROM promotions WHERE id = NEW.promotion_id);
    END IF;
    IF is_api_user() THEN
        NEW.reporter_id := auth.uid();
        NEW.status      := 'open';
        NEW.resolved_at := NULL;
        NEW.created_at  := NOW();
        IF (SELECT count(*) FROM content_reports
             WHERE reporter_id = NEW.reporter_id AND created_at > NOW() - INTERVAL '1 day') >= 20 THEN
            RAISE EXCEPTION 'Has enviado muchos reportes hoy.' USING ERRCODE = '54000';
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = public;

DROP TRIGGER IF EXISTS content_reports_protect ON content_reports;
CREATE TRIGGER content_reports_protect
    BEFORE INSERT ON content_reports
    FOR EACH ROW EXECUTE FUNCTION protect_content_report();

-- --------------------------------------------
-- 4. Admin: overview
-- --------------------------------------------
CREATE OR REPLACE FUNCTION admin_overview() RETURNS JSON AS $$
DECLARE
    r JSON;
BEGIN
    PERFORM admin_guard();
    SELECT json_build_object(
        'users',               (SELECT count(*) FROM profiles),
        'consumers',           (SELECT count(*) FROM profiles WHERE role = 'consumer'),
        'owners',              (SELECT count(*) FROM profiles WHERE role = 'business_owner'),
        'admins',              (SELECT count(*) FROM profiles WHERE role = 'admin'),
        'users_7d',            (SELECT count(*) FROM profiles WHERE created_at > NOW() - INTERVAL '7 days'),
        'active_7d',           (SELECT count(*) FROM profiles WHERE last_seen_at > NOW() - INTERVAL '7 days'),
        'businesses',          (SELECT count(*) FROM businesses),
        'businesses_active',   (SELECT count(*) FROM businesses WHERE is_active),
        'businesses_verified', (SELECT count(*) FROM businesses WHERE is_verified),
        'businesses_7d',       (SELECT count(*) FROM businesses WHERE created_at > NOW() - INTERVAL '7 days'),
        'tiers',               (SELECT COALESCE(json_object_agg(t, n), '{}'::json)
                                  FROM (SELECT subscription_tier::text AS t, count(*) AS n
                                          FROM businesses GROUP BY 1) x),
        'paid',                (SELECT count(*) FROM businesses
                                 WHERE subscription_tier::text <> 'free' AND stripe_subscription_id IS NOT NULL),
        'monthly_revenue',     (SELECT COALESCE(sum(CASE subscription_tier::text
                                           WHEN 'premium' THEN 19 WHEN 'gold' THEN 49 WHEN 'state' THEN 99 ELSE 0 END), 0)
                                  FROM businesses WHERE stripe_subscription_id IS NOT NULL),
        'promotions',          (SELECT count(*) FROM promotions),
        'promotions_live',     (SELECT count(*) FROM promotions
                                 WHERE status = 'active' AND NOW() BETWEEN starts_at AND ends_at),
        'claims',              (SELECT count(*) FROM redemptions),
        'redeemed',            (SELECT count(*) FROM redemptions WHERE status = 'redeemed'),
        'claims_7d',           (SELECT count(*) FROM redemptions WHERE claimed_at > NOW() - INTERVAL '7 days'),
        'redeemed_7d',         (SELECT count(*) FROM redemptions WHERE redeemed_at > NOW() - INTERVAL '7 days'),
        'open_tickets',        (SELECT count(*) FROM support_tickets WHERE status = 'open'),
        'open_reports',        (SELECT count(*) FROM content_reports WHERE status = 'open'),
        'daily',               (SELECT json_agg(json_build_object(
                                     'day', d::date,
                                     'users', (SELECT count(*) FROM profiles WHERE created_at::date = d::date),
                                     'claims', (SELECT count(*) FROM redemptions WHERE claimed_at::date = d::date),
                                     'redeemed', (SELECT count(*) FROM redemptions WHERE redeemed_at::date = d::date)
                                 ) ORDER BY d)
                                  FROM generate_series(CURRENT_DATE - 13, CURRENT_DATE, INTERVAL '1 day') d),
        'cities',              (SELECT COALESCE(json_agg(x), '[]'::json) FROM (
                                  SELECT city, count(*) AS n FROM businesses
                                   GROUP BY city ORDER BY n DESC LIMIT 8) x),
        'categories',          (SELECT COALESCE(json_agg(x), '[]'::json) FROM (
                                  SELECT category::text AS category, count(*) AS n FROM businesses
                                   GROUP BY 1 ORDER BY n DESC) x)
    ) INTO r;
    RETURN r;
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public, extensions;

-- --------------------------------------------
-- 5. Admin: lists (search + pages; "total" is the full match count)
-- --------------------------------------------
CREATE OR REPLACE FUNCTION admin_users(
    p_search TEXT DEFAULT NULL, p_role TEXT DEFAULT NULL,
    p_limit INT DEFAULT 50, p_offset INT DEFAULT 0
) RETURNS TABLE (
    id UUID, email TEXT, full_name TEXT, avatar_url TEXT, role TEXT, phone TEXT,
    city TEXT, state TEXT, is_active BOOLEAN, created_at TIMESTAMPTZ,
    last_sign_in_at TIMESTAMPTZ, last_seen_at TIMESTAMPTZ,
    businesses BIGINT, claims BIGINT, total BIGINT
) AS $$
#variable_conflict use_column
BEGIN
    PERFORM admin_guard();
    RETURN QUERY
    SELECT p.id, u.email::text, p.full_name, p.avatar_url, p.role::text, p.phone,
           p.city, p.state, COALESCE(p.is_active, true), p.created_at,
           u.last_sign_in_at, p.last_seen_at,
           (SELECT count(*) FROM businesses b WHERE b.owner_id = p.id),
           (SELECT count(*) FROM redemptions r WHERE r.consumer_id = p.id),
           count(*) OVER ()
      FROM profiles p
      LEFT JOIN auth.users u ON u.id = p.id
     WHERE (p_role IS NULL OR p_role = '' OR p.role::text = p_role)
       AND (p_search IS NULL OR p_search = ''
            OR p.full_name ILIKE '%' || p_search || '%'
            OR u.email ILIKE '%' || p_search || '%'
            OR p.city ILIKE '%' || p_search || '%')
     ORDER BY p.created_at DESC NULLS LAST
     LIMIT LEAST(GREATEST(p_limit, 1), 200) OFFSET GREATEST(p_offset, 0);
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public, extensions;

CREATE OR REPLACE FUNCTION admin_businesses(
    p_search TEXT DEFAULT NULL, p_tier TEXT DEFAULT NULL,
    p_limit INT DEFAULT 50, p_offset INT DEFAULT 0
) RETURNS TABLE (
    id UUID, name TEXT, category TEXT, logo_url TEXT, phone TEXT, address TEXT,
    city TEXT, state TEXT, lat DOUBLE PRECISION, lng DOUBLE PRECISION,
    tier TEXT, radius INTEGER, has_stripe BOOLEAN, is_active BOOLEAN, is_verified BOOLEAN,
    created_at TIMESTAMPTZ, owner_id UUID, owner_name TEXT, owner_email TEXT,
    promotions BIGINT, live_promotions BIGINT, claims BIGINT, redeemed BIGINT,
    open_reports BIGINT, total BIGINT
) AS $$
#variable_conflict use_column
BEGIN
    PERFORM admin_guard();
    RETURN QUERY
    SELECT b.id, b.name, b.category::text, b.logo_url, b.phone, b.address_line1,
           b.city, b.state, ST_Y(b.location::geometry), ST_X(b.location::geometry),
           b.subscription_tier::text, b.geofence_radius_meters, b.stripe_subscription_id IS NOT NULL,
           COALESCE(b.is_active, true), COALESCE(b.is_verified, false),
           b.created_at, b.owner_id, p.full_name, u.email::text,
           (SELECT count(*) FROM promotions pr WHERE pr.business_id = b.id),
           (SELECT count(*) FROM promotions pr WHERE pr.business_id = b.id
                AND pr.status = 'active' AND NOW() BETWEEN pr.starts_at AND pr.ends_at),
           (SELECT count(*) FROM redemptions r WHERE r.business_id = b.id),
           (SELECT count(*) FROM redemptions r WHERE r.business_id = b.id AND r.status = 'redeemed'),
           (SELECT count(*) FROM content_reports c WHERE c.business_id = b.id AND c.status = 'open'),
           count(*) OVER ()
      FROM businesses b
      LEFT JOIN profiles p ON p.id = b.owner_id
      LEFT JOIN auth.users u ON u.id = b.owner_id
     WHERE (p_tier IS NULL OR p_tier = '' OR b.subscription_tier::text = p_tier)
       AND (p_search IS NULL OR p_search = ''
            OR b.name ILIKE '%' || p_search || '%'
            OR b.city ILIKE '%' || p_search || '%'
            OR b.address_line1 ILIKE '%' || p_search || '%'
            OR u.email ILIKE '%' || p_search || '%'
            OR p.full_name ILIKE '%' || p_search || '%')
     ORDER BY b.created_at DESC NULLS LAST
     LIMIT LEAST(GREATEST(p_limit, 1), 200) OFFSET GREATEST(p_offset, 0);
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public, extensions;

CREATE OR REPLACE FUNCTION admin_promotions(
    p_search TEXT DEFAULT NULL, p_status TEXT DEFAULT NULL,
    p_limit INT DEFAULT 50, p_offset INT DEFAULT 0
) RETURNS TABLE (
    id UUID, title TEXT, description TEXT, image_url TEXT, discount_type TEXT,
    discount_value NUMERIC, status TEXT, starts_at TIMESTAMPTZ, ends_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ, business_id UUID, business_name TEXT, business_city TEXT,
    claims BIGINT, redeemed BIGINT, open_reports BIGINT, total BIGINT
) AS $$
#variable_conflict use_column
BEGIN
    PERFORM admin_guard();
    RETURN QUERY
    SELECT pr.id, pr.title, pr.description, pr.image_url, pr.discount_type, pr.discount_value,
           pr.status::text, pr.starts_at, pr.ends_at, pr.created_at,
           b.id, b.name, b.city,
           (SELECT count(*) FROM redemptions r WHERE r.promotion_id = pr.id),
           (SELECT count(*) FROM redemptions r WHERE r.promotion_id = pr.id AND r.status = 'redeemed'),
           (SELECT count(*) FROM content_reports c WHERE c.promotion_id = pr.id AND c.status = 'open'),
           count(*) OVER ()
      FROM promotions pr
      JOIN businesses b ON b.id = pr.business_id
     WHERE (p_status IS NULL OR p_status = '' OR pr.status::text = p_status)
       AND (p_search IS NULL OR p_search = ''
            OR pr.title ILIKE '%' || p_search || '%'
            OR b.name ILIKE '%' || p_search || '%'
            OR b.city ILIKE '%' || p_search || '%')
     ORDER BY pr.created_at DESC NULLS LAST
     LIMIT LEAST(GREATEST(p_limit, 1), 200) OFFSET GREATEST(p_offset, 0);
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public, extensions;

CREATE OR REPLACE FUNCTION admin_redemptions(
    p_search TEXT DEFAULT NULL, p_limit INT DEFAULT 50, p_offset INT DEFAULT 0
) RETURNS TABLE (
    id UUID, code TEXT, status TEXT, claimed_at TIMESTAMPTZ, redeemed_at TIMESTAMPTZ,
    promotion_id UUID, promotion_title TEXT, business_id UUID, business_name TEXT,
    customer_id UUID, customer_name TEXT, customer_email TEXT, total BIGINT
) AS $$
#variable_conflict use_column
BEGIN
    PERFORM admin_guard();
    RETURN QUERY
    SELECT r.id, r.redemption_code, r.status::text, r.claimed_at, r.redeemed_at,
           pr.id, pr.title, b.id, b.name,
           r.consumer_id, COALESCE(p.full_name, r.customer_name), u.email::text,
           count(*) OVER ()
      FROM redemptions r
      JOIN promotions pr ON pr.id = r.promotion_id
      JOIN businesses b ON b.id = r.business_id
      LEFT JOIN profiles p ON p.id = r.consumer_id
      LEFT JOIN auth.users u ON u.id = r.consumer_id
     WHERE (p_search IS NULL OR p_search = ''
            OR r.redemption_code ILIKE '%' || p_search || '%'
            OR pr.title ILIKE '%' || p_search || '%'
            OR b.name ILIKE '%' || p_search || '%'
            OR p.full_name ILIKE '%' || p_search || '%'
            OR u.email ILIKE '%' || p_search || '%')
     ORDER BY r.claimed_at DESC NULLS LAST
     LIMIT LEAST(GREATEST(p_limit, 1), 200) OFFSET GREATEST(p_offset, 0);
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public, extensions;

CREATE OR REPLACE FUNCTION admin_tickets(
    p_status TEXT DEFAULT 'open', p_limit INT DEFAULT 50, p_offset INT DEFAULT 0
) RETURNS TABLE (
    id UUID, topic TEXT, message TEXT, email TEXT, platform TEXT, app_version TEXT,
    status TEXT, admin_note TEXT, created_at TIMESTAMPTZ, closed_at TIMESTAMPTZ,
    user_id UUID, user_name TEXT, user_email TEXT, user_role TEXT, total BIGINT
) AS $$
#variable_conflict use_column
BEGIN
    PERFORM admin_guard();
    RETURN QUERY
    SELECT t.id, t.topic, t.message, t.email, t.platform, t.app_version,
           t.status, t.admin_note, t.created_at, t.closed_at,
           t.user_id, p.full_name, u.email::text, p.role::text,
           count(*) OVER ()
      FROM support_tickets t
      LEFT JOIN profiles p ON p.id = t.user_id
      LEFT JOIN auth.users u ON u.id = t.user_id
     WHERE p_status IS NULL OR p_status = '' OR t.status = p_status
     ORDER BY t.created_at DESC
     LIMIT LEAST(GREATEST(p_limit, 1), 200) OFFSET GREATEST(p_offset, 0);
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public, extensions;

CREATE OR REPLACE FUNCTION admin_reports(
    p_status TEXT DEFAULT 'open', p_limit INT DEFAULT 50, p_offset INT DEFAULT 0
) RETURNS TABLE (
    id UUID, reason TEXT, details TEXT, status TEXT, created_at TIMESTAMPTZ, resolved_at TIMESTAMPTZ,
    promotion_id UUID, promotion_title TEXT, promotion_status TEXT, promotion_image TEXT,
    business_id UUID, business_name TEXT, reporter_name TEXT, reporter_email TEXT, total BIGINT
) AS $$
#variable_conflict use_column
BEGIN
    PERFORM admin_guard();
    RETURN QUERY
    SELECT c.id, c.reason, c.details, c.status, c.created_at, c.resolved_at,
           pr.id, pr.title, pr.status::text, pr.image_url,
           b.id, b.name, p.full_name, u.email::text,
           count(*) OVER ()
      FROM content_reports c
      LEFT JOIN promotions pr ON pr.id = c.promotion_id
      LEFT JOIN businesses b ON b.id = c.business_id
      LEFT JOIN profiles p ON p.id = c.reporter_id
      LEFT JOIN auth.users u ON u.id = c.reporter_id
     WHERE p_status IS NULL OR p_status = '' OR c.status = p_status
     ORDER BY c.created_at DESC
     LIMIT LEAST(GREATEST(p_limit, 1), 200) OFFSET GREATEST(p_offset, 0);
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public, extensions;

-- --------------------------------------------
-- 6. Admin: actions
-- --------------------------------------------
-- Active / verified / plan. A plan set here is free of charge; if the
-- business also pays through Stripe, the next Stripe event sets it again.
CREATE OR REPLACE FUNCTION admin_update_business(
    p_id UUID, p_active BOOLEAN DEFAULT NULL, p_verified BOOLEAN DEFAULT NULL, p_tier TEXT DEFAULT NULL
) RETURNS VOID AS $$
BEGIN
    PERFORM admin_guard();
    IF p_tier IS NOT NULL AND p_tier NOT IN ('free', 'premium', 'gold', 'state') THEN
        RAISE EXCEPTION 'Plan no válido: %', p_tier;
    END IF;
    UPDATE businesses SET
        is_active              = COALESCE(p_active, is_active),
        is_verified            = COALESCE(p_verified, is_verified),
        verified_at            = CASE WHEN p_verified IS TRUE AND NOT COALESCE(is_verified, false) THEN NOW()
                                      WHEN p_verified IS FALSE THEN NULL ELSE verified_at END,
        subscription_tier      = COALESCE(p_tier::subscription_tier, subscription_tier),
        geofence_radius_meters = CASE WHEN p_tier IS NULL THEN geofence_radius_meters ELSE tier_radius(p_tier) END,
        updated_at             = NOW()
     WHERE id = p_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Negocio no encontrado'; END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions;

CREATE OR REPLACE FUNCTION admin_set_promotion_status(p_id UUID, p_status TEXT) RETURNS VOID AS $$
BEGIN
    PERFORM admin_guard();
    IF p_status NOT IN ('draft', 'active', 'paused', 'expired') THEN
        RAISE EXCEPTION 'Estado no válido: %', p_status;
    END IF;
    UPDATE promotions SET status = p_status::promotion_status, updated_at = NOW() WHERE id = p_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Promoción no encontrada'; END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions;

CREATE OR REPLACE FUNCTION admin_set_role(p_id UUID, p_role TEXT) RETURNS VOID AS $$
BEGIN
    PERFORM admin_guard();
    IF p_role NOT IN ('consumer', 'business_owner', 'admin') THEN
        RAISE EXCEPTION 'Rol no válido: %', p_role;
    END IF;
    IF p_id = auth.uid() AND p_role <> 'admin' THEN
        RAISE EXCEPTION 'No puedes quitarte el rol de administrador a ti mismo';
    END IF;
    UPDATE profiles SET role = p_role::user_role, updated_at = NOW() WHERE id = p_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Usuario no encontrado'; END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions;

CREATE OR REPLACE FUNCTION admin_set_ticket(p_id UUID, p_status TEXT, p_note TEXT DEFAULT NULL) RETURNS VOID AS $$
BEGIN
    PERFORM admin_guard();
    IF p_status NOT IN ('open', 'closed') THEN RAISE EXCEPTION 'Estado no válido: %', p_status; END IF;
    UPDATE support_tickets SET
        status     = p_status,
        admin_note = COALESCE(p_note, admin_note),
        closed_at  = CASE WHEN p_status = 'closed' THEN NOW() ELSE NULL END
     WHERE id = p_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Mensaje no encontrado'; END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions;

-- Resolve a report; with p_pause_promotion the reported promotion is paused too.
CREATE OR REPLACE FUNCTION admin_set_report(p_id UUID, p_status TEXT, p_pause_promotion BOOLEAN DEFAULT false)
RETURNS VOID AS $$
DECLARE
    v_promo UUID;
BEGIN
    PERFORM admin_guard();
    IF p_status NOT IN ('open', 'resolved', 'dismissed') THEN RAISE EXCEPTION 'Estado no válido: %', p_status; END IF;
    UPDATE content_reports SET
        status      = p_status,
        resolved_at = CASE WHEN p_status = 'open' THEN NULL ELSE NOW() END
     WHERE id = p_id
     RETURNING promotion_id INTO v_promo;
    IF NOT FOUND THEN RAISE EXCEPTION 'Reporte no encontrado'; END IF;
    IF p_pause_promotion AND v_promo IS NOT NULL THEN
        UPDATE promotions SET status = 'paused', updated_at = NOW() WHERE id = v_promo;
        -- Close the other open reports about the same promotion.
        UPDATE content_reports SET status = p_status, resolved_at = NOW()
         WHERE promotion_id = v_promo AND status = 'open';
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions;

-- Only signed-in callers; each function checks admin itself.
DO $$
DECLARE
    f TEXT;
BEGIN
    FOREACH f IN ARRAY ARRAY[
        'admin_overview()',
        'admin_users(text, text, integer, integer)',
        'admin_businesses(text, text, integer, integer)',
        'admin_promotions(text, text, integer, integer)',
        'admin_redemptions(text, integer, integer)',
        'admin_tickets(text, integer, integer)',
        'admin_reports(text, integer, integer)',
        'admin_update_business(uuid, boolean, boolean, text)',
        'admin_set_promotion_status(uuid, text)',
        'admin_set_role(uuid, text)',
        'admin_set_ticket(uuid, text, text)',
        'admin_set_report(uuid, text, boolean)'
    ] LOOP
        EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon', f);
        EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated', f);
    END LOOP;
END $$;
