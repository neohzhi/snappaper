import java.util.Properties

plugins {
    id("com.android.application")
    // Flutter Gradle Plugin must be applied after the Android plugin (AGP built-in Kotlin is enabled).
    id("dev.flutter.flutter-gradle-plugin")
}

// Load release signing credentials from the local, untracked android/key.properties file.
val keyPropertiesFile = rootProject.file("key.properties")
val keyProperties = Properties()
val hasReleaseSigning = keyPropertiesFile.exists()

val isCi = providers.environmentVariable("CI")
    .map { it.equals("true", ignoreCase = true) }
    .orElse(false)
    .get()
val allowDebugReleaseSigning = providers.gradleProperty("allowDebugReleaseSigning")
    .map { it.equals("true", ignoreCase = true) }
    .orElse(false)
    .get()

if (hasReleaseSigning) {
    keyPropertiesFile.inputStream().use { keyProperties.load(it) }
    val requiredKeys = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
    val missingKeys = requiredKeys.filter { keyProperties.getProperty(it).isNullOrBlank() }
    if (missingKeys.isNotEmpty()) {
        throw GradleException(
            "android/key.properties is missing required keys: ${missingKeys.joinToString(", ")}"
        )
    }
    val keystoreFile = file(keyProperties.getProperty("storeFile"))
    if (!keystoreFile.exists()) {
        throw GradleException("Keystore file not found: ${keystoreFile.path}")
    }
} else {
    val taskNames = gradle.startParameter.taskNames.map { it.lowercase() }
    val isBundleRelease = taskNames.any { it.contains("bundle") && it.contains("release") }
    val isAssembleRelease = taskNames.any { it.contains("assemble") && it.contains("release") }

    if (isBundleRelease || (isAssembleRelease && (isCi || !allowDebugReleaseSigning))) {
        throw GradleException(
            "Release signing requires android/key.properties. " +
                "For local testing with assembleRelease, pass -PallowDebugReleaseSigning=true."
        )
    }

    // Keep the fallback visible so an unsigned release build is not mistaken
    // for a production-ready build.
    logger.warn(
        "WARNING: android/key.properties not found -- release builds will " +
            "fall back to DEBUG signing. This build is NOT suitable for " +
            "Google Play or real distribution."
    )
}

android {
    namespace = "com.snappaper.app"
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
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
