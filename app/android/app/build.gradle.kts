import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Kunci tanda tangan rilis dibaca dari android/key.properties (tidak ikut git, isinya diisi sendiri oleh pemilik).
// Tanpa file itu, build rilis memakai kunci debug: bisa dipakai untuk mencoba, tapi jangan dibagikan.
val kunciRilis = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}
val adaKunciRilis = kunciRilis.getProperty("storeFile") != null

android {
    namespace = "io.github.andhika99a.duitchat"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "io.github.andhika99a.duitchat"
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

    // Lint bawaan AGP crash di JDK 17 saat memeriksa paket image_picker (butuh JDK 21).
    // Kode Dart sudah diperiksa `flutter analyze` dan test, jadi lint saat build rilis dimatikan.
    lint {
        checkReleaseBuilds = false
    }

    signingConfigs {
        if (adaKunciRilis) {
            create("rilis") {
                storeFile = file(kunciRilis.getProperty("storeFile"))
                storePassword = kunciRilis.getProperty("storePassword")
                keyAlias = kunciRilis.getProperty("keyAlias")
                keyPassword = kunciRilis.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (adaKunciRilis) {
                signingConfigs.getByName("rilis")
            } else {
                logger.warn("key.properties tidak ada: APK rilis ditandatangani kunci DEBUG. Jangan dibagikan.")
                signingConfigs.getByName("debug")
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
