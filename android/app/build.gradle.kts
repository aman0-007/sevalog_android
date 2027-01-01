plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Only the release workflow has the signing key (see README).
val keystore: String? = providers.environmentVariable("SEVALOG_KEYSTORE").orNull

android {
    namespace = "tech.sai9.sevalog"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Never change this: for phones, another ID is another app.
        applicationId = "tech.sai9.sevalog"
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keystore != null) {
            create("release") {
                storeFile = file(keystore)
                storePassword = providers.environmentVariable("SEVALOG_KEYSTORE_PASSWORD").get()
                keyAlias = "sevalog"
                keyPassword = storePassword
            }
        }
    }

    buildTypes {
        // Trial builds install next to the real app. Flutter adds "profile": as fast as a release, but without its key.
        configureEach {
            if (name != "release") applicationIdSuffix = ".debug"
        }
        release {
            signingConfig = signingConfigs.findByName("release")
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
