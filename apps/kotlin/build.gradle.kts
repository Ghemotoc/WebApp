/*
 * Root build file for the Ghemotoc apps (APPS-1).
 * It only declares the plugins once (apply false) so every module uses the same versions
 * from gradle/libs.versions.toml. Each module applies what it needs in its own build file.
 */
plugins {
    alias(libs.plugins.kotlin.multiplatform) apply false
    alias(libs.plugins.kotlin.compose) apply false
    alias(libs.plugins.kotlin.serialization) apply false
    alias(libs.plugins.compose.multiplatform) apply false
    alias(libs.plugins.android.application) apply false
    alias(libs.plugins.android.kmp.library) apply false
}
