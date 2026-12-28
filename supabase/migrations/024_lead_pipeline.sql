-- =====================================================================
-- 024  Prospects: sales pipeline stages
--
-- Adds the steps between "interested" and a paying business:
--   link_sent  the sign-up link was sent
--   unpaid     signed up, not paying yet
--   paid       paying customer
-- ("joined" stays for businesses that joined on the free plan.)
-- =====================================================================

ALTER TABLE business_leads DROP CONSTRAINT IF EXISTS business_leads_status_check;
ALTER TABLE business_leads ADD CONSTRAINT business_leads_status_check
    CHECK (status IN ('new', 'contacted', 'interested', 'link_sent', 'unpaid', 'paid', 'joined', 'not_interested'));
