/*
 * :shared:ui, the Compose screens every app shows (APPS-1; owners: area builders).
 * Who calls it: the Android frame (:androidApp, MainActivity) and the iPhone frame
 * (iosApp, through the SharedUi framework that this module builds for Xcode).
 * What it calls next: :shared:core for rules such as the width-based layout.
 */
plugins {
    alias(libs.plugins.kotlin.multiplatform)
    alias(libs.plugins.android.kmp.library)
    alias(libs.plugins.compose.multiplatform)
    alias(libs.plugins.kotlin.compose)
}

kotlin {
    androidLibrary {
        namespace = "tech.ghemotoc.ui"
        compileSdk = libs.versions.android.compileSdk.get().toInt()
        minSdk = libs.versions.android.minSdk.get().toInt()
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
            implementation(libs.compose.runtime)
            implementation(libs.compose.foundation)
            implementation(libs.compose.ui)
        }
    }
}
