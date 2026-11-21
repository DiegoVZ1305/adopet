// Pipeline de CI para Adopet (Flutter) - Jenkins sobre Windows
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
                // Se activa aqui, una sola vez, porque lo usan las dos etapas
                // de pruebas. Si la maquina esta sin red el paso falla en
                // silencio y lo unico que se pierde es el detalle en Jenkins.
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
                    // que tienen su propia etapa y su propio reporte. Sin eso
                    // correrian dos veces y los dos reportes se solaparian.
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

        // Escenarios BDD escritos en Gherkin (test/bdd/*.feature).
        //
        // bdd_widget_test los traduce a widget tests, asi que corren con
        // "flutter test" y no hacen falta emulador ni flutter_driver: este
        // Jenkins no tiene ningun dispositivo conectado.
        stage('Pruebas BDD (Cucumber)') {
            steps {
                script {
                    // Regenerar antes de correr: si alguien edito una feature y
                    // no paso build_runner, el CI lo nota aqui en vez de
                    // ejecutar una version vieja de los escenarios.
                    bat 'dart run build_runner build'

                    def status = bat(
                        returnStatus: true,
                        script: 'flutter test --tags bdd --reporter expanded --file-reporter json:build/reports/bdd-report.json'
                    )

                    // Cucumber JSON (para el plugin cucumber-reports) y un HTML
                    // autocontenido (para htmlpublisher, que ya esta instalado).
                    // Se generan incluso si hay escenarios en rojo: justo
                    // entonces es cuando hace falta leerlos.
                    bat 'dart run tool/cucumber_report.dart build/reports/bdd-report.json test/bdd build/reports/cucumber.json'
                    bat 'dart run tool/cucumber_html.dart build/reports/cucumber.json build/reports/cucumber-html'

                    bat(returnStatus: true, script: 'dart pub global run junitreport:tojunit --input build/reports/bdd-report.json --output build/reports/junit-bdd.xml')

                    if (status != 0) {
                        error("Fallaron escenarios BDD (codigo ${status}). Revisa el reporte Cucumber del build.")
                    }
                }
            }
        }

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
            junit allowEmptyResults: true,
                  testResults: 'build/reports/junit-*.xml'

            // Los dos reportes de Cucumber van envueltos en un try: dependen de
            // plugins, y un step que no existe tumbaria el post entero. Asi, si
            // falta el plugin, el build sigue y el JSON queda archivado.
            script {
                try {
                    cucumber fileIncludePattern: '**/cucumber.json',
                             jsonReportDirectory: 'build/reports',
                             sortingMethod: 'ALPHABETICAL'
                } catch (ignored) {
                    echo 'AVISO: no se publico el reporte Cucumber nativo; ' +
                         'falta el plugin cucumber-reports (lo instala ' +
                         'ci/jenkins/setup-jenkins.ps1). El HTML y el JSON ' +
                         'siguen publicados y archivados.'
                }
                try {
                    publishHTML target: [
                        reportName:             'Reporte BDD (Cucumber)',
                        reportDir:              'build/reports/cucumber-html',
                        reportFiles:            'index.html',
                        keepAll:                true,
                        alwaysLinkToLastBuild:  true,
                        allowMissing:           true
                    ]
                } catch (ignored) {
                    echo 'AVISO: no se publico el HTML del BDD ' +
                         '(falta el plugin htmlpublisher).'
                }
            }

            archiveArtifacts artifacts: 'build/app/outputs/flutter-apk/*.apk',
                             allowEmptyArchive: true, fingerprint: true
            archiveArtifacts artifacts: 'build/adopet-web.zip',
                             allowEmptyArchive: true
            archiveArtifacts artifacts: 'build/reports/**, coverage/lcov.info',
                             allowEmptyArchive: true
        }
        success {
            echo "Build #${env.BUILD_NUMBER} correcto: unitarias y escenarios BDD en verde, APK (${params.ANDROID_BUILD_MODE}) y reportes archivados."
        }
        unstable {
            echo "Build #${env.BUILD_NUMBER} inestable: revisa el reporte de pruebas y el de Cucumber."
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
