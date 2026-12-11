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
