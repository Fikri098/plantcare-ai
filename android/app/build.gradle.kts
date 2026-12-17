import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val flutterProperties = Properties().apply {
    rootProject.file("local.properties").inputStream().use { load(it) }
}
val flutterSdkPath = flutterProperties.getProperty("flutter.sdk")
    ?: throw GradleException("flutter.sdk is missing from android/local.properties")
val dartExecutableName =
    if (System.getProperty("os.name").lowercase().contains("windows")) "dart.exe" else "dart"
val dartExecutable = File(flutterSdkPath, "bin/cache/dart-sdk/bin/$dartExecutableName")
if (!dartExecutable.isFile) {
    throw GradleException("Flutter-bundled Dart SDK was not found at $dartExecutable")
}
val validateReleaseAssetCompliance = tasks.register<Exec>("validateReleaseAssetCompliance") {
    workingDir(rootProject.projectDir.parentFile)
    commandLine(
        dartExecutable.absolutePath,
        "tool${File.separator}validate_asset_compliance.dart",
        "--release",
        "--write-attributions",
        "build${File.separator}asset_compliance${File.separator}ATTRIBUTIONS.txt",
    )
}
val validateReleaseSigning = tasks.register("validateReleaseSigning") {
    doLast {
        val requiredVariables = listOf(
            "PLANTCARE_UPLOAD_KEYSTORE",
            "PLANTCARE_KEY_ALIAS",
            "PLANTCARE_STORE_PASSWORD",
            "PLANTCARE_KEY_PASSWORD",
        )
        val missingVariables = requiredVariables.filter {
            System.getenv(it).isNullOrBlank()
        }
        if (missingVariables.isNotEmpty()) {
            throw GradleException(
                "Release signing is not configured. Set these environment " +
                    "variables using a secret manager: ${missingVariables.joinToString()}.",
            )
        }

        val keyStorePath = System.getenv("PLANTCARE_UPLOAD_KEYSTORE")!!
        val keyStore = File(keyStorePath)
        if (!keyStore.isAbsolute || !keyStore.isFile) {
            throw GradleException(
                "PLANTCARE_UPLOAD_KEYSTORE must point to an existing absolute keystore file.",
            )
        }
    }
}
tasks.configureEach {
    if (name == "preReleaseBuild") {
        dependsOn(validateReleaseAssetCompliance)
        dependsOn(validateReleaseSigning)
    }
}

android {
    namespace = "com.plantcareai.plantcare_ai"
    // androidx/core 1.17+ requires compileSdk 36+; some transitive deps require 37.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Required by flutter_local_notifications for scheduled notifications.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.plantcareai.plantcare_ai"
        multiDexEnabled = true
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
        create("release") {
            val keyStorePath = System.getenv("PLANTCARE_UPLOAD_KEYSTORE")
            if (!keyStorePath.isNullOrBlank()) {
                storeFile = file(keyStorePath)
            }
            storePassword = System.getenv("PLANTCARE_STORE_PASSWORD") ?: ""
            keyAlias = System.getenv("PLANTCARE_KEY_ALIAS") ?: ""
            keyPassword = System.getenv("PLANTCARE_KEY_PASSWORD") ?: ""
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
