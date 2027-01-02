/*
 * :androidApp, the Android phone frame (APPS-1; owner APPS Android).
 * Who calls it: Android starts MainActivity; CI builds it with `./gradlew :androidApp:assembleDebug`
 * and checks the Google Play build with `./gradlew :androidApp:bundleRelease` (APPS-ANDROID-5).
 * What it calls next: App() in :shared:ui.
 * Phase 1 is phones (Robert, 16 Dec 2026); tablets and the opened layout come in phase 2.
 */
plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.compose)
}

/**
 * Reads one private build setting: the Google Play upload key (APPS-ANDROID-5) or the database
 * (APPS-ANDROID-9). None of them lives in the repository (CLAUDE.md, Safety while building): it comes from an environment variable (a CI
 * secret, later) or from ~/.gradle/gradle.properties on Robert's Mac, under the same name.
 *
 * @param name the setting, such as GHEMOTOC_UPLOAD_STORE_FILE.
 * @returns its value, or null when it isn't set (then the release build stays unsigned, or the app
 *   opens without a database).
 */
fun privateSetting(name: String): String? =
    System.getenv(name) ?: providers.gradleProperty(name).orNull

// The four upload key settings; all four must be set for the release build to be signed.
val uploadStoreFile = privateSetting("GHEMOTOC_UPLOAD_STORE_FILE")
val uploadStorePassword = privateSetting("GHEMOTOC_UPLOAD_STORE_PASSWORD")
val uploadKeyAlias = privateSetting("GHEMOTOC_UPLOAD_KEY_ALIAS")
val uploadKeyPassword = privateSetting("GHEMOTOC_UPLOAD_KEY_PASSWORD")
val hasUploadKey = listOf(uploadStoreFile, uploadStorePassword, uploadKeyAlias, uploadKeyPassword).all { it != null }

/**
 * Writes [value] as a Java string for a BuildConfig field, with backslashes and quotes escaped.
 *
 * @param value a database setting, or null when it isn't set (then an empty string).
 */
fun buildConfigString(value: String?): String {
    val escaped = (value ?: "").replace("\\", "\\\\").replace("\"", "\\\"")
    return "\"$escaped\""
}

// The database the app talks to (APPS-ANDROID-9), read like the upload key: an environment variable
// or ~/.gradle/gradle.properties, never the repository. Only the public key: BackendConfig refuses
// the secret service key at start-up (CLAUDE.md rule 2). Empty values build an app whose screens show
// "could not load" (GhemotocBackend.unavailable()), which is what CI builds.
val databaseUrl = privateSetting("GHEMOTOC_DATABASE_URL")
val databasePublicKey = privateSetting("GHEMOTOC_DATABASE_PUBLIC_KEY")

// Which Firebase project sends the notifications (S1-E16-42), four values read like the database's.
// They are in every app that uses Firebase, so they are no secret, but the repository is public and a
// copy of it must not send on our account. Without all four the app never offers notifications.
val firebaseSettings = listOf("FIREBASE_PROJECT_ID", "FIREBASE_APP_ID", "FIREBASE_API_KEY", "FIREBASE_SENDER_ID")

android {
    // The app ID decided on 1 Dec 2026 (master plan): the same on Android and iPhone.
    namespace = "tech.ghemotoc.android"
    compileSdk = libs.versions.android.compileSdk.get().toInt()

    defaultConfig {
        applicationId = "tech.ghemotoc.app"
        minSdk = libs.versions.android.minSdk.get().toInt()
        targetSdk = libs.versions.android.targetSdk.get().toInt()
        // Google Play refuses an upload whose versionCode isn't higher than the last one, so the job that
        // makes the file for Google gives both (android-release.yml, S1-E16-86). Every other build is 1.
        versionCode = privateSetting("GHEMOTOC_VERSION_CODE")?.toInt() ?: 1
        versionName = privateSetting("GHEMOTOC_VERSION_NAME") ?: "0.1.0"
        // Read by AppBackend.kt at start-up.
        buildConfigField("String", "DATABASE_URL", buildConfigString(databaseUrl))
        buildConfigField("String", "DATABASE_PUBLIC_KEY", buildConfigString(databasePublicKey))
        // Google's service for notifications (S1-E16-42), read by GooglePhoneAddress.kt.
        firebaseSettings.forEach { name ->
            buildConfigField("String", name, buildConfigString(privateSetting("GHEMOTOC_$name")))
        }
    }

    // BuildConfig carries the two database settings above into the code.
    buildFeatures {
        buildConfig = true
    }

    // The upload key, only when every setting is there (see privateSetting above). Google Play
    // App Signing then re-signs the app with Google's own key, so losing the upload key can be fixed.
    if (hasUploadKey) {
        signingConfigs {
            create("upload") {
                storeFile = file(uploadStoreFile!!)
                storePassword = uploadStorePassword
                keyAlias = uploadKeyAlias
                keyPassword = uploadKeyPassword
            }
        }
    }

    // Only the apps' languages stay in the package (S1-E16-39). The libraries bring about 80, among
    // them a made-up English for testers that could win over the real one. pt-rPT is theirs, for
    // phones from Portugal. app-languages.test.ts compares this with the list of the apps' languages.
    androidResources {
        localeFilters += listOf("en", "ro", "sv", "nb", "da", "de", "fr", "es", "it", "pt", "pt-rPT")
    }

    buildTypes {
        getByName("release") {
            // R8 shrinks and optimises the code, and unused resources are dropped, so the download
            // is smaller and starts faster. The rules for what R8 must keep are in proguard-rules.pro.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
            // Signed with the upload key when it is set; otherwise an unsigned bundle, which CI
            // builds on every pull request only to prove the Play build still works.
            if (hasUploadKey) {
                signingConfig = signingConfigs.getByName("upload")
            }
        }
    }

    // The pictures of the screens (APPS-SHOTS-1) draw the real app, so they need its texts and fonts.
    testOptions.unitTests.isIncludeAndroidResources = true

    // A test that fails now and then, only on GitHub, can't be looked at afterwards: its reason has to
    // stand in the log (S1-E16-39, the quote card on 1 Jan 2027).
    testOptions.unitTests.all { test ->
        test.testLogging.exceptionFormat = org.gradle.api.tasks.testing.logging.TestExceptionFormat.FULL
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
    // Says when a foldable phone is half open, and where it folds (S1-E16-39).
    implementation(libs.androidx.window)
    // The Material 3 bottom bar and the back stack with predictive back (APPS-ANDROID-1).
    implementation(libs.compose.material3)
    implementation(libs.navigation.compose)
    // Reads the generated texts in :shared:ui (APPS-2b) with stringResource(Res.string.…).
    implementation(libs.compose.components.resources)
    // Google's service for notifications, started by hand and only after the member's yes (S1-E16-42).
    implementation(libs.firebase.messaging)
    // It brings a Fragment of 2019, with which the question for permission can fail; this only lifts the version.
    constraints { implementation(libs.androidx.fragment) }
    // Plain JVM tests of the frame's rules (which tab a route belongs to, what a tab tap does).
    // kotlin-test with its JUnit 4 binding, so kotlin.test.Test runs under the Android unit-test runner.
    testImplementation(kotlin("test-junit"))
    // Runs Android on the computer, to draw every screen as a picture (APPS-SHOTS-1).
    testImplementation(libs.robolectric)
    // The bytes of a downloaded classic's file (S1-E16-32).
    testImplementation(libs.okio)
    // The clock of the tests, for what saves a moment after the last letter.
    testImplementation(libs.kotlinx.coroutines.test)
}
