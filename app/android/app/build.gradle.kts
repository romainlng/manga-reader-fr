import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Clé de signature : android/key.properties (hors Git), créé une fois par
// scripts/make_upload_key.ps1.
val keyProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.reader().use { load(it) }
}

android {
    namespace = "io.github.romainlng.kana_app"
    // 37 (au lieu de 36, la valeur de Flutter) : exigé par receive_sharing_intent
    // 1.9. Ne change que les API visibles à la compilation ; targetSdk, qui
    // règle le comportement de l'appli sur le téléphone, reste celui de Flutter.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Identifiant public et DÉFINITIF : Google Play interdit de le changer après le premier envoi.
        applicationId = "io.github.romainlng.yomu"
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

    signingConfigs {
        if (keyProperties.containsKey("storeFile")) {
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
            // Sans clé (CI, autre PC), on signe avec la clé de débogage : l'appli
            // se compile et s'installe, mais Google Play la refuse.
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
        }
    }
}

// Les versions de développement gardent l'ancien identifiant : elles
// cohabitent avec celle de Google Play, et l'appli déjà installée par
// « flutter run » garde ses données.
androidComponents {
    onVariants { variant ->
        if (variant.buildType != "release") {
            variant.applicationId.set("io.github.romainlng.kana_app")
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
