plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.adoptapet"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // Google Play rechaza cualquier applicationId que empiece por
        // "com.example". Se puede sobrescribir sin tocar el archivo:
        //   flutter build appbundle -Pandroid.applicationId=tu.dominio.app
        applicationId = (project.findProperty("android.applicationId") as String?)
            ?: "com.adoptapet.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    val releaseKeystore = providers.environmentVariable("ADOPET_KEYSTORE_PATH").orNull
    if (releaseKeystore != null) {
        signingConfigs.create("release") {
            storeFile = file(releaseKeystore)
            storePassword = providers.environmentVariable("ADOPET_KEYSTORE_PASSWORD").orNull
            keyAlias = providers.environmentVariable("ADOPET_KEY_ALIAS").orNull
            keyPassword = providers.environmentVariable("ADOPET_KEY_PASSWORD").orNull
        }
    }

    buildTypes {
        release {
            if (releaseKeystore != null) {
                signingConfig = signingConfigs.getByName("release")
            } else {
                // Sin keystore el APK sale SIN FIRMAR y no se puede instalar
                // ni subir. Antes pasaba en silencio y el CI archivaba un
                // artefacto inservible.
                logger.warn(
                    "AVISO: ADOPET_KEYSTORE_PATH no esta definida. " +
                    "La compilacion de release quedara sin firmar."
                )
            }

            // R8: reduce el tamano del APK y ofusca. Importante aqui porque
            // las claves inyectadas con --dart-define quedan dentro del
            // binario y sin ofuscar se extraen con un simple "strings".
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation("com.google.android.gms:play-services-base:18.3.0")
}
