import java.util.Properties
import java.io.StringReader

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    val propsText = keystorePropertiesFile
        .readText(Charsets.UTF_8)
        .removePrefix("\uFEFF")
    keystoreProperties.load(StringReader(propsText))
}

fun Properties.requireKeystoreProp(name: String): String =
    getProperty(name) ?: error("Missing or unreadable '$name' in key.properties")

android {
    namespace = "com.nukkitok.nukkitok"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.nukkitok.nukkitok"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties.requireKeystoreProp("keyAlias")
                keyPassword = keystoreProperties.requireKeystoreProp("keyPassword")
                storeFile = file(keystoreProperties.requireKeystoreProp("storeFile"))
                storePassword = keystoreProperties.requireKeystoreProp("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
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
