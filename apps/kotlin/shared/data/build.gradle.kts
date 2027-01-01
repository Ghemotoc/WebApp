/*
 * :shared:data, the shared data layer (APPS-3; owner APPS Core).
 * Who calls it: the view models and screens in :shared:ui, and the Android and iPhone frames,
 * which build one GhemotocBackend at start-up with the address and public key of the database.
 * What it calls next: Supabase (Auth and the database functions, through supabase-kt over Ktor)
 * and :shared:core for the generated database types (tech.ghemotoc.core.database).
 *
 * Why its own module: "share from the bottom up" (Kotlin Multiplatform by Tutorials, Moore et al.,
 * 2023). The data layer has no Compose in it, so it is tested on the JVM in seconds, and every
 * screen reads the database the same way, through the same row-level security as the website.
 */
plugins {
    alias(libs.plugins.kotlin.multiplatform)
    alias(libs.plugins.android.kmp.library)
    alias(libs.plugins.kotlin.serialization)
}

kotlin {
    androidLibrary {
        namespace = "tech.ghemotoc.data"
        compileSdk = libs.versions.android.compileSdk.get().toInt()
        minSdk = libs.versions.android.minSdk.get().toInt()
    }

    iosArm64()
    iosSimulatorArm64()

    // Desktop later; fast tests now.
    jvm()

    sourceSets {
        commonMain.dependencies {
            // api: the screens read the generated types and coroutines through this module.
            api(project(":shared:core"))
            api(libs.kotlinx.coroutines.core)
            // The multiplatform ViewModel that GhemotocViewModel builds on.
            api(libs.lifecycle.viewmodel)
            // supabase-kt: one version for every part through its bill of materials.
            implementation(project.dependencies.platform(libs.supabase.bom))
            implementation(libs.supabase.auth)
            implementation(libs.supabase.postgrest)
            implementation(libs.supabase.storage)
            // The requests to the website when joining, and the hashes for the wrong-try count and leak check.
            implementation(libs.ktor.client.core)
            implementation(libs.okio)
            // A visitor's reading settings on the device, and the device's clock for night hours.
            implementation(libs.multiplatform.settings)
            // The time zone is in the functions other parts call, so they see it too.
            api(libs.kotlinx.datetime)
        }
        // Each platform brings its own HTTP engine for Ktor.
        androidMain.dependencies {
            implementation(libs.ktor.client.okhttp)
        }
        iosMain.dependencies {
            implementation(libs.ktor.client.darwin)
        }
        jvmMain.dependencies {
            implementation(libs.ktor.client.okhttp)
        }
        commonTest.dependencies {
            implementation(kotlin("test"))
            implementation(libs.kotlinx.coroutines.test)
            // A pretend network, to see what really leaves the phone (RequestHeadersTest).
            implementation(libs.ktor.client.mock)
        }
    }
}
