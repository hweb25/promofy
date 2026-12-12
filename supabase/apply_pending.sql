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
