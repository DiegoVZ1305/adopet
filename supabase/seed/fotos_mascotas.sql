-- Fotos de las 30 mascotas de prueba.
--
-- Pega la URL de cada una entre las comillas vacias y ejecuta el script
-- entero en el SQL Editor. Las que dejes en blanco no se tocan, asi que
-- puedes ir por tandas y volver a ejecutarlo las veces que haga falta.
--
-- DE DONDE SACAR LAS URL
--
--   a) Lo normal: subirlas desde la app, en Mascotas del refugio, con el
--      boton de editar de cada ficha. Entonces este script no hace falta.
--
--   b) Desde el panel: Storage -> bucket `pet-images` -> Upload file, y
--      luego "Copy URL" en cada archivo. Quedan de esta forma:
--      https://qgvojcmlnxmgpdwymjql.supabase.co/storage/v1/object/public/pet-images/pets/foto.jpg
--
--   c) Cualquier URL publica de internet tambien sirve: la app solo la
--      carga. Si el enlace deja de funcionar, se ve el marcador gris.
--
-- La columna `image_url` es la portada. Para las fotos extra de la
-- galeria esta `pet_images`, que se gestiona desde la app.

do $$
declare
  correo  constant text := 'zaco2131@gmail.com';
  refugio uuid;
  tocadas integer := 0;

  -- nombre, URL de la foto
  fotos constant text[][] := array[
    ['Luna', ''],          -- Perro, Mestiza, disponible
    ['Rocky', ''],         -- Perro, Pastor alemán, disponible
    ['Mia', ''],           -- Gato, Siamés, disponible
    ['Toby', ''],          -- Perro, Beagle, disponible
    ['Nala', ''],          -- Gato, Mestiza, disponible
    ['Max', ''],           -- Perro, Labrador, adoptada
    ['Simba', ''],         -- Gato, Naranja atigrado, disponible
    ['Kira', ''],          -- Perro, Husky siberiano, disponible
    ['Pelusa', ''],        -- Gato, Persa, disponible
    ['Bruno', ''],         -- Perro, Bóxer, disponible
    ['Coco', ''],          -- Perro, Caniche, disponible
    ['Michi', ''],         -- Gato, Mestiza, disponible
    ['Thor', ''],          -- Perro, Rottweiler, disponible
    ['Canela', ''],        -- Perro, Mestiza, disponible
    ['Oreo', ''],          -- Gato, Blanco y negro, adoptada
    ['Duke', ''],          -- Perro, Golden retriever, disponible
    ['Chispa', ''],        -- Gato, Mestiza, disponible
    ['Rex', ''],           -- Perro, Doberman, disponible
    ['Maya', ''],          -- Perro, Border collie, disponible
    ['Tom', ''],           -- Gato, Mestizo, disponible
    ['Lola', ''],          -- Perro, Bulldog francés, disponible
    ['Nube', ''],          -- Gato, Angora, disponible
    ['Zeus', ''],          -- Perro, Gran danés, disponible
    ['Pepa', ''],          -- Otro, Conejo, disponible
    ['Firulais', ''],      -- Perro, Mestizo, disponible
    ['Sasha', ''],         -- Perro, Dálmata, adoptada
    ['Garfield', ''],      -- Gato, Naranja, disponible
    ['Rita', ''],          -- Otro, Cobayo, disponible
    ['Bobby', ''],         -- Perro, Schnauzer, disponible
    ['Violeta', '']       -- Gato, Gris, disponible
  ];
begin
  select s.id into refugio
    from public.shelters s
    join public.profiles p on p.id = s.user_id
   where lower(p.email) = correo;

  if refugio is null then
    raise exception 'No hay refugio para %. Ejecuta antes usuarios_de_prueba.sql', correo;
  end if;

  for i in 1 .. array_length(fotos, 1) loop
    continue when coalesce(trim(fotos[i][2]), '') = '';

    update public.pets
       set image_url = trim(fotos[i][2])
     where shelter_id = refugio
       and name = fotos[i][1];

    if found then
      tocadas := tocadas + 1;
    else
      raise notice 'No existe la mascota % en este refugio', fotos[i][1];
    end if;
  end loop;

  raise notice 'Fotos asignadas: %', tocadas;
end $$;

-- Comprobacion: cuales siguen sin foto
select p.name, p.species, p.breed,
       case when coalesce(p.image_url, '') = '' then 'SIN FOTO' else 'ok' end
         as foto
  from public.pets p
  join public.shelters s  on s.id = p.shelter_id
  join public.profiles pr on pr.id = s.user_id
 where lower(pr.email) = 'zaco2131@gmail.com'
 order by foto desc, p.name;
