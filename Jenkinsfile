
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
        
        GIT_CONFIG_COUNT   = '1'
        GIT_CONFIG_KEY_0   = 'safe.directory'
        GIT_CONFIG_VALUE_0 = 'C:/src/flutter'
        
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

                bat(returnStatus: true, script: 'dart pub global activate junitreport')
            }
        }


        stage('Analisis estatico') {
            steps {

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

                    def status = bat(
                        returnStatus: true,
                        script: 'flutter test --exclude-tags bdd --coverage --reporter expanded --file-reporter json:build/reports/test-report.json'
                    )


                    bat(returnStatus: true, script: 'dart pub global run junitreport:tojunit --input build/reports/test-report.json --output build/reports/junit-unitarias.xml')

                    if (status != 0) {
                        error("Las pruebas unitarias fallaron (codigo ${status}).")
                    }
                }
            }
        }



        stage('APK Android') {
            steps {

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

                bat 'powershell -NoProfile -Command "Compress-Archive -Path build/web/* -DestinationPath build/adopet-web.zip -Force"'
            }
        }
    }

    post {
        always {
            
            junit allowEmptyResults: true,
                  testResults: 'build/reports/junit-unitarias.xml'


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


void buildWithKeys(String command) {
    if (env.HAS_API_KEYS != 'true') {
        bat command
        return
    }

    withCredentials([
        string(credentialsId: 'adopet-gemini-api-key', variable: 'GEMINI_API_KEY'),
        string(credentialsId: 'adopet-ors-api-key',    variable: 'ORS_API_KEY'),
    ]) {

        bat "$command " +
            '--dart-define=GEMINI_API_KEY=%GEMINI_API_KEY% ' +
            '--dart-define=ORS_API_KEY=%ORS_API_KEY%'
    }
}
