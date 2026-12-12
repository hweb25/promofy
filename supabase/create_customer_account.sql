-- Creates a normal customer account that can sign in to the app right away
-- (the email counts as confirmed, so no confirmation email is needed).
--
-- 1. Change the email, password and name below. The password stays in the
--    SQL Editor only; don't save your real password into this file.
-- 2. Run it in Supabase → SQL Editor.
-- 3. Sign in to the app with that email and password. The first time, it
--    shows the welcome intro, then asks for city and interests.
--
-- To delete the account later:
--   delete from auth.users where email = 'cliente@ejemplo.com';

do $$
declare
  v_email    text := lower('cliente@ejemplo.com');  -- ← your test email
  v_password text := 'CAMBIA-ESTA-CLAVE';           -- ← your password (8+ characters)
  v_name     text := 'Cliente de prueba';           -- ← name shown in the app
  v_id       uuid := gen_random_uuid();
begin
  if v_password = 'CAMBIA-ESTA-CLAVE' or length(v_password) < 8 then
    raise exception 'Pon tu propia contraseña (8 caracteres o más) antes de ejecutar.';
  end if;
  if exists (select 1 from auth.users where email = v_email) then
    raise exception 'Ya existe una cuenta con %', v_email;
  end if;

  insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
                          raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
                          confirmation_token, recovery_token, email_change_token_new, email_change)
  values ('00000000-0000-0000-0000-000000000000', v_id, 'authenticated', 'authenticated', v_email,
          extensions.crypt(v_password, extensions.gen_salt('bf')), now(),
          '{"provider":"email","providers":["email"]}',
          jsonb_build_object('full_name', v_name, 'role', 'consumer'),
          now(), now(), '', '', '', '');

  insert into auth.identities (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
  values (v_id::text, v_id,
          jsonb_build_object('sub', v_id::text, 'email', v_email, 'email_verified', true),
          'email', now(), now(), now());

  -- The signup trigger normally creates the profile; make sure it is a customer.
  insert into public.profiles (id, full_name, role)
  values (v_id, v_name, 'consumer')
  on conflict (id) do update set role = 'consumer', full_name = excluded.full_name;

  raise notice 'Cuenta creada: %', v_email;
end $$;
