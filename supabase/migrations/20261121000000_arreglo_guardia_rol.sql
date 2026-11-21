-- =====================================================================
-- Arreglo: el guardia del rol bloqueaba también a las vías legítimas
-- =====================================================================
--
-- EL FALLO
--
-- 20261119000000 creó este trigger para cerrar la escalada de privilegios:
--
--   create trigger profiles_guard_role
--     before update of role on public.profiles
--     for each row
--     when (pg_trigger_depth() = 0)          -- ← aquí está el error
--     execute function public.guard_profile_role();
--
-- `pg_trigger_depth()` cuenta el anidamiento de TRIGGERS, no el de funciones.
-- Llamar a una función y hacer un UPDATE dentro sigue estando a profundidad 0,
-- así que la condición se cumplía también para:
--
--   · public.set_user_role()             → ningún rol se podía cambiar nunca
--   · public.approve_shelter_request()   → ninguna solicitud se podía aprobar
--
-- El guardia cumplía su objetivo (nadie se ascendía a admin) a costa de
-- bloquear por completo la administración de roles.
--
-- EL ARREGLO
--
-- Se cambia la condición por un permiso explícito y local a la transacción.
-- Solo las funciones que ya comprueban la autorización lo activan:
--
--   set_config('adopet.allow_role_change', 'on', true)
--                                                 ↑ local a la transacción
--
-- Al ser local, no sobrevive a la petición ni se filtra a otra conexión del
-- pool. Y PostgREST no permite ejecutar SET arbitrarios, así que un cliente
-- no puede activarlo por su cuenta: la única forma de cambiar un rol sigue
-- siendo pasar por una función que verifica el permiso antes.
--
-- Esto es además más estricto que antes: ni siquiera un admin puede cambiar
-- `profiles.role` con un PATCH a la API REST. Tiene que usar la RPC.
--
-- =====================================================================


-- ─────────────────────────────────────────────────────────────────────
-- 1. El guardia, con permiso explícito
-- ─────────────────────────────────────────────────────────────────────

create or replace function public.guard_profile_role()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if new.role is distinct from old.role
     and coalesce(
           current_setting('adopet.allow_role_change', true),
           'off'
         ) <> 'on'
  then
    raise exception
      'El rol no se cambia con un UPDATE directo; usa set_user_role()'
      using errcode = '42501',
            hint = 'Para el primer administrador: select public.bootstrap_admin(''tu@correo'');';
  end if;

  return new;
end;
$$;

-- Sin la condición WHEN: ahora el permiso lo decide la propia función.
drop trigger if exists profiles_guard_role on public.profiles;
create trigger profiles_guard_role
  before update of role on public.profiles
  for each row
  execute function public.guard_profile_role();


-- ─────────────────────────────────────────────────────────────────────
-- 2. set_user_role: comprueba el permiso y luego lo activa
-- ─────────────────────────────────────────────────────────────────────

create or replace function public.set_user_role(
  target_user_id uuid,
  new_role       text
)
returns void
language plpgsql
security definer
set search_path = public, catalog
as $$
begin
  if not public.is_admin() then
    raise exception 'Solo un administrador puede cambiar roles'
      using errcode = '42501';
  end if;

  if not exists (select 1 from catalog.roles where code = new_role) then
    raise exception 'Rol no valido: %. Disponibles: %',
      new_role,
      (select string_agg(code, ', ' order by rank) from catalog.roles);
  end if;

  -- Evita que el ultimo admin se degrade y deje el sistema sin administracion.
  if target_user_id = auth.uid()
     and new_role <> 'admin'
     and (select count(*) from public.profiles where role = 'admin') = 1 then
    raise exception 'No puedes quitarte el rol de admin siendo el unico';
  end if;

  -- A partir de aqui el cambio esta autorizado. El permiso muere con la
  -- transaccion, asi que no afecta a ninguna otra peticion.
  perform set_config('adopet.allow_role_change', 'on', true);

  update public.profiles set role = new_role where id = target_user_id;

  if not found then
    raise exception 'No existe el perfil %', target_user_id;
  end if;

  perform set_config('adopet.allow_role_change', 'off', true);
end;
$$;

revoke all on function public.set_user_role(uuid, text) from public;
grant execute on function public.set_user_role(uuid, text) to authenticated;


-- ─────────────────────────────────────────────────────────────────────
-- 3. approve_shelter_request: mismo arreglo
-- ─────────────────────────────────────────────────────────────────────

create or replace function public.approve_shelter_request(request_id uuid)
returns void
language plpgsql
security definer
set search_path = public, catalog
as $$
declare
  req public.shelter_requests;
begin
  if not public.is_admin() then
    raise exception 'Solo un administrador puede aprobar solicitudes'
      using errcode = '42501';
  end if;

  select * into req
    from public.shelter_requests
   where id = request_id
     for update;

  if not found then
    raise exception 'No existe la solicitud %', request_id;
  end if;

  if req.status <> 'pending' then
    raise exception 'La solicitud ya fue resuelta (%)', req.status;
  end if;

  -- 1. Ascender a refugio.
  perform set_config('adopet.allow_role_change', 'on', true);
  update public.profiles set role = 'refugio' where id = req.user_id;
  perform set_config('adopet.allow_role_change', 'off', true);

  -- 2. Crear el refugio con los datos de la solicitud. Si la cuenta ya
  --    tenia uno, se completan los campos que esten vacios.
  insert into public.shelters (user_id, name, description, phone, address)
  values (req.user_id, req.shelter_name, req.description, req.phone, req.address)
  on conflict (user_id) do update
    set name        = excluded.name,
        description = coalesce(public.shelters.description, excluded.description),
        phone       = coalesce(public.shelters.phone,       excluded.phone),
        address     = coalesce(public.shelters.address,     excluded.address);

  -- 3. Cerrar la solicitud.
  update public.shelter_requests
     set status      = 'approved',
         reviewed_by = auth.uid(),
         reviewed_at = now()
   where id = request_id;
end;
$$;

revoke all on function public.approve_shelter_request(uuid) from public;
grant execute on function public.approve_shelter_request(uuid) to authenticated;


-- ─────────────────────────────────────────────────────────────────────
-- 4. El primer administrador
-- ─────────────────────────────────────────────────────────────────────
-- Problema del huevo y la gallina: set_user_role() exige ser admin, y al
-- principio no hay ninguno.
--
-- Esta función solo funciona mientras NO exista ningún admin, así que deja
-- de ser una puerta abierta en cuanto se usa. Y no se concede a `anon` ni a
-- `authenticated`: PostgREST no la puede llamar, solo se ejecuta desde el
-- SQL Editor del panel.

create or replace function public.bootstrap_admin(target_email text)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  admins_actuales integer;
  afectados       integer;
  perfil          public.profiles;
begin
  select count(*) into admins_actuales
    from public.profiles where role = 'admin';

  if admins_actuales > 0 then
    raise exception
      'Ya existe % administrador(es). Usa set_user_role() desde la app.',
      admins_actuales;
  end if;

  select * into perfil
    from public.profiles
   where lower(email) = lower(trim(target_email));

  if not found then
    raise exception
      'No hay ningun perfil con el correo %. Registrate primero en la app. '
      'Correos disponibles: %',
      target_email,
      coalesce(
        (select string_agg(email, ', ') from public.profiles
          where email is not null),
        '(ninguno: la tabla profiles esta vacia)'
      );
  end if;

  perform set_config('adopet.allow_role_change', 'on', true);
  update public.profiles set role = 'admin' where id = perfil.id;
  get diagnostics afectados = row_count;
  perform set_config('adopet.allow_role_change', 'off', true);

  if afectados <> 1 then
    raise exception 'No se pudo actualizar el perfil %', perfil.id;
  end if;

  return format('%s (%s) ahora es admin',
                coalesce(perfil.full_name, '(sin nombre)'),
                perfil.email);
end;
$$;

-- A propósito sin grant a anon/authenticated: no se expone en la API.
revoke all on function public.bootstrap_admin(text) from public;


-- =====================================================================
-- Cómo poner tu usuario como admin
-- =====================================================================
--
--   1. Regístrate normalmente en la app (hace falta que exista el perfil).
--
--   2. En el SQL Editor de Supabase:
--
--        select public.bootstrap_admin('tu-correo@ejemplo.com');
--
--      Devuelve algo como: "Pablo (tu-correo@ejemplo.com) ahora es admin".
--
--   3. Comprueba:
--
--        select p.email, p.role, r.label, r.rank
--          from public.profiles p
--          join catalog.roles r on r.code = p.role
--         order by r.rank desc;
--
--   4. En la app, cierra sesión y vuelve a entrar para que roleProvider
--      recargue el perfil; si no, el menú de administración no aparece.
--
-- A partir del segundo admin, se hace desde el panel de administración de la
-- app, que llama a set_user_role().
--
-- Si no recuerdas con qué correo te registraste:
--
--   select id, email, full_name, role, created_at
--     from public.profiles order by created_at;
