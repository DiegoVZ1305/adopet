// Pipeline de CI para Adopet (Flutter) - Jenkins sobre Windows
//
// Analiza, prueba lo unitario y compila (APK y web). Los escenarios BDD en
// Gherkin NO corren aqui: estan en su propio job, ci/jenkins/Jenkinsfile.bdd,
// que este pipeline dispara al terminar sin esperar su resultado. Asi un
// escenario en rojo no deja este build en rojo ni impide que se compile.
pipeline {
    agent any

    parameters {
        choice(
            name: 'ANDROID_BUILD_MODE',
            choices: ['debug', 'release'],
            description: 'Modo de compilacion del APK de Android.'
        )
        booleanParam(
            name: 'BUILD_WEB',
            defaultValue: true,
            description: 'Compilar tambien la version web.'
        )
        booleanParam(
            name: 'CLEAN_BUILD',
            defaultValue: false,
            description: 'Ejecutar "flutter clean" antes de compilar (mas lento).'
        )
    }

    options {
        timestamps()
        timeout(time: 60, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '15', artifactNumToKeepStr: '5'))
        disableConcurrentBuilds()
    }

    environment {
        FLUTTER_HOME     = 'C:\\src\\flutter'
        ANDROID_SDK_ROOT = 'C:\\Users\\Pablo\\AppData\\Local\\Android\\Sdk'
        ANDROID_HOME     = 'C:\\Users\\Pablo\\AppData\\Local\\Android\\Sdk'
        JAVA_HOME        = 'C:\\Program Files\\Microsoft\\jdk-21.0.13.21-hotspot'
        // Caches propias del servicio de Jenkins (corre como LocalSystem)
        PUB_CACHE        = 'C:\\ProgramData\\Jenkins\\caches\\pub-cache'
        GRADLE_USER_HOME = 'C:\\ProgramData\\Jenkins\\caches\\gradle'
        PATH             = "${FLUTTER_HOME}\\bin;${PUB_CACHE}\\bin;${JAVA_HOME}\\bin;C:\\Program Files\\Git\\cmd;${PATH}"
        // Jenkins corre como NT AUTHORITY\SYSTEM y el SDK de Flutter pertenece
        // a otro usuario, asi que git rechaza el repositorio por "dubious
        // ownership" y Flutter no puede leer su propia version. GIT_CONFIG_*
        // registra la excepcion con scope "command", que es configuracion
        // protegida (la unica donde git respeta safe.directory) y no necesita
        // permisos de administrador ni tocar la config global de SYSTEM.
        GIT_CONFIG_COUNT   = '1'
        GIT_CONFIG_KEY_0   = 'safe.directory'
        GIT_CONFIG_VALUE_0 = 'C:/src/flutter'
        // Evita que Flutter mande analitica desde el servidor de CI
        FLUTTER_SUPPRESS_ANALYTICS = 'true'
        CI               = 'true'
    }

    stages {

        stage('Entorno') {
            steps {
                bat '''@echo off
                    if not exist "%PUB_CACHE%"        mkdir "%PUB_CACHE%"
                    if not exist "%GRADLE_USER_HOME%" mkdir "%GRADLE_USER_HOME%"
                    if not exist "build\\reports"     mkdir "build\\reports"
                    echo ==== Versiones ====
                    flutter --version
                    dart --version
                    java -version
                    git --version
                '''

                // Comprueba que existan las credenciales de las claves de API.
                // Son opcionales: sin ellas la app usa sus respaldos (busqueda
                // local sin IA, mapa sin rutas), pero conviene saberlo.
                script {
                    env.HAS_API_KEYS = hasApiKeys() ? 'true' : 'false'
                    if (env.HAS_API_KEYS != 'true') {
                        echo 'AVISO: faltan las credenciales ' +
                             'adopet-gemini-api-key / adopet-ors-api-key. ' +
                             'La IA y las rutas del mapa quedaran desactivadas.'
                    }
                }
            }
        }

        stage('Limpieza') {
            when { expression { return params.CLEAN_BUILD } }
            steps {
                bat 'flutter clean'
            }
        }

        stage('Dependencias') {
            steps {
                bat 'flutter pub get'
                // junitreport convierte el JSON de "flutter test" en JUnit XML.
                // Si la maquina esta sin red el paso falla en silencio y lo
                // unico que se pierde es el detalle de las pruebas en Jenkins.
                bat(returnStatus: true, script: 'dart pub global activate junitreport')
            }
        }

        // Las etapas van en serie a proposito: sin un "agent" propio, las
        // ramas de un bloque "parallel" comparten el mismo workspace, y dos
        // comandos de Flutter a la vez se pisan en build/ y .dart_tool/.
        stage('Analisis estatico') {
            steps {
                // El proyecto esta en 0 avisos, asi que ya no hace falta
                // --no-fatal-infos: cualquier aviso nuevo rompe el build y se
                // corrige en el momento, en vez de acumularse.
                bat 'flutter analyze'
            }
        }

        stage('Formato (aviso)') {
            steps {
                script {
                    def status = bat(
                        returnStatus: true,
                        script: 'dart format --output=none --set-exit-if-changed .'
                    )
                    if (status != 0) {
                        echo 'AVISO: hay archivos sin formatear. Ejecuta "dart format ." para corregirlo. No bloquea el build.'
                    } else {
                        echo 'Formato correcto.'
                    }
                }
            }
        }

        stage('Pruebas unitarias') {
            steps {
                script {
                    // --exclude-tags bdd deja fuera los escenarios de Gherkin,
                    // que tienen su propio job y su propio reporte. Sin eso se
                    // ejecutarian dos veces, aqui y alli.
                    def status = bat(
                        returnStatus: true,
                        script: 'flutter test --exclude-tags bdd --coverage --reporter expanded --file-reporter json:build/reports/test-report.json'
                    )

                    // Reporte JUnit para que Jenkins muestre el detalle de las pruebas.
                    bat(returnStatus: true, script: 'dart pub global run junitreport:tojunit --input build/reports/test-report.json --output build/reports/junit-unitarias.xml')

                    if (status != 0) {
                        error("Las pruebas unitarias fallaron (codigo ${status}).")
                    }
                }
            }
        }

        // Los escenarios BDD NO corren aqui: tienen su propio job, definido en
        // ci/jenkins/Jenkinsfile.bdd, que este pipeline dispara al terminar
        // (bloque post). Estan separados para que un escenario en rojo no
        // bloquee el APK ni el build web, y para poder lanzarlos solos sin
        // pagar la compilacion completa del proyecto.

        stage('APK Android') {
            steps {
                // Sin los --dart-define el APK sale con la busqueda por IA en
                // modo local y sin rutas en el mapa.
                script {
                    buildWithKeys("flutter build apk --${params.ANDROID_BUILD_MODE}")
                }
            }
        }

        stage('Web') {
            when { expression { return params.BUILD_WEB } }
            steps {
                script {
                    buildWithKeys('flutter build web --release')
                }
                // Compress-Archive evita depender del plugin pipeline-utility-steps
                bat 'powershell -NoProfile -Command "Compress-Archive -Path build/web/* -DestinationPath build/adopet-web.zip -Force"'
            }
        }
    }

    post {
        always {
            // Solo las unitarias. El patron es explicito y no 'junit-*.xml':
            // el workspace se reutiliza entre builds, y un junit-bdd.xml viejo
            // -de cuando el BDD corria aqui- haria que este job siguiera
            // contando escenarios que ya no ejecuta.
            junit allowEmptyResults: true,
                  testResults: 'build/reports/junit-unitarias.xml'

            // Dispara el job de los escenarios BDD, que vive aparte.
            //
            // wait: false para no alargar este build con los 30 s del BDD: su
            // resultado se consulta en su propio job. Al no esperarlo, el
            // resultado del BDD no puede cambiar el de este build, que es
            // justo lo que se busca. El try cubre el caso de que el job no
            // exista todavia (lo crea ci/jenkins/setup-jenkins.ps1): sin el,
            // un job ausente tumbaria el post y con el el archivado.
            script {
                try {
                    build job: 'Adopet-BDD', wait: false,
                          parameters: [booleanParam(name: 'REGENERAR', value: true)]
                    echo 'Lanzado el job Adopet-BDD con los escenarios de Gherkin.'
                } catch (ignored) {
                    echo 'AVISO: no se pudo lanzar el job Adopet-BDD. ' +
                         'Crealo con ci/jenkins/setup-jenkins.ps1. Este build ' +
                         'no se ve afectado.'
                }
            }

            archiveArtifacts artifacts: 'build/app/outputs/flutter-apk/*.apk',
                             allowEmptyArchive: true, fingerprint: true
            archiveArtifacts artifacts: 'build/adopet-web.zip',
                             allowEmptyArchive: true
            // Lista explicita, no 'build/reports/**': el workspace se
            // reutiliza y ahi siguen los reportes BDD del ultimo build en que
            // el BDD corria aqui. Archivarlos haria creer que este job todavia
            // ejecuta escenarios. Los suyos los archiva el job Adopet-BDD.
            archiveArtifacts artifacts: 'build/reports/junit-unitarias.xml, build/reports/test-report.json, coverage/lcov.info',
                             allowEmptyArchive: true
        }
        success {
            echo "Build #${env.BUILD_NUMBER} correcto: unitarias en verde, APK (${params.ANDROID_BUILD_MODE}) y reportes archivados. Los escenarios BDD van en el job Adopet-BDD."
        }
        unstable {
            echo "Build #${env.BUILD_NUMBER} inestable: revisa el reporte de pruebas unitarias."
        }
        failure {
            echo "Build #${env.BUILD_NUMBER} fallido: revisa la consola de la etapa en rojo."
        }
    }
}

// ── Helpers ──────────────────────────────────────────────────────────
// Van despues del bloque pipeline: Jenkins permite definir metodos en el
// mismo Jenkinsfile y los resuelve en tiempo de ejecucion.

/// true si estan registradas las credenciales de las claves de API.
/// withCredentials lanza CredentialNotFoundException cuando el id no existe,
/// asi que la unica forma de hacerlas opcionales es capturar el fallo.
boolean hasApiKeys() {
    try {
        withCredentials([
            string(credentialsId: 'adopet-gemini-api-key', variable: 'K1'),
            string(credentialsId: 'adopet-ors-api-key',    variable: 'K2'),
        ]) {
            return true
        }
    } catch (ignored) {
        return false
    }
}

/// Ejecuta un comando de compilacion inyectando las claves con --dart-define.
///
/// El comando se arma DENTRO del bloque withCredentials para que Jenkins
/// enmascare las claves en la consola. Guardarlas antes en una variable de
/// entorno las habria dejado impresas en el log al expandir el bat.
void buildWithKeys(String command) {
    if (env.HAS_API_KEYS != 'true') {
        bat command
        return
    }

    withCredentials([
        string(credentialsId: 'adopet-gemini-api-key', variable: 'GEMINI_API_KEY'),
        string(credentialsId: 'adopet-ors-api-key',    variable: 'ORS_API_KEY'),
    ]) {
        // %VAR% lo expande cmd, no Groovy: la clave nunca pasa por el log.
        bat "$command " +
            '--dart-define=GEMINI_API_KEY=%GEMINI_API_KEY% ' +
            '--dart-define=ORS_API_KEY=%ORS_API_KEY%'
    }
}
