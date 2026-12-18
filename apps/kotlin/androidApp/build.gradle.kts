/*
 * :androidApp, the Android phone frame (APPS-1; owner APPS Android).
 * Who calls it: Android starts MainActivity; CI builds it with `./gradlew :androidApp:assembleDebug`.
 * What it calls next: App() in :shared:ui.
 * Phase 1 is phones (Robert, 16 Dec 2026); tablets and the opened layout come in phase 2.
 */
plugins {
    alias(libs.plugins.android.application)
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

// Kotlin is built into the Android Gradle plugin since AGP 9; it compiles for Java 17 like compileOptions.

dependencies {
    implementation(project(":shared:ui"))
    implementation(libs.androidx.activity.compose)
    // The Material 3 bottom bar and the back stack with predictive back (APPS-ANDROID-1).
    implementation(libs.compose.material3)
    implementation(libs.navigation.compose)
    // Reads the generated texts in :shared:ui (APPS-2b) with stringResource(Res.string.…).
    implementation(libs.compose.components.resources)
    // Plain JVM tests of the frame's rules (which tab a route belongs to, what a tab tap does).
    // kotlin-test with its JUnit 4 binding, so kotlin.test.Test runs under the Android unit-test runner.
    testImplementation(kotlin("test-junit"))
}
