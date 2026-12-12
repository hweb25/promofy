-- ============================================
-- 007: Security hardening
-- Run after 006_coupons.sql.
--
--  1. Profiles are private: nobody can read other people's phone, push
--     token, location or role. Nobody can make themselves admin.
--  2. Businesses can't give themselves a paid plan, a bigger reach or the
--     verified badge from the app or dashboard; only the Stripe webhook
--     (service role) or the SQL editor can.
--  3. The live-promotion limit of each plan is enforced by the database.
--  4. Coupons can only be created through claim_promotion (no direct inserts).
--  5. Every SECURITY DEFINER function has a fixed search_path; internal
--     helpers can't be called from the public API.
--  6. Uploads: images only, 5 MB max.
--  7. delete_my_account(): people can delete their account from the app
--     (required by Apple and Google).
-- ============================================

-- "Direct request from the app/dashboard" = PostgREST roles. The service
-- role, SQL editor and SECURITY DEFINER functions are trusted.
CREATE OR REPLACE FUNCTION is_api_user() RETURNS BOOLEAN AS $$
    SELECT current_user IN ('anon', 'authenticated');
$$ LANGUAGE sql STABLE SET search_path = public;

-- --------------------------------------------
-- 1. Profiles
-- --------------------------------------------
DROP POLICY IF EXISTS "Public profiles readable" ON profiles;

DROP POLICY IF EXISTS "Users can update own profile" ON profiles;
CREATE POLICY "Users can update own profile" ON profiles
    FOR UPDATE USING (auth.uid() = id) WITH CHECK (auth.uid() = id);

CREATE OR REPLACE FUNCTION protect_profile() RETURNS TRIGGER AS $$
BEGIN
    IF is_api_user() THEN
        IF TG_OP = 'INSERT' THEN
            IF NEW.role::text NOT IN ('consumer', 'business_owner') THEN
                NEW.role := 'consumer';
            END IF;
            NEW.is_active := true;
        ELSE
            -- Switching between customer and business is fine; admin is not.
            IF NEW.role IS DISTINCT FROM OLD.role
               AND NEW.role::text NOT IN ('consumer', 'business_owner') THEN
                NEW.role := OLD.role;
            END IF;
            NEW.is_active := OLD.is_active;
            NEW.id := OLD.id;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = public;

DROP TRIGGER IF EXISTS profiles_protect ON profiles;
CREATE TRIGGER profiles_protect
    BEFORE INSERT OR UPDATE ON profiles
    FOR EACH ROW EXECUTE FUNCTION protect_profile();

-- --------------------------------------------
-- 2. Businesses: plan, Stripe and verification are server-only
-- --------------------------------------------
CREATE OR REPLACE FUNCTION protect_business() RETURNS TRIGGER AS $$
BEGIN
    IF is_api_user() THEN
        IF TG_OP = 'INSERT' THEN
            NEW.subscription_tier       := 'free';
            NEW.stripe_customer_id      := NULL;
            NEW.stripe_subscription_id  := NULL;
            NEW.subscription_expires_at := NULL;
            NEW.geofence_radius_meters  := 5000;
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

DROP TRIGGER IF EXISTS businesses_protect ON businesses;
CREATE TRIGGER businesses_protect
    BEFORE INSERT OR UPDATE ON businesses
    FOR EACH ROW EXECUTE FUNCTION protect_business();

-- Admin changes go through the SQL editor / service role, not the public API.
DROP POLICY IF EXISTS "Admins can manage all businesses" ON businesses;

-- --------------------------------------------
-- 3. Live-promotion limit per plan (Local 1, Zona 3, Ciudad/Estado unlimited)
-- --------------------------------------------
CREATE OR REPLACE FUNCTION enforce_promotion_limit() RETURNS TRIGGER AS $$
DECLARE
    v_tier TEXT;
    v_limit INTEGER;
    v_live INTEGER;
BEGIN
    IF NOT is_api_user() OR NEW.status::text <> 'active' THEN
        RETURN NEW;
    END IF;
    IF TG_OP = 'UPDATE' AND OLD.status::text = 'active' AND OLD.business_id = NEW.business_id THEN
        RETURN NEW; -- already live; editing it doesn't add one
    END IF;

    SELECT subscription_tier::text INTO v_tier FROM businesses WHERE id = NEW.business_id;
    v_limit := CASE COALESCE(v_tier, 'free') WHEN 'free' THEN 1 WHEN 'premium' THEN 3 ELSE NULL END;
    IF v_limit IS NULL THEN
        RETURN NEW;
    END IF;

    SELECT COUNT(*) INTO v_live
      FROM promotions
     WHERE business_id = NEW.business_id
       AND status = 'active'
       AND ends_at >= NOW()
       AND id <> NEW.id;

    IF v_live >= v_limit THEN
        RAISE EXCEPTION 'Tu plan permite % promoción(es) activa(s). Pausa una o mejora tu plan. / Your plan allows % live promotion(s).',
            v_limit, v_limit USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = public;

DROP TRIGGER IF EXISTS promotions_limit ON promotions;
CREATE TRIGGER promotions_limit
    BEFORE INSERT OR UPDATE OF status, business_id ON promotions
    FOR EACH ROW EXECUTE FUNCTION enforce_promotion_limit();

-- The redemption counter only moves through claim_promotion.
CREATE OR REPLACE FUNCTION protect_promotion_counter() RETURNS TRIGGER AS $$
BEGIN
    IF is_api_user() THEN
        IF TG_OP = 'INSERT' THEN
            NEW.current_redemptions := 0;
        ELSE
            NEW.current_redemptions := OLD.current_redemptions;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = public;

DROP TRIGGER IF EXISTS promotions_protect_counter ON promotions;
CREATE TRIGGER promotions_protect_counter
    BEFORE INSERT OR UPDATE ON promotions
    FOR EACH ROW EXECUTE FUNCTION protect_promotion_counter();

-- --------------------------------------------
-- 4. Coupons only through claim_promotion
-- --------------------------------------------
DROP POLICY IF EXISTS "Consumers can claim" ON redemptions;

-- --------------------------------------------
-- 5. Functions
-- --------------------------------------------
-- Fixed search_path on every SECURITY DEFINER function in public that is
-- ours: functions of extensions (PostGIS lives in public on some projects)
-- belong to Supabase's admin role and can't be changed from the SQL Editor.
DO $$
DECLARE f RECORD;
BEGIN
    FOR f IN
        SELECT p.oid::regprocedure AS sig
          FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
         WHERE n.nspname = 'public' AND p.prosecdef
           AND NOT EXISTS (SELECT 1 FROM unnest(COALESCE(p.proconfig, '{}')) c WHERE c LIKE 'search_path=%')
           AND NOT EXISTS (SELECT 1 FROM pg_depend d
                            WHERE d.classid = 'pg_proc'::regclass AND d.objid = p.oid AND d.deptype = 'e')
           AND pg_has_role(current_user, p.proowner, 'MEMBER')
    LOOP
        EXECUTE format('ALTER FUNCTION %s SET search_path = public, extensions', f.sig);
    END LOOP;
END $$;

-- Internal helpers: not callable through the API.
REVOKE ALL ON FUNCTION can_send_notification(UUID, UUID, INTEGER, INTEGER) FROM PUBLIC, anon, authenticated;

-- Coupons need an account.
REVOKE ALL ON FUNCTION claim_promotion(UUID, UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION claim_promotion(UUID, UUID) TO authenticated, service_role;
REVOKE ALL ON FUNCTION validate_redemption(TEXT, UUID, UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION validate_redemption(TEXT, UUID, UUID) TO authenticated, service_role;

-- --------------------------------------------
-- 6. Uploads: images only, 5 MB
-- --------------------------------------------
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM information_schema.columns
                WHERE table_schema = 'storage' AND table_name = 'buckets'
                  AND column_name = 'allowed_mime_types') THEN
        UPDATE storage.buckets
           SET file_size_limit = 5242880,
               allowed_mime_types = ARRAY['image/png', 'image/jpeg', 'image/webp', 'image/gif']
         WHERE id = 'business-assets';
    END IF;
END $$;

-- --------------------------------------------
-- 7. Account deletion
-- --------------------------------------------
-- History rows keep working without the person: their id is cleared.
DO $$
DECLARE r RECORD;
BEGIN
    FOR r IN
        SELECT c.conrelid::regclass AS tbl, c.conname, a.attname AS col, c.confrelid::regclass AS ref
          FROM pg_constraint c
          JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = c.conkey[1]
         WHERE c.contype = 'f'
           AND c.confdeltype = 'a' -- NO ACTION
           AND (c.conrelid, a.attname) IN (('redemptions'::regclass, 'validated_by'),
                                            ('analytics_events'::regclass, 'consumer_id'),
                                            ('analytics_events'::regclass, 'promotion_id'))
    LOOP
        EXECUTE format('ALTER TABLE %s DROP CONSTRAINT %I', r.tbl, r.conname);
        EXECUTE format('ALTER TABLE %s ADD CONSTRAINT %I FOREIGN KEY (%I) REFERENCES %s(id) ON DELETE SET NULL',
                       r.tbl, r.conname, r.col, r.ref);
    END LOOP;
END $$;

CREATE OR REPLACE FUNCTION delete_my_account() RETURNS JSON AS $$
DECLARE
    v_uid UUID := auth.uid();
BEGIN
    IF v_uid IS NULL THEN
        RETURN json_build_object('success', false, 'error', 'Inicia sesión primero');
    END IF;
    -- Uploaded photos stay public under the business; just unlink the owner.
    BEGIN
        EXECUTE 'UPDATE storage.objects SET owner = NULL WHERE owner = $1' USING v_uid;
    EXCEPTION WHEN OTHERS THEN NULL;
    END;
    -- Profile, businesses, promotions, coupons, favorites and notification
    -- history go with it (ON DELETE CASCADE from auth.users).
    DELETE FROM auth.users WHERE id = v_uid;
    RETURN json_build_object('success', true);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, auth;

REVOKE ALL ON FUNCTION delete_my_account() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION delete_my_account() TO authenticated;
