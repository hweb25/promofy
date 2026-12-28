-- Prospect pipeline board: counts per stage, a contact channel per prospect,
-- and a work-queue order (the longest-untouched first).

-- The channel to reach a prospect: what the notes say ("Canal: ..."), else
-- the best contact the row has.
CREATE OR REPLACE FUNCTION lead_channel(p_notes TEXT, p_email TEXT, p_phone TEXT, p_website TEXT)
RETURNS TEXT
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT CASE
        WHEN p_notes ILIKE '%Canal: correo%' THEN 'email'
        WHEN p_notes ILIKE '%Canal: WhatsApp%' THEN 'whatsapp'
        WHEN p_notes ILIKE '%Canal: formulario%' THEN 'web'
        WHEN p_notes ILIKE '%Canal: visita%' THEN 'visit'
        WHEN p_email IS NOT NULL THEN 'email'
        WHEN p_phone IS NOT NULL THEN 'whatsapp'
        WHEN p_website IS NOT NULL THEN 'web'
        ELSE 'visit'
    END;
$$;

CREATE OR REPLACE FUNCTION admin_lead_counts(p_search TEXT DEFAULT NULL, p_channel TEXT DEFAULT NULL)
RETURNS TABLE (status TEXT, n BIGINT, stale BIGINT)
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
    SELECT l.status, count(*),
           count(*) FILTER (WHERE l.status IN ('contacted', 'interested', 'link_sent', 'unpaid')
                              AND l.updated_at < now() - interval '5 days')
    FROM business_leads l
    WHERE (coalesce(p_channel, '') = '' OR lead_channel(l.notes, l.email, l.phone, l.website) = p_channel)
      AND (coalesce(trim(p_search), '') = ''
           OR l.name ILIKE v_q OR l.city ILIKE v_q OR l.postal_code ILIKE v_q
           OR l.address ILIKE v_q OR l.category ILIKE v_q OR l.search_area ILIKE v_q
           OR l.notes ILIKE v_q)
    GROUP BY l.status;
END;
$$;

CREATE OR REPLACE FUNCTION admin_lead_board(
    p_search TEXT DEFAULT NULL,
    p_status TEXT DEFAULT NULL,
    p_channel TEXT DEFAULT NULL,
    p_limit INTEGER DEFAULT 50,
    p_offset INTEGER DEFAULT 0
)
RETURNS TABLE (
    id UUID, source TEXT, source_id TEXT, name TEXT, category TEXT, address TEXT,
    postal_code TEXT, city TEXT, phone TEXT, website TEXT, email TEXT, opening_hours TEXT,
    lat DOUBLE PRECISION, lng DOUBLE PRECISION, search_area TEXT, status TEXT, notes TEXT,
    created_at TIMESTAMPTZ, updated_at TIMESTAMPTZ, channel TEXT, total BIGINT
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
    SELECT * FROM (
        SELECT l.id, l.source, l.source_id, l.name, l.category, l.address, l.postal_code, l.city,
               l.phone, l.website, l.email, l.opening_hours, l.lat, l.lng, l.search_area,
               l.status, l.notes, l.created_at, l.updated_at,
               lead_channel(l.notes, l.email, l.phone, l.website) AS channel,
               count(*) OVER () AS total
        FROM business_leads l
        WHERE (coalesce(p_status, '') = '' OR l.status = p_status)
          AND (coalesce(p_channel, '') = '' OR lead_channel(l.notes, l.email, l.phone, l.website) = p_channel)
          AND (coalesce(trim(p_search), '') = ''
               OR l.name ILIKE v_q OR l.city ILIKE v_q OR l.postal_code ILIKE v_q
               OR l.address ILIKE v_q OR l.category ILIKE v_q OR l.search_area ILIKE v_q
               OR l.notes ILIKE v_q)
    ) b
    ORDER BY b.updated_at ASC, b.name, b.id
    LIMIT least(greatest(coalesce(p_limit, 50), 1), 200)
    OFFSET greatest(coalesce(p_offset, 0), 0);
END;
$$;

REVOKE ALL ON FUNCTION admin_lead_counts(text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION admin_lead_counts(text, text) TO authenticated;
REVOKE ALL ON FUNCTION admin_lead_board(text, text, text, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION admin_lead_board(text, text, text, integer, integer) TO authenticated;
