/*
 * The ios answer to currentPlatform() (APPS-1). See Platform.kt in commonMain.
 */
package tech.ghemotoc.core

/** This build runs on Ios. */
actual fun currentPlatform(): PlatformKind = PlatformKind.Ios
