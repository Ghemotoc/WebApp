/*
 * The jvm answer to currentPlatform() (APPS-1). See Platform.kt in commonMain.
 */
package tech.ghemotoc.core

/** This build runs on Desktop. */
actual fun currentPlatform(): PlatformKind = PlatformKind.Desktop
