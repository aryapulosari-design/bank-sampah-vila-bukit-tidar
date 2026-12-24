import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val signing = Properties()
val signingFile = rootProject.file("key.properties")
if (signingFile.isFile) signingFile.inputStream().use(signing::load)

android {
    namespace = "org.rw11merjosari.bank_sampah"
    buildFeatures { resValues = true }
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "org.rw11merjosari.bank_sampah"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("pilotRelease") {
            storeFile = signing.getProperty("storeFile")?.let(rootProject::file)
            storePassword = signing.getProperty("storePassword")
            keyAlias = signing.getProperty("keyAlias")
            keyPassword = signing.getProperty("keyPassword")
        }
    }

    flavorDimensions += "lingkungan"
    productFlavors {
        create("demo") {
            dimension = "lingkungan"
            applicationIdSuffix = ".demo"
            signingConfig = signingConfigs.getByName("debug")
            resValue("string", "bank_app_label", "Bank Sampah Klasik Lokal")
        }
        create("staging") {
            dimension = "lingkungan"
            applicationIdSuffix = ".staging"
            signingConfig = signingConfigs.getByName("pilotRelease")
            resValue("string", "bank_app_label", "Bank Sampah Klasik Staging")
        }
        create("production") {
            dimension = "lingkungan"
            signingConfig = signingConfigs.getByName("pilotRelease")
            resValue("string", "bank_app_label", "Bank Sampah Klasik")
        }
    }
}

tasks.named("preBuild") {
    doFirst {
        for (abi in listOf("arm64-v8a", "armeabi-v7a", "x86_64")) {
            check(file("src/main/jniLibs/$abi/libbank_sampah_core.so").isFile) {
                "Modul Rust $abi belum ada. Jalankan ./build-rust.ps1 -Platform Android dari apps/bank_sampah."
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
