// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:c234d57607efdaa7 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.xdeltacore.vigil"
    compileSdk = 36
    // vigil_bridge (Rust, built by Cargokit) asks for NDK 27; NDKs are backward compatible.
    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.xdeltacore.vigil"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // Android 6.0: the QR scanner's camera library (androidx.camera 1.5) requires API 23.
        minSdk = 23
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Release APKs for the updater must always be signed with the same key, or Android refuses to replace the
    // installed app. The release workflow provides it from GitHub secrets through these environment variables;
    // without them (local builds) the debug key is used.
    val keystore = System.getenv("VIGIL_ANDROID_KEYSTORE")
    signingConfigs {
        if (keystore != null && file(keystore).exists()) {
            create("release") {
                storeFile = file(keystore)
                storePassword = System.getenv("VIGIL_ANDROID_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("VIGIL_ANDROID_KEY_ALIAS")
                keyPassword = System.getenv("VIGIL_ANDROID_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
        }
    }
}

dependencies {
    // FileProvider, used to hand a verified update APK to the system installer.
    implementation("androidx.core:core-ktx:1.13.1")
    implementation("androidx.appcompat:appcompat:1.7.0")
}

flutter {
    source = "../.."
}
