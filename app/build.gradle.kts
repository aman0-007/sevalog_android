plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.compose)
    alias(libs.plugins.kotlin.serialization)
    alias(libs.plugins.roborazzi)
}

fun setting(name: String) = providers.gradleProperty("sevalog.$name").get().trimEnd('/')

// "1.4.2" becomes 10402. Android only installs an update with a higher number.
val appVersion = providers.gradleProperty("appVersion").getOrElse("0.0.1")
val versionParts = Regex("""(\d{1,3})\.(\d{1,2})\.(\d{1,2})""").matchEntire(appVersion)?.destructured?.toList()?.map(String::toInt)
    ?: error("appVersion must look like 1.4.2, not \"$appVersion\"")

// Only the release workflow has the signing key (see README).
val keystore = providers.environmentVariable("SEVALOG_KEYSTORE").orNull

android {
    namespace = "tech.sai9.sevalog"
    compileSdk {
        version = release(37) { minorApiLevel = 1 }
    }

    defaultConfig {
        applicationId = "tech.sai9.sevalog"
        minSdk = 26
        targetSdk = 36
        versionName = appVersion
        versionCode = versionParts.let { (major, minor, patch) -> major * 10_000 + minor * 100 + patch }
        buildConfigField("String", "API_URL", "\"${setting("apiUrl")}\"")
        buildConfigField("String", "WEB_URL", "\"${setting("webUrl")}\"")
        buildConfigField("String", "RELEASE_URL", "\"${setting("releaseUrl")}\"")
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
        debug {
            applicationIdSuffix = ".debug"
        }
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"))
            signingConfig = signingConfigs.findByName("release")
            // Phones only, which makes the download a third smaller. Emulators run the debug build.
            ndk { abiFilters += listOf("arm64-v8a", "armeabi-v7a") }
        }
    }

    buildFeatures {
        compose = true
        buildConfig = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    testOptions.unitTests.isIncludeAndroidResources = true

    lint {
        warningsAsErrors = true
        // New versions of libraries must not break a build that worked yesterday
        disable += listOf("GradleDependency", "NewerVersionAvailable", "AndroidGradlePluginVersion", "OldTargetApi", "ChromeOsAbiSupport")
    }
}

dependencies {
    implementation(platform(libs.compose.bom))
    implementation(libs.core.ktx)
    implementation(libs.splashscreen)
    implementation(libs.activity.compose)
    implementation(libs.fragment)
    implementation(libs.biometric)
    implementation(libs.browser)
    implementation(libs.navigation)
    implementation(libs.lifecycle.compose)
    implementation(libs.lifecycle.viewmodel)
    implementation(libs.material3)
    implementation(libs.icons)
    implementation(libs.runtime.livedata)
    implementation(libs.camera.camera2)
    implementation(libs.camera.view)
    implementation(libs.camera.mlkit)
    implementation(libs.mlkit.barcode)
    implementation(libs.okhttp)
    implementation(libs.serialization)
    implementation(libs.coroutines.android)

    debugImplementation(libs.compose.test.manifest)
    testImplementation(platform(libs.compose.bom))
    testImplementation(libs.junit)
    testImplementation(libs.coroutines.test)
    testImplementation(libs.robolectric)
    testImplementation(libs.lifecycle.testing)
    testImplementation(libs.mockwebserver)
    testImplementation(libs.compose.test)
    testImplementation(libs.roborazzi)
    testImplementation(libs.roborazzi.compose)
}
