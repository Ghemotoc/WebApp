/*
 * :shared:core, the plain Kotlin rules every app shares (APPS-1; owner APPS Core).
 * Who calls it: :shared:ui (the screens) and, through it, the Android and iPhone frames.
 * What it calls next: kotlinx.serialization, which reads and writes the generated database
 * types (APPS-2a, package tech.ghemotoc.core.database, from npm run apps:database).
 *
 * Targets: Android, iPhone (device and Apple-silicon simulator) and the JVM. The JVM target
 * is for the desktop app later (milestone 3) and gives fast tests on any machine today.
 */
plugins {
    alias(libs.plugins.kotlin.multiplatform)
    alias(libs.plugins.android.kmp.library)
    // Writes the serializers for the generated database types (APPS-2a).
    alias(libs.plugins.kotlin.serialization)
}

kotlin {
    // Android: a Kotlin Multiplatform library module (the AGP plugin for KMP libraries).
    androidLibrary {
        namespace = "tech.ghemotoc.core"
        compileSdk = libs.versions.android.compileSdk.get().toInt()
        minSdk = libs.versions.android.minSdk.get().toInt()
    }

    // iPhone: real devices and the simulator on Apple-silicon Macs.
    iosArm64()
    iosSimulatorArm64()

    // Desktop later; fast tests now.
    jvm()

    sourceSets {
        commonMain.dependencies {
            // api: the screens in :shared:ui decode database rows with the same JSON library.
            api(libs.kotlinx.serialization.json)
        }
        commonTest.dependencies {
            implementation(kotlin("test"))
        }
    }
}
