-- =====================================================================
-- Promofy: everything the live database still needs, in one file.
-- Paste it all into Supabase → SQL Editor → Run. Safe to run more than once.
--
--   022  correos automáticos: pedidos y citas (negocio y cliente), promoción
--        nueva (clientes cerca, máx. 1 al día, con enlace para darse de baja),
--        solicitudes de negocio y mensajes de soporte (admins)
--
-- 004–021 are already on the live database (applied December 2026).
--
-- Generated from supabase/migrations/ by scripts/build-pending-sql.sh;
-- edit the migrations, not this file.
-- =====================================================================


-- ─────────────────────────────── 022_email_events ───────────────────────────────

-- ============================================
-- 022: Emails for orders, appointments, new promotions, applications and
-- support messages.
--
--   * When one of these rows is created or changes status, the database
--     tells the dashboard (pg_net, async: never slows down or blocks the
--     app). The dashboard reads the row again and sends the emails through
--     Zoho SMTP (see EMAIL.md). Only { table, id } travels.
--   * email_log: each event is emailed once.
--   * profiles.email_promos: customers can stop offer emails with the link
--     at the bottom (order and appointment emails keep coming).
--   * promo_email_log + get_email_audience(): who gets a new promotion by
--     email (customers in the business's city or reach, at most one offer
--     email a day each).
-- Needs 005 (place_key), 011 (tier_radius), 018, 020 and 021 (is_demo).
-- ============================================

CREATE EXTENSION IF NOT EXISTS pg_net;

ALTER TABLE profiles ADD COLUMN IF NOT EXISTS email_promos BOOLEAN NOT NULL DEFAULT true;

CREATE TABLE IF NOT EXISTS email_log (
    key TEXT PRIMARY KEY,
    recipients INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
ALTER TABLE email_log ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON email_log FROM PUBLIC, anon, authenticated;

CREATE TABLE IF NOT EXISTS promo_email_log (
    id BIGSERIAL PRIMARY KEY,
    consumer_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    promotion_id UUID REFERENCES promotions(id) ON DELETE SET NULL,
    sent_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS promo_email_log_consumer ON promo_email_log(consumer_id, sent_at DESC);
ALTER TABLE promo_email_log ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON promo_email_log FROM PUBLIC, anon, authenticated;

-- --------------------------------------------
-- Who gets a new promotion by email
-- --------------------------------------------
CREATE OR REPLACE FUNCTION get_email_audience(p_promotion_id UUID)
RETURNS TABLE (consumer_id UUID, email TEXT, full_name TEXT) AS $$
    SELECT pr.id, u.email::text, pr.full_name
      FROM promotions p
      JOIN businesses b ON b.id = p.business_id
      JOIN profiles pr ON pr.role = 'consumer'
                      AND COALESCE(pr.is_active, true)
                      AND pr.email_promos
                      AND pr.id <> b.owner_id
      JOIN auth.users u ON u.id = pr.id
                       AND u.email IS NOT NULL
                       AND u.email NOT LIKE '%@demo.promofy.com.mx'
                       AND (u.banned_until IS NULL OR u.banned_until < now())
     WHERE p.id = p_promotion_id
       AND b.is_active
       AND NOT b.is_demo
       AND (
            (pr.last_location IS NOT NULL
             AND ST_DWithin(pr.last_location, b.location, GREATEST(tier_radius(b.subscription_tier::text), 5000)))
         OR place_key(pr.city) = place_key(b.city)
         OR (b.subscription_tier::text = 'state' AND place_key(pr.state) = place_key(b.state))
       )
       AND NOT EXISTS (
            SELECT 1 FROM promo_email_log l
             WHERE l.consumer_id = pr.id AND l.sent_at > now() - INTERVAL '20 hours'
       )
     LIMIT 5000;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, extensions;

REVOKE ALL ON FUNCTION get_email_audience(UUID) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION get_email_audience(UUID) TO service_role;

-- --------------------------------------------
-- Tell the dashboard something happened
-- --------------------------------------------
CREATE OR REPLACE FUNCTION email_hook() RETURNS TRIGGER AS $$
BEGIN
    BEGIN
        PERFORM net.http_post(
            url := 'https://app.promofy.com.mx/api/hooks/email',
            body := jsonb_build_object('table', TG_TABLE_NAME, 'id', NEW.id),
            headers := '{"Content-Type": "application/json"}'::jsonb,
            timeout_milliseconds := 5000
        );
    EXCEPTION WHEN OTHERS THEN
        NULL; -- an email must never stop an order, a booking or a promotion
    END;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions;

REVOKE ALL ON FUNCTION email_hook() FROM PUBLIC, anon, authenticated;

-- Orders: new, and every status change.
DROP TRIGGER IF EXISTS email_order_new ON orders;
CREATE TRIGGER email_order_new AFTER INSERT ON orders
    FOR EACH ROW EXECUTE FUNCTION email_hook();
DROP TRIGGER IF EXISTS email_order_status ON orders;
CREATE TRIGGER email_order_status AFTER UPDATE OF status ON orders
    FOR EACH ROW WHEN (OLD.status IS DISTINCT FROM NEW.status) EXECUTE FUNCTION email_hook();

-- Appointments: new, and every status change.
DROP TRIGGER IF EXISTS email_appointment_new ON appointments;
CREATE TRIGGER email_appointment_new AFTER INSERT ON appointments
    FOR EACH ROW EXECUTE FUNCTION email_hook();
DROP TRIGGER IF EXISTS email_appointment_status ON appointments;
CREATE TRIGGER email_appointment_status AFTER UPDATE OF status ON appointments
    FOR EACH ROW WHEN (OLD.status IS DISTINCT FROM NEW.status) EXECUTE FUNCTION email_hook();

-- Promotions: when one goes live.
DROP TRIGGER IF EXISTS email_promotion_new ON promotions;
CREATE TRIGGER email_promotion_new AFTER INSERT ON promotions
    FOR EACH ROW WHEN (NEW.status = 'active') EXECUTE FUNCTION email_hook();
DROP TRIGGER IF EXISTS email_promotion_live ON promotions;
CREATE TRIGGER email_promotion_live AFTER UPDATE OF status ON promotions
    FOR EACH ROW WHEN (NEW.status = 'active' AND OLD.status IS DISTINCT FROM NEW.status) EXECUTE FUNCTION email_hook();

-- Businesses: an application sent for review.
DROP TRIGGER IF EXISTS email_business_application ON businesses;
CREATE TRIGGER email_business_application AFTER UPDATE OF onboarding_status ON businesses
    FOR EACH ROW WHEN (NEW.onboarding_status = 'pending' AND OLD.onboarding_status IS DISTINCT FROM NEW.onboarding_status)
    EXECUTE FUNCTION email_hook();

-- Support messages from the app.
DROP TRIGGER IF EXISTS email_support_ticket ON support_tickets;
CREATE TRIGGER email_support_ticket AFTER INSERT ON support_tickets
    FOR EACH ROW EXECUTE FUNCTION email_hook();
