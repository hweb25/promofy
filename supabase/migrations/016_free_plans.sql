-- =====================================================================
-- 016  Launch offer: every plan is free to choose
--
-- While the "free_plans" switch is on, any business owner can move their
-- store to any plan (Local, Zona, Ciudad, Estado) without paying, from the
-- web panel or the app. Turn it off from the admin panel (or with the
-- UPDATE below) when you start charging; Stripe checkout then takes over
-- again for the paid plans.
--
--   Turn off:  UPDATE private.settings SET value = 'off' WHERE key = 'free_plans';
--   Then, to move stores that never paid back to Local:
--     UPDATE businesses SET subscription_tier = 'free', geofence_radius_meters = 2000
--      WHERE stripe_subscription_id IS NULL AND subscription_tier::text <> 'free';
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS private;
CREATE TABLE IF NOT EXISTS private.settings (key TEXT PRIMARY KEY, value TEXT NOT NULL);

-- On by default; running this file again keeps whatever was chosen since.
INSERT INTO private.settings (key, value) VALUES ('free_plans', 'on')
ON CONFLICT (key) DO NOTHING;

-- Anyone may ask (the landing page shows the offer).
CREATE OR REPLACE FUNCTION plans_are_free() RETURNS BOOLEAN AS $$
    SELECT COALESCE((SELECT value = 'on' FROM private.settings WHERE key = 'free_plans'), false);
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;

REVOKE ALL ON FUNCTION plans_are_free() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION plans_are_free() TO anon, authenticated, service_role;

-- The owner picks a plan for one of their stores. Paid plans only while
-- the offer is on; a store that pays through Stripe changes plan there.
CREATE OR REPLACE FUNCTION choose_plan(p_business_id UUID, p_tier TEXT) RETURNS JSON AS $$
DECLARE
    v_owner  UUID;
    v_stripe TEXT;
BEGIN
    IF auth.uid() IS NULL THEN
        RETURN json_build_object('success', false, 'error', 'Inicia sesión primero');
    END IF;
    IF p_tier IS NULL OR p_tier NOT IN ('free', 'premium', 'gold', 'state') THEN
        RETURN json_build_object('success', false, 'error', 'Ese plan no existe');
    END IF;

    SELECT owner_id, stripe_subscription_id INTO v_owner, v_stripe
      FROM businesses WHERE id = p_business_id;
    IF v_owner IS NULL OR v_owner <> auth.uid() THEN
        RETURN json_build_object('success', false, 'error', 'Este negocio no es tuyo');
    END IF;
    IF v_stripe IS NOT NULL THEN
        RETURN json_build_object('success', false,
            'error', 'Tu plan se paga con tarjeta: cámbialo en «Administrar pago» del panel web');
    END IF;
    IF p_tier <> 'free' AND NOT plans_are_free() THEN
        RETURN json_build_object('success', false, 'error', 'Este plan se contrata desde el panel web');
    END IF;

    UPDATE businesses
       SET subscription_tier      = p_tier::subscription_tier,
           geofence_radius_meters = tier_radius(p_tier),
           updated_at             = now()
     WHERE id = p_business_id;

    RETURN json_build_object('success', true, 'tier', p_tier);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

REVOKE ALL ON FUNCTION choose_plan(UUID, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION choose_plan(UUID, TEXT) TO authenticated, service_role;

-- Super-admin switch for the offer (admin panel → Resumen).
CREATE OR REPLACE FUNCTION admin_set_free_plans(p_on BOOLEAN) RETURNS VOID AS $$
BEGIN
    IF NOT is_admin() THEN
        RAISE EXCEPTION 'Solo para administradores' USING ERRCODE = '42501';
    END IF;
    INSERT INTO private.settings (key, value) VALUES ('free_plans', CASE WHEN p_on THEN 'on' ELSE 'off' END)
    ON CONFLICT (key) DO UPDATE SET value = EXCLUDED.value;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

REVOKE ALL ON FUNCTION admin_set_free_plans(BOOLEAN) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION admin_set_free_plans(BOOLEAN) TO authenticated, service_role;
