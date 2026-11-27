import java.io.File
import java.io.FileInputStream
import java.util.Properties
import org.gradle.api.GradleException

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    // Add the Google services Gradle plugin
    id("com.google.gms.google-services")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.isFile) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

fun readSigningValue(propKey: String, envKey: String): String? {
    val fromProp = keystoreProperties.getProperty(propKey)?.trim()
    if (!fromProp.isNullOrEmpty()) return fromProp
    val fromEnv = System.getenv(envKey)?.trim()
    return if (fromEnv.isNullOrEmpty()) null else fromEnv
}

val releaseStorePath = readSigningValue("storeFile", "ANDROID_KEYSTORE_PATH")
val releaseStorePassword = readSigningValue("storePassword", "ANDROID_STORE_PASSWORD")
val releaseKeyAlias = readSigningValue("keyAlias", "ANDROID_KEY_ALIAS")
val releaseKeyPassword = readSigningValue("keyPassword", "ANDROID_KEY_PASSWORD")

val resolvedReleaseStoreFile: File? = releaseStorePath?.let { raw ->
    val expanded = if (raw.startsWith("~/")) {
        "${System.getProperty("user.home")}/${raw.removePrefix("~/")}"
    } else {
        raw
    }
    val candidate = File(expanded)
    if (candidate.isAbsolute) candidate else rootProject.file(expanded)
}

val hasValidReleaseSigning = resolvedReleaseStoreFile != null &&
    resolvedReleaseStoreFile.isFile &&
    !releaseStorePassword.isNullOrEmpty() &&
    !releaseKeyAlias.isNullOrEmpty() &&
    !releaseKeyPassword.isNullOrEmpty()

dependencies {
    // Import the Firebase BoM
    implementation(platform("com.google.firebase:firebase-bom:34.17.0"))

    // Add the dependencies for Firebase products you want to use
    // When using the BoM, don't specify versions in Firebase dependencies
    implementation("com.google.firebase:firebase-analytics")
}

android {
    namespace = "com.K1nde.family_grocery_planner"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.K1nde.family_grocery_planner"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (resolvedReleaseStoreFile != null) {
                storeFile = resolvedReleaseStoreFile
            }
            if (!releaseStorePassword.isNullOrEmpty()) {
                storePassword = releaseStorePassword
            }
            if (!releaseKeyAlias.isNullOrEmpty()) {
                keyAlias = releaseKeyAlias
            }
            if (!releaseKeyPassword.isNullOrEmpty()) {
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
            ndk {
                debugSymbolLevel = "SYMBOL_TABLE"
            }
        }
    }
}

val repoRootCanonical = rootProject.projectDir.parentFile.canonicalPath
if (resolvedReleaseStoreFile != null) {
    val storeCanonical = resolvedReleaseStoreFile.canonicalPath
    if (storeCanonical == repoRootCanonical || storeCanonical.startsWith("$repoRootCanonical${File.separator}")) {
        logger.warn(
            "WARNING: Android release keystore is located inside the repository ($storeCanonical). Move it outside the git working tree.",
        )
    }
}

val requestsReleaseBuild = gradle.startParameter.taskNames.any { taskName ->
    taskName.lowercase().contains("release")
}
if (requestsReleaseBuild && !hasValidReleaseSigning) {
    throw GradleException(
        "Release signing is not configured. Refusing to sign a release build with a debug key.\n" +
            "Run ./scripts/create_android_keystore.sh to generate an external release keystore and android/key.properties,\n" +
            "or set ANDROID_KEYSTORE_PATH, ANDROID_STORE_PASSWORD, ANDROID_KEY_ALIAS, and ANDROID_KEY_PASSWORD.",
    )
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
