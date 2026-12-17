/*
 * The android answer to currentPlatform() (APPS-1). See Platform.kt in commonMain.
 */
package tech.ghemotoc.core

/** This build runs on Android. */
actual fun currentPlatform(): PlatformKind = PlatformKind.Android
