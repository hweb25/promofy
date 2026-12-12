-- More kinds of businesses: food, shops, health & beauty, fashion, leisure.
-- (New enum values only; nothing in this script uses them yet, so it can run
-- in the same batch as the other migrations.)

ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'pastry';          -- Pastelería / repostería
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'ice_cream';       -- Heladería / cremería
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'supermarket';     -- Supermercado
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'grocery';         -- Abarrotes / minisúper
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'pharmacy';        -- Farmacia
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'spa';             -- Spa
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'massage';         -- Masajes
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'beauty';          -- Salón de belleza / barbería
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'chiropractor';    -- Quiropráctico
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'dentist';         -- Dentista
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'gym';             -- Gimnasio
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'womens_fashion';  -- Moda mujer
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'mens_fashion';    -- Moda hombre
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'perfumery';       -- Perfumería
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'retail';          -- Tienda
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'attraction';      -- Atracciones
ALTER TYPE business_category ADD VALUE IF NOT EXISTS 'hotel';           -- Hotel
