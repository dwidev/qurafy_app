import java.io.FileInputStream
import java.util.Base64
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

// UAT memakai keystore sendiri supaya key prod tidak ikut tersebar ke tester.
val uatKeystorePropertiesFile = rootProject.file("key.uat.properties")
val uatKeystoreProperties = Properties().apply {
    if (uatKeystorePropertiesFile.exists()) {
        FileInputStream(uatKeystorePropertiesFile).use { load(it) }
    }
}
val hasUatKeystore = uatKeystorePropertiesFile.exists() &&
    releaseKeystoreFields.all { !uatKeystoreProperties.getProperty(it).isNullOrBlank() }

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

        if (hasUatKeystore) {
            create("uatRelease") {
                storeFile = file(uatKeystoreProperties.getProperty("storeFile"))
                storePassword = uatKeystoreProperties.getProperty("storePassword")
                keyAlias = uatKeystoreProperties.getProperty("keyAlias")
                keyPassword = uatKeystoreProperties.getProperty("keyPassword")
            }
        }
    }

    productFlavors {
        create("uat") {
            dimension = "default"
            applicationId = "uat.app.qurafy.quran"
            resValue("string", "app_name", "Qurafy UAT")
            signingConfig = signingConfigs.findByName("uatRelease")
        }
        create("prod") {
            dimension = "default"
            applicationId = "app.qurafy.quran"
            resValue("string", "app_name", "Qurafy")
            signingConfig = signingConfigs.findByName("release")
        }
    }

    buildTypes {
        release {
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
//
// Prod juga tidak boleh lahir dari konfigurasi kosong. Flutter meneruskan
// `--dart-define` / `--dart-define-from-file` ke Gradle sebagai satu property
// `dart-defines` berisi daftar base64 "K=V". Nilai default di Dart adalah
// BASE_URL kosong dan APP_KEY `qurafy_client_dev`, jadi tanpa pemeriksaan ini
// build prod bisa sukses tetapi setiap request gagal di perangkat pengguna.
fun dartDefines(): Map<String, String> {
    val raw = project.findProperty("dart-defines") as String? ?: return emptyMap()
    val parsed = mutableMapOf<String, String>()
    for (encoded in raw.split(",")) {
        val decoded = runCatching {
            String(Base64.getDecoder().decode(encoded))
        }.getOrNull() ?: continue
        val separator = decoded.indexOf('=')
        if (separator > 0) {
            parsed[decoded.substring(0, separator)] = decoded.substring(separator + 1)
        }
    }
    return parsed
}

tasks.configureEach {
    if (name.contains("Release", ignoreCase = true)) {
        doFirst {
            when {
                name.contains("Uat", ignoreCase = true) ->
                    check(hasUatKeystore) {
                        "android/key.uat.properties tidak ada atau belum lengkap (storeFile, storePassword, keyAlias, keyPassword). Build UAT wajib memakai upload keystore UAT."
                    }
                name.contains("Prod", ignoreCase = true) -> {
                    check(hasReleaseKeystore) {
                        "android/key.properties tidak ada atau belum lengkap (storeFile, storePassword, keyAlias, keyPassword). Build prod wajib memakai upload keystore prod; lihat docs/android-release-checklist.md §1."
                    }

                    val defines = dartDefines()
                    val baseUrl = defines["BASE_URL"].orEmpty()
                    check(baseUrl.startsWith("https://")) {
                        "Build prod tanpa BASE_URL https. Jalankan dengan --dart-define-from-file=.env.prod (BASE_URL sekarang: '${baseUrl}')."
                    }
                    check(defines["ENV"] == "prod") {
                        "Build prod wajib ENV=prod lewat .env.prod (ENV sekarang: '${defines["ENV"].orEmpty()}')."
                    }
                }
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
