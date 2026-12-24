import java.util.Properties

plugins {
    id("com.android.application")
    // Flutter Gradle Plugin must be applied after the Android and Kotlin plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Load release signing credentials from the local, untracked key.properties file.
val keyPropertiesFile = rootProject.file("key.properties")
val keyProperties = Properties()
val hasReleaseSigning = keyPropertiesFile.exists()

if (hasReleaseSigning) {
    keyPropertiesFile.inputStream().use { keyProperties.load(it) }
    val required = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
    val missing = required.filter { keyProperties.getProperty(it).isNullOrBlank() }
    if (missing.isNotEmpty()) {
        throw GradleException(
            "android/key.properties is missing required keys: ${missing.joinToString(", ")}"
        )
    }
} else {
    // Keep the fallback visible so an unsigned release build is not mistaken
    // for a production-ready build.
    logger.warn(
        "WARNING: android/key.properties not found -- release builds will " +
            "fall back to DEBUG signing. This build is NOT suitable for " +
            "Google Play or real distribution."
    )
}

// Fail CI only when a Release task is actually in the task graph (debug and
// unit-test CI jobs run without signing credentials).
gradle.taskGraph.whenReady {
    if (System.getenv("CI") != null &&
        !hasReleaseSigning &&
        allTasks.any { it.name.contains("Release", ignoreCase = true) }
    ) {
        throw GradleException(
            "Release build in CI requires android/key.properties signing credentials."
        )
    }
}

android {
    namespace = "com.snappaper.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.snappaper.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Use the configured release keystore; otherwise use debug signing
            // for local release builds only.
            signingConfig = if (hasReleaseSigning) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }

            // Shrink + obfuscate the release build.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )

            // Upload full native debug symbols so Play Console can symbolicate
            // NDK crashes in the vitals dashboard instead of raw addresses.
            ndk {
                debugSymbolLevel = "FULL"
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

dependencies {
    // Chinese OCR model (Latin is bundled by the plugin). Remove if you only
    // need Latin text.
    implementation("com.google.mlkit:text-recognition-chinese:16.0.1")

    // JVM unit tests (src/test), e.g. the home screen widget size planner.
    testImplementation("junit:junit:4.13.2")
}
