-- Make an account super admin (for the panel at /admin on the dashboard).
--
-- 1. Run supabase/apply_pending.sql first (it creates the admin functions).
-- 2. Put the account's email on the v_email line below.
-- 3. Paste this file in Supabase → SQL Editor → Run.
--
-- The account keeps its business; in the app an admin works like a business
-- owner. To undo: set role back to 'business_owner' or 'consumer' the same way.

DO $$
DECLARE
    v_email TEXT := 'tu-correo@ejemplo.com';
    v_id UUID;
BEGIN
    IF v_email = 'tu-correo@ejemplo.com' OR v_email = '' THEN
        RAISE EXCEPTION 'Pon el correo de la cuenta en v_email';
    END IF;

    SELECT id INTO v_id FROM auth.users WHERE lower(email) = lower(trim(v_email));
    IF v_id IS NULL THEN
        RAISE EXCEPTION 'No hay ninguna cuenta con el correo %', v_email;
    END IF;

    INSERT INTO public.profiles (id, role) VALUES (v_id, 'admin')
    ON CONFLICT (id) DO UPDATE SET role = 'admin', updated_at = NOW();

    RAISE NOTICE '% ahora es administrador', v_email;
END $$;
