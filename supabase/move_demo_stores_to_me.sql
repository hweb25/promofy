-- =============================================================
-- Move every demo store to YOUR account
-- =============================================================
-- The demo stores belong to the 5 seed accounts "Promofy Demo"
-- (ids d3110000-0000-4000-8000-00000000000X). This gives all of
-- them, with their promotions and menus, to your account, so you
-- can manage them and validate their coupons from one login, in
-- the app (Escanear) and in the dashboard (Validar código).
--
-- Stores of other real accounts are never touched.
--
-- How: Supabase → SQL Editor → paste all of this → put your email
-- in v_email → Run. Running it twice is safe.
--
-- Each moved store is recorded in private.demo_store_owners with
-- its original demo account, so the demo clean-up and the UNDO at
-- the bottom still know which stores are demo ones.
-- Note: deleting the demo accounts (delete from auth.users ...)
-- no longer deletes these stores once they are yours.
-- =============================================================

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

create table if not exists private.demo_store_owners (
    business_id    uuid primary key references public.businesses(id) on delete cascade,
    original_owner uuid not null,
    moved_to       uuid not null,
    moved_at       timestamptz not null default now()
);

do $$
declare
    v_email text := 'tu-correo@ejemplo.com';   -- ← your email (the one you sign in with)
    v_uid   uuid;
    v_moved integer;
begin
    if v_email = 'tu-correo@ejemplo.com' or v_email !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$' then
        raise exception 'Pon tu correo en v_email antes de ejecutar.';
    end if;

    select id into v_uid from auth.users where lower(email) = lower(trim(v_email));
    if v_uid is null then
        raise exception 'No hay ninguna cuenta con el correo %. Crea la cuenta primero en la app o en el dashboard.', v_email;
    end if;

    -- Your profile must open the business side; an admin stays admin.
    insert into public.profiles (id, role) values (v_uid, 'business_owner')
    on conflict (id) do update
        set role = case when public.profiles.role::text = 'admin'
                        then public.profiles.role else 'business_owner' end,
            updated_at = now();

    -- Remember the original demo owner (the first record wins on a re-run).
    insert into private.demo_store_owners (business_id, original_owner, moved_to)
    select b.id, b.owner_id, v_uid
      from public.businesses b
     where b.owner_id::text like 'd3110000-0000-4000-8000-%'
    on conflict (business_id) do nothing;

    update public.businesses
       set owner_id = v_uid
     where owner_id::text like 'd3110000-0000-4000-8000-%';
    get diagnostics v_moved = row_count;

    raise notice 'Listo: % tiendas demo pasaron a tu cuenta.', v_moved;
end $$;

-- Check: the demo stores and who owns them now.
select u.email as cuenta, count(*) as tiendas_demo
  from private.demo_store_owners d
  join public.businesses b on b.id = d.business_id
  left join auth.users u on u.id = b.owner_id
 group by u.email;

-- -------------------------------------------------------------
-- UNDO: give every demo store back to its demo account.
-- Remove the "--" in front of the 4 lines below and run them alone.
-- -------------------------------------------------------------
-- update public.businesses b
--    set owner_id = d.original_owner
--   from private.demo_store_owners d
--  where d.business_id = b.id;
