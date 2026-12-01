# CI de Adopet en Jenkins

Configuración de integración continua para el proyecto Flutter **Adopet**, sobre
el Jenkins que corre en esta máquina (`http://localhost:8080`).

## Archivos

| Archivo | Para qué sirve |
| --- | --- |
| `../../Jenkinsfile` | Pipeline del proyecto: dependencias, análisis, formato, pruebas unitarias, APK y web. |
| `Jenkinsfile.bdd` | Pipeline **separado** de los escenarios BDD, con su reporte Cucumber. Lo dispara el anterior. |
| `job-config.xml` | Definición del job `Adopet-CI` (plantilla; el script sustituye repo y rama). |
| `job-config-bdd.xml` | Definición del job `Adopet-BDD`. |
| `setup-jenkins.ps1` | Instala plugins, crea/actualiza **los dos jobs** y lanza el primer build. |
| `install-plugins-offline.py` | Instala plugins escribiendo en `JENKINS_HOME`, sin pasar por la UI. Para reparar una instalación de plugins a medias. |
| `../../build.yaml` | Opciones de `build_runner` para generar las pruebas BDD desde los `.feature`. |
| `../../tool/cucumber_report.dart` | Convierte el JSON de `flutter test` en Cucumber JSON. |
| `../../tool/cucumber_html.dart` | Dibuja el reporte HTML del BDD a partir de ese Cucumber JSON. |
| `../../tool/cucumber_pretty.dart` | Imprime ese mismo Cucumber JSON en la terminal, con colores. |
| `../../tool/bdd.ps1` | Atajo para la terminal: genera, ejecuta y muestra los escenarios. |

## Reparación de la instalación de plugins (ya aplicada)

El asistente inicial de Jenkins no terminó de bajar sus plugins: dejó 24
archivos `*.jpi.tmp` de **0 bytes** en `C:\ProgramData\Jenkins\.jenkins\plugins\`.
El efecto visible era este error en *Manage Jenkins*:

```
Pipeline: Declarative Extension Points API — Falta el plugin: pipeline-stage-step
Pipeline: Declarative              — Falta el plugin: pipeline-stage-step
```

Sin `pipeline-stage-step` el plugin **Pipeline: Declarative** no carga, y sin él
un `Jenkinsfile` declarativo no compila: el pipeline no habría arrancado nunca.

`install-plugins-offline.py` ya instaló los 8 plugins que faltaban, verificando
el sha256 de cada descarga (`git`, `git-client`, `gson-api`,
`mina-sshd-api-common`, `mina-sshd-api-core`, `pipeline-graph-view`,
`pipeline-stage-step`, `workflow-aggregator`).

Los archivos `.jpi.tmp` vacíos y restantes pertenecen a `SYSTEM`, así que hay que
borrarlos desde una consola **como administrador** (son basura, no se cargan,
pero ensucian la vista de plugins):

```powershell
Remove-Item 'C:\ProgramData\Jenkins\.jenkins\plugins\*.jpi.tmp' -Force
Restart-Service jenkins
```

El reinicio es obligatorio: Jenkins solo activa los `.jpi` nuevos al arrancar.

## Puesta en marcha

1. **Genera un API token** en Jenkins:
   `http://localhost:8080/me/security/` → *API Token* → *Add new Token* → *Generate*.

2. **Ejecuta el script** desde PowerShell (no requiere administrador):

   ```powershell
   cd C:\Users\Pablo\Documents\8-sem\Adopet\ci\jenkins
   .\setup-jenkins.ps1 -JenkinsUser jenkins -JenkinsToken <TU_TOKEN>
   ```

   El script instala los plugins que faltan (con sus dependencias), reinicia
   Jenkins solo si hace falta, crea el job `Adopet-CI` y espera el resultado del
   primer build.

Para usar el repositorio local en vez de GitHub:

```powershell
.\setup-jenkins.ps1 -JenkinsUser jenkins -JenkinsToken <TU_TOKEN> -RepoUrl 'C:/Users/Pablo/Documents/8-sem/Adopet'
```

> Con cualquiera de las dos opciones, el `Jenkinsfile` tiene que estar
> **commiteado** en la rama que el job vigila (`main`), porque Jenkins hace
> checkout del commit, no del directorio de trabajo.

## Los dos jobs

Las pruebas BDD están **separadas del CI del proyecto**, en su propio job y con
su propio `Jenkinsfile`:

| Job | Definición | Qué hace | Si algo falla |
| --- | --- | --- | --- |
| `Adopet-CI` | `../../Jenkinsfile` | Análisis, formato, pruebas unitarias, APK y web | Rojo (FAILURE) |
| `Adopet-BDD` | `Jenkinsfile.bdd` | Solo los 34 escenarios de Gherkin, con reporte Cucumber | Amarillo (UNSTABLE) |

```
Adopet-CI  ──  analyze → formato → unitarias → APK → web
                                                       │
                                     post { always }   │  build job: 'Adopet-BDD', wait: false
                                                       ▼
Adopet-BDD ──  pub get → build_runner → flutter test --tags bdd → Cucumber JSON + HTML
```

Por qué así, que es lo que hay que poder defender:

- **Un escenario en rojo no bloquea nada.** Antes, la etapa BDD llamaba a
  `error()`: un escenario fallido dejaba el build en rojo y las etapas de APK y
  web **no llegaban a ejecutarse**, aunque la compilación no tuviera nada que
  ver. Ahora el APK y la web ya están compilados y archivados cuando el BDD
  empieza.
- **El BDD no se marca como fallido por un escenario.** Usa `unstable()` en vez
  de `error()`: el job queda amarillo, con el reporte Cucumber publicado para
  ver cuál cayó. Un escenario en rojo es información sobre la aplicación, no una
  avería del CI.
- **Lo que sí deja el job de BDD en rojo** es un fallo de infraestructura: que
  no haya Flutter, que `flutter pub get` falle o que un `.feature` tenga Gherkin
  inválido y `build_runner` no pueda generar las pruebas. Ahí no se ha probado
  nada, y eso sí hay que mirarlo.
- **`wait: false`** al disparar el job. El CI no espera el resultado del BDD, así
  que el resultado del BDD no puede cambiar el del CI ni alargar su duración.
- **Se puede lanzar solo.** Para ver los escenarios no hay que pagar los cuatro
  minutos de compilación del proyecto: *Build with Parameters* en `Adopet-BDD`
  y en ~30 s está el reporte.

El parámetro `REGENERAR` del job de BDD (activado por defecto) decide si se
ejecuta `build_runner` antes de probar. Desactivarlo ahorra unos segundos
cuando no se tocó ningún `.feature`.

El `build job:` del bloque `post` va envuelto en un `try`: si el job
`Adopet-BDD` no existe todavía, el CI escribe un aviso y sigue. Lo crea
`setup-jenkins.ps1`, que ahora configura los dos jobs (el de BDD primero, para
que exista cuando el CI lo busque).

## Qué hace el pipeline

| Etapa | Comando | Falla el build? |
| --- | --- | --- |
| Entorno | crea cachés e imprime versiones | sí |
| Limpieza | `flutter clean` (solo con `CLEAN_BUILD`) | sí |
| Dependencias | `flutter pub get` + `dart pub global activate junitreport` | sí (lo segundo, no) |
| Análisis estático | `flutter analyze` | sí, ante cualquier aviso |
| Formato | `dart format --set-exit-if-changed` | no, solo avisa |
| Pruebas unitarias | `flutter test --exclude-tags bdd --coverage` + reporte JUnit | sí |
| APK Android | `flutter build apk --debug\|--release` | sí |
| Web | `flutter build web --release` + zip | sí |

Son **ocho etapas**. Los escenarios BDD no están aquí: tienen su propio job,
`Adopet-BDD`, que este pipeline dispara al terminar. La separación está
explicada abajo, en [Los dos jobs](#los-dos-jobs).

Las etapas corren **en serie** a propósito. En un pipeline declarativo, las
ramas de un bloque `parallel` que no declaran su propio `agent` comparten el
mismo workspace, y dos comandos de Flutter simultáneos se pisan en `build/` y
`.dart_tool/`. Paralelizar aquí requeriría agentes separados.

### Parámetros del job

- `ANDROID_BUILD_MODE` — `debug` (por defecto) o `release`.
- `BUILD_WEB` — compilar también la versión web (activado).
- `CLEAN_BUILD` — `flutter clean` antes de compilar (desactivado; es más lento).

Los parámetros los declara el `Jenkinsfile`, así que aparecen en la interfaz
**después del primer build**.

### Artefactos que archiva

`Adopet-CI`:

- `build/app/outputs/flutter-apk/*.apk`
- `build/adopet-web.zip`
- `build/reports/junit-unitarias.xml` — lo lee el step `junit`, y de ahí sale el
  historial de pruebas del job. El patrón es ese archivo y no `junit-*.xml`: el
  workspace se reutiliza entre builds, y un `junit-bdd.xml` viejo —de cuando el
  BDD corría aquí— haría que el job siguiera contando escenarios que ya no
  ejecuta.
- `build/reports/test-report.json` — la salida cruda de `flutter test`.
- `coverage/lcov.info`

`Adopet-BDD`:

- `build/reports/cucumber.json` — Cucumber JSON, lo que consume el plugin
  `cucumber-reports`.
- `build/reports/cucumber-html/` — el mismo reporte en HTML, publicado con
  `publishHTML` como *Reporte BDD (Cucumber)*.
- `build/reports/junit-bdd.xml` — los 34 escenarios en el historial de pruebas
  de este job.
- `build/reports/bdd-report.json` — la salida cruda de `flutter test --tags bdd`.

## Pruebas BDD con Cucumber

Los requisitos de la aplicación están escritos en Gherkin, en español, en
`test/bdd/*.feature`. Son **7 features y 34 escenarios** (153 pasos).

```gherkin
# language: es
@bdd
Característica: Registro de donaciones

  Antecedentes:
    Dado que registro una donación de {150.0} bolivianos

  Escenario: El refugio confirma haber recibido el dinero
    Cuando el refugio pasa la donación a {'confirmed'}
    Entonces la donación está confirmada
    Y la donación se muestra como {'Confirmada'}
```

### Cómo corren

`bdd_widget_test` traduce cada escenario a un `testWidgets`, así que las pruebas
BDD son widget tests normales y corren con `flutter test`.

Eso es **la decisión de diseño que hace posible este CI**: la alternativa
habitual, `flutter_gherkin`, usa `flutter_driver` y necesita un dispositivo o
emulador conectado. El Jenkins de esta máquina corre como servicio de
`LocalSystem`, sin sesión gráfica y sin ningún dispositivo: un escenario de
`flutter_gherkin` nunca habría arrancado ahí.

| Pieza | Dónde | Qué es |
| --- | --- | --- |
| Features | `test/bdd/*.feature` | Los requisitos en Gherkin. Lo único que se edita a mano. |
| Pruebas generadas | `test/bdd/*_test.dart` | Las escribe `build_runner`. Llevan `// GENERATED CODE` y están commiteadas para que `flutter test` funcione sin generar nada. |
| Definiciones de pasos | `test/bdd_steps/*.dart` | Una función por paso. `_mundo.dart`, `_pantallas.dart` y `_datos.dart` son los auxiliares (no son pasos). |
| Hooks | `test/bdd_hooks/hooks.dart` | Reinician el estado compartido antes y después de cada escenario. |
| Configuración | `build.yaml` | Dónde van los pasos y los hooks, y los imports de los archivos generados. |
| Etiqueta | `dart_test.yaml` | Declara la etiqueta `bdd` que separa las dos etapas de pruebas. |

En local, lo normal es el script, que hace lo mismo que la etapa del pipeline
e imprime el resultado al estilo del formateador *pretty* de Cucumber:

```powershell
.\tool\bdd.ps1              # genera, ejecuta y muestra escenario por escenario
.\tool\bdd.ps1 -SinGenerar  # sin regenerar, cuando no se tocaron los .feature
```

```
Característica: Registro de donaciones
  test/bdd/donaciones.feature

  ✘ Escenario: Una donación recién registrada queda por confirmar
      ✔ Dado que registro una donación de {150.0} bolivianos
      ✔ Entonces la donación está declarada
      ✘ Y la donación se muestra como {'Confirmada'}
          Expected: 'Confirmada'
            Actual: 'Por confirmar'
      – Y el monto se muestra como {'Bs. 150.00'}
```

El script guarda la salida de `flutter test` en
`build/reports/bdd-salida.log` en vez de imprimirla, y solo la enseña si la
ejecución no llegó a producir resultados. No es por esconderla: los dos
reporters de `flutter test` imprimen la ruta absoluta del archivo en cada
línea, entremezclan las suites —corren en paralelo— y ninguno muestra los
pasos, que es lo que se quiere leer de un escenario.

Los comandos sueltos, si hacen falta:

```sh
dart run build_runner build      # tras editar cualquier .feature
flutter test --tags bdd          # solo los escenarios
flutter test --exclude-tags bdd  # solo las unitarias
flutter test                     # todo
```

`build.yaml` fija `customHeaders`. Sin eso el generador escribe
`import 'package:material_ui/material_ui.dart'` en cada archivo generado, que no
es una dependencia de este proyecto y **no compila**.

### Cómo se ve en Jenkins

`flutter test` no habla Cucumber: su `--file-reporter json` son tests sueltos.
Los dos scripts de `tool/` cierran ese hueco.

```
test/bdd/*.feature  ─┐
                     ├─> cucumber_report.dart ─> cucumber.json ─┬─> plugin cucumber-reports
build/reports/        │                                         │
  bdd-report.json  ──┘                                          └─> cucumber_html.dart
                                                                      ─> cucumber-html/ ─> publishHTML
```

`cucumber_report.dart` parsea los `.feature` (estructura, etiquetas, líneas,
tablas, `Regla:` y `Esquema del escenario:`) y los cruza con los resultados de
`flutter test`. Qué es exacto y qué no, porque conviene saberlo al leer el
reporte:

- **Exacto**: qué features y escenarios hay, sus etiquetas y líneas, el texto de
  cada paso, y si cada escenario pasó o falló.
- **Deducido**: cuál de los pasos falló. Se busca en la traza el primer archivo
  de `bdd_steps/` que aparezca; ese queda en rojo, los anteriores en verde y los
  siguientes en gris. Al fallar un `testWidgets`, el evento `error` de
  `flutter test` solo trae *«Test failed. See exception logs above.»* con la
  traza vacía: el volcado con el valor esperado y el obtenido llega por un
  evento `print`, y de ahí sale tanto la atribución como el mensaje del reporte.
- **Aproximado**: el reparto del tiempo entre los pasos de un escenario.
  `flutter test` cronometra el test completo, no paso a paso, así que la
  duración se divide a partes iguales. El total por escenario sí es el real.

El HTML de `cucumber_html.dart` existe porque **`cucumber-reports` no estaba
instalado en este Jenkins** y `htmlpublisher` sí. Dos cosas de ese HTML vienen
impuestas por Jenkins, no son capricho:

- El CSS va en `estilo.css`, no en un `<style>`. Jenkins sirve los archivos del
  workspace con `Content-Security-Policy: default-src 'none'; style-src 'self'`:
  una hoja del mismo origen carga, el CSS incrustado se descarta y el reporte
  saldría sin formato.
- Los escenarios se plieguan con `<details>`, que es HTML. Esa misma cabecera
  bloquea cualquier JavaScript.

Los dos `publish` del bloque `post` van envueltos en `try`: en un pipeline
declarativo, un step de un plugin ausente tumbaría el `post` completo y con él
el archivado de artefactos. Así, si falta un plugin, se escribe un aviso y el
build sigue.

### Añadir un escenario

1. Escribe el escenario en el `.feature` que le corresponda.
2. `dart run build_runner build`. Genera la prueba y, para cada paso nuevo, un
   archivo en `test/bdd_steps/` con `throw UnimplementedError()`.
3. Implementa ese paso. El generador **nunca sobrescribe** un archivo de pasos
   que ya existe, así que un paso reutilizado no se toca.
4. `flutter test --tags bdd`.

Dos cosas que muerden al escribir features:

- **En una tabla, las celdas llegan con su tipo.** `'dog'` es `String` y `8` es
  `num`. Pasarle `int.parse` a un `8` sin comillas falla con
  `type 'int' is not a subtype of type 'String'`.
- **En un `Esquema del escenario:`, el placeholder va desnudo**
  (`... el tramo de edad <tramo>`) y la celda lleva las comillas (`'joven'`).
  Escribir `{'<tramo>'}` con una celda ya entrecomillada genera `''joven''`, que
  no es Dart válido y rompe `build_runner`.

## Decisiones de configuración

- **El análisis es estricto.** Ya no lleva `--no-fatal-infos`: el proyecto está
  en **0 avisos**, así que cualquier aviso nuevo rompe el build y se corrige en
  el momento en vez de acumularse. Eso incluye el código de las pruebas BDD;
  los archivos que genera `build_runner` traen su propio
  `// ignore_for_file: type=lint, type=warning`.

- **El formato no bloquea.** `dart format` cambiaría 75 de 148 archivos (deuda
  anterior a este pipeline, más los 7 `*_test.dart` generados, que los formatea
  el generador con su propio estilo). La etapa avisa en consola sin tumbar el
  build. Si ejecutas `dart format .` y commiteas el resultado, puedes
  convertirla en una etapa bloqueante.

- **Variables de entorno explícitas en el `Jenkinsfile`.** El servicio de Jenkins
  corre como `LocalSystem`, que no hereda el `PATH` ni el `ANDROID_HOME` de tu
  usuario. Por eso el pipeline fija `FLUTTER_HOME`, `ANDROID_SDK_ROOT`,
  `JAVA_HOME` y añade Flutter y Git al `PATH`.

- **Cachés propias del CI.** `PUB_CACHE` y `GRADLE_USER_HOME` apuntan a
  `C:\ProgramData\Jenkins\caches\`, para que el servicio tenga un directorio
  donde escribir y no compita con tus cachés de usuario. El **primer build es
  lento** (descarga paquetes de pub y Gradle); los siguientes reutilizan la caché.

- **Trigger:** `SCMTrigger` cada 15 minutos (`H/15 * * * *`). Si prefieres
  webhooks de GitHub, hacen falta un Jenkins accesible desde internet (o un túnel)
  y el plugin `github`.

- **`Compress-Archive` en vez del step `zip`.** Así el pipeline no depende del
  plugin `pipeline-utility-steps`.

## Fallos que encontró el primer CI

Los tres primeros builds fallaron, y en los tres casos la causa fue la misma:
**el repositorio commiteado estaba por detrás del working tree**. Jenkins hace
checkout del commit, así que sacó a la luz código que ya estaba corregido en
local pero sin subir.

| Build | Fallo | Causa | Arreglo |
| --- | --- | --- | --- |
| #1 | `fatal: detected dubious ownership in repository at 'C:/src/flutter'` → `Unable to determine engine version` | El servicio corre como `NT AUTHORITY\SYSTEM` y el SDK pertenece a `Pablo`, así que git aborta y Flutter no puede leer su versión. | `GIT_CONFIG_COUNT/KEY_0/VALUE_0` en el `Jenkinsfile`. |
| #2 | `flutter analyze` con código 1 (118 issues) | `pubspec.yaml` declaraba `assets/images/` y `assets/icons/`, inexistentes en el repo. Son 2 **warnings**, y los warnings sí tumban el build. | Quitar la declaración obsoleta. |
| #3 | `StateError` al construir `AdoptaPetApp` | `test/widget_test.dart` era la plantilla por defecto de Flutter: buscaba un contador con botón `+` que esta app no tiene. Nunca pudo pasar. | Reemplazado por `test/core_test.dart`. |

Sobre `safe.directory`: git solo lo respeta en *protected configuration*
(system, global o línea de comandos). Las variables `GIT_CONFIG_*` se registran
con scope `command`, así que cuentan — y evitan tener que editar la config
global de `SYSTEM`, que requeriría permisos de administrador.

## Verificado en esta máquina

- Jenkins 2.580.2, servicio corriendo como `LocalSystem`, `JENKINS_HOME` en
  `C:\ProgramData\Jenkins\.jenkins`.
- Flutter 3.47.8 (Dart 3.13.7) en `C:\src\flutter`, JDK 21, Android SDK 37.0.0
  con todas las licencias aceptadas.
- `flutter build apk --debug` → `app-debug.apk` generado correctamente.
- **Job `Adopet-CI`, build #7: SUCCESS en 4 min 1 s**, con el pipeline de nueve
  etapas (BDD incluido, antes de separarlo en dos jobs). Duración por etapa:
  `flutter analyze` 60 s, web 92 s, APK 33 s, BDD 27 s, unitarias 13 s.
  Historial de pruebas: **158 casos, 0 fallos** (124 unitarias + 34 escenarios).
  Reporte Cucumber generado por el plugin y archivados `app-debug.apk`,
  `adopet-web.zip`, `cucumber.json`, los dos JUnit XML y `lcov.info`.
  El build #4 fue el primer verde (7,2 min, pipeline de 8 etapas sin BDD); los
  siguientes son más rápidos porque las cachés de pub y Gradle ya están
  calientes en `C:\ProgramData\Jenkins\caches\`.

### Las etapas de pruebas, ejecutadas tal como las lanza el pipeline

Con los mismos comandos del `Jenkinsfile`, en este working tree:

| Comando | Resultado |
| --- | --- |
| `flutter analyze` | `No issues found!` |
| `flutter test --exclude-tags bdd --coverage` | **124 pruebas en verde** |
| `dart run build_runner build` | 7 features → 7 `*_test.dart` |
| `flutter test --tags bdd` | **34 escenarios en verde** |
| `tool/cucumber_report.dart` | 7 features, 34 escenarios, 153 pasos, 0 fallos |
| `tool/cucumber_html.dart` | `index.html` + `estilo.css`, 0 etiquetas mal cerradas |
| `junitreport:tojunit` | `junit-unitarias.xml` y `junit-bdd.xml` |

La atribución del paso que falla se comprobó rompiendo un paso a propósito: el
reporte marcó en rojo exactamente `Entonces la donación está declarada` —no el
`Dado` del `Antecedentes:`, que quedó en verde—, con `Expected: false / Actual:
<true>` en el mensaje y los pasos siguientes en gris. El paso se dejó como
estaba después de la prueba.

### Lo que falta ejecutar en Jenkins

El pipeline completo ya se ejecutó: **`Adopet-CI` #7, SUCCESS en 4 min 1 s**
(21/11/2026), con las nueve etapas de entonces en verde, 158 pruebas (124
unitarias + 34 escenarios), reporte Cucumber publicado por el plugin y APK y ZIP
web archivados.

Lo que **todavía no se ha lanzado** es la separación en dos jobs: el job
`Adopet-BDD` no existe aún en este Jenkins. Falta, en este orden:

1. Commitear estos cambios en `main` — Jenkins hace checkout del commit, no del
   working tree.
2. `.\setup-jenkins.ps1 -JenkinsUser <usuario> -JenkinsToken <TU_TOKEN>`, que
   crea `Adopet-BDD`, actualiza `Adopet-CI` y lanza un build.

Mientras `Adopet-BDD` no exista, `Adopet-CI` **no falla**: el `try` del `post`
escribe el aviso de que no pudo lanzarlo y el build termina igual. Lo mismo con
`cucumber-reports`: sin el plugin, el reporte sigue visible como *Reporte BDD
(Cucumber)* vía `publishHTML`, con el `cucumber.json` archivado.

## Problemas frecuentes

**`flutter` no se reconoce como comando** — el servicio no ve tu `PATH`.
Comprueba que `FLUTTER_HOME` en el `Jenkinsfile` apunte a tu instalación real
(`where.exe flutter`).

**El build no encuentra el Android SDK** — ajusta `ANDROID_SDK_ROOT` en el
`Jenkinsfile`; el SDK está en el perfil de tu usuario, no en una ruta global.

**El reporte de pruebas sale vacío** — el pipeline instala `junitreport` con
`dart pub global activate` en la etapa de dependencias; si la máquina está sin
red, ese paso falla en silencio y no se generan los `build/reports/junit-*.xml`.
Las pruebas siguen corriendo y el build sigue siendo válido.

**`UnimplementedError` en un escenario BDD** — hay un paso del `.feature` sin
implementar. `build_runner` le creó el archivo en `test/bdd_steps/` con ese
`throw`, y la consola del build dice cuál. Pasa al añadir un escenario y
commitear sin implementar el paso nuevo.

**La etapa BDD falla en `dart run build_runner build`** — normalmente es Gherkin
inválido. El parser oficial (`cucumber_gherkin`) dice archivo, línea y columna.
El caso más común es `{'<placeholder>'}` con la celda ya entrecomillada, que
genera `''valor''`.

**El reporte Cucumber no aparece en el build** — mira la consola: si dice
*«falta el plugin cucumber-reports»*, abre el enlace *Reporte BDD (Cucumber)*
del build (lo publica `htmlpublisher`) o instala el plugin con
`setup-jenkins.ps1`.

**APK en modo `release`** — `android/app/build.gradle.kts` solo configura firma
si existe la variable `ADOPET_KEYSTORE_PATH`. Sin ella, el `release` queda sin
firmar. Para firmarlo, define en el job (o en las credenciales de Jenkins)
`ADOPET_KEYSTORE_PATH`, `ADOPET_KEYSTORE_PASSWORD`, `ADOPET_KEY_ALIAS` y
`ADOPET_KEY_PASSWORD`.
