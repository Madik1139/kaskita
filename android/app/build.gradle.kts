import java.io.FileInputStream
import java.util.Properties
import org.gradle.api.GradleException

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keystorePropertiesFile.exists()
val requireReleaseKeystore = System.getenv("REQUIRE_RELEASE_KEYSTORE") == "true"
if (hasReleaseKeystore) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
} else if (requireReleaseKeystore) {
    throw GradleException(
        "Missing android/key.properties while REQUIRE_RELEASE_KEYSTORE=true. " +
            "Refusing to sign a release APK with an ephemeral debug keystore."
    )
}

android {
    namespace = "com.example.kaskita"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "id.kaskita.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }

    packaging {
        jniLibs {
            // sqflite_common_ffi (dev_dependencies) can leak native libsqlite3.so into Android builds;
            // Android uses sqflite with the platform SQLite library instead.
            excludes += listOf("**/libsqlite3.so")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

// Salin hasil build APK release dengan penamaan standar KasKita-v{versi}-{abi}.apk
// sambil mempertahankan berkas app-*-release.apk agar `flutter build` / `flutter install` tetap kompatibel.
tasks.matching { it.name == "assembleRelease" }.configureEach {
    doLast {
        val rawVersion = (android.defaultConfig.versionName ?: "1.0.0")
            .trim()
            .removePrefix("v")
            .removePrefix("V")
        val apkNameMap = mapOf(
            "app-arm64-v8a-release.apk" to "KasKita-v$rawVersion-arm64-v8a.apk",
            "app-armeabi-v7a-release.apk" to "KasKita-v$rawVersion-armeabi-v7a.apk",
            "app-x86_64-release.apk" to "KasKita-v$rawVersion-x86_64.apk",
            "app-release.apk" to "KasKita-v$rawVersion-universal.apk",
        )
        val outputDirs = listOf(
            layout.buildDirectory.dir("outputs/apk/release").get().asFile,
            rootProject.file("../build/app/outputs/flutter-apk"),
        )
        for (dir in outputDirs) {
            if (!dir.exists() || !dir.isDirectory) continue
            dir.listFiles { file ->
                file.isFile &&
                    file.name.startsWith("KasKita-v") &&
                    file.name.endsWith(".apk")
            }?.forEach { stale -> stale.delete() }

            for ((sourceName, targetName) in apkNameMap) {
                val sourceFile = dir.resolve(sourceName)
                if (sourceFile.exists() && sourceFile.isFile) {
                    sourceFile.copyTo(dir.resolve(targetName), overwrite = true)
                }
            }
        }
    }
}
