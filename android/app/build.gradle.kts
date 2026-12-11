import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Signing rilis resmi: dibaca dari android/key.properties (tidak di-commit).
// Isinya: storeFile, storePassword, keyAlias, keyPassword.
// storeFile relatif terhadap folder android/app (mis. ../keystore.jks).
// Di CI berkas ini ditulis workflow dari GitHub Secrets.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val adaKunciRilis = keystorePropertiesFile.exists()
if (adaKunciRilis) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

// Build release TANPA kunci resmi harus gagal jelas, jangan diam-diam
// memakai debug key (APK debug tidak bisa di-update APK rilis resmi).
gradle.taskGraph.whenReady {
    val tugasRilis = allTasks.any {
        it.name.contains("Release") && !it.name.contains("UnitTest")
    }
    if (tugasRilis && !adaKunciRilis) {
        throw GradleException(
            "Build release ditolak: android/key.properties tidak ada. " +
                "APK AwanDesa wajib ditandatangani kunci rilis resmi sejak v1. " +
                "Buat android/key.properties berisi storeFile, storePassword, " +
                "keyAlias, keyPassword (di CI ditulis dari GitHub Secrets)."
        )
    }
}

android {
    namespace = "id.biz.awandesa.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "id.biz.awandesa.app"
        minSdk = 29
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // Target HP arm64 saja (perangkat >2021). Tanpa ini lib native
        // ML Kit pemindai QR ikut terbawa untuk x86_64 + armeabi-v7a
        // (±8,7 MB mubazir di APK v0.1.0).
        ndk {
            abiFilters += "arm64-v8a"
        }
    }

    packaging {
        jniLibs {
            // Sabuk pengaman: buang lib ABI lain dari dependency
            // (ML Kit) bila abiFilters saja tidak cukup.
            excludes += setOf(
                "lib/x86_64/**",
                "lib/x86/**",
                "lib/armeabi-v7a/**",
                "lib/armeabi/**",
            )
        }
    }

    signingConfigs {
        if (adaKunciRilis) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            if (adaKunciRilis) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
