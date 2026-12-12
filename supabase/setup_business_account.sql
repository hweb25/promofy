-- Gives an account a business it can manage in the app and the web panel.
--
-- 1. Fill in the values marked ←. Don't save real passwords into this file:
--    type the password in the SQL Editor only, or leave it empty.
-- 2. Run it in Supabase → SQL Editor. Safe to run again: it updates the
--    account's business instead of adding another one.
--
-- What it does:
--   • finds the account by email (or creates it, if you give a password);
--   • with a password: sets it, so you can sign in with it right away;
--   • makes the account a business owner;
--   • updates the account's newest business with these details, or creates
--     one if it has none;
--   • with v_remove_extra: deletes the account's OTHER businesses that have
--     no promotions (e.g. copies made by tapping "Crear negocio" twice).

set search_path = public, extensions;

do $$
declare
  v_email        text    := lower('tu-correo@ejemplo.com');  -- ← account email
  v_password     text    := '';             -- ← new password (8+ characters), or '' to keep the current one
  v_name         text    := 'Mi negocio';   -- ← business name customers see
  v_description  text    := '';             -- ← short description (optional)
  v_category     text    := 'restaurant';   -- ← restaurant, cafe, bar, bakery, food_truck or other
  v_address      text    := 'Calle 123';    -- ← street and number
  v_area         text    := '';             -- ← colonia / neighbourhood (optional)
  v_city         text    := 'Ciudad de México';
  v_state        text    := 'Ciudad de México';
  v_postal_code  text    := '';
  v_country      text    := 'MX';           -- ← two letters: MX, ES, ...
  v_lat          double precision := null;  -- ← latitude, e.g. 19.4326
  v_lng          double precision := null;  -- ← longitude, e.g. -99.1332
  v_remove_extra boolean := false;          -- ← true: delete this account's other businesses without promotions

  v_uid     uuid;
  v_biz     uuid;
  v_removed int := 0;
begin
  if v_email like '%@ejemplo.com' then
    raise exception 'Pon el correo de la cuenta en v_email.';
  end if;
  if v_lat is null or v_lng is null then
    raise exception 'Pon la latitud y longitud del negocio (v_lat, v_lng).';
  end if;
  if v_password <> '' and length(v_password) < 8 then
    raise exception 'La contraseña necesita 8 caracteres o más.';
  end if;

  select id into v_uid from auth.users where lower(email) = v_email;

  if v_uid is null then
    if v_password = '' then
      raise exception 'No hay ninguna cuenta con %. Regístrate en la app o pon una contraseña para crearla.', v_email;
    end if;
    v_uid := gen_random_uuid();
    insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
                            raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
                            confirmation_token, recovery_token, email_change_token_new, email_change)
    values ('00000000-0000-0000-0000-000000000000', v_uid, 'authenticated', 'authenticated', v_email,
            crypt(v_password, gen_salt('bf')), now(),
            '{"provider":"email","providers":["email"]}',
            jsonb_build_object('full_name', v_name, 'role', 'business_owner'),
            now(), now(), '', '', '', '');
    insert into auth.identities (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
    values (v_uid::text, v_uid,
            jsonb_build_object('sub', v_uid::text, 'email', v_email, 'email_verified', true),
            'email', now(), now(), now());
    raise notice 'Cuenta creada: %', v_email;
  elsif v_password <> '' then
    update auth.users
       set encrypted_password = crypt(v_password, gen_salt('bf')),
           email_confirmed_at = coalesce(email_confirmed_at, now()),
           updated_at = now()
     where id = v_uid;
    raise notice 'Contraseña cambiada para %', v_email;
  end if;

  -- Business owner (an admin stays admin).
  insert into public.profiles (id, full_name, role)
  values (v_uid, v_name, 'business_owner')
  on conflict (id) do update
    set role = case when public.profiles.role = 'admin' then public.profiles.role else 'business_owner' end;

  select id into v_biz from public.businesses
   where owner_id = v_uid order by created_at desc limit 1;

  if v_biz is null then
    insert into public.businesses (owner_id, name, description, category, address_line1, address_line2,
                                   city, state, postal_code, country, location,
                                   subscription_tier, geofence_radius_meters, is_active)
    values (v_uid, v_name, nullif(v_description, ''), v_category::business_category, v_address, nullif(v_area, ''),
            v_city, nullif(v_state, ''), nullif(v_postal_code, ''), upper(v_country),
            st_setsrid(st_makepoint(v_lng, v_lat), 4326)::geography,
            'free', 2000, true)
    returning id into v_biz;
    raise notice 'Negocio creado: % (%)', v_name, v_biz;
  else
    update public.businesses
       set name = v_name,
           description = coalesce(nullif(v_description, ''), description),
           category = v_category::business_category,
           address_line1 = v_address,
           address_line2 = nullif(v_area, ''),
           city = v_city,
           state = nullif(v_state, ''),
           postal_code = nullif(v_postal_code, ''),
           country = upper(v_country),
           location = st_setsrid(st_makepoint(v_lng, v_lat), 4326)::geography,
           is_active = true,
           updated_at = now()
     where id = v_biz;
    raise notice 'Negocio actualizado: % (%)', v_name, v_biz;
  end if;

  if v_remove_extra then
    delete from public.businesses b
     where b.owner_id = v_uid and b.id <> v_biz
       and not exists (select 1 from public.promotions p where p.business_id = b.id);
    get diagnostics v_removed = row_count;
    raise notice 'Negocios de prueba borrados: %', v_removed;
  end if;
end $$;
