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
