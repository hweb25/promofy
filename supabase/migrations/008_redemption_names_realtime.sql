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
