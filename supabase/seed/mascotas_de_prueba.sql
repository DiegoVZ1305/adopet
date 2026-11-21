-- 30 mascotas para el refugio de zaco2131@gmail.com.
--
-- Ejecuta antes usuarios_de_prueba.sql: de ahi sale el refugio.
--
-- Inserta las mismas columnas que escribe PetService.createPet()
-- (shelter_id, name, species, breed, age_months, gender, description,
-- image_url, is_adopted), que son las unicas que la app toca al crear una
-- mascota. Las opcionales (color, tamaño, vacunado...) van en un segundo
-- bloque que solo se ejecuta si esas columnas existen.
--
-- Es idempotente: salta las mascotas que ya tengan ese nombre en el refugio.

do $$
declare
  correo   constant text := 'zaco2131@gmail.com';

  -- En true, rellena image_url con fotos genericas de picsum.photos.
  -- No son fotos de animales: son imagenes de relleno para que la cuadricula
  -- no salga vacia en una demo. Dejalo en false para usar el marcador propio
  -- de la app y subir las fotos reales desde la pantalla de gestion.
  con_fotos constant boolean := false;

  refugio  uuid;
  m        jsonb;
  nuevas   integer := 0;
  n        integer := 0;

  mascotas constant jsonb := '[
    {"n":"Luna",     "e":"dog",   "r":"Mestiza",            "m":18, "g":"female", "a":false, "d":"Tranquila y muy cariñosa, ideal para departamento."},
    {"n":"Rocky",    "e":"dog",   "r":"Pastor alemán",      "m":36, "g":"male",   "a":false, "d":"Enérgico y protector, necesita espacio para correr."},
    {"n":"Mia",      "e":"cat",   "r":"Siamés",             "m":8,  "g":"female", "a":false, "d":"Curiosa y habladora, se lleva bien con otros gatos."},
    {"n":"Toby",     "e":"dog",   "r":"Beagle",             "m":24, "g":"male",   "a":false, "d":"Juguetón y sociable, perfecto para familias con niños."},
    {"n":"Nala",     "e":"cat",   "r":"Mestiza",            "m":4,  "g":"female", "a":false, "d":"Gatita rescatada de la calle, muy mimosa."},
    {"n":"Max",      "e":"dog",   "r":"Labrador",           "m":48, "g":"male",   "a":true,  "d":"Noble y obediente, acostumbrado a pasear con correa."},
    {"n":"Simba",    "e":"cat",   "r":"Naranja atigrado",   "m":14, "g":"male",   "a":false, "d":"Independiente pero busca compañía por las noches."},
    {"n":"Kira",     "e":"dog",   "r":"Husky siberiano",    "m":30, "g":"female", "a":false, "d":"Activa y resistente, necesita ejercicio diario."},
    {"n":"Pelusa",   "e":"cat",   "r":"Persa",              "m":60, "g":"female", "a":false, "d":"Gata adulta muy tranquila, busca un hogar sin ruido."},
    {"n":"Bruno",    "e":"dog",   "r":"Bóxer",              "m":20, "g":"male",   "a":false, "d":"Fuerte y alegre, aprende rápido con premios."},
    {"n":"Coco",     "e":"dog",   "r":"Caniche",            "m":10, "g":"male",   "a":false, "d":"Pequeño y despierto, no suelta pelo."},
    {"n":"Michi",    "e":"cat",   "r":"Mestiza",            "m":3,  "g":"female", "a":false, "d":"Cachorra juguetona, aún aprendiendo a usar el arenero."},
    {"n":"Thor",     "e":"dog",   "r":"Rottweiler",         "m":42, "g":"male",   "a":false, "d":"Imponente pero dócil, requiere dueño con experiencia."},
    {"n":"Canela",   "e":"dog",   "r":"Mestiza",            "m":26, "g":"female", "a":false, "d":"Rescatada de la carretera, agradecida y leal."},
    {"n":"Oreo",     "e":"cat",   "r":"Blanco y negro",     "m":16, "g":"male",   "a":true,  "d":"Sociable con perros, ideal para casa con mascotas."},
    {"n":"Duke",     "e":"dog",   "r":"Golden retriever",   "m":15, "g":"male",   "a":false, "d":"Paciente con los niños, le encanta el agua."},
    {"n":"Chispa",   "e":"cat",   "r":"Mestiza",            "m":7,  "g":"female", "a":false, "d":"Rápida y curiosa, se esconde al principio."},
    {"n":"Rex",      "e":"dog",   "r":"Doberman",           "m":33, "g":"male",   "a":false, "d":"Atento y vigilante, bien socializado."},
    {"n":"Maya",     "e":"dog",   "r":"Border collie",      "m":22, "g":"female", "a":false, "d":"Muy inteligente, necesita actividades mentales."},
    {"n":"Tom",      "e":"cat",   "r":"Mestizo",            "m":28, "g":"male",   "a":false, "d":"Gato adulto callejero, ya castrado y desparasitado."},
    {"n":"Lola",     "e":"dog",   "r":"Bulldog francés",    "m":19, "g":"female", "a":false, "d":"Cómoda en interiores, ronca un poco al dormir."},
    {"n":"Nube",     "e":"cat",   "r":"Angora",             "m":11, "g":"female", "a":false, "d":"Pelaje largo y claro, necesita cepillado frecuente."},
    {"n":"Zeus",     "e":"dog",   "r":"Gran danés",         "m":40, "g":"male",   "a":false, "d":"Enorme y calmado, busca una casa con patio."},
    {"n":"Pepa",     "e":"other", "r":"Conejo",             "m":9,  "g":"female", "a":false, "d":"Coneja mansa, acostumbrada a estar en casa."},
    {"n":"Firulais", "e":"dog",   "r":"Mestizo",            "m":54, "g":"male",   "a":false, "d":"Perro mayor, tranquilo y agradecido."},
    {"n":"Sasha",    "e":"dog",   "r":"Dálmata",            "m":27, "g":"female", "a":true,  "d":"Activa y muy sociable con otros perros."},
    {"n":"Garfield", "e":"cat",   "r":"Naranja",            "m":45, "g":"male",   "a":false, "d":"Grande y dormilón, le gusta la ventana soleada."},
    {"n":"Rita",     "e":"other", "r":"Cobayo",             "m":5,  "g":"female", "a":false, "d":"Pequeña y sociable, ideal para niños mayores."},
    {"n":"Bobby",    "e":"dog",   "r":"Schnauzer",          "m":13, "g":"male",   "a":false, "d":"Alerta y ladrador, buen compañero de paseos."},
    {"n":"Violeta",  "e":"cat",   "r":"Gris",               "m":21, "g":"female", "a":false, "d":"Reservada al principio, muy fiel después."}
  ]';
begin
  select s.id into refugio
    from public.shelters s
    join public.profiles p on p.id = s.user_id
   where lower(p.email) = correo;

  if refugio is null then
    raise exception
      'No hay refugio para %. Ejecuta antes usuarios_de_prueba.sql', correo;
  end if;

  for m in select * from jsonb_array_elements(mascotas)
  loop
    n := n + 1;

    if exists (select 1 from public.pets
                where shelter_id = refugio and name = m->>'n') then
      continue;
    end if;

    insert into public.pets (
      shelter_id, name, species, breed, age_months, gender,
      description, image_url, is_adopted
    ) values (
      refugio,
      m->>'n',
      m->>'e',
      m->>'r',
      (m->>'m')::int,
      m->>'g',
      m->>'d',
      case when con_fotos
           then format('https://picsum.photos/seed/adopet-%s/600/450', n)
           else null end,
      (m->>'a')::boolean
    );

    nuevas := nuevas + 1;
  end loop;

  raise notice 'Mascotas nuevas: % (de % en la lista)', nuevas, n;
end $$;

-- Columnas opcionales de la ficha, solo si existen en la tabla.
do $$
declare
  refugio uuid;
  col     text;
begin
  select s.id into refugio
    from public.shelters s
    join public.profiles p on p.id = s.user_id
   where lower(p.email) = 'zaco2131@gmail.com';

  if refugio is null then
    return;
  end if;

  foreach col in array array['vaccinated', 'dewormed', 'sterilized']
  loop
    if exists (select 1 from information_schema.columns
                where table_schema = 'public'
                  and table_name   = 'pets'
                  and column_name  = col) then
      execute format(
        'update public.pets set %I = (age_months > 6) where shelter_id = $1 and %I is null',
        col, col) using refugio;
    end if;
  end loop;

  foreach col in array array['good_with_kids', 'good_with_dogs', 'good_with_cats']
  loop
    if exists (select 1 from information_schema.columns
                where table_schema = 'public'
                  and table_name   = 'pets'
                  and column_name  = col) then
      execute format(
        'update public.pets set %I = true where shelter_id = $1 and %I is null',
        col, col) using refugio;
    end if;
  end loop;
end $$;

-- Comprobacion
select p.species,
       count(*)                           as total,
       count(*) filter (where p.is_adopted) as adoptadas
  from public.pets p
  join public.shelters s  on s.id = p.shelter_id
  join public.profiles pr on pr.id = s.user_id
 where lower(pr.email) = 'zaco2131@gmail.com'
 group by p.species
 order by total desc;
