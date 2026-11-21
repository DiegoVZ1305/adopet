-- =====================================================================
-- Integridad de adopciones y chats
-- =====================================================================
--
-- Tres fallos que el cliente no puede resolver por su cuenta.
--
-- 1. APROBAR UNA ADOPCIÓN NO ERA ATÓMICO
--
--    AdoptionService.approve() hacía tres escrituras sueltas desde Dart:
--
--      update adoption_requests set status = 'approved' where id = ...
--      update pets set is_adopted = true where id = ...
--      update adoption_requests set status = 'rejected' where pet_id = ...
--
--    Si fallaba la segunda o la tercera (red, RLS, cierre de la app), la
--    base quedaba incoherente: una mascota adoptada con solicitudes aún
--    pendientes, o una solicitud aprobada sobre una mascota disponible.
--    Además nada comprobaba que quien aprueba sea el refugio dueño de la
--    mascota: eso dependía por completo de las políticas RLS.
--
--    Ahora es una función. Las tres escrituras van en la misma
--    transacción y la autorización se verifica antes.
--
-- 2. DOS CHATS PARA LA MISMA PAREJA
--
--    getOrCreateChat() consultaba y luego insertaba. Con dos pestañas a la
--    vez, ambas veían "no hay chat" y creaban uno. El índice único lo
--    impide; el cliente ya maneja el choque releyendo.
--
-- 3. SOLICITAR LA MISMA MASCOTA DOS VECES
--
--    Nada impedía mandar dos solicitudes pendientes a la misma mascota.
--    El índice es parcial a propósito: solo una pendiente a la vez, pero
--    se puede volver a solicitar si la anterior fue rechazada.
--
-- =====================================================================


-- ─────────────────────────────────────────────────────────────────────
-- 1. approve_adoption_request
-- ─────────────────────────────────────────────────────────────────────

create or replace function public.approve_adoption_request(request_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  req        public.adoption_requests;
  dueno      uuid;
begin
  -- `for update` bloquea la fila: dos aprobaciones simultáneas de la misma
  -- solicitud se serializan en lugar de pisarse.
  select * into req
    from public.adoption_requests
   where id = request_id
     for update;

  if not found then
    raise exception 'No existe la solicitud %', request_id;
  end if;

  if req.status <> 'pending' then
    raise exception 'La solicitud ya fue resuelta (%)', req.status;
  end if;

  -- Solo el refugio dueño de la mascota, o un admin.
  select s.user_id into dueno
    from public.shelters s
   where s.id = req.shelter_id;

  if not public.is_admin() and dueno is distinct from auth.uid() then
    raise exception 'Solo el refugio dueño puede aprobar esta solicitud'
      using errcode = '42501';
  end if;

  -- Las tres escrituras, en la misma transacción.
  update public.adoption_requests
     set status = 'approved'
   where id = request_id;

  update public.pets
     set is_adopted = true
   where id = req.pet_id;

  update public.adoption_requests
     set status     = 'rejected',
         admin_note = 'La mascota fue adoptada por otro solicitante.'
   where pet_id = req.pet_id
     and status = 'pending'
     and id <> request_id;
end;
$$;

revoke all on function public.approve_adoption_request(uuid) from public;
grant execute on function public.approve_adoption_request(uuid) to authenticated;


-- ─────────────────────────────────────────────────────────────────────
-- 2. Un chat por pareja adoptante-refugio
-- ─────────────────────────────────────────────────────────────────────

-- Si ya hubiera duplicados de antes, el índice no se podría crear. Se
-- dejan los mensajes en el chat más antiguo y se borran los sobrantes.
with duplicados as (
  select id,
         row_number() over (
           partition by user_id, shelter_id order by created_at
         ) as n,
         first_value(id) over (
           partition by user_id, shelter_id order by created_at
         ) as conservar
    from public.chats
)
update public.messages m
   set chat_id = d.conservar
  from duplicados d
 where m.chat_id = d.id
   and d.n > 1;

delete from public.chats c
 using (
  select id,
         row_number() over (
           partition by user_id, shelter_id order by created_at
         ) as n
    from public.chats
) d
 where c.id = d.id
   and d.n > 1;

create unique index if not exists chats_user_shelter_key
  on public.chats (user_id, shelter_id);


-- ─────────────────────────────────────────────────────────────────────
-- 3. Una sola solicitud pendiente por mascota y persona
-- ─────────────────────────────────────────────────────────────────────

-- Se quedan las pendientes más recientes; las anteriores duplicadas pasan
-- a rechazadas en lugar de borrarse, para no perder el historial.
update public.adoption_requests a
   set status     = 'rejected',
       admin_note = coalesce(admin_note, 'Solicitud duplicada.')
  from (
    select id,
           row_number() over (
             partition by user_id, pet_id order by created_at desc
           ) as n
      from public.adoption_requests
     where status = 'pending'
  ) d
 where a.id = d.id
   and d.n > 1;

create unique index if not exists adoption_requests_pendiente_key
  on public.adoption_requests (user_id, pet_id)
  where status = 'pending';
