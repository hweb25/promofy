-- =====================================================================
-- 015  Business page in the app: menus, and a few words about the business
--      on each deal
--
-- One row per dish or product, grouped by a free-text section
-- ("Entrantes", "Pizzas", "Bebidas"…). Anyone can read the available items
-- of an active business; only the business's owner can add or change them.
-- =====================================================================

CREATE TABLE IF NOT EXISTS menu_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id UUID NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
    section TEXT NOT NULL DEFAULT '' CHECK (char_length(section) <= 60),
    name TEXT NOT NULL CHECK (char_length(btrim(name)) BETWEEN 1 AND 120),
    description TEXT CHECK (description IS NULL OR char_length(description) <= 500),
    price NUMERIC(10, 2) CHECK (price IS NULL OR (price >= 0 AND price < 1000000)),
    image_url TEXT CHECK (image_url IS NULL OR (char_length(image_url) <= 1000 AND image_url ~* '^https://')),
    is_available BOOLEAN NOT NULL DEFAULT true,
    sort_order INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS menu_items_business ON menu_items(business_id, sort_order, created_at);

ALTER TABLE menu_items ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Anyone can read menus of active businesses" ON menu_items;
CREATE POLICY "Anyone can read menus of active businesses" ON menu_items
    FOR SELECT USING (
        is_available
        AND EXISTS (SELECT 1 FROM businesses b WHERE b.id = menu_items.business_id AND b.is_active)
    );

DROP POLICY IF EXISTS "Owners manage their menu" ON menu_items;
CREATE POLICY "Owners manage their menu" ON menu_items
    FOR ALL
    USING (EXISTS (SELECT 1 FROM businesses b WHERE b.id = menu_items.business_id AND b.owner_id = auth.uid()))
    WITH CHECK (EXISTS (SELECT 1 FROM businesses b WHERE b.id = menu_items.business_id AND b.owner_id = auth.uid()));

GRANT SELECT ON menu_items TO anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON menu_items TO authenticated;

-- Keep updated_at current, and keep each menu to a sensible size.
CREATE OR REPLACE FUNCTION menu_items_guard()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
    NEW.updated_at := now();
    NEW.name := btrim(NEW.name);
    NEW.section := btrim(coalesce(NEW.section, ''));
    IF TG_OP = 'INSERT' AND (SELECT count(*) FROM menu_items WHERE business_id = NEW.business_id) >= 300 THEN
        RAISE EXCEPTION 'Un menú puede tener como máximo 300 productos';
    END IF;
    IF TG_OP = 'UPDATE' AND NEW.business_id <> OLD.business_id THEN
        RAISE EXCEPTION 'No se puede mover un producto a otro negocio';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS menu_items_guard ON menu_items;
CREATE TRIGGER menu_items_guard
    BEFORE INSERT OR UPDATE ON menu_items
    FOR EACH ROW EXECUTE FUNCTION menu_items_guard();

-- The deal card also shows a few words about the business and its address.
-- Same view as before with three columns added at the end.
CREATE OR REPLACE VIEW active_promotions_view AS
SELECT
    p.*,
    b.name AS business_name,
    b.logo_url AS business_logo,
    b.category AS business_category,
    b.location AS business_location,
    b.geofence_radius_meters,
    b.operating_hours,
    ST_Y(b.location::geometry) AS latitude,
    ST_X(b.location::geometry) AS longitude,
    b.description AS business_description,
    b.address_line1 AS business_address,
    b.city AS business_city
FROM promotions p
JOIN businesses b ON p.business_id = b.id
WHERE p.status = 'active'
  AND b.is_active = true
  AND p.starts_at <= NOW()
  AND p.ends_at >= NOW()
  AND (p.max_total_redemptions IS NULL OR p.current_redemptions < p.max_total_redemptions);

-- Search as you type on the map: businesses whose name, live deals, menu,
-- kind of business ("panadería", "farmacia"…), description or address match
-- the words, nearest first.
-- Accents and capitals don't matter ("cafe" finds "Café"). Runs with the
-- caller's rights, so it only sees what anyone can already read.
CREATE OR REPLACE FUNCTION search_businesses(
    q TEXT,
    near_lat DOUBLE PRECISION DEFAULT NULL,
    near_lng DOUBLE PRECISION DEFAULT NULL,
    max_results INTEGER DEFAULT 8
)
RETURNS TABLE (
    business_id UUID,
    name TEXT,
    category TEXT,
    logo_url TEXT,
    city TEXT,
    latitude DOUBLE PRECISION,
    longitude DOUBLE PRECISION,
    distance_meters DOUBLE PRECISION,
    active_deals INTEGER,
    match_kind TEXT,
    matched TEXT
)
LANGUAGE sql
STABLE
SET search_path = public, extensions
AS $$
    WITH term AS (
        SELECT '%' || replace(replace(replace(
                   translate(lower(btrim(coalesce(q, ''))), 'áàäâéèëêíìïîóòöôúùüûñç', 'aaaaeeeeiiiioooouuuunc'),
                   '\', '\\'), '%', '\%'), '_', '\_') || '%' AS t,
               CASE WHEN near_lat IS NULL OR near_lng IS NULL THEN NULL
                    ELSE ST_SetSRID(ST_MakePoint(near_lng, near_lat), 4326)::geography END AS here
        WHERE char_length(btrim(coalesce(q, ''))) BETWEEN 2 AND 60
    ),
    hits AS (
        SELECT b.*, m.kind, m.matched, m.rank, term.here
        FROM businesses b
        CROSS JOIN term
        CROSS JOIN LATERAL (
            SELECT * FROM (
                SELECT 0 AS rank, 'name' AS kind, NULL::text AS matched
                WHERE translate(lower(b.name), 'áàäâéèëêíìïîóòöôúùüûñç', 'aaaaeeeeiiiioooouuuunc') LIKE term.t
                UNION ALL
                SELECT 1, 'deal', p.title
                FROM promotions p
                WHERE p.business_id = b.id AND p.status = 'active' AND p.starts_at <= now() AND p.ends_at >= now()
                  AND translate(lower(p.title), 'áàäâéèëêíìïîóòöôúùüûñç', 'aaaaeeeeiiiioooouuuunc') LIKE term.t
                UNION ALL
                SELECT 2, 'menu',
                       CASE WHEN translate(lower(mi.name), 'áàäâéèëêíìïîóòöôúùüûñç', 'aaaaeeeeiiiioooouuuunc') LIKE term.t
                            THEN mi.name ELSE mi.section END
                FROM menu_items mi
                WHERE mi.business_id = b.id AND mi.is_available
                  AND translate(lower(mi.name || ' ' || mi.section), 'áàäâéèëêíìïîóòöôúùüûñç', 'aaaaeeeeiiiioooouuuunc') LIKE term.t
                UNION ALL
                SELECT 3, 'category', NULL
                FROM (VALUES
                    ('restaurant', 'restaurante restaurantes comida comer cocina'),
                    ('cafe', 'cafeteria cafeterias cafe cafes brunch desayuno'),
                    ('bar', 'bar bares cantina chelas cerveza copas cocteles'),
                    ('bakery', 'panaderia panaderias pan bolleria'),
                    ('pastry', 'pasteleria pastelerias reposteria postres pasteles'),
                    ('ice_cream', 'heladeria heladerias helados nieves paletas cremeria'),
                    ('food_truck', 'food truck comida callejera garnachas'),
                    ('supermarket', 'supermercado super despensa'),
                    ('grocery', 'abarrotes minisuper tiendita ultramarinos'),
                    ('pharmacy', 'farmacia farmacias medicinas'),
                    ('spa', 'spa spas relax'),
                    ('massage', 'masajes masaje'),
                    ('beauty', 'belleza barberia peluqueria unas estetica salon'),
                    ('chiropractor', 'quiropractico quiropracticos quiro espalda'),
                    ('dentist', 'dentista dentistas dental dientes'),
                    ('gym', 'gimnasio gimnasios gym ejercicio'),
                    ('womens_fashion', 'moda mujer ropa vestidos'),
                    ('mens_fashion', 'moda hombre ropa sastreria trajes'),
                    ('perfumery', 'perfumeria perfumerias perfumes cosmeticos'),
                    ('retail', 'tienda tiendas regalos'),
                    ('attraction', 'atraccion atracciones planes paseos'),
                    ('hotel', 'hotel hoteles hospedaje'),
                    ('other', 'negocio')
                ) AS c(key, words)
                WHERE c.key = b.category::text AND c.words LIKE term.t
                UNION ALL
                SELECT 4, 'about', NULL
                WHERE translate(lower(coalesce(b.description, '') || ' ' || coalesce(b.address_line1, '') || ' ' || b.city),
                                'áàäâéèëêíìïîóòöôúùüûñç', 'aaaaeeeeiiiioooouuuunc') LIKE term.t
                UNION ALL
                SELECT 5, 'deal', p.title
                FROM promotions p
                WHERE p.business_id = b.id AND p.status = 'active' AND p.starts_at <= now() AND p.ends_at >= now()
                  AND translate(lower(coalesce(p.description, '')), 'áàäâéèëêíìïîóòöôúùüûñç', 'aaaaeeeeiiiioooouuuunc') LIKE term.t
            ) x
            ORDER BY rank
            LIMIT 1
        ) m
        WHERE b.is_active
          -- A name match counts anywhere; the rest only nearby (150 km).
          AND (m.rank = 0 OR term.here IS NULL OR ST_DWithin(b.location, term.here, 150000))
    )
    SELECT h.id, h.name, h.category::text, h.logo_url, h.city,
           ST_Y(h.location::geometry), ST_X(h.location::geometry),
           CASE WHEN h.here IS NULL THEN NULL ELSE ST_Distance(h.location, h.here) END,
           (SELECT count(*)::int FROM promotions p
             WHERE p.business_id = h.id AND p.status = 'active' AND p.starts_at <= now() AND p.ends_at >= now()
               AND (p.max_total_redemptions IS NULL OR p.current_redemptions < p.max_total_redemptions)),
           h.kind, h.matched
    FROM hits h
    ORDER BY h.rank,
             CASE WHEN h.here IS NULL THEN 0 ELSE ST_Distance(h.location, h.here) END,
             h.name
    LIMIT least(greatest(coalesce(max_results, 8), 1), 20);
$$;

REVOKE ALL ON FUNCTION search_businesses(TEXT, DOUBLE PRECISION, DOUBLE PRECISION, INTEGER) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION search_businesses(TEXT, DOUBLE PRECISION, DOUBLE PRECISION, INTEGER) TO anon, authenticated, service_role;
