import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Describes the key that release builds are signed with. Not in version control; see README.md.
val signingKey = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

android {
    namespace = "com.vasugajjar.music_player"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // NewPipeExtractor uses java.time and java.nio APIs that arrived in Android 13.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.vasugajjar.music_player"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (!signingKey.isEmpty) {
            create("release") {
                storeFile = file(signingKey.getProperty("storeFile"))
                storePassword = signingKey.getProperty("storePassword")
                keyAlias = signingKey.getProperty("keyAlias")
                keyPassword = signingKey.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Without a key of your own, `flutter run --release` still works, but don't share that build:
            // nobody could update from it to a properly signed one.
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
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
    // Finds the audio streams of a song. When playback breaks, this is what to update:
    // https://github.com/TeamNewPipe/NewPipeExtractor/releases
    // From v0.27.2 on it needs Kotlin 2.5 (see settings.gradle.kts).
    implementation("com.github.TeamNewPipe:NewPipeExtractor:v0.27.1")
    // NewPipe's own choice of HTTP client. From 5.4 on it may need a newer compileSdk.
    implementation("com.squareup.okhttp3:okhttp:5.3.2")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs_nio:2.1.5")
}
