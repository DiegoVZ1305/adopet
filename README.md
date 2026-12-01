# AdoPet

Aplicación Flutter para buscar mascotas y refugios, solicitar adopciones y visitas, conversar con refugios y registrar donaciones hechas mediante QR bancario. Incluye funciones de refugio y administración.

## Desarrollo

Requiere Flutter con Dart 3.9 o superior y un proyecto Supabase. La configuración de Supabase está en `lib/core/config/supabase_config.dart`.

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

### Pruebas

Hay dos suites y `flutter test` corre las dos:

| Suite | Dónde | Qué comprueba |
| --- | --- | --- |
| Unitarias y de widget | `test/*.dart` | 124 pruebas: modelos, validadores, servicios, layout responsive y modo oscuro |
| BDD en Gherkin | `test/bdd/*.feature` | 34 escenarios: inicio de sesión, registro, filtro de mascotas, solicitudes de adopción, donaciones, permisos por rol y búsqueda sin IA |

Los escenarios BDD están escritos en Gherkin, en español, y `bdd_widget_test`
los traduce a widget tests con `build_runner`. Para correrlos hay un atajo que
genera, ejecuta e imprime el resultado escenario por escenario:

```powershell
.\tool\bdd.ps1              # genera, ejecuta y muestra los 34 escenarios
.\tool\bdd.ps1 -SinGenerar  # sin regenerar, cuando no se tocaron los .feature
```

```
Característica: Registro de donaciones
  test/bdd/donaciones.feature

  ✔ Escenario: El refugio confirma haber recibido el dinero
      ✔ Dado que registro una donación de {150.0} bolivianos
      ✔ Cuando el refugio pasa la donación a {'confirmed'}
      ✔ Entonces la donación está confirmada
      ✔ Y la donación se muestra como {'Confirmada'}
```

A mano, si se prefiere:

```sh
dart run build_runner build      # tras tocar un .feature
flutter test --tags bdd          # solo los escenarios
flutter test --exclude-tags bdd  # solo las unitarias
```

Las definiciones de los pasos están en `test/bdd_steps/`, una función por paso.
Un paso nuevo aparece ahí con `throw UnimplementedError()` y hay que
implementarlo; el generador nunca sobrescribe un archivo de pasos que ya exista.

### Integración continua

Son **dos jobs de Jenkins, a propósito separados**:

| Job | Pipeline | Qué corre |
| --- | --- | --- |
| `Adopet-CI` | `Jenkinsfile` | Ocho etapas: entorno, limpieza opcional, dependencias, `flutter analyze`, formato (solo avisa), pruebas unitarias, APK de Android y build web |
| `Adopet-BDD` | `ci/jenkins/Jenkinsfile.bdd` | Solo los 34 escenarios de Gherkin, con reporte Cucumber JSON y HTML |

`Adopet-CI` dispara `Adopet-BDD` al terminar, sin esperar su resultado. Así un
escenario en rojo deja el job de BDD en **amarillo** (`UNSTABLE`) con su reporte
publicado, pero no tumba el CI del proyecto ni impide que se compilen el APK y
la web. El job de BDD solo se pone en rojo si no llegó a probar nada: falta
Flutter, falla `pub get` o hay Gherkin inválido.

`ci/jenkins/README.md` tiene el detalle: cómo levantarlo, por qué están
separados, cómo se convierten los resultados de `flutter test` en Cucumber JSON
y HTML, y los fallos que fue encontrando.

### Base de datos

Las migraciones de `supabase/migrations/` se aplican **en orden** pegándolas en el SQL Editor de Supabase. Todas son idempotentes.

| Archivo | Qué hace |
| --- | --- |
| `20261119000000_schema_inicial.sql` | Esquema base: 9 tablas, vistas, funciones, triggers, 41 políticas RLS, bucket de Storage y Realtime |
| `20261120000000_normalizacion.sql` | Normaliza: esquema `catalog`, `pet_images`, claves ajenas reales |
| `20261121000000_arreglo_guardia_rol.sql` | Arregla el trigger que impedía cambiar cualquier rol, y añade `bootstrap_admin()` |

#### Primer administrador

Regístrate en la app y luego, en el SQL Editor:

```sql
select public.bootstrap_admin('tu-correo@ejemplo.com');
```

Cierra sesión y vuelve a entrar para que `roleProvider` recargue el perfil.

`bootstrap_admin()` solo funciona mientras no exista ningún admin, y no se concede a `anon` ni a `authenticated`, así que no es alcanzable desde la API. Del segundo admin en adelante se hace desde el panel de administración, que llama a `set_user_role()`.

Un `UPDATE` directo sobre `profiles.role` **no funciona** por diseño: lo bloquea el trigger `guard_profile_role`. Solo lo permiten las funciones que verifican el permiso antes.

##### Migraciones pendientes de aplicar

`supabase/migrations/` no se aplica solo: hay que ejecutarlo en el SQL Editor
en orden de nombre. La última, `20261120000000_integridad_adopciones.sql`,
es **necesaria** para que funcione la aprobación de adopciones: el cliente
llama a `approve_adoption_request()` y esa función se crea ahí.

Además añade dos índices únicos que cierran carreras que el cliente no puede
evitar: un chat por pareja adoptante-refugio, y una sola solicitud pendiente
por mascota y persona. El script limpia los duplicados que hubiera antes de
crearlos, conservando el historial.

### Cuentas de prueba

Supabase valida que el buzón exista de verdad al registrarse, así que las
direcciones inventadas (`refugio@gmail.com`) se rechazan con un 400
`email_address_invalid`. Para las cuentas de prueba hay dos salidas:

- Alias con `+` de un correo real: `tucorreo+refugio@gmail.com`. Pasan por el
  registro normal de la app.
- `supabase/seed/usuarios_de_prueba.sql`, que las crea directamente en
  `auth.users` desde el SQL Editor, ya confirmadas y con su rol puesto. Es
  idempotente y repone la contraseña si la cuenta ya existía.

Después, `supabase/seed/mascotas_de_prueba.sql` carga 30 mascotas en el
refugio de prueba, repartidas entre especies, géneros y los tres tramos de
edad del filtro, con tres ya adoptadas. También es idempotente.

Para ponerles foto, `supabase/seed/fotos_mascotas.sql` trae las 30 listadas
por nombre con un hueco para la URL de cada una. Las que se dejan en blanco
no se tocan, así que se puede ir por tandas. Lo normal, de todas formas, es
subirlas desde la propia app en «Mis mascotas».

#### Modelo de datos

```
catalog (datos de referencia)          public (datos de la aplicación)
├── roles (code, label, rank)          ├── profiles ──┐ role → catalog.roles
├── species / genders / pet_sizes      │              │
├── adoption_statuses                  ├── shelters ──┤ user_id → profiles
├── meeting_statuses                   ├── pets ──────┤ shelter_id, species, gender, size
├── donation_statuses                  ├── pet_images ┤ pet_id → pets
├── shelter_request_statuses           ├── adoption_requests, meetings, donations
└── currencies                         ├── chats, messages
                                        └── shelter_requests
```

Decisiones de normalización, todas razonadas en la cabecera del segundo archivo:

- **Los roles son una tabla**, no un `CHECK`. `catalog.roles` lleva `rank` (adoptante 10 < refugio 20 < admin 30), así que los permisos se comparan por jerarquía con `has_rank()` en lugar de repetir listas de roles en cada política.
- **La galería sale del array.** `pets.extra_images text[]` violaba 1NF; ahora es `pet_images`, con orden propio y borrado por fila. `pets.image_url` se queda: la portada es un solo valor y ya cumplía 3NF.
- **Las claves ajenas de personas apuntan a `profiles`**, no a `auth.users`. PostgREST solo ve `public`, así que con la referencia anterior no podía resolver `donations?select=*,profiles(full_name)`.
- **Las tablas de catálogo usan el código como clave primaria** (`'dog'`, `'pending'`). Se gana integridad referencial sin que las filas dejen de ser legibles y sin cambiar lo que envía la aplicación.
- **Lo que no se descompone**: los booleanos de salud y convivencia siguen siendo columnas (ya están en 3NF; convertirlos en atributo-valor sería EAV), y `profiles.email` sigue siendo una copia sincronizada por trigger porque las políticas RLS la necesitan dentro de `public`.

El rol de un perfil no se puede cambiar con un `UPDATE`: un trigger lo bloquea y obliga a pasar por la función `set_user_role()`, que exige rol admin. Sin eso, la política que permite editar el propio perfil también dejaba ponerse `role = 'admin'`.

### Temas claro y oscuro

Los colores no son constantes: viven en `AppColors` (`lib/core/theme/app_colors.dart`)
como `ThemeExtension`, con una paleta para cada modo. Las pantallas los leen
del contexto:

```dart
Container(color: context.c.surface)
```

Una constante no puede depender del tema, así que **usar `AppTheme.<color>` en
la capa de presentación rompe el modo oscuro en esa pantalla**. Hay una prueba
en `test/dark_mode_test.dart` que recorre los 32 archivos de `lib/presentation`
y falla si alguno vuelve a hacerlo. Ese mismo archivo comprueba el contraste de
ambas paletas contra el umbral AA.

El modo se elige desde el perfil y por defecto sigue al del sistema
(`themeModeProvider`).

### Ajustes de Auth en Supabase

Dos toggles del mismo panel que se confunden con facilidad:

> Supabase → Authentication → Sign In / Providers → Email

| Toggle | Valor | Qué pasa si está mal |
| --- | --- | --- |
| **Enable email provider** | **ON** | Apagado, el servidor rechaza todo: **422** en `/token?grant_type=password` y **400** en `/signup`, aunque el correo y la contraseña sean correctos. Es el fallo de "no entro ni con mi cuenta de admin". |
| **Confirm email** | **OFF** | Encendido, el registro no devuelve sesión y el login da **400** con código `email_not_confirmed`. |

El primero habilita el método de acceso; el segundo solo exige confirmar el
correo. Apagar el primero para "quitar la verificación" deja la app sin
ninguna forma de entrar.

Si **Confirm email** se queda encendido:

- el registro no devuelve sesión y la app muestra el diálogo "Confirma tu
  correo" en lugar de entrar (`register_screen.dart`);
- el login responde **400** con el código `email_not_confirmed`, incluso con
  una contraseña correcta. El mensaje en pantalla lo dice, y el código y el
  status completos salen por consola (`debugPrint('AuthException: ...')`).

Ese 400 es la causa habitual de "no me deja entrar ni con mi cuenta": si
alguna cuenta se creó mientras la verificación estaba encendida, queda sin
confirmar aunque después se apague el ajuste. Se arregla confirmando ese
usuario desde Authentication → Users, o borrándolo y registrándolo de nuevo.

### Claves de API

Ambas son opcionales y se inyectan al compilar. La forma cómoda es un
archivo local que **no se sube** (está en `.gitignore`):

```sh
cp env.example.json env.json     # y pega tus claves dentro
flutter run --dart-define-from-file=env.json
```

Lo mismo sirve para compilar y para las pruebas:

```sh
flutter build web --release --dart-define-from-file=env.json
flutter build apk --release --dart-define-from-file=env.json
```

En VS Code no hace falta escribirlo: `.vscode/launch.json` trae la
configuración **AdoPet (con claves)**, que ya apunta a `env.json`. Ese
archivo sí se sube, porque no contiene ninguna clave, solo la ruta.

También se puede pasar clave por clave, y eso tiene prioridad sobre el
archivo:

```sh
flutter run --dart-define=GEMINI_API_KEY=tu_clave
```

| Clave | De dónde sale | Si falta |
| --- | --- | --- |
| `GEMINI_API_KEY` | [Google AI Studio](https://aistudio.google.com/apikey) | La búsqueda por descripción usa coincidencia local, sin IA |
| `ORS_API_KEY` | [OpenRouteService](https://openrouteservice.org/dev/#/signup) | El mapa funciona, pero no calcula rutas |
| `GEMINI_MODEL` | — | `gemini-2.5-flash-lite` |

`--dart-define` **no** es un secreto: el valor queda dentro del binario compilado y se puede extraer de un APK o del JS de la versión web. Sirve para no tenerlo en el repositorio, no para protegerlo. Antes de publicar, mueve la llamada a Gemini a una Edge Function de Supabase y deja la clave en el servidor.

## Recomendación de mascotas con IA

`/pets/ai` busca mascotas describiendo con palabras lo que se quiere ("un perro tranquilo para un departamento pequeño"). El catálogo de mascotas disponibles se envía a Gemini, que lo ordena por afinidad y explica cada coincidencia; la lógica está en `lib/data/services/pet_recommendation_service.dart` y la llamada HTTP en `lib/data/services/gemini_service.dart`.

Obtén una clave en [Google AI Studio](https://aistudio.google.com/apikey) y ejecuta con `--dart-define=GEMINI_API_KEY=tu_clave`. El modelo por omisión es `gemini-3.5-flash-lite`.

Dos cosas comprobadas contra la API, por si cambias de modelo:

- **`gemini-2.5-flash-lite` ya no sirve para cuentas nuevas.** Sigue apareciendo en `ListModels`, pero `generateContent` devuelve `404` pidiendo que se use el 3.5. Era el valor por omisión anterior.
- **`thinkingConfig` solo lo acepta la familia 2.5.** Mandárselo a un modelo 3.x devuelve `400 INVALID_ARGUMENT` sin decir qué campo sobra. `GeminiConfig.sendsThinkingBudget` decide si se envía, mirando el prefijo del modelo.

Para saber qué modelos admite tu clave, pregúntaselo a la API en lugar de suponerlo:

```sh
curl -H "x-goog-api-key: TU_CLAVE"   https://generativelanguage.googleapis.com/v1beta/models
```

Y comprueba que el que elijas responda de verdad: salir en esa lista no garantiza que `generateContent` funcione.

Sin clave, o si la API falla, la pantalla responde con una coincidencia local por palabras clave (especie, sexo, edad y palabras de la ficha) y avisa en pantalla que no se usó la IA. Solo se envían a Google los datos públicos de las mascotas y el texto que escribe la persona; no se envían datos de la cuenta.

Las donaciones se hacen fuera de la aplicación mediante el QR del refugio. El usuario registra después el monto declarado; la aplicación no confirma la transferencia con el banco. Por eso una donación nace con estado `declared` y es el refugio quien la pasa a `confirmed` cuando ve el dinero en su cuenta: los reportes distinguen lo declarado de lo recibido.

## Publicación

La compilación Android de publicación ya no usa la clave de depuración. Para firmarla, define `ADOPET_KEYSTORE_PATH`, `ADOPET_KEYSTORE_PASSWORD`, `ADOPET_KEY_ALIAS` y `ADOPET_KEY_PASSWORD` en el entorno antes de ejecutar `flutter build appbundle`. Sin esas variables el build avisa y el artefacto queda **sin firmar**.

El `applicationId` por defecto es `com.adoptapet.app` y se puede cambiar sin editar archivos:

```sh
flutter build appbundle -Pandroid.applicationId=tu.dominio.app
```

Configura el identificador y la firma de iOS en Xcode.

Antes de distribuir, valida los flujos de usuario, refugio y administrador contra la instancia real de Supabase y comprueba las políticas de acceso.
