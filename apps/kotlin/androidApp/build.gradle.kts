/*
 * :androidApp, the Android phone frame (APPS-1; owner APPS Android).
 * Who calls it: Android starts MainActivity; CI builds it with `./gradlew :androidApp:assembleDebug`.
 * What it calls next: App() in :shared:ui.
 * Phase 1 is phones (Robert, 16 Dec 2026); tablets and the opened layout come in phase 2.
 */
plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.android)
    alias(libs.plugins.kotlin.compose)
}

android {
    // The app ID decided on 1 Dec 2026 (master plan): the same on Android and iPhone.
    namespace = "tech.ghemotoc.android"
    compileSdk = libs.versions.android.compileSdk.get().toInt()

    defaultConfig {
        applicationId = "tech.ghemotoc.app"
        minSdk = libs.versions.android.minSdk.get().toInt()
        targetSdk = libs.versions.android.targetSdk.get().toInt()
        versionCode = 1
        versionName = "0.1.0"
    }

    buildTypes {
        getByName("release") {
            // Signing and shrinking arrive with the Play account; no keys live in the repository.
            isMinifyEnabled = false
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}

kotlin {
    // Bytecode for Java 17, whatever JDK runs the build (IntelliJ's own JDK or CI's).
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
    }
}

dependencies {
    implementation(project(":shared:ui"))
    implementation(libs.androidx.activity.compose)
}
