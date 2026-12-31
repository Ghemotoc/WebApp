/*
 * :shared:ui, the Compose screens every app shows (APPS-1; owners: area builders).
 * Who calls it: the Android frame (:androidApp, MainActivity) and the iPhone frame
 * (iosApp, through the SharedUi framework that this module builds for Xcode).
 * What it calls next: :shared:core for rules such as the width-based layout, and :shared:data
 * for the repositories, screen states and view models (APPS-3).
 */
import org.jetbrains.kotlin.gradle.targets.native.tasks.KotlinNativeTest

plugins {
    alias(libs.plugins.kotlin.multiplatform)
    alias(libs.plugins.android.kmp.library)
    alias(libs.plugins.compose.multiplatform)
    alias(libs.plugins.kotlin.compose)
    // Reads the database functions' JSON into the screens' classes (APPS-HUB-1).
    alias(libs.plugins.kotlin.serialization)
}

kotlin {
    androidLibrary {
        namespace = "tech.ghemotoc.ui"
        compileSdk = libs.versions.android.compileSdk.get().toInt()
        minSdk = libs.versions.android.minSdk.get().toInt()
        // Packs the texts and fonts of composeResources into the Android app. Without it everything
        // compiles, and the app stops at the first text (Compose Multiplatform docs, resource setup).
        androidResources.enable = true
    }

    // The iPhone frame links this module as a static framework called SharedUi.
    // Xcode builds it through the `embedAndSignAppleFrameworkForXcode` task (iosApp build phase).
    listOf(iosArm64(), iosSimulatorArm64()).forEach { iosTarget ->
        iosTarget.binaries.framework {
            baseName = "SharedUi"
            isStatic = true
        }
    }

    sourceSets {
        commonMain.dependencies {
            implementation(project(":shared:core"))
            // api: the frames build GhemotocBackend at start-up through this module (APPS-3).
            api(project(":shared:data"))
            implementation(libs.compose.runtime)
            implementation(libs.compose.foundation)
            implementation(libs.compose.ui)
            // Material 3, which GhemotocTheme fills with the generated colours (APPS-2c).
            api(libs.compose.material3)
            // The texts generated from src/locales (APPS-2b), read with stringResource(Res.string.…),
            // and the bundled fonts (APPS-2h).
            implementation(libs.compose.components.resources)
            // One view model per screen, and states collected only while the screen shows (APPS-HUB-1).
            implementation(libs.lifecycle.viewmodel.compose)
            implementation(libs.lifecycle.runtime.compose)
            // Uploaded covers and the pictures in chapters (APPS-PIC-1). Coil finds its Ktor part by
            // itself, and the HTTP engines come with :shared:data.
            implementation(libs.coil.compose)
            implementation(libs.coil.network.ktor3)
            // The files of downloaded classics: their bytes, compression and place on the phone (S1-E16-32).
            implementation(libs.okio)
        }
        // The browser tab for Continue with Google and Apple (APPS-SOCIAL-1); iOS has its own sheet.
        androidMain.dependencies {
            implementation(libs.androidx.browser)
            // The phone's Back within a screen of steps (S1-E16-21).
            implementation(libs.androidx.activity.compose)
        }
        // What only an iPhone can do, such as its PDFs; the other tests of the screens are in :androidApp.
        iosTest.dependencies {
            implementation(kotlin("test"))
        }
    }
}

// The simulator reads the book's fonts from this folder (ApplePdfPaperTest). simctl passes on only
// the settings whose names start with SIMCTL_CHILD_, without that start.
tasks.withType<KotlinNativeTest>().configureEach {
    environment("SHARED_UI_FOLDER", projectDir.path)
    environment("SIMCTL_CHILD_SHARED_UI_FOLDER", projectDir.path)
}

// Generated texts (APPS-2b): scripts/contracts/app-texts.ts writes composeResources/values (English,
// the default) and a folder for each other language (S1-E18-15). The Res class is public so the Android and iPhone frames can read it.
compose.resources {
    publicResClass = true
    packageOfResClass = "tech.ghemotoc.ui.resources"
    generateResClass = always
}
