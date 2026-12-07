// ============================================
//  Notly - android/app/build.gradle.kts
//  Noemi Mata Ruiz GTID244
//  Configuración con firma de publicación (release) - AGP 9
// ============================================

import java.util.Properties
import java.io.FileInputStream
import com.android.build.api.dsl.ApplicationExtension
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    // Notificaciones push (FCM). Si tu proyecto no usa Firebase, borra esta línea.
    id("com.google.gms.google-services")
    id("kotlin-android")
    // El plugin de Flutter debe ir después de Android y Kotlin.
    id("dev.flutter.flutter-gradle-plugin")
}

// ---------- 1) Leer key.properties (fuera del repositorio) ----------
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

extensions.configure<ApplicationExtension> {
    // Debe coincidir con el paquete de MainActivity.kt
    namespace = "mx.edu.utng.notly"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
        // Necesario para flutter_local_notifications
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // Identificador único de Notly. NO lo cambies después de distribuir v1.0.0.
        applicationId = "mx.edu.utng.notly"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Se toman de "version: 1.0.0+1" en pubspec.yaml
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // ---------- 2) Configuración de firma ----------
    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            storeFile = keystoreProperties["storeFile"]?.let { file(it) }
            storePassword = keystoreProperties["storePassword"] as String?
        }
    }

    // ---------- 3) Usar la firma en la compilación release ----------
    buildTypes {
        getByName("release") {
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                // Respaldo para que compile en otra PC sin la clave
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

// Versión de Java para Kotlin (reemplaza a kotlinOptions)
kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_11)
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Necesario para flutter_local_notifications
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}