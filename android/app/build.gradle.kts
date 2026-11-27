import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
}

// Kredensial upload keystore Play; lihat docs/android-release-checklist.md §1.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties().apply {
    if (keystorePropertiesFile.exists()) {
        FileInputStream(keystorePropertiesFile).use { load(it) }
    }
}

// File kosong atau setengah terisi dianggap belum ada, supaya error-nya jelas
// dan bukan NullPointerException dari getProperty.
val releaseKeystoreFields = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
val hasReleaseKeystore = keystorePropertiesFile.exists() &&
    releaseKeystoreFields.all { !keystoreProperties.getProperty(it).isNullOrBlank() }

dependencies {
  implementation(platform("com.google.firebase:firebase-bom:34.19.0"))
  implementation("com.google.firebase:firebase-analytics")

  // flutter_local_notifications memakai API java.time, yang perlu desugaring
  // agar tetap jalan di Android lama.
  coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

android {
    namespace = "app.qurafy.quran"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // record (mikrofon mode hafalan) menuntut minSdk 24.
        minSdk = maxOf(24, flutter.minSdkVersion)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }


    buildFeatures {
        resValues = true
    }

    flavorDimensions += "default"

    productFlavors {
        create("uat") {
            dimension = "default"
            applicationId = "uat.app.qurafy.quran"
            resValue("string", "app_name", "Qurafy UAT")
        }
        create("prod") {
            dimension = "default"
            applicationId = "app.qurafy.quran"
            resValue("string", "app_name", "Qurafy")
        }
    }

    // Debug keystore ikut repo supaya SHA-1 semua mesin sama dan Google Sign-In
    // tidak putus saat build di mesin lain. Hanya untuk debug; rilis Play harus
    // memakai upload keystore sendiri.
    signingConfigs {
        getByName("debug") {
            storeFile = file("debug.keystore")
            storePassword = "android"
            keyAlias = "androiddebugkey"
            keyPassword = "android"
        }

        if (hasReleaseKeystore) {
            create("release") {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Tanpa upload keystore, task release digagalkan oleh guard di bawah;
            // jangan pernah diam-diam memakai debug key.
            signingConfig = signingConfigs.findByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

// Release tidak boleh jatuh ke debug key: Play menolaknya, dan fallback diam-diam
// mengirim build dengan identitas signing yang salah. Gagalkan sebelum build mulai.
tasks.configureEach {
    if (name.contains("Release", ignoreCase = true)) {
        doFirst {
            check(hasReleaseKeystore) {
                "android/key.properties tidak ada atau belum lengkap (storeFile, storePassword, keyAlias, keyPassword). Build release wajib memakai upload keystore; lihat docs/android-release-checklist.md §1."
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
