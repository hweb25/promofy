-- Super-admin login for the dashboard (panel at /admin) and the app.
--
-- 1. Type the email, a password you choose (8+ characters) and a name below.
--    Type them only in the SQL Editor: don't save your real password in
--    this file or send it to anyone.
-- 2. Run it in Supabase → SQL Editor.
-- 3. Sign in at the dashboard (/auth) with that email and password, then
--    open /admin. In the app the same login works as a business owner.
--
-- If an account with that email already exists, it becomes admin and its
-- password changes to the one below. Needs supabase/apply_pending.sql first.

do $$
declare
  v_email    text := lower(trim('admin@ejemplo.com'));  -- ← your email
  v_password text := 'CAMBIA-ESTA-CLAVE';               -- ← your password (8+ characters)
  v_name     text := 'Administrador';                   -- ← your name
  v_id       uuid;
begin
  if v_email = 'admin@ejemplo.com' or v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
    raise exception 'Pon tu correo en v_email antes de ejecutar.';
  end if;
  if v_password = 'CAMBIA-ESTA-CLAVE' or length(v_password) < 8 then
    raise exception 'Pon tu propia contraseña (8 caracteres o más) antes de ejecutar.';
  end if;

  select id into v_id from auth.users where lower(email) = v_email;

  if v_id is null then
    v_id := gen_random_uuid();
    insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
                            raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
                            confirmation_token, recovery_token, email_change_token_new, email_change)
    values ('00000000-0000-0000-0000-000000000000', v_id, 'authenticated', 'authenticated', v_email,
            extensions.crypt(v_password, extensions.gen_salt('bf')), now(),
            '{"provider":"email","providers":["email"]}',
            jsonb_build_object('full_name', v_name, 'role', 'business_owner'),
            now(), now(), '', '', '', '');
    insert into auth.identities (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
    values (v_id::text, v_id,
            jsonb_build_object('sub', v_id::text, 'email', v_email, 'email_verified', true),
            'email', now(), now(), now());
    raise notice 'Cuenta nueva: %', v_email;
  else
    update auth.users
       set encrypted_password = extensions.crypt(v_password, extensions.gen_salt('bf')),
           email_confirmed_at = coalesce(email_confirmed_at, now()),
           updated_at = now()
     where id = v_id;
    raise notice 'Cuenta existente, contraseña cambiada: %', v_email;
  end if;

  insert into public.profiles (id, full_name, role)
  values (v_id, v_name, 'admin')
  on conflict (id) do update set role = 'admin', updated_at = now();

  raise notice '% ahora es administrador', v_email;
end $$;
