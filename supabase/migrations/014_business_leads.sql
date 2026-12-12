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
