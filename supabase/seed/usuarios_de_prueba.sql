-- Cuentas de prueba, para pegar en el SQL Editor de Supabase.
--
-- Crea los usuarios directamente en auth.users, saltandose la validacion
-- del registro (la que rechaza buzones que no existen) y la confirmacion
-- de correo. Es idempotente: se puede volver a ejecutar sin duplicar nada.
--
-- El rol NO se puede poner con un UPDATE normal: lo bloquea el trigger
-- guard_profile_role. Por eso el bloque activa 'adopet.allow_role_change',
-- que es local a la transaccion, igual que hacen set_user_role() y
-- bootstrap_admin().

do $$
declare
  cuentas constant jsonb := '[
    {"email": "zaco2131@gmail.com", "pass": "123456", "rol": "refugio",   "nombre": "Refugio de prueba"},
    {"email": "zaco2151@gmail.com", "pass": "123456", "rol": "adoptante", "nombre": "Adoptante de prueba"}
  ]';
  c        jsonb;
  uid      uuid;
  correo   text;
begin
  perform set_config('adopet.allow_role_change', 'on', true);

  for c in select * from jsonb_array_elements(cuentas)
  loop
    correo := lower(c->>'email');

    select id into uid from auth.users where lower(email) = correo;

    if uid is null then
      uid := gen_random_uuid();

      insert into auth.users (
        instance_id, id, aud, role, email, encrypted_password,
        email_confirmed_at, created_at, updated_at,
        raw_app_meta_data, raw_user_meta_data,
        confirmation_token, recovery_token,
        email_change, email_change_token_new
      ) values (
        '00000000-0000-0000-0000-000000000000',
        uid, 'authenticated', 'authenticated', correo,
        extensions.crypt(c->>'pass', extensions.gen_salt('bf')),
        now(), now(), now(),
        '{"provider":"email","providers":["email"]}'::jsonb,
        jsonb_build_object('full_name', c->>'nombre'),
        '', '', '', ''
      );

      insert into auth.identities (
        id, user_id, provider, provider_id, identity_data,
        last_sign_in_at, created_at, updated_at
      ) values (
        gen_random_uuid(), uid, 'email', uid::text,
        jsonb_build_object('sub', uid::text, 'email', correo, 'email_verified', true),
        now(), now(), now()
      );
    else
      -- Ya existia: se le repone la contrasena y se da por confirmado.
      update auth.users
         set encrypted_password = extensions.crypt(c->>'pass', extensions.gen_salt('bf')),
             email_confirmed_at = coalesce(email_confirmed_at, now()),
             updated_at         = now()
       where id = uid;
    end if;

    insert into public.profiles (id, email, full_name, role)
    values (uid, correo, c->>'nombre', c->>'rol')
    on conflict (id) do update
      set email     = excluded.email,
          full_name = coalesce(public.profiles.full_name, excluded.full_name),
          role      = excluded.role;

    -- La cuenta de refugio necesita su fila en shelters para que las
    -- pantallas de gestion tengan algo que cargar.
    if c->>'rol' = 'refugio' then
      insert into public.shelters (user_id, name, description)
      values (uid, c->>'nombre', 'Refugio creado para pruebas')
      on conflict (user_id) do nothing;
    end if;

    raise notice '% -> % (%)', correo, c->>'rol', uid;
  end loop;

  perform set_config('adopet.allow_role_change', 'off', true);
end $$;

-- Comprobacion
select p.email, p.role, p.full_name, u.email_confirmed_at is not null as confirmado
  from public.profiles p
  join auth.users u on u.id = p.id
 where p.email in ('zaco2131@gmail.com', 'zaco2151@gmail.com');
