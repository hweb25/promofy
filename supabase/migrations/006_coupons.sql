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
