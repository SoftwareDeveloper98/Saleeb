import java.util.Base64

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// One flavor (production) without Gradle productFlavors, so a plain
// `flutter run` keeps working. Release builds require a dedicated upload key
// supplied by protected CI/local environment variables; the debug key is never
// used to sign a release variant.
val dartDefines = mutableMapOf<String, String>()
val releaseStorePath = providers.environmentVariable("ANDROID_UPLOAD_KEYSTORE").orNull
val releaseStorePassword = providers.environmentVariable("ANDROID_UPLOAD_STORE_PASSWORD").orNull
val releaseKeyAlias = providers.environmentVariable("ANDROID_UPLOAD_KEY_ALIAS").orNull
val releaseKeyPassword = providers.environmentVariable("ANDROID_UPLOAD_KEY_PASSWORD").orNull
val releaseTaskRequested = gradle.startParameter.taskNames.any { it.contains("release", ignoreCase = true) }
val hasReleaseSigning = !releaseStorePath.isNullOrBlank() &&
    !releaseStorePassword.isNullOrBlank() && !releaseKeyAlias.isNullOrBlank() &&
    !releaseKeyPassword.isNullOrBlank() && file(releaseStorePath ?: "").isFile
if (releaseTaskRequested && !hasReleaseSigning) {
    throw GradleException("Release signing is required. Set ANDROID_UPLOAD_KEYSTORE, ANDROID_UPLOAD_STORE_PASSWORD, ANDROID_UPLOAD_KEY_ALIAS and ANDROID_UPLOAD_KEY_PASSWORD from protected secret storage.")
}

(project.findProperty("dart-defines") as String?)?.split(",")?.forEach { encoded ->
    try {
        val pair = String(Base64.getDecoder().decode(encoded), Charsets.UTF_8)
        val idx = pair.indexOf('=')
        if (idx > 0) dartDefines[pair.substring(0, idx)] = pair.substring(idx + 1)
    } catch (e: IllegalArgumentException) {
        // not a base64 entry: ignore
    }
}

android {
    namespace = "com.saleeb.app"
    compileSdk = maxOf(flutter.compileSdkVersion, 36)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.saleeb.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = maxOf(flutter.targetSdkVersion, 36)
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["deepLinkHost"] = dartDefines["WEB_HOST"] ?: "saleeb.app"
    }

    signingConfigs {
        create("releaseUpload") {
            // A deliberately nonexistent fallback allows local debug tasks to
            // configure the release variant but can never create a signed release.
            storeFile = file(releaseStorePath ?: "missing-release-upload-key.jks")
            storePassword = releaseStorePassword ?: ""
            keyAlias = releaseKeyAlias ?: ""
            keyPassword = releaseKeyPassword ?: ""
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("releaseUpload")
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
