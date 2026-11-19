plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
}

dependencies {
  implementation(platform("com.google.firebase:firebase-bom:34.19.0"))
  implementation("com.google.firebase:firebase-analytics")

  // flutter_local_notifications memakai API java.time, yang perlu desugaring
  // agar tetap jalan di Android lama.
  coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

android {
    namespace = "id.qurafy.app"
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
            applicationId = "uat.id.qurafy.app"
            resValue("string", "app_name", "Qurafy UAT")
        }
        create("prod") {
            dimension = "default"
            applicationId = "id.qurafy.app"
            resValue("string", "app_name", "Qurafy")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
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
