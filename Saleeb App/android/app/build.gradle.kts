import java.net.URI
import java.util.Base64
import java.util.Properties
import java.util.concurrent.TimeUnit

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

// ---------------------------------------------------------------------------
// Local API over USB/emulator: `adb reverse`
//
// When API_BASE_URL points at 127.0.0.1/localhost (env/production.emulator.json),
// every debug build forwards that port from each connected Android device —
// emulator or real phone on USB — to this PC with `adb reverse`. The app then
// reaches the API on the PC without 10.0.2.2, the PC's Wi-Fi IP or a firewall
// rule. Best effort: it never fails the build, it only prints what it did.
// ---------------------------------------------------------------------------
fun adbExecutable(): String {
    val exe = if (System.getProperty("os.name").lowercase().contains("win")) "adb.exe" else "adb"
    val props = Properties()
    rootProject.file("local.properties").takeIf { it.isFile }?.inputStream()?.use { props.load(it) }
    val sdk = props.getProperty("sdk.dir") ?: System.getenv("ANDROID_HOME") ?: System.getenv("ANDROID_SDK_ROOT")
    val candidate = sdk?.let { File(it, "platform-tools/$exe") }
    return if (candidate != null && candidate.isFile) candidate.absolutePath else exe
}

fun runAdb(adb: String, vararg args: String): String? = try {
    val process = ProcessBuilder(listOf(adb) + args).redirectErrorStream(true).start()
    val out = process.inputStream.bufferedReader().readText()
    if (process.waitFor(15, TimeUnit.SECONDS) && process.exitValue() == 0) out else null
} catch (e: Exception) {
    null
}

val localApiPort: Int? = dartDefines["API_BASE_URL"]?.let { raw ->
    try {
        val uri = URI(raw)
        if (uri.host == "127.0.0.1" || uri.host == "localhost") (if (uri.port > 0) uri.port else 80) else null
    } catch (e: Exception) {
        null
    }
}

val adbReverseLocalApi = tasks.register("adbReverseLocalApi") {
    description = "Forwards the local API port from connected Android devices to this PC (adb reverse)."
    onlyIf { localApiPort != null }
    doLast {
        val port = localApiPort ?: return@doLast
        val adb = adbExecutable()
        val devices = runAdb(adb, "devices")
            ?.lines()
            ?.drop(1)
            ?.map { it.trim().split(Regex("\\s+")) }
            ?.filter { it.size >= 2 && it[1] == "device" }
            ?.map { it[0] }
            .orEmpty()
        if (devices.isEmpty()) {
            logger.lifecycle("adb reverse: no Android device connected; run `adb reverse tcp:$port tcp:$port` after connecting one.")
        }
        for (id in devices) {
            val ok = runAdb(adb, "-s", id, "reverse", "tcp:$port", "tcp:$port") != null
            logger.lifecycle(if (ok) "adb reverse: $id 127.0.0.1:$port -> this PC :$port" else "adb reverse: failed for $id; run `adb -s $id reverse tcp:$port tcp:$port`.")
        }
    }
}

tasks.matching { it.name == "assembleDebug" || it.name == "installDebug" }.configureEach {
    finalizedBy(adbReverseLocalApi)
}
