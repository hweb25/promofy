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
