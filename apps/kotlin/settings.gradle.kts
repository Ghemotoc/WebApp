/*
 * Gradle settings for the Ghemotoc apps (APPS-1, ADR 0017).
 * Where things come in: IntelliJ IDEA, `./gradlew` and CI (.github/workflows/apps.yml) start here.
 * What it calls next: the modules listed under include(...).
 *
 * Modules and their owners (CLAUDE.md, section Apps):
 *   :shared:core  plain Kotlin rules shared by every app (APPS Core)
 *   :shared:data  the Supabase client, repositories and screen states (APPS Core, APPS-3)
 *   :shared:ui    the Compose screens every app shows (area builders)
 *   :androidApp   the Android frame (APPS Android)
 * The iPhone frame is the Xcode project in iosApp/ (APPS Apple); it builds :shared:ui itself.
 */
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    // Every module takes its libraries from these two places only.
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "ghemotoc-apps"

include(":shared:core")
include(":shared:data")
include(":shared:ui")
include(":androidApp")
