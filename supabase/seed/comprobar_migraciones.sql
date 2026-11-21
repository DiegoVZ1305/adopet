-- Que funciones existen ya en la base, de las que llama la app.
--
-- Si alguna sale como FALTA, hay que ejecutar la migracion que la crea
-- (estan en supabase/migrations, en orden de nombre).

with esperadas(nombre, viene_de) as (values
  ('approve_adoption_request', '20261120000000_integridad_adopciones.sql'),
  ('approve_shelter_request',  '20261121000000_arreglo_guardia_rol.sql'),
  ('set_user_role',            '20261121000000_arreglo_guardia_rol.sql'),
  ('bootstrap_admin',          '20261121000000_arreglo_guardia_rol.sql'),
  ('admin_stats',              'esquema base (no esta en el repo)'),
  ('create_user_profile',      'esquema base (no esta en el repo)'),
  ('reject_shelter_request',   'esquema base (no esta en el repo)'),
  ('set_pet_images',           'esquema base (no esta en el repo)')
)
select e.nombre,
       case when p.proname is null then 'FALTA' else 'ok' end as estado,
       e.viene_de
  from esperadas e
  left join pg_proc p
    on p.proname = e.nombre
   and p.pronamespace = 'public'::regnamespace
 order by estado desc, e.nombre;

-- Indices unicos que anaden la misma migracion.
select indexname,
       case when indexname is null then 'FALTA' else 'ok' end as estado
  from pg_indexes
 where schemaname = 'public'
   and indexname in ('chats_user_shelter_key', 'adoption_requests_pendiente_key');
