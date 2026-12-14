-- =====================================================================
-- Promofy: everything the live database still needs, in one file.
-- Paste it all into Supabase → SQL Editor → Run. Safe to run more than once.
--
--   004  push a new deal to phones nearby, even with the app closed
--   005  packages: Local, Zona, Ciudad, Estado (+ city/state on profiles)
--   006  coupons that work offline, safer sign-up roles
--   007  security: private profiles, safer functions, account deletion
--   008  customer name on each coupon + live "applied" updates
--   009  Validar código: customer's name and login photo for the business
--   010  fixes "Upload failed: new row violates row-level security policy"
--   011  package reach: Local 2 km, Zona 5 km, Ciudad, Estado
--   012  more kinds of business: pastry, ice cream, supermarket, spa, dentist, fashion…
--   013  support messages, reports on promotions, super-admin panel
--   014  business finder: prospects saved from the admin panel
--   015  business page: menus, and a few words about the business on each deal
--   016  launch offer: every plan free to choose (switch in the admin panel)
--   017  promotions from the menu: 3x2 and birthday offers, customer birthdays
--   018  business applications: fiscal form, documents, admin approval, contract
--   019  stamp card (fidelización): sellos por visita, premios, QR del cliente
--
-- Generated from supabase/migrations/ by scripts/build-pending-sql.sh;
-- edit the migrations, not this file.
-- =====================================================================


-- ─────────────────────────────── 004_push ───────────────────────────────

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


-- ─────────────────────────────── 005_packages ───────────────────────────────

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


-- ─────────────────────────────── 006_coupons ───────────────────────────────

-- Coupons you can keep: a claimed code now stays valid until the deal ends
-- (at most 30 days) instead of 30 minutes, so people can save it (in the
-- app, as an image or PDF) and show it later at the business.
--
-- Also tightens who can do what:
--   * claim_promotion always claims for the signed-in user (auth.uid()),
--     whatever p_consumer_id says.
--   * validate_redemption only works for the owner of that business.
--   * Claiming the same deal again returns the coupon you already have.
--   * Each claim is logged as an 'offer_claimed' analytics event.
--   * Every account has a profile row (claims need one), and sign-up can no
--     longer pick its own role beyond consumer / business_owner.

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

    SELECT id, business_id, max_per_user, max_total_redemptions, current_redemptions, starts_at, ends_at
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

    IF v_promo.max_total_redemptions IS NOT NULL
       AND v_promo.current_redemptions >= v_promo.max_total_redemptions THEN
        RETURN json_build_object('success', false, 'error', 'Esta oferta se agotó');
    END IF;

    SELECT COUNT(*) INTO v_user_claims
      FROM redemptions
     WHERE promotion_id = p_promotion_id
       AND consumer_id = v_uid
       AND status IN ('claimed', 'redeemed');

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

    INSERT INTO redemptions (id, promotion_id, consumer_id, business_id, redemption_code, qr_data, expires_at)
    VALUES (
        v_id, p_promotion_id, v_uid, v_promo.business_id, v_code,
        -- The QR holds just the code: small, easy to scan from a printed
        -- page or a screenshot, and read by every scanner version.
        v_code,
        v_expires
    );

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

CREATE OR REPLACE FUNCTION validate_redemption(
    p_redemption_code TEXT,
    p_business_id UUID,
    p_validated_by UUID
)
RETURNS JSON AS $$
DECLARE
    v_uid UUID := COALESCE(auth.uid(),
                           CASE WHEN COALESCE(auth.role(), '') = 'service_role' THEN p_validated_by END);
    v_code TEXT := upper(regexp_replace(COALESCE(p_redemption_code, ''), '[^A-Za-z0-9]', '', 'g'));
    v_redemption RECORD;
BEGIN
    -- Only the business owner may redeem its codes.
    IF NOT EXISTS (SELECT 1 FROM businesses WHERE id = p_business_id AND owner_id = v_uid) THEN
        RETURN json_build_object('success', false, 'error', 'Solo el negocio puede validar este código');
    END IF;

    SELECT * INTO v_redemption
      FROM redemptions
     WHERE upper(redemption_code) = v_code AND business_id = p_business_id;

    IF v_redemption.id IS NULL THEN
        RETURN json_build_object('success', false, 'error', 'Código no válido para este negocio');
    END IF;

    IF v_redemption.status = 'redeemed' THEN
        RETURN json_build_object('success', false, 'error', 'Este código ya se usó');
    END IF;

    IF v_redemption.status = 'expired' OR v_redemption.expires_at < NOW() THEN
        UPDATE redemptions SET status = 'expired' WHERE id = v_redemption.id;
        RETURN json_build_object('success', false, 'error', 'Este código venció');
    END IF;

    UPDATE redemptions
       SET status = 'redeemed', redeemed_at = NOW(), validated_by = v_uid
     WHERE id = v_redemption.id;

    INSERT INTO analytics_events (business_id, event_type, promotion_id, consumer_id)
    VALUES (p_business_id, 'offer_redeemed', v_redemption.promotion_id, v_redemption.consumer_id);

    RETURN json_build_object(
        'success', true,
        'redemption_id', v_redemption.id,
        'promotion_id', v_redemption.promotion_id
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions;

-- Profile on sign-up: role limited to consumer / business_owner, never admin.
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO profiles (id, full_name, avatar_url, role)
    VALUES (
        NEW.id,
        COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.raw_user_meta_data->>'name', ''),
        COALESCE(NEW.raw_user_meta_data->>'avatar_url', NEW.raw_user_meta_data->>'picture', ''),
        CASE WHEN NEW.raw_user_meta_data->>'role' = 'business_owner'
             THEN 'business_owner'::user_role ELSE 'consumer'::user_role END
    )
    ON CONFLICT (id) DO NOTHING;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION handle_new_user();

-- Give a profile to every existing account that has none.
INSERT INTO profiles (id, full_name)
SELECT u.id, COALESCE(u.raw_user_meta_data->>'full_name', u.raw_user_meta_data->>'name', '')
  FROM auth.users u
 WHERE NOT EXISTS (SELECT 1 FROM profiles p WHERE p.id = u.id);


-- ─────────────────────────────── 007_security ───────────────────────────────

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


-- ─────────────────────────────── 008_redemption_names_realtime ───────────────────────────────

-- ============================================
-- 008: customer name on the coupon + live "applied" updates
-- ============================================
-- 007 made profiles private, so a business can no longer read the
-- customer's profile to show who is redeeming. Instead each coupon keeps
-- the customer's display name (first name and last initial only), which
-- the business already sees through the redemptions policies.
-- Run after 007.

ALTER TABLE redemptions ADD COLUMN IF NOT EXISTS customer_name TEXT;

CREATE OR REPLACE FUNCTION short_display_name(p_full TEXT) RETURNS TEXT AS $$
DECLARE
    parts TEXT[];
BEGIN
    parts := regexp_split_to_array(btrim(coalesce(p_full, '')), '\s+');
    IF parts IS NULL OR array_length(parts, 1) IS NULL OR parts[1] = '' THEN
        RETURN NULL;
    END IF;
    IF array_length(parts, 1) = 1 THEN
        RETURN parts[1];
    END IF;
    RETURN parts[1] || ' ' || upper(left(parts[2], 1)) || '.';
END;
$$ LANGUAGE plpgsql IMMUTABLE SET search_path = public;

CREATE OR REPLACE FUNCTION set_redemption_customer_name() RETURNS TRIGGER AS $$
BEGIN
    SELECT short_display_name(full_name) INTO NEW.customer_name
    FROM profiles WHERE id = NEW.consumer_id;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

DROP TRIGGER IF EXISTS redemptions_customer_name ON redemptions;
CREATE TRIGGER redemptions_customer_name
    BEFORE INSERT ON redemptions
    FOR EACH ROW EXECUTE FUNCTION set_redemption_customer_name();

-- Existing coupons.
UPDATE redemptions r
SET customer_name = short_display_name(p.full_name)
FROM profiles p
WHERE p.id = r.consumer_id AND r.customer_name IS NULL;

-- The customer's coupon screen listens for its own row turning
-- 'redeemed' (RLS still limits each user to their own rows).
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime')
       AND NOT EXISTS (
           SELECT 1 FROM pg_publication_tables
           WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'redemptions'
       ) THEN
        ALTER PUBLICATION supabase_realtime ADD TABLE public.redemptions;
    END IF;
END $$;


-- ─────────────────────────────── 009_redemption_customer ───────────────────────────────

-- ============================================
-- 009: who is redeeming: name and photo from the customer's account
-- ============================================
-- When staff validate a code, they see the same name and profile photo the
-- customer sees on their coupon, so they can tell it is the right person.
-- What a business sees about a customer:
--   * first name and last initial ("Ana M."), as in 008
--   * the profile photo from their login (Google) or account, if any
--   * when they joined Promofy and how many times they redeemed at this business
-- Never their email, phone or location.
-- Run after 008.

ALTER TABLE redemptions ADD COLUMN IF NOT EXISTS customer_avatar_url TEXT;

-- Only plain https image links are passed on.
CREATE OR REPLACE FUNCTION safe_avatar_url(p_url TEXT) RETURNS TEXT AS $$
    SELECT CASE
        WHEN p_url ~ '^https://[^\s"''<>]+$' AND length(p_url) <= 1024 THEN p_url
    END;
$$ LANGUAGE sql IMMUTABLE SET search_path = public;

-- Each new coupon keeps the customer's display name and photo.
CREATE OR REPLACE FUNCTION set_redemption_customer_name() RETURNS TRIGGER AS $$
BEGIN
    SELECT short_display_name(full_name), safe_avatar_url(avatar_url)
      INTO NEW.customer_name, NEW.customer_avatar_url
    FROM profiles WHERE id = NEW.consumer_id;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

DROP TRIGGER IF EXISTS redemptions_customer_name ON redemptions;
CREATE TRIGGER redemptions_customer_name
    BEFORE INSERT ON redemptions
    FOR EACH ROW EXECUTE FUNCTION set_redemption_customer_name();

-- Existing coupons.
UPDATE redemptions r
SET customer_avatar_url = safe_avatar_url(p.avatar_url),
    customer_name = coalesce(r.customer_name, short_display_name(p.full_name))
FROM profiles p
WHERE p.id = r.consumer_id AND r.customer_avatar_url IS NULL;

-- The customer card for a code being validated. Only the owner of the
-- business the coupon belongs to gets an answer; everyone else gets NULL.
-- Name and photo are read live from the profile, so a changed name shows.
CREATE OR REPLACE FUNCTION redemption_customer(p_redemption_id UUID)
RETURNS JSON AS $$
DECLARE
    r redemptions%ROWTYPE;
    p profiles%ROWTYPE;
    v_visits INT;
BEGIN
    SELECT * INTO r FROM redemptions WHERE id = p_redemption_id;
    IF NOT FOUND OR NOT EXISTS (
        SELECT 1 FROM businesses b WHERE b.id = r.business_id AND b.owner_id = auth.uid()
    ) THEN
        RETURN NULL;
    END IF;

    SELECT * INTO p FROM profiles WHERE id = r.consumer_id;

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
        'previous_visits', v_visits
    );
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public;

REVOKE ALL ON FUNCTION redemption_customer(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION redemption_customer(UUID) FROM anon;
GRANT EXECUTE ON FUNCTION redemption_customer(UUID) TO authenticated;


-- ─────────────────────────────── 010_storage_upload_fix ───────────────────────────────

-- ============================================
-- 010: fix logo and promotion photo uploads
-- ============================================
-- The policies in 003 used the bare column "name" inside a sub-query on
-- public.businesses. There, "name" means the business's name, not the
-- uploaded file's path, so the check never matched and every upload failed
-- with "new row violates row-level security policy".
-- These versions read the file path explicitly (objects.name).
-- Files live at businesses/<business_id>/...; only that business's owner
-- can add, replace or delete them. Anyone can view them (public bucket).

insert into storage.buckets (id, name, public)
values ('business-assets', 'business-assets', true)
on conflict (id) do update set public = true;

create or replace function public.owns_business_folder(p_path text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
    select split_part(p_path, '/', 1) = 'businesses'
       and exists (
           select 1 from public.businesses b
           where b.id::text = split_part(p_path, '/', 2)
             and b.owner_id = auth.uid()
       );
$$;

revoke all on function public.owns_business_folder(text) from public;
grant execute on function public.owns_business_folder(text) to authenticated;

drop policy if exists "Public read business assets" on storage.objects;
create policy "Public read business assets" on storage.objects
  for select using (bucket_id = 'business-assets');

drop policy if exists "Owners upload business assets" on storage.objects;
create policy "Owners upload business assets" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'business-assets' and public.owns_business_folder(objects.name));

drop policy if exists "Owners update business assets" on storage.objects;
create policy "Owners update business assets" on storage.objects
  for update to authenticated
  using (bucket_id = 'business-assets' and public.owns_business_folder(objects.name))
  with check (bucket_id = 'business-assets' and public.owns_business_folder(objects.name));

drop policy if exists "Owners delete business assets" on storage.objects;
create policy "Owners delete business assets" on storage.objects
  for delete to authenticated
  using (bucket_id = 'business-assets' and public.owns_business_folder(objects.name));


-- ─────────────────────────────── 011_package_reach ───────────────────────────────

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


-- ─────────────────────────────── 012_categories ───────────────────────────────

-- More kinds of businesses: food, shops, health & beauty, fashion, leisure.
-- (New enum values only; nothing in this script uses them yet, so it can run
-- in the same batch as the other migrations.)

ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'pastry';          -- Pastelería / repostería
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'ice_cream';       -- Heladería / cremería
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'supermarket';     -- Supermercado
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'grocery';         -- Abarrotes / minisúper
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'pharmacy';        -- Farmacia
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'spa';             -- Spa
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'massage';         -- Masajes
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'beauty';          -- Salón de belleza / barbería
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'chiropractor';    -- Quiropráctico
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'dentist';         -- Dentista
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'gym';             -- Gimnasio
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'womens_fashion';  -- Moda mujer
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'mens_fashion';    -- Moda hombre
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'perfumery';       -- Perfumería
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'retail';          -- Tienda
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'attraction';      -- Atracciones
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'hotel';           -- Hotel


-- ─────────────────────────────── 013_admin_support ───────────────────────────────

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


-- ─────────────────────────────── 014_business_leads ───────────────────────────────

-- =====================================================================
-- 014  Business finder: prospects for the super-admin panel
--
-- The admin panel looks up businesses by city or postal code in
-- OpenStreetMap (open data, ODbL) and, optionally, in the Google Places API.
-- The ones the admin saves land here as prospects to contact.
--
-- Google's terms only allow keeping the place id, so for source 'google'
-- this table stores the place id, the category searched and the admin's own
-- status and notes. Name, address, phone, rating… are always fetched live.
-- No API reaches this table directly: only the admin_* functions below.
-- =====================================================================

CREATE TABLE IF NOT EXISTS business_leads (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    source TEXT NOT NULL CHECK (source IN ('osm', 'google')),
    source_id TEXT NOT NULL CHECK (char_length(source_id) BETWEEN 1 AND 300),
    name TEXT,
    category TEXT,
    address TEXT,
    postal_code TEXT,
    city TEXT,
    phone TEXT,
    website TEXT,
    email TEXT,
    opening_hours TEXT,
    lat DOUBLE PRECISION,
    lng DOUBLE PRECISION,
    search_area TEXT,
    status TEXT NOT NULL DEFAULT 'new'
        CHECK (status IN ('new', 'contacted', 'interested', 'joined', 'not_interested')),
    notes TEXT CHECK (char_length(notes) <= 4000),
    created_by UUID DEFAULT auth.uid() REFERENCES profiles(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (source, source_id)
);

CREATE INDEX IF NOT EXISTS business_leads_status ON business_leads(status, created_at DESC);

ALTER TABLE business_leads ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON business_leads FROM PUBLIC, anon, authenticated;

-- Save the businesses the admin picked. Already-saved ones are skipped.
CREATE OR REPLACE FUNCTION admin_import_leads(p_leads JSONB)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_total INTEGER;
    v_in INTEGER;
BEGIN
    PERFORM admin_guard();
    IF p_leads IS NULL OR jsonb_typeof(p_leads) <> 'array' THEN
        RAISE EXCEPTION 'Expected a list of businesses';
    END IF;
    v_total := jsonb_array_length(p_leads);
    IF v_total > 500 THEN
        RAISE EXCEPTION 'Save at most 500 at a time';
    END IF;

    WITH rows AS (
        SELECT *
        FROM jsonb_to_recordset(p_leads) AS x(
            source TEXT, source_id TEXT, name TEXT, category TEXT, address TEXT,
            postal_code TEXT, city TEXT, phone TEXT, website TEXT, email TEXT,
            opening_hours TEXT, lat DOUBLE PRECISION, lng DOUBLE PRECISION, search_area TEXT
        )
    ), ins AS (
        INSERT INTO business_leads (source, source_id, name, category, address, postal_code, city,
                                    phone, website, email, opening_hours, lat, lng, search_area)
        SELECT r.source,
               left(r.source_id, 300),
               -- Google: only the place id (and our own fields) may be kept.
               CASE WHEN r.source = 'osm' THEN left(r.name, 200) END,
               left(r.category, 40),
               CASE WHEN r.source = 'osm' THEN left(r.address, 300) END,
               CASE WHEN r.source = 'osm' THEN left(r.postal_code, 20) END,
               CASE WHEN r.source = 'osm' THEN left(r.city, 120) END,
               CASE WHEN r.source = 'osm' THEN left(r.phone, 60) END,
               CASE WHEN r.source = 'osm' THEN left(r.website, 300) END,
               CASE WHEN r.source = 'osm' THEN left(r.email, 200) END,
               CASE WHEN r.source = 'osm' THEN left(r.opening_hours, 300) END,
               CASE WHEN r.source = 'osm' AND r.lat BETWEEN -90 AND 90 THEN r.lat END,
               CASE WHEN r.source = 'osm' AND r.lng BETWEEN -180 AND 180 THEN r.lng END,
               left(r.search_area, 120)
        FROM rows r
        WHERE r.source IN ('osm', 'google') AND coalesce(r.source_id, '') <> ''
        ON CONFLICT (source, source_id) DO NOTHING
        RETURNING 1
    )
    SELECT count(*) INTO v_in FROM ins;

    RETURN json_build_object('saved', v_in, 'skipped', v_total - v_in);
END;
$$;

-- Which of these results are already saved (to mark them in the search).
CREATE OR REPLACE FUNCTION admin_saved_lead_ids(p_source TEXT, p_ids TEXT[])
RETURNS TEXT[]
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    PERFORM admin_guard();
    RETURN coalesce((
        SELECT array_agg(l.source_id)
        FROM business_leads l
        WHERE l.source = p_source AND l.source_id = ANY (p_ids)
    ), ARRAY[]::TEXT[]);
END;
$$;

CREATE OR REPLACE FUNCTION admin_leads(
    p_search TEXT DEFAULT NULL,
    p_status TEXT DEFAULT NULL,
    p_limit INTEGER DEFAULT 25,
    p_offset INTEGER DEFAULT 0
)
RETURNS TABLE (
    id UUID, source TEXT, source_id TEXT, name TEXT, category TEXT, address TEXT,
    postal_code TEXT, city TEXT, phone TEXT, website TEXT, email TEXT, opening_hours TEXT,
    lat DOUBLE PRECISION, lng DOUBLE PRECISION, search_area TEXT, status TEXT, notes TEXT,
    created_at TIMESTAMPTZ, updated_at TIMESTAMPTZ, total BIGINT
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
#variable_conflict use_column
DECLARE
    v_q TEXT := '%' || coalesce(nullif(trim(p_search), ''), '') || '%';
BEGIN
    PERFORM admin_guard();
    RETURN QUERY
    SELECT l.id, l.source, l.source_id, l.name, l.category, l.address, l.postal_code, l.city,
           l.phone, l.website, l.email, l.opening_hours, l.lat, l.lng, l.search_area,
           l.status, l.notes, l.created_at, l.updated_at,
           count(*) OVER () AS total
    FROM business_leads l
    WHERE (coalesce(p_status, '') = '' OR l.status = p_status)
      AND (coalesce(trim(p_search), '') = ''
           OR l.name ILIKE v_q OR l.city ILIKE v_q OR l.postal_code ILIKE v_q
           OR l.address ILIKE v_q OR l.category ILIKE v_q OR l.search_area ILIKE v_q
           OR l.notes ILIKE v_q)
    ORDER BY l.created_at DESC, l.id
    LIMIT least(greatest(coalesce(p_limit, 25), 1), 200)
    OFFSET greatest(coalesce(p_offset, 0), 0);
END;
$$;

CREATE OR REPLACE FUNCTION admin_set_lead(p_id UUID, p_status TEXT DEFAULT NULL, p_notes TEXT DEFAULT NULL)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    PERFORM admin_guard();
    UPDATE business_leads
       SET status = coalesce(p_status, status),
           notes = CASE WHEN p_notes IS NULL THEN notes ELSE nullif(trim(p_notes), '') END,
           updated_at = now()
     WHERE id = p_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Prospect not found';
    END IF;
END;
$$;

CREATE OR REPLACE FUNCTION admin_delete_leads(p_ids UUID[])
RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_n INTEGER;
BEGIN
    PERFORM admin_guard();
    DELETE FROM business_leads WHERE id = ANY (p_ids);
    GET DIAGNOSTICS v_n = ROW_COUNT;
    RETURN v_n;
END;
$$;

DO $$
DECLARE
    f TEXT;
BEGIN
    FOREACH f IN ARRAY ARRAY[
        'admin_import_leads(jsonb)',
        'admin_saved_lead_ids(text, text[])',
        'admin_leads(text, text, integer, integer)',
        'admin_set_lead(uuid, text, text)',
        'admin_delete_leads(uuid[])'
    ] LOOP
        EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon', f);
        EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated', f);
    END LOOP;
END $$;


-- ─────────────────────────────── 015_menu_items ───────────────────────────────

-- =====================================================================
-- 015  Business page in the app: menus, and a few words about the business
--      on each deal
--
-- One row per dish or product, grouped by a free-text section
-- ("Entrantes", "Pizzas", "Bebidas"…). Anyone can read the available items
-- of an active business; only the business's owner can add or change them.
-- =====================================================================

CREATE TABLE IF NOT EXISTS menu_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id UUID NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
    section TEXT NOT NULL DEFAULT '' CHECK (char_length(section) <= 60),
    name TEXT NOT NULL CHECK (char_length(btrim(name)) BETWEEN 1 AND 120),
    description TEXT CHECK (description IS NULL OR char_length(description) <= 500),
    price NUMERIC(10, 2) CHECK (price IS NULL OR (price >= 0 AND price < 1000000)),
    image_url TEXT CHECK (image_url IS NULL OR (char_length(image_url) <= 1000 AND image_url ~* '^https://')),
    is_available BOOLEAN NOT NULL DEFAULT true,
    sort_order INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS menu_items_business ON menu_items(business_id, sort_order, created_at);

ALTER TABLE menu_items ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Anyone can read menus of active businesses" ON menu_items;
CREATE POLICY "Anyone can read menus of active businesses" ON menu_items
    FOR SELECT USING (
        is_available
        AND EXISTS (SELECT 1 FROM businesses b WHERE b.id = menu_items.business_id AND b.is_active)
    );

DROP POLICY IF EXISTS "Owners manage their menu" ON menu_items;
CREATE POLICY "Owners manage their menu" ON menu_items
    FOR ALL
    USING (EXISTS (SELECT 1 FROM businesses b WHERE b.id = menu_items.business_id AND b.owner_id = auth.uid()))
    WITH CHECK (EXISTS (SELECT 1 FROM businesses b WHERE b.id = menu_items.business_id AND b.owner_id = auth.uid()));

GRANT SELECT ON menu_items TO anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON menu_items TO authenticated;

-- Keep updated_at current, and keep each menu to a sensible size.
CREATE OR REPLACE FUNCTION menu_items_guard()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
    NEW.updated_at := now();
    NEW.name := btrim(NEW.name);
    NEW.section := btrim(coalesce(NEW.section, ''));
    IF TG_OP = 'INSERT' AND (SELECT count(*) FROM menu_items WHERE business_id = NEW.business_id) >= 300 THEN
        RAISE EXCEPTION 'Un menú puede tener como máximo 300 productos';
    END IF;
    IF TG_OP = 'UPDATE' AND NEW.business_id <> OLD.business_id THEN
        RAISE EXCEPTION 'No se puede mover un producto a otro negocio';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS menu_items_guard ON menu_items;
CREATE TRIGGER menu_items_guard
    BEFORE INSERT OR UPDATE ON menu_items
    FOR EACH ROW EXECUTE FUNCTION menu_items_guard();

-- The deal card also shows a few words about the business and its address.
-- Same view as before with three columns added at the end.
CREATE OR REPLACE VIEW active_promotions_view AS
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

-- Search as you type on the map: businesses whose name, live deals, menu,
-- kind of business ("panadería", "farmacia"…), description or address match
-- the words, nearest first.
-- Accents and capitals don't matter ("cafe" finds "Café"). Runs with the
-- caller's rights, so it only sees what anyone can already read.
CREATE OR REPLACE FUNCTION search_businesses(
    q TEXT,
    near_lat DOUBLE PRECISION DEFAULT NULL,
    near_lng DOUBLE PRECISION DEFAULT NULL,
    max_results INTEGER DEFAULT 8
)
RETURNS TABLE (
    business_id UUID,
    name TEXT,
    category TEXT,
    logo_url TEXT,
    city TEXT,
    latitude DOUBLE PRECISION,
    longitude DOUBLE PRECISION,
    distance_meters DOUBLE PRECISION,
    active_deals INTEGER,
    match_kind TEXT,
    matched TEXT
)
LANGUAGE sql
STABLE
SET search_path = public, extensions
AS $$
    WITH term AS (
        SELECT '%' || replace(replace(replace(
                   translate(lower(btrim(coalesce(q, ''))), 'áàäâéèëêíìïîóòöôúùüûñç', 'aaaaeeeeiiiioooouuuunc'),
                   '\', '\\'), '%', '\%'), '_', '\_') || '%' AS t,
               CASE WHEN near_lat IS NULL OR near_lng IS NULL THEN NULL
                    ELSE ST_SetSRID(ST_MakePoint(near_lng, near_lat), 4326)::geography END AS here
        WHERE char_length(btrim(coalesce(q, ''))) BETWEEN 2 AND 60
    ),
    hits AS (
        SELECT b.*, m.kind, m.matched, m.rank, term.here
        FROM businesses b
        CROSS JOIN term
        CROSS JOIN LATERAL (
            SELECT * FROM (
                SELECT 0 AS rank, 'name' AS kind, NULL::text AS matched
                WHERE translate(lower(b.name), 'áàäâéèëêíìïîóòöôúùüûñç', 'aaaaeeeeiiiioooouuuunc') LIKE term.t
                UNION ALL
                SELECT 1, 'deal', p.title
                FROM promotions p
                WHERE p.business_id = b.id AND p.status = 'active' AND p.starts_at <= now() AND p.ends_at >= now()
                  AND translate(lower(p.title), 'áàäâéèëêíìïîóòöôúùüûñç', 'aaaaeeeeiiiioooouuuunc') LIKE term.t
                UNION ALL
                SELECT 2, 'menu',
                       CASE WHEN translate(lower(mi.name), 'áàäâéèëêíìïîóòöôúùüûñç', 'aaaaeeeeiiiioooouuuunc') LIKE term.t
                            THEN mi.name ELSE mi.section END
                FROM menu_items mi
                WHERE mi.business_id = b.id AND mi.is_available
                  AND translate(lower(mi.name || ' ' || mi.section), 'áàäâéèëêíìïîóòöôúùüûñç', 'aaaaeeeeiiiioooouuuunc') LIKE term.t
                UNION ALL
                SELECT 3, 'category', NULL
                FROM (VALUES
                    ('restaurant', 'restaurante restaurantes comida comer cocina'),
                    ('cafe', 'cafeteria cafeterias cafe cafes brunch desayuno'),
                    ('bar', 'bar bares cantina chelas cerveza copas cocteles'),
                    ('bakery', 'panaderia panaderias pan bolleria'),
                    ('pastry', 'pasteleria pastelerias reposteria postres pasteles'),
                    ('ice_cream', 'heladeria heladerias helados nieves paletas cremeria'),
                    ('food_truck', 'food truck comida callejera garnachas'),
                    ('supermarket', 'supermercado super despensa'),
                    ('grocery', 'abarrotes minisuper tiendita ultramarinos'),
                    ('pharmacy', 'farmacia farmacias medicinas'),
                    ('spa', 'spa spas relax'),
                    ('massage', 'masajes masaje'),
                    ('beauty', 'belleza barberia peluqueria unas estetica salon'),
                    ('chiropractor', 'quiropractico quiropracticos quiro espalda'),
                    ('dentist', 'dentista dentistas dental dientes'),
                    ('gym', 'gimnasio gimnasios gym ejercicio'),
                    ('womens_fashion', 'moda mujer ropa vestidos'),
                    ('mens_fashion', 'moda hombre ropa sastreria trajes'),
                    ('perfumery', 'perfumeria perfumerias perfumes cosmeticos'),
                    ('retail', 'tienda tiendas regalos'),
                    ('attraction', 'atraccion atracciones planes paseos'),
                    ('hotel', 'hotel hoteles hospedaje'),
                    ('other', 'negocio')
                ) AS c(key, words)
                WHERE c.key = b.category::text AND c.words LIKE term.t
                UNION ALL
                SELECT 4, 'about', NULL
                WHERE translate(lower(coalesce(b.description, '') || ' ' || coalesce(b.address_line1, '') || ' ' || b.city),
                                'áàäâéèëêíìïîóòöôúùüûñç', 'aaaaeeeeiiiioooouuuunc') LIKE term.t
                UNION ALL
                SELECT 5, 'deal', p.title
                FROM promotions p
                WHERE p.business_id = b.id AND p.status = 'active' AND p.starts_at <= now() AND p.ends_at >= now()
                  AND translate(lower(coalesce(p.description, '')), 'áàäâéèëêíìïîóòöôúùüûñç', 'aaaaeeeeiiiioooouuuunc') LIKE term.t
            ) x
            ORDER BY rank
            LIMIT 1
        ) m
        WHERE b.is_active
          -- A name match counts anywhere; the rest only nearby (150 km).
          AND (m.rank = 0 OR term.here IS NULL OR ST_DWithin(b.location, term.here, 150000))
    )
    SELECT h.id, h.name, h.category::text, h.logo_url, h.city,
           ST_Y(h.location::geometry), ST_X(h.location::geometry),
           CASE WHEN h.here IS NULL THEN NULL ELSE ST_Distance(h.location, h.here) END,
           (SELECT count(*)::int FROM promotions p
             WHERE p.business_id = h.id AND p.status = 'active' AND p.starts_at <= now() AND p.ends_at >= now()
               AND (p.max_total_redemptions IS NULL OR p.current_redemptions < p.max_total_redemptions)),
           h.kind, h.matched
    FROM hits h
    ORDER BY h.rank,
             CASE WHEN h.here IS NULL THEN 0 ELSE ST_Distance(h.location, h.here) END,
             h.name
    LIMIT least(greatest(coalesce(max_results, 8), 1), 20);
$$;

REVOKE ALL ON FUNCTION search_businesses(TEXT, DOUBLE PRECISION, DOUBLE PRECISION, INTEGER) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION search_businesses(TEXT, DOUBLE PRECISION, DOUBLE PRECISION, INTEGER) TO anon, authenticated, service_role;


-- ─────────────────────────────── 016_free_plans ───────────────────────────────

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


-- ─────────────────────────────── 017_menu_promotions ───────────────────────────────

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


-- ─────────────────────────────── 018_business_applications ───────────────────────────────

-- ============================================
-- 018: business applications
--
-- A new business is not shown to customers straight away:
--
--   draft     the owner created the business and fills in the application
--             (business details, fiscal data, legal representative, documents)
--   pending   sent; a super-admin reviews it
--   changes   the admin asked for changes (review_note says what)
--   rejected  the admin said no (review_note says why)
--   approved  approved; the owner gets an email, downloads the guide and
--             the contract (PDF) and accepts the contract in the dashboard
--   live      contract accepted: the business is visible and can publish
--
-- Businesses that already exist are 'live'. Only the functions below move a
-- business from one step to the next; the app and the dashboard can't set
-- onboarding_status, and a business that isn't live stays hidden
-- (is_active = false) and can't publish promotions.
--
-- Documents (Constancia de Situación Fiscal, ID, proof of address, articles
-- of incorporation, storefront photo) go to the private bucket
-- 'business-docs', in <owner id>/<business id>/. Only the owner and admins can
-- open them.
--
-- Needs 007 (is_api_user), 011 (protect_business) and 013 (is_admin, admin_guard).
-- ============================================

-- 1. Where each business is in the process -------------------------------
ALTER TABLE businesses ADD COLUMN IF NOT EXISTS onboarding_status TEXT NOT NULL DEFAULT 'live';
ALTER TABLE businesses DROP CONSTRAINT IF EXISTS businesses_onboarding_status_check;
ALTER TABLE businesses ADD CONSTRAINT businesses_onboarding_status_check
    CHECK (onboarding_status IN ('draft', 'pending', 'changes', 'rejected', 'approved', 'live'));

-- Same as 011, plus: a business made from the app or the dashboard starts as
-- a hidden draft, and its owner can't change the step or show it early.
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
            IF NEW.onboarding_status <> 'live' THEN
                NEW.is_active := false;
            END IF;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = public;

-- No live promotions (and so no notifications) before the business is live.
CREATE OR REPLACE FUNCTION promotions_need_live_business() RETURNS TRIGGER AS $$
BEGIN
    IF is_api_user() AND NEW.status::text = 'active'
       AND EXISTS (SELECT 1 FROM businesses b
                    WHERE b.id = NEW.business_id AND b.onboarding_status <> 'live') THEN
        RAISE EXCEPTION 'Tu negocio aún no está aprobado: podrás publicar cuando aprobemos tu solicitud y aceptes el contrato. Mientras, guárdala como borrador.'
            USING ERRCODE = 'check_violation', HINT = 'business_not_live';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = public;

DROP TRIGGER IF EXISTS promotions_need_live_business ON promotions;
CREATE TRIGGER promotions_need_live_business
    BEFORE INSERT OR UPDATE OF status, business_id ON promotions
    FOR EACH ROW EXECUTE FUNCTION promotions_need_live_business();

-- 2. The application -----------------------------------------------------
CREATE TABLE IF NOT EXISTS business_applications (
    business_id UUID PRIMARY KEY REFERENCES businesses(id) ON DELETE CASCADE,
    owner_id UUID NOT NULL DEFAULT auth.uid() REFERENCES profiles(id) ON DELETE CASCADE,

    -- Fiscal data (as on the Constancia de Situación Fiscal)
    person_type TEXT CHECK (person_type IN ('fisica', 'moral')),
    legal_name TEXT CHECK (char_length(legal_name) <= 250),
    rfc TEXT CHECK (rfc IS NULL OR rfc ~ '^[A-ZÑ&]{3,4}[0-9]{6}[A-Z0-9]{3}$'),
    tax_regime TEXT CHECK (tax_regime IS NULL OR tax_regime ~ '^[0-9]{3}$'),
    fiscal_zip TEXT CHECK (fiscal_zip IS NULL OR fiscal_zip ~ '^[0-9]{5}$'),
    fiscal_address TEXT CHECK (char_length(fiscal_address) <= 400),
    cfdi_use TEXT CHECK (cfdi_use IS NULL OR cfdi_use ~ '^[A-Z]{1,2}[0-9]{2}$'),
    billing_email TEXT CHECK (billing_email IS NULL OR (char_length(billing_email) <= 320
                                                        AND billing_email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$')),

    -- Legal representative or owner
    rep_name TEXT CHECK (char_length(rep_name) <= 160),
    rep_position TEXT CHECK (char_length(rep_position) <= 80),
    rep_phone TEXT CHECK (rep_phone IS NULL OR rep_phone ~ '^\+?[0-9 ()-]{7,20}$'),
    rep_email TEXT CHECK (rep_email IS NULL OR (char_length(rep_email) <= 320
                                                AND rep_email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$')),

    -- About the business
    website TEXT CHECK (char_length(website) <= 200),
    instagram TEXT CHECK (char_length(instagram) <= 100),
    branches SMALLINT CHECK (branches BETWEEN 1 AND 999),
    years_open SMALLINT CHECK (years_open BETWEEN 0 AND 200),

    -- Documents (paths in the 'business-docs' bucket)
    csf_path TEXT,            -- Constancia de Situación Fiscal
    id_path TEXT,             -- INE / passport of the representative
    address_proof_path TEXT,  -- comprobante de domicilio
    deed_path TEXT,           -- acta constitutiva (persona moral)
    storefront_path TEXT,     -- photo of the storefront (optional)

    data_true BOOLEAN NOT NULL DEFAULT false,  -- "the information is true"

    -- Set by the functions below only
    submitted_at TIMESTAMPTZ,
    reviewed_at TIMESTAMPTZ,
    reviewed_by UUID REFERENCES profiles(id) ON DELETE SET NULL,
    review_note TEXT CHECK (char_length(review_note) <= 2000),
    approved_at TIMESTAMPTZ,
    contract_version TEXT CHECK (char_length(contract_version) <= 20),
    contract_signer TEXT CHECK (char_length(contract_signer) <= 160),
    contract_accepted_at TIMESTAMPTZ,
    contract_accepted_by UUID REFERENCES profiles(id) ON DELETE SET NULL,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_business_applications_owner ON business_applications(owner_id);

ALTER TABLE business_applications ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Owners read their application" ON business_applications;
CREATE POLICY "Owners read their application" ON business_applications
    FOR SELECT TO authenticated USING (owner_id = auth.uid());
DROP POLICY IF EXISTS "Owners start their application" ON business_applications;
CREATE POLICY "Owners start their application" ON business_applications
    FOR INSERT TO authenticated WITH CHECK (
        owner_id = auth.uid()
        AND EXISTS (SELECT 1 FROM businesses b WHERE b.id = business_id AND b.owner_id = auth.uid())
    );
DROP POLICY IF EXISTS "Owners edit their application" ON business_applications;
CREATE POLICY "Owners edit their application" ON business_applications
    FOR UPDATE TO authenticated USING (owner_id = auth.uid()) WITH CHECK (owner_id = auth.uid());

CREATE OR REPLACE FUNCTION business_applications_guard() RETURNS TRIGGER AS $$
DECLARE
    v_owner UUID;
    v_status TEXT;
    v_prefix TEXT;
BEGIN
    IF is_api_user() THEN
        IF TG_OP = 'UPDATE' THEN
            NEW.business_id := OLD.business_id;
        END IF;
        SELECT owner_id, onboarding_status INTO v_owner, v_status FROM businesses WHERE id = NEW.business_id;
        IF v_owner IS NULL OR v_owner IS DISTINCT FROM auth.uid() THEN
            RAISE EXCEPTION 'Ese negocio no es tuyo' USING ERRCODE = '42501';
        END IF;
        IF v_status NOT IN ('draft', 'changes') THEN
            RAISE EXCEPTION 'Tu solicitud ya fue enviada. Si necesitas cambiar algo, escríbenos a soporte.'
                USING ERRCODE = 'check_violation';
        END IF;
        NEW.owner_id := auth.uid();
        IF TG_OP = 'INSERT' THEN
            NEW.submitted_at := NULL; NEW.reviewed_at := NULL; NEW.reviewed_by := NULL;
            NEW.review_note := NULL; NEW.approved_at := NULL; NEW.contract_version := NULL;
            NEW.contract_signer := NULL; NEW.contract_accepted_at := NULL; NEW.contract_accepted_by := NULL;
            NEW.created_at := NOW();
        ELSE
            NEW.submitted_at := OLD.submitted_at; NEW.reviewed_at := OLD.reviewed_at;
            NEW.reviewed_by := OLD.reviewed_by; NEW.review_note := OLD.review_note;
            NEW.approved_at := OLD.approved_at; NEW.contract_version := OLD.contract_version;
            NEW.contract_signer := OLD.contract_signer; NEW.contract_accepted_at := OLD.contract_accepted_at;
            NEW.contract_accepted_by := OLD.contract_accepted_by; NEW.created_at := OLD.created_at;
        END IF;
    END IF;

    -- Tidy up what people type
    NEW.rfc := NULLIF(upper(regexp_replace(COALESCE(NEW.rfc, ''), '[\s-]', '', 'g')), '');
    NEW.fiscal_zip := NULLIF(regexp_replace(COALESCE(NEW.fiscal_zip, ''), '\s', '', 'g'), '');
    NEW.legal_name := NULLIF(btrim(NEW.legal_name), '');
    NEW.billing_email := NULLIF(lower(btrim(NEW.billing_email)), '');
    NEW.rep_email := NULLIF(lower(btrim(NEW.rep_email)), '');
    NEW.rep_name := NULLIF(btrim(NEW.rep_name), '');

    -- Documents must be in this business's own folder
    v_prefix := NEW.owner_id::text || '/' || NEW.business_id::text || '/';
    IF (NEW.csf_path IS NOT NULL AND left(NEW.csf_path, length(v_prefix)) <> v_prefix)
       OR (NEW.id_path IS NOT NULL AND left(NEW.id_path, length(v_prefix)) <> v_prefix)
       OR (NEW.address_proof_path IS NOT NULL AND left(NEW.address_proof_path, length(v_prefix)) <> v_prefix)
       OR (NEW.deed_path IS NOT NULL AND left(NEW.deed_path, length(v_prefix)) <> v_prefix)
       OR (NEW.storefront_path IS NOT NULL AND left(NEW.storefront_path, length(v_prefix)) <> v_prefix) THEN
        RAISE EXCEPTION 'Documento no válido' USING ERRCODE = 'check_violation';
    END IF;

    NEW.updated_at := NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = public;  -- not SECURITY DEFINER: is_api_user() needs the caller

DROP TRIGGER IF EXISTS business_applications_guard ON business_applications;
CREATE TRIGGER business_applications_guard
    BEFORE INSERT OR UPDATE ON business_applications
    FOR EACH ROW EXECUTE FUNCTION business_applications_guard();

-- 3. Documents bucket (private) -----------------------------------------
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('business-docs', 'business-docs', false, 10485760,
        ARRAY['application/pdf', 'image/jpeg', 'image/png', 'image/webp', 'image/heic', 'image/heif'])
ON CONFLICT (id) DO UPDATE
   SET public = false,
       file_size_limit = EXCLUDED.file_size_limit,
       allowed_mime_types = EXCLUDED.allowed_mime_types;

-- <owner id>/<business id>/…: the folder must be one of the caller's businesses.
-- (Reads objects.name explicitly: inside a sub-query on businesses, a bare
-- "name" would be the business's name; see 010.)
CREATE OR REPLACE FUNCTION public.owns_business_doc_folder(p_path TEXT) RETURNS BOOLEAN
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
    SELECT split_part(p_path, '/', 1) = auth.uid()::text
       AND EXISTS (SELECT 1 FROM public.businesses b
                    WHERE b.id::text = split_part(p_path, '/', 2) AND b.owner_id = auth.uid());
$$;
REVOKE ALL ON FUNCTION public.owns_business_doc_folder(TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.owns_business_doc_folder(TEXT) TO authenticated;

DROP POLICY IF EXISTS "Owners upload business docs" ON storage.objects;
CREATE POLICY "Owners upload business docs" ON storage.objects
    FOR INSERT TO authenticated WITH CHECK (
        bucket_id = 'business-docs'
        AND split_part(objects.name, '/', 1) = auth.uid()::text
        AND public.owns_business_doc_folder(objects.name)
    );
DROP POLICY IF EXISTS "Owners and admins read business docs" ON storage.objects;
CREATE POLICY "Owners and admins read business docs" ON storage.objects
    FOR SELECT TO authenticated USING (
        bucket_id = 'business-docs'
        AND (split_part(objects.name, '/', 1) = auth.uid()::text OR public.is_admin())
    );
DROP POLICY IF EXISTS "Owners replace business docs" ON storage.objects;
CREATE POLICY "Owners replace business docs" ON storage.objects
    FOR UPDATE TO authenticated USING (
        bucket_id = 'business-docs' AND split_part(objects.name, '/', 1) = auth.uid()::text
    );
DROP POLICY IF EXISTS "Owners delete business docs" ON storage.objects;
CREATE POLICY "Owners delete business docs" ON storage.objects
    FOR DELETE TO authenticated USING (
        bucket_id = 'business-docs' AND split_part(objects.name, '/', 1) = auth.uid()::text
    );

-- 4. Sending it ----------------------------------------------------------
-- Checks that everything needed is there; answers which fields are missing.
CREATE OR REPLACE FUNCTION submit_business_application(p_business_id UUID) RETURNS JSON AS $$
DECLARE
    v_uid UUID := auth.uid();
    b businesses%ROWTYPE;
    a business_applications%ROWTYPE;
    v_missing TEXT[] := ARRAY[]::TEXT[];
BEGIN
    IF v_uid IS NULL THEN
        RETURN json_build_object('success', false, 'error', 'Inicia sesión para continuar');
    END IF;
    SELECT * INTO b FROM businesses WHERE id = p_business_id AND owner_id = v_uid;
    IF NOT FOUND THEN
        RETURN json_build_object('success', false, 'error', 'Ese negocio no es tuyo');
    END IF;
    IF b.onboarding_status NOT IN ('draft', 'changes') THEN
        RETURN json_build_object('success', false, 'error', 'Tu solicitud ya fue enviada');
    END IF;
    SELECT * INTO a FROM business_applications WHERE business_id = p_business_id;
    IF NOT FOUND THEN
        RETURN json_build_object('success', false, 'error', 'Llena la solicitud primero');
    END IF;

    IF COALESCE(btrim(b.name), '') = '' THEN v_missing := array_append(v_missing, 'name'); END IF;
    IF COALESCE(btrim(b.address_line1), '') = '' THEN v_missing := array_append(v_missing, 'address'); END IF;
    IF b.location IS NULL THEN v_missing := array_append(v_missing, 'location'); END IF;
    IF a.person_type IS NULL THEN v_missing := array_append(v_missing, 'person_type'); END IF;
    IF a.legal_name IS NULL THEN v_missing := array_append(v_missing, 'legal_name'); END IF;
    IF a.rfc IS NULL
       OR (a.person_type = 'moral' AND length(a.rfc) <> 12)
       OR (a.person_type = 'fisica' AND length(a.rfc) <> 13) THEN
        v_missing := array_append(v_missing, 'rfc');
    END IF;
    IF a.tax_regime IS NULL THEN v_missing := array_append(v_missing, 'tax_regime'); END IF;
    IF a.fiscal_zip IS NULL THEN v_missing := array_append(v_missing, 'fiscal_zip'); END IF;
    IF a.rep_name IS NULL THEN v_missing := array_append(v_missing, 'rep_name'); END IF;
    IF a.rep_phone IS NULL THEN v_missing := array_append(v_missing, 'rep_phone'); END IF;
    IF a.csf_path IS NULL THEN v_missing := array_append(v_missing, 'csf'); END IF;
    IF a.id_path IS NULL THEN v_missing := array_append(v_missing, 'id'); END IF;
    IF a.address_proof_path IS NULL THEN v_missing := array_append(v_missing, 'address_proof'); END IF;
    IF a.person_type = 'moral' AND a.deed_path IS NULL THEN v_missing := array_append(v_missing, 'deed'); END IF;
    IF NOT a.data_true THEN v_missing := array_append(v_missing, 'data_true'); END IF;

    IF array_length(v_missing, 1) > 0 THEN
        RETURN json_build_object('success', false, 'missing', to_json(v_missing),
                                 'error', 'Faltan datos o documentos');
    END IF;

    UPDATE business_applications SET submitted_at = NOW(), updated_at = NOW() WHERE business_id = p_business_id;
    UPDATE businesses SET onboarding_status = 'pending', is_active = false WHERE id = p_business_id;
    RETURN json_build_object('success', true);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions;

-- 5. The contract --------------------------------------------------------
-- After approval: the owner types their full name and accepts; the business
-- goes live.
CREATE OR REPLACE FUNCTION accept_business_contract(p_business_id UUID, p_signer TEXT, p_version TEXT)
RETURNS JSON AS $$
DECLARE
    v_uid UUID := auth.uid();
    v_status TEXT;
    v_signer TEXT := btrim(regexp_replace(COALESCE(p_signer, ''), '\s+', ' ', 'g'));
BEGIN
    IF v_uid IS NULL THEN
        RETURN json_build_object('success', false, 'error', 'Inicia sesión para continuar');
    END IF;
    SELECT onboarding_status INTO v_status FROM businesses WHERE id = p_business_id AND owner_id = v_uid;
    IF NOT FOUND THEN
        RETURN json_build_object('success', false, 'error', 'Ese negocio no es tuyo');
    END IF;
    IF v_status = 'live' THEN
        RETURN json_build_object('success', true, 'already', true);
    END IF;
    IF v_status <> 'approved' THEN
        RETURN json_build_object('success', false, 'error', 'Tu solicitud todavía no está aprobada');
    END IF;
    IF char_length(v_signer) < 5 OR position(' ' IN v_signer) = 0 OR char_length(v_signer) > 160 THEN
        RETURN json_build_object('success', false, 'error', 'Escribe tu nombre completo');
    END IF;
    IF COALESCE(p_version, '') !~ '^[0-9]{4}-[0-9]{2}$' THEN
        RETURN json_build_object('success', false, 'error', 'Versión de contrato no válida');
    END IF;

    UPDATE business_applications
       SET contract_version = p_version, contract_signer = v_signer,
           contract_accepted_at = NOW(), contract_accepted_by = v_uid, updated_at = NOW()
     WHERE business_id = p_business_id;
    UPDATE businesses SET onboarding_status = 'live', is_active = true WHERE id = p_business_id;
    RETURN json_build_object('success', true);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions;

-- 6. Admin ---------------------------------------------------------------
CREATE OR REPLACE FUNCTION admin_applications(p_status TEXT DEFAULT NULL) RETURNS JSON AS $$
BEGIN
    PERFORM admin_guard();
    RETURN COALESCE((
        SELECT json_agg(row_to_json(x) ORDER BY x.sort_key, x.submitted_at NULLS LAST, x.created_at DESC)
          FROM (
            SELECT b.id AS business_id, b.name, b.category::text AS category, b.logo_url, b.phone, b.email,
                   b.address_line1 AS address, b.city, b.state, b.description,
                   ST_Y(b.location::geometry) AS lat, ST_X(b.location::geometry) AS lng,
                   b.onboarding_status AS status, b.created_at,
                   b.owner_id, p.full_name AS owner_name, u.email::text AS owner_email,
                   a.person_type, a.legal_name, a.rfc, a.tax_regime, a.fiscal_zip, a.fiscal_address,
                   a.cfdi_use, a.billing_email, a.rep_name, a.rep_position, a.rep_phone, a.rep_email,
                   a.website, a.instagram, a.branches, a.years_open,
                   a.csf_path, a.id_path, a.address_proof_path, a.deed_path, a.storefront_path,
                   a.data_true, a.submitted_at, a.reviewed_at, a.review_note, a.approved_at,
                   a.contract_version, a.contract_signer, a.contract_accepted_at,
                   (SELECT count(*) FROM businesses o WHERE o.owner_id = b.owner_id) AS owner_businesses,
                   CASE b.onboarding_status WHEN 'pending' THEN 0 WHEN 'changes' THEN 1 WHEN 'approved' THEN 2
                                            WHEN 'draft' THEN 3 WHEN 'rejected' THEN 4 ELSE 5 END AS sort_key
              FROM business_applications a
              JOIN businesses b ON b.id = a.business_id
              LEFT JOIN profiles p ON p.id = b.owner_id
              LEFT JOIN auth.users u ON u.id = b.owner_id
             WHERE p_status IS NULL OR p_status = '' OR b.onboarding_status = p_status
             LIMIT 500
          ) x
    ), '[]'::json);
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public, extensions;

-- p_decision: 'approve' | 'changes' | 'reject'. Answers what the email needs.
CREATE OR REPLACE FUNCTION admin_review_application(p_business_id UUID, p_decision TEXT, p_note TEXT DEFAULT NULL)
RETURNS JSON AS $$
DECLARE
    v_status TEXT;
    v_new TEXT;
    v_note TEXT := NULLIF(btrim(COALESCE(p_note, '')), '');
    v_out JSON;
BEGIN
    PERFORM admin_guard();
    SELECT onboarding_status INTO v_status FROM businesses WHERE id = p_business_id;
    IF NOT FOUND OR NOT EXISTS (SELECT 1 FROM business_applications WHERE business_id = p_business_id) THEN
        RETURN json_build_object('success', false, 'error', 'No existe esa solicitud');
    END IF;
    IF v_status = 'live' THEN
        RETURN json_build_object('success', false, 'error', 'Ese negocio ya está activo');
    END IF;
    v_new := CASE p_decision WHEN 'approve' THEN 'approved' WHEN 'changes' THEN 'changes'
                             WHEN 'reject' THEN 'rejected' END;
    IF v_new IS NULL THEN
        RETURN json_build_object('success', false, 'error', 'Decisión no válida');
    END IF;
    IF v_new IN ('changes', 'rejected') AND v_note IS NULL THEN
        RETURN json_build_object('success', false, 'error', 'Escribe el motivo para el negocio');
    END IF;
    IF char_length(v_note) > 2000 THEN
        RETURN json_build_object('success', false, 'error', 'El mensaje es muy largo');
    END IF;

    UPDATE business_applications
       SET reviewed_at = NOW(), reviewed_by = auth.uid(), review_note = v_note,
           approved_at = CASE WHEN v_new = 'approved' THEN NOW() ELSE approved_at END,
           updated_at = NOW()
     WHERE business_id = p_business_id;
    UPDATE businesses SET onboarding_status = v_new, is_active = false WHERE id = p_business_id;

    SELECT json_build_object(
               'success', true, 'status', v_new, 'note', v_note,
               'business_name', b.name, 'legal_name', a.legal_name,
               'owner_name', COALESCE(NULLIF(a.rep_name, ''), p.full_name),
               'owner_email', u.email::text)
      INTO v_out
      FROM businesses b
      JOIN business_applications a ON a.business_id = b.id
      LEFT JOIN profiles p ON p.id = b.owner_id
      LEFT JOIN auth.users u ON u.id = b.owner_id
     WHERE b.id = p_business_id;
    RETURN v_out;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions;

DO $$
DECLARE
    f TEXT;
BEGIN
    FOREACH f IN ARRAY ARRAY[
        'submit_business_application(uuid)',
        'accept_business_contract(uuid, text, text)',
        'admin_applications(text)',
        'admin_review_application(uuid, text, text)'
    ] LOOP
        EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon', f);
        EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
    END LOOP;
END $$;
REVOKE ALL ON FUNCTION business_applications_guard() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION promotions_need_live_business() FROM PUBLIC, anon, authenticated;


-- ─────────────────────────────── 019_loyalty ───────────────────────────────

-- 019 Loyalty: a stamp card for every business, on every plan.
--
--   * The owner sets it up: how many stamps fill the card (3 to 20), the
--     reward, and how many days the reward stays valid.
--   * A customer gets a stamp when the business validates one of their
--     Promofy coupons, or scans the customer's own QR ("member code").
--   * One stamp per visit: at most one every 4 hours per customer and
--     business, whichever way it came.
--   * A full card turns into a reward with its own code. The business scans
--     it like a coupon to hand the reward over.
--   * Customers and owners only read these tables; every change goes
--     through the functions below.
--
-- Codes: coupons have 8 characters, rewards 9 (starting with R) and member
-- codes 10 (starting with PM), so the three never clash.

-- 1. Tables ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS loyalty_programs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id UUID NOT NULL UNIQUE REFERENCES businesses(id) ON DELETE CASCADE,
    active BOOLEAN NOT NULL DEFAULT true,
    stamps_required SMALLINT NOT NULL DEFAULT 8 CHECK (stamps_required BETWEEN 3 AND 20),
    reward_title TEXT NOT NULL CHECK (char_length(btrim(reward_title)) BETWEEN 2 AND 80),
    reward_description TEXT CHECK (reward_description IS NULL OR char_length(reward_description) <= 300),
    reward_valid_days SMALLINT NOT NULL DEFAULT 30 CHECK (reward_valid_days BETWEEN 7 AND 365),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS loyalty_cards (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id UUID NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
    consumer_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    stamps SMALLINT NOT NULL DEFAULT 0 CHECK (stamps >= 0),
    total_stamps INTEGER NOT NULL DEFAULT 0,
    rewards_earned INTEGER NOT NULL DEFAULT 0,
    last_stamp_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (business_id, consumer_id)
);
CREATE INDEX IF NOT EXISTS idx_loyalty_cards_consumer ON loyalty_cards(consumer_id);

CREATE TABLE IF NOT EXISTS loyalty_stamps (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    card_id UUID NOT NULL REFERENCES loyalty_cards(id) ON DELETE CASCADE,
    business_id UUID NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
    consumer_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    source TEXT NOT NULL CHECK (source IN ('coupon', 'scan')),
    redemption_id UUID REFERENCES redemptions(id) ON DELETE SET NULL,
    stamped_by UUID REFERENCES profiles(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_loyalty_stamps_business ON loyalty_stamps(business_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_loyalty_stamps_card ON loyalty_stamps(card_id);

CREATE TABLE IF NOT EXISTS loyalty_rewards (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    card_id UUID NOT NULL REFERENCES loyalty_cards(id) ON DELETE CASCADE,
    business_id UUID NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
    consumer_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    code TEXT NOT NULL UNIQUE,
    title TEXT NOT NULL,
    description TEXT,
    status TEXT NOT NULL DEFAULT 'available' CHECK (status IN ('available', 'redeemed', 'expired')),
    expires_at TIMESTAMPTZ NOT NULL,
    redeemed_at TIMESTAMPTZ,
    redeemed_by UUID REFERENCES profiles(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_loyalty_rewards_business ON loyalty_rewards(business_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_loyalty_rewards_consumer ON loyalty_rewards(consumer_id);

-- The customer's own QR code. Kept apart from profiles so nothing else
-- about the profile changes, and only its owner can read it.
CREATE TABLE IF NOT EXISTS loyalty_members (
    consumer_id UUID PRIMARY KEY REFERENCES profiles(id) ON DELETE CASCADE,
    code TEXT NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

DROP TRIGGER IF EXISTS update_loyalty_programs_updated_at ON loyalty_programs;
CREATE TRIGGER update_loyalty_programs_updated_at
    BEFORE UPDATE ON loyalty_programs
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- 2. Who can read and write ---------------------------------------------

ALTER TABLE loyalty_programs ENABLE ROW LEVEL SECURITY;
ALTER TABLE loyalty_cards ENABLE ROW LEVEL SECURITY;
ALTER TABLE loyalty_stamps ENABLE ROW LEVEL SECURITY;
ALTER TABLE loyalty_rewards ENABLE ROW LEVEL SECURITY;
ALTER TABLE loyalty_members ENABLE ROW LEVEL SECURITY;

-- Programs: anyone sees an active card (it shows on the business page);
-- the owner sees and edits their own, active or not.
DROP POLICY IF EXISTS "Anyone reads active loyalty programs" ON loyalty_programs;
CREATE POLICY "Anyone reads active loyalty programs" ON loyalty_programs
    FOR SELECT USING (
        active
        OR EXISTS (SELECT 1 FROM businesses b WHERE b.id = business_id AND b.owner_id = auth.uid())
    );
DROP POLICY IF EXISTS "Owners create their loyalty program" ON loyalty_programs;
CREATE POLICY "Owners create their loyalty program" ON loyalty_programs
    FOR INSERT TO authenticated
    WITH CHECK (EXISTS (SELECT 1 FROM businesses b WHERE b.id = business_id AND b.owner_id = auth.uid()));
DROP POLICY IF EXISTS "Owners edit their loyalty program" ON loyalty_programs;
CREATE POLICY "Owners edit their loyalty program" ON loyalty_programs
    FOR UPDATE TO authenticated
    USING (EXISTS (SELECT 1 FROM businesses b WHERE b.id = business_id AND b.owner_id = auth.uid()))
    WITH CHECK (EXISTS (SELECT 1 FROM businesses b WHERE b.id = business_id AND b.owner_id = auth.uid()));

-- Cards, stamps and rewards: the customer sees their own, the owner sees
-- the ones of their business. Nobody writes to them directly.
DROP POLICY IF EXISTS "Read own or business loyalty cards" ON loyalty_cards;
CREATE POLICY "Read own or business loyalty cards" ON loyalty_cards
    FOR SELECT TO authenticated USING (
        consumer_id = auth.uid()
        OR EXISTS (SELECT 1 FROM businesses b WHERE b.id = business_id AND b.owner_id = auth.uid())
    );
DROP POLICY IF EXISTS "Read own or business loyalty stamps" ON loyalty_stamps;
CREATE POLICY "Read own or business loyalty stamps" ON loyalty_stamps
    FOR SELECT TO authenticated USING (
        consumer_id = auth.uid()
        OR EXISTS (SELECT 1 FROM businesses b WHERE b.id = business_id AND b.owner_id = auth.uid())
    );
DROP POLICY IF EXISTS "Read own or business loyalty rewards" ON loyalty_rewards;
CREATE POLICY "Read own or business loyalty rewards" ON loyalty_rewards
    FOR SELECT TO authenticated USING (
        consumer_id = auth.uid()
        OR EXISTS (SELECT 1 FROM businesses b WHERE b.id = business_id AND b.owner_id = auth.uid())
    );
DROP POLICY IF EXISTS "Read own member code" ON loyalty_members;
CREATE POLICY "Read own member code" ON loyalty_members
    FOR SELECT TO authenticated USING (consumer_id = auth.uid());

REVOKE INSERT, UPDATE, DELETE ON loyalty_cards, loyalty_stamps, loyalty_rewards, loyalty_members FROM anon, authenticated;
REVOKE INSERT, UPDATE, DELETE ON loyalty_programs FROM anon;
REVOKE DELETE ON loyalty_programs FROM authenticated;
REVOKE ALL ON loyalty_members FROM anon;

-- 3. Codes ----------------------------------------------------------------

-- p_prefix + p_len (up to 13) characters from the coupon alphabet (no 0/O,
-- 1/I). The randomness comes from gen_random_uuid(), which is strong enough
-- for codes that stay valid for weeks; its 13 fully random bytes are used.
CREATE OR REPLACE FUNCTION loyalty_random_code(p_prefix TEXT, p_len INT)
RETURNS TEXT AS $$
DECLARE
    v_alphabet CONSTANT TEXT := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    v_pos CONSTANT INT[] := ARRAY[0, 1, 2, 3, 4, 5, 9, 10, 11, 12, 13, 14, 15];
    v_bytes BYTEA := uuid_send(gen_random_uuid());
    v_code TEXT := p_prefix;
BEGIN
    FOR i IN 1..LEAST(p_len, 13) LOOP
        v_code := v_code || substr(v_alphabet, 1 + get_byte(v_bytes, v_pos[i]) % 32, 1);
    END LOOP;
    RETURN v_code;
END;
$$ LANGUAGE plpgsql VOLATILE SET search_path = public;

-- The signed-in customer's QR code, made the first time it's asked for.
CREATE OR REPLACE FUNCTION my_member_code()
RETURNS TEXT AS $$
DECLARE
    v_uid UUID := auth.uid();
    v_code TEXT;
BEGIN
    IF v_uid IS NULL THEN
        RETURN NULL;
    END IF;

    SELECT code INTO v_code FROM loyalty_members WHERE consumer_id = v_uid;
    IF v_code IS NOT NULL THEN
        RETURN v_code;
    END IF;

    INSERT INTO profiles (id) SELECT v_uid WHERE EXISTS (SELECT 1 FROM auth.users WHERE id = v_uid)
    ON CONFLICT (id) DO NOTHING;

    LOOP
        v_code := loyalty_random_code('PM', 8);
        EXIT WHEN NOT EXISTS (SELECT 1 FROM loyalty_members WHERE code = v_code);
    END LOOP;

    INSERT INTO loyalty_members (consumer_id, code) VALUES (v_uid, v_code)
    ON CONFLICT (consumer_id) DO NOTHING;

    SELECT code INTO v_code FROM loyalty_members WHERE consumer_id = v_uid;
    RETURN v_code;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- 4. Adding a stamp (internal) ---------------------------------------------
-- Returns what happened, for the scanner to show:
--   {stamped, reason?, stamps, required, next_at?, reward?: {code, title, expires_at}}
-- reason: 'no_program' (no active card at this business) or 'too_soon'
-- (stamped in the last 4 hours).

CREATE OR REPLACE FUNCTION loyalty_add_stamp(
    p_business_id UUID,
    p_consumer_id UUID,
    p_source TEXT,
    p_redemption_id UUID,
    p_by UUID
)
RETURNS JSON AS $$
DECLARE
    v_prog loyalty_programs%ROWTYPE;
    v_card loyalty_cards%ROWTYPE;
    v_code TEXT;
    v_expires TIMESTAMPTZ;
    v_reward JSON;
BEGIN
    SELECT * INTO v_prog FROM loyalty_programs WHERE business_id = p_business_id AND active;
    IF NOT FOUND THEN
        RETURN json_build_object('stamped', false, 'reason', 'no_program');
    END IF;

    INSERT INTO loyalty_cards (business_id, consumer_id) VALUES (p_business_id, p_consumer_id)
    ON CONFLICT (business_id, consumer_id) DO NOTHING;

    SELECT * INTO v_card FROM loyalty_cards
     WHERE business_id = p_business_id AND consumer_id = p_consumer_id
     FOR UPDATE;

    IF v_card.last_stamp_at IS NOT NULL AND v_card.last_stamp_at > NOW() - INTERVAL '4 hours' THEN
        RETURN json_build_object(
            'stamped', false, 'reason', 'too_soon',
            'stamps', LEAST(v_card.stamps, v_prog.stamps_required),
            'required', v_prog.stamps_required,
            'next_at', v_card.last_stamp_at + INTERVAL '4 hours',
            'reward_title', v_prog.reward_title
        );
    END IF;

    INSERT INTO loyalty_stamps (card_id, business_id, consumer_id, source, redemption_id, stamped_by)
    VALUES (v_card.id, p_business_id, p_consumer_id, p_source, p_redemption_id, p_by);

    v_card.stamps := v_card.stamps + 1;

    IF v_card.stamps >= v_prog.stamps_required THEN
        LOOP
            v_code := loyalty_random_code('R', 8);
            EXIT WHEN NOT EXISTS (SELECT 1 FROM loyalty_rewards WHERE code = v_code);
        END LOOP;
        v_expires := NOW() + make_interval(days => v_prog.reward_valid_days);

        INSERT INTO loyalty_rewards (card_id, business_id, consumer_id, code, title, description, expires_at)
        VALUES (v_card.id, p_business_id, p_consumer_id, v_code, v_prog.reward_title, v_prog.reward_description, v_expires);

        v_reward := json_build_object('code', v_code, 'title', v_prog.reward_title, 'expires_at', v_expires);

        UPDATE loyalty_cards
           SET stamps = 0, total_stamps = total_stamps + 1, rewards_earned = rewards_earned + 1, last_stamp_at = NOW()
         WHERE id = v_card.id;

        RETURN json_build_object(
            'stamped', true,
            'stamps', v_prog.stamps_required,
            'required', v_prog.stamps_required,
            'reward_title', v_prog.reward_title,
            'reward', v_reward
        );
    END IF;

    UPDATE loyalty_cards
       SET stamps = v_card.stamps, total_stamps = total_stamps + 1, last_stamp_at = NOW()
     WHERE id = v_card.id;

    RETURN json_build_object(
        'stamped', true,
        'stamps', v_card.stamps,
        'required', v_prog.stamps_required,
        'reward_title', v_prog.reward_title
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- 5. Validating a coupon also stamps the card -------------------------------
-- Same as 006, plus 'loyalty' in the answer. A loyalty problem never stops
-- the coupon from being validated.

CREATE OR REPLACE FUNCTION validate_redemption(
    p_redemption_code TEXT,
    p_business_id UUID,
    p_validated_by UUID
)
RETURNS JSON AS $$
DECLARE
    v_uid UUID := COALESCE(auth.uid(),
                           CASE WHEN COALESCE(auth.role(), '') = 'service_role' THEN p_validated_by END);
    v_code TEXT := upper(regexp_replace(COALESCE(p_redemption_code, ''), '[^A-Za-z0-9]', '', 'g'));
    v_redemption RECORD;
    v_loyalty JSON;
BEGIN
    -- Only the business owner may redeem its codes.
    IF NOT EXISTS (SELECT 1 FROM businesses WHERE id = p_business_id AND owner_id = v_uid) THEN
        RETURN json_build_object('success', false, 'error', 'Solo el negocio puede validar este código');
    END IF;

    SELECT * INTO v_redemption
      FROM redemptions
     WHERE upper(redemption_code) = v_code AND business_id = p_business_id;

    IF v_redemption.id IS NULL THEN
        RETURN json_build_object('success', false, 'error', 'Código no válido para este negocio');
    END IF;

    IF v_redemption.status = 'redeemed' THEN
        RETURN json_build_object('success', false, 'error', 'Este código ya se usó');
    END IF;

    IF v_redemption.status = 'expired' OR v_redemption.expires_at < NOW() THEN
        UPDATE redemptions SET status = 'expired' WHERE id = v_redemption.id;
        RETURN json_build_object('success', false, 'error', 'Este código venció');
    END IF;

    UPDATE redemptions
       SET status = 'redeemed', redeemed_at = NOW(), validated_by = v_uid
     WHERE id = v_redemption.id;

    INSERT INTO analytics_events (business_id, event_type, promotion_id, consumer_id)
    VALUES (p_business_id, 'offer_redeemed', v_redemption.promotion_id, v_redemption.consumer_id);

    BEGIN
        v_loyalty := loyalty_add_stamp(p_business_id, v_redemption.consumer_id, 'coupon', v_redemption.id, v_uid);
    EXCEPTION WHEN OTHERS THEN
        v_loyalty := NULL;
    END;

    RETURN json_build_object(
        'success', true,
        'redemption_id', v_redemption.id,
        'promotion_id', v_redemption.promotion_id,
        'loyalty', v_loyalty
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions;

-- 6. Scanning a member QR or a reward code ---------------------------------
-- Coupons keep their own lookup; this answers for the other two kinds.
--   member QR → adds a stamp at p_business_id (the store picked in the app)
--               {kind:'member', success, error?, customer, loyalty}
--   reward    → shows it, without using it yet (any of the owner's stores)
--               {kind:'reward', reward:{...}, customer}
--   otherwise → {kind:'none'}

CREATE OR REPLACE FUNCTION loyalty_customer(p_consumer_id UUID)
RETURNS JSON AS $$
    SELECT json_build_object(
        'name', short_display_name(p.full_name),
        'avatar_url', safe_avatar_url(p.avatar_url),
        'member_since', p.created_at
    )
    FROM profiles p WHERE p.id = p_consumer_id;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;

CREATE OR REPLACE FUNCTION scan_code(p_code TEXT, p_business_id UUID)
RETURNS JSON AS $$
DECLARE
    v_uid UUID := auth.uid();
    v_code TEXT := upper(regexp_replace(COALESCE(p_code, ''), '[^A-Za-z0-9]', '', 'g'));
    v_member UUID;
    v_rw RECORD;
    v_loyalty JSON;
BEGIN
    IF v_uid IS NULL OR NOT EXISTS (SELECT 1 FROM businesses WHERE id = p_business_id AND owner_id = v_uid) THEN
        RETURN json_build_object('kind', 'none', 'error', 'Solo el negocio puede escanear este código');
    END IF;

    SELECT consumer_id INTO v_member FROM loyalty_members WHERE code = v_code;
    IF v_member IS NOT NULL THEN
        v_loyalty := loyalty_add_stamp(p_business_id, v_member, 'scan', NULL, v_uid);
        RETURN json_build_object(
            'kind', 'member',
            'success', (v_loyalty->>'stamped')::boolean,
            'business_id', p_business_id,
            'customer', loyalty_customer(v_member),
            'loyalty', v_loyalty
        );
    END IF;

    SELECT r.*, b.name AS business_name INTO v_rw
      FROM loyalty_rewards r
      JOIN businesses b ON b.id = r.business_id
     WHERE r.code = v_code AND b.owner_id = v_uid;
    IF v_rw.id IS NOT NULL THEN
        RETURN json_build_object(
            'kind', 'reward',
            'reward', json_build_object(
                'id', v_rw.id,
                'code', v_rw.code,
                'title', v_rw.title,
                'description', v_rw.description,
                'status', CASE WHEN v_rw.status = 'available' AND v_rw.expires_at < NOW() THEN 'expired' ELSE v_rw.status END,
                'expires_at', v_rw.expires_at,
                'redeemed_at', v_rw.redeemed_at,
                'created_at', v_rw.created_at,
                'business_id', v_rw.business_id,
                'business_name', v_rw.business_name
            ),
            'customer', loyalty_customer(v_rw.consumer_id)
        );
    END IF;

    RETURN json_build_object('kind', 'none');
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- Hands a reward over: only the owner of its business, only once.
CREATE OR REPLACE FUNCTION redeem_loyalty_reward(p_code TEXT)
RETURNS JSON AS $$
DECLARE
    v_uid UUID := auth.uid();
    v_code TEXT := upper(regexp_replace(COALESCE(p_code, ''), '[^A-Za-z0-9]', '', 'g'));
    v_rw loyalty_rewards%ROWTYPE;
BEGIN
    SELECT r.* INTO v_rw
      FROM loyalty_rewards r
      JOIN businesses b ON b.id = r.business_id
     WHERE r.code = v_code AND b.owner_id = v_uid
     FOR UPDATE OF r;

    IF v_rw.id IS NULL THEN
        RETURN json_build_object('success', false, 'error', 'Este premio no es de tu negocio');
    END IF;
    IF v_rw.status = 'redeemed' THEN
        RETURN json_build_object('success', false, 'error', 'Este premio ya se entregó');
    END IF;
    IF v_rw.status = 'expired' OR v_rw.expires_at < NOW() THEN
        UPDATE loyalty_rewards SET status = 'expired' WHERE id = v_rw.id AND status = 'available';
        RETURN json_build_object('success', false, 'error', 'Este premio venció');
    END IF;

    UPDATE loyalty_rewards
       SET status = 'redeemed', redeemed_at = NOW(), redeemed_by = v_uid
     WHERE id = v_rw.id;

    RETURN json_build_object('success', true, 'reward_id', v_rw.id, 'title', v_rw.title);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- 7. The customer's cards ----------------------------------------------------
-- Every card they hold, with the business, progress and rewards not yet used
-- (plus ones used in the last 30 days).

CREATE OR REPLACE FUNCTION my_loyalty_cards()
RETURNS JSON AS $$
    SELECT COALESCE(json_agg(x ORDER BY x.sort_at DESC NULLS LAST), '[]'::json)
    FROM (
        SELECT
            c.id AS card_id,
            c.business_id,
            b.name AS business_name,
            b.logo_url,
            b.category::text AS category,
            COALESCE(p.active, false) AS active,
            LEAST(c.stamps, COALESCE(p.stamps_required, c.stamps)) AS stamps,
            p.stamps_required AS required,
            p.reward_title,
            p.reward_description,
            c.total_stamps,
            c.rewards_earned,
            c.last_stamp_at,
            GREATEST(c.last_stamp_at, (SELECT max(r.created_at) FROM loyalty_rewards r WHERE r.card_id = c.id)) AS sort_at,
            (SELECT COALESCE(json_agg(json_build_object(
                        'id', r.id, 'code', r.code, 'title', r.title, 'description', r.description,
                        'status', CASE WHEN r.status = 'available' AND r.expires_at < NOW() THEN 'expired' ELSE r.status END,
                        'expires_at', r.expires_at, 'redeemed_at', r.redeemed_at, 'created_at', r.created_at
                    ) ORDER BY r.created_at DESC), '[]'::json)
               FROM loyalty_rewards r
              WHERE r.card_id = c.id
                AND (r.status = 'available' OR r.redeemed_at > NOW() - INTERVAL '30 days')) AS rewards
        FROM loyalty_cards c
        JOIN businesses b ON b.id = c.business_id
        LEFT JOIN loyalty_programs p ON p.business_id = c.business_id
        WHERE c.consumer_id = auth.uid()
    ) x;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;

-- 8. The owner's overview -------------------------------------------------------
-- Numbers for the dashboard and the app, plus the latest stamps and rewards
-- with the customer's short name and photo (owners can't read profiles).

CREATE OR REPLACE FUNCTION loyalty_overview(p_business_id UUID)
RETURNS JSON AS $$
DECLARE
    v_uid UUID := auth.uid();
BEGIN
    IF v_uid IS NULL OR NOT EXISTS (SELECT 1 FROM businesses WHERE id = p_business_id AND owner_id = v_uid) THEN
        RETURN NULL;
    END IF;

    RETURN json_build_object(
        'members', (SELECT count(*) FROM loyalty_cards WHERE business_id = p_business_id),
        'active_30d', (SELECT count(DISTINCT consumer_id) FROM loyalty_stamps
                        WHERE business_id = p_business_id AND created_at > NOW() - INTERVAL '30 days'),
        'stamps_30d', (SELECT count(*) FROM loyalty_stamps
                        WHERE business_id = p_business_id AND created_at > NOW() - INTERVAL '30 days'),
        'stamps_total', (SELECT count(*) FROM loyalty_stamps WHERE business_id = p_business_id),
        'rewards_issued', (SELECT count(*) FROM loyalty_rewards WHERE business_id = p_business_id),
        'rewards_redeemed', (SELECT count(*) FROM loyalty_rewards WHERE business_id = p_business_id AND status = 'redeemed'),
        'rewards_waiting', (SELECT count(*) FROM loyalty_rewards
                             WHERE business_id = p_business_id AND status = 'available' AND expires_at > NOW()),
        'returning', (SELECT count(*) FROM loyalty_cards WHERE business_id = p_business_id AND total_stamps >= 2),
        'recent', (
            SELECT COALESCE(json_agg(e ORDER BY e.at DESC), '[]'::json)
            FROM (
                (SELECT 'stamp' AS type, s.source, s.created_at AS at,
                        short_display_name(p.full_name) AS name, safe_avatar_url(p.avatar_url) AS avatar_url,
                        NULL::text AS title
                   FROM loyalty_stamps s JOIN profiles p ON p.id = s.consumer_id
                  WHERE s.business_id = p_business_id
                  ORDER BY s.created_at DESC LIMIT 20)
                UNION ALL
                (SELECT CASE WHEN r.status = 'redeemed' THEN 'reward_redeemed' ELSE 'reward_earned' END,
                        NULL, COALESCE(r.redeemed_at, r.created_at),
                        short_display_name(p.full_name), safe_avatar_url(p.avatar_url), r.title
                   FROM loyalty_rewards r JOIN profiles p ON p.id = r.consumer_id
                  WHERE r.business_id = p_business_id
                  ORDER BY COALESCE(r.redeemed_at, r.created_at) DESC LIMIT 10)
            ) e
        )
    );
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public;

-- 9. Grants ----------------------------------------------------------------------

REVOKE ALL ON FUNCTION loyalty_random_code(TEXT, INT) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION loyalty_add_stamp(UUID, UUID, TEXT, UUID, UUID) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION loyalty_customer(UUID) FROM PUBLIC, anon, authenticated;

REVOKE ALL ON FUNCTION validate_redemption(TEXT, UUID, UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION validate_redemption(TEXT, UUID, UUID) TO authenticated, service_role;

DO $$
DECLARE f TEXT;
BEGIN
    FOREACH f IN ARRAY ARRAY[
        'my_member_code()',
        'scan_code(TEXT, UUID)',
        'redeem_loyalty_reward(TEXT)',
        'my_loyalty_cards()',
        'loyalty_overview(UUID)'
    ] LOOP
        EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon', f);
        EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
    END LOOP;
END $$;
